from __future__ import annotations

from typing import Any, Dict, List, Tuple

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression

from app.database.repository import BaseRepository
from app.models.schemas import UserOut, UserRole
from app.nlp.preprocessor import NltkTextPreprocessor

INTENT_TRAINING_SAMPLES: List[Tuple[str, str]] = [
    # maintenance_dues
    ("what is my maintenance due", "maintenance_dues"),
    ("how much maintenance bill pending for my flat", "maintenance_dues"),
    ("pay monthly society maintenance charges", "maintenance_dues"),
    ("check my maintenance payment receipt and balance", "maintenance_dues"),
    ("maintenance due date and fee amount", "maintenance_dues"),
    # electricity_bills
    ("check my electricity bill and meter reading", "electricity_bills"),
    ("how many electricity units consumed this month", "electricity_bills"),
    ("pending electricity power bill amount to pay", "electricity_bills"),
    ("electricity tariff fixed charges kwh", "electricity_bills"),
    # announcements
    ("show latest society announcements and notices", "announcements"),
    ("any new circular notice posted by committee", "announcements"),
    ("what are recent society announcements", "announcements"),
    ("water tank cleaning or gate notice updates", "announcements"),
    # complaint_submit
    ("how do i submit a new complaint", "complaint_submit"),
    ("raise plumbing or electrical complaint ticket", "complaint_submit"),
    ("where to report leakage lift or security problem", "complaint_submit"),
    ("file complaint with photo attachment", "complaint_submit"),
    # complaint_status
    ("what is the status of my complaint", "complaint_status"),
    ("check my open complaint tickets", "complaint_status"),
    ("is my complaint pending in progress or resolved", "complaint_status"),
    ("track complaint progress", "complaint_status"),
    # events_meetings
    ("when is the next agm or committee meeting", "events_meetings"),
    ("show upcoming society events and cultural programs", "events_meetings"),
    ("meeting schedule venue and minutes mom", "events_meetings"),
    ("annual general meeting date and agenda", "events_meetings"),
    # society_rules
    ("what are society rules and bylaws", "society_rules"),
    ("renovation noise timing visitor and pet rules", "society_rules"),
    ("society guidelines regulations policy circular", "society_rules"),
    ("rules for parking renovation moving in", "society_rules"),
    # parking
    ("check my parking slot and vehicle sticker", "parking"),
    ("rfid car bike ev charging parking information", "parking"),
    # domestic_workers
    ("domestic worker maid cook pass verification", "domestic_workers"),
    ("check domestic help attendance entry log", "domestic_workers"),
    # emergency_contacts
    ("emergency police fire ambulance security guard number", "emergency_contacts"),
    ("urgent society helpdesk contact", "emergency_contacts"),
]


class SocietyChatbot:
    """NLTK-preprocessed intent classifier backed by authorized society-scoped queries."""

    def __init__(self, repo: BaseRepository, preprocessor: NltkTextPreprocessor | None = None) -> None:
        self.repo = repo
        self.prep = preprocessor or NltkTextPreprocessor()
        self.vectorizer = TfidfVectorizer(ngram_range=(1, 2))
        self.classifier = LogisticRegression(max_iter=1000, C=3.0)
        self._train_intents()

    def _train_intents(self) -> None:
        texts = [self.prep.normalize_for_vectorization(t) for t, _ in INTENT_TRAINING_SAMPLES]
        labels = [label for _, label in INTENT_TRAINING_SAMPLES]
        X = self.vectorizer.fit_transform(texts)
        self.classifier.fit(X, labels)

    def _detect_intent(self, message: str) -> Tuple[str, float, List[str]]:
        tokens = self.prep.preprocess(message, stem=True)
        if not tokens:
            return "fallback", 0.0, []
        normalized = " ".join(tokens)
        vec = self.vectorizer.transform([normalized])
        if vec.nnz == 0:
            return "fallback", 0.0, tokens
        probs = self.classifier.predict_proba(vec)[0]
        best_idx = int(np.argmax(probs))
        confidence = float(probs[best_idx])
        intent = str(self.classifier.classes_[best_idx])
        if confidence < 0.24:
            return "fallback", round(confidence, 4), tokens
        return intent, round(confidence, 4), tokens

    def answer(
        self, actor: UserOut, message: str, *, language: str = "english"
    ) -> Dict[str, Any]:
        intent, confidence, tokens = self._detect_intent(message)
        society_id = actor.societyId
        society = self.repo.get_doc("societies", society_id) or {"name": society_id}
        society_name = society.get("name", society_id)

        if intent == "maintenance_dues":
            dues = self.repo.list_by_society("maintenance_dues", society_id)
            if actor.role == UserRole.RESIDENT:
                dues = [d for d in dues if d.get("flatNumber") == actor.flatNumber]
            unpaid = [d for d in dues if not d.get("isPaid")]
            total_due = sum(float(d.get("amount", 0)) for d in unpaid)
            scope_label = f"flat {actor.flatNumber}" if actor.role == UserRole.RESIDENT else society_name
            if not dues:
                reply = f"No maintenance bills are currently recorded for {scope_label}."
            elif unpaid:
                reply = (
                    f"{scope_label} has {len(unpaid)} unpaid maintenance bill(s) "
                    f"totaling Rs. {total_due:.2f}."
                )
            else:
                reply = f"All maintenance bills for {scope_label} are paid up to date."
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "View Accounts",
                "suggestedRouteKey": "accounts",
                "preprocessedTokens": tokens,
            }

        if intent == "electricity_bills":
            bills = self.repo.list_by_society("electricity_bills", society_id)
            if actor.role == UserRole.RESIDENT:
                bills = [b for b in bills if b.get("flatNumber") == actor.flatNumber]
            unpaid = [b for b in bills if not b.get("isPaid")]
            scope_label = f"flat {actor.flatNumber}" if actor.role == UserRole.RESIDENT else society_name
            if not bills:
                reply = f"No electricity bills are recorded for {scope_label}."
            elif unpaid:
                latest = unpaid[0]
                total_elec = sum(float(b.get("amount", 0)) for b in unpaid)
                reply = (
                    f"{scope_label} has {len(unpaid)} unpaid electricity bill(s) totaling "
                    f"Rs. {total_elec:.2f} (latest: {latest.get('unitsConsumed', 0)} units for {latest.get('billingMonth', '')})."
                )
            else:
                reply = f"All electricity bills for {scope_label} are paid."
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "View Bills",
                "suggestedRouteKey": "accounts",
                "preprocessedTokens": tokens,
            }

        if intent == "announcements":
            anns = self.repo.list_by_society("announcements", society_id)
            anns.sort(key=lambda a: str(a.get("createdAt", "")), reverse=True)
            if not anns:
                reply = f"There are currently no announcements posted in {society_name}."
            else:
                top = anns[:3]
                summary_lines = [f"- {a['title']} ({a.get('category', 'General')})" for a in top]
                reply = f"Latest announcements for {society_name}:\n" + "\n".join(summary_lines)
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "Announcements",
                "suggestedRouteKey": "announcements",
                "preprocessedTokens": tokens,
            }

        if intent == "complaint_submit":
            reply = (
                "To submit a complaint, go to the Complaints tab, tap Raise Complaint, enter a clear title "
                "and description (and optional photo attachment). SocietyAI will suggest a category & priority automatically."
            )
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "Raise Complaint",
                "suggestedRouteKey": "complaints",
                "preprocessedTokens": tokens,
            }

        if intent == "complaint_status":
            complaints = self.repo.list_by_society("complaints", society_id)
            if actor.role == UserRole.RESIDENT:
                complaints = [
                    c
                    for c in complaints
                    if c.get("flatNumber") == actor.flatNumber
                    or c.get("createdByUserId") == actor.id
                ]
            if not complaints:
                reply = f"No complaints found for flat {actor.flatNumber}."
            else:
                open_cnt = sum(1 for c in complaints if c.get("status") != "resolved")
                latest = sorted(
                    complaints, key=lambda c: str(c.get("createdAt", "")), reverse=True
                )[0]
                reply = (
                    f"You have {open_cnt} active complaint(s) out of {len(complaints)} total. "
                    f"Latest: {latest['id']} '{latest['title']}' — status: {latest['status']} (priority: {latest['priority']})."
                )
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "View Complaints",
                "suggestedRouteKey": "complaints",
                "preprocessedTokens": tokens,
            }

        if intent == "events_meetings":
            events = self.repo.list_by_society("events_meetings", society_id)
            if not events:
                reply = f"No upcoming events or meetings are scheduled for {society_name}."
            else:
                lines = [
                    f"- {e['title']} ({e.get('eventType', 'Meeting')}) at {e.get('venue', 'TBA')}"
                    for e in events[:3]
                ]
                reply = f"Events & meetings for {society_name}:\n" + "\n".join(lines)
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "AI Document Search",
                "suggestedRouteKey": "ai_search",
                "preprocessedTokens": tokens,
            }

        if intent == "society_rules":
            docs = self.repo.list_by_society("documents", society_id)
            rule_docs = [
                d
                for d in docs
                if any(
                    k in (d.get("title", "") + " " + d.get("summary", "") + " " + " ".join(d.get("tags", []))).lower()
                    for k in ("rule", "bylaw", "policy", "guideline", "circular", "noise", "parking")
                )
            ]
            if not rule_docs:
                reply = f"No specific rule documents have been uploaded yet by the {society_name} committee."
            else:
                first = rule_docs[0]
                reply = f"From {first['title']}: {first.get('summary', '')}"
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "Search Documents",
                "suggestedRouteKey": "ai_search",
                "preprocessedTokens": tokens,
            }

        if intent == "parking":
            slots = self.repo.list_by_society("parking_slots", society_id)
            my_slots = [s for s in slots if s.get("allocatedFlat") == actor.flatNumber]
            if not my_slots:
                reply = f"No parking slots are currently assigned to flat {actor.flatNumber} in {society_name}."
            else:
                codes = ", ".join(s.get("slotCode", "") for s in my_slots)
                reply = f"Assigned parking slot(s) for {actor.flatNumber}: {codes}."
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "Parking Info",
                "suggestedRouteKey": "parking",
                "preprocessedTokens": tokens,
            }

        if intent == "domestic_workers":
            workers = self.repo.list_by_society("domestic_workers", society_id)
            my_workers = [
                w
                for w in workers
                if actor.flatNumber in (w.get("assignedFlats") or [])
            ]
            reply = (
                f"{len(my_workers)} domestic worker(s) assigned to {actor.flatNumber} "
                f"(out of {len(workers)} registered in {society_name})."
            )
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "Domestic Workers",
                "suggestedRouteKey": "workers",
                "preprocessedTokens": tokens,
            }

        if intent == "emergency_contacts":
            contacts = self.repo.list_by_society("emergency_contacts", society_id)
            if not contacts:
                reply = f"No society-specific emergency contacts uploaded yet for {society_name}. Standard national helplines: 112 (Police), 101 (Fire), 108 (Ambulance)."
            else:
                items = [f"{c['title']}: {c['phone']}" for c in contacts[:4]]
                reply = f"Emergency contacts for {society_name}: " + " | ".join(items)
            return {
                "reply": reply,
                "intent": intent,
                "confidence": confidence,
                "suggestedActionLabel": "Emergency Contacts",
                "suggestedRouteKey": "emergency",
                "preprocessedTokens": tokens,
            }

        return {
            "reply": (
                f"I didn't fully understand that request for {society_name}. "
                "You can ask me about maintenance dues, electricity bills, society announcements, "
                "complaint submission or status, events/meetings, society rules, parking, or emergency contacts."
            ),
            "intent": "fallback",
            "confidence": confidence,
            "suggestedActionLabel": None,
            "suggestedRouteKey": None,
            "preprocessedTokens": tokens,
        }
