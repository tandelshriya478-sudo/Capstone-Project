from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Dict, List

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, f1_score
from sklearn.model_selection import train_test_split
from sklearn.pipeline import Pipeline

from app.ai_ml.dataset import STANDARD_CATEGORY_MAP, load_complaint_dataframe


class ComplaintClassifier:
    """Scikit-learn TF-IDF + LogisticRegression classifier for society complaints."""

    def __init__(self) -> None:
        self.pipeline: Pipeline | None = None
        self.metrics: Dict[str, Any] = {}
        self.train()

    def train(self, feedback_records: List[dict] | None = None) -> Dict[str, Any]:
        df = load_complaint_dataframe(feedback_records)
        X = df["text_clean"]
        y = df["category"]

        X_train, X_test, y_train, y_test = train_test_split(
            X, y, test_size=0.25, random_state=42, stratify=y
        )

        eval_pipe = Pipeline(
            [
                ("tfidf", TfidfVectorizer(ngram_range=(1, 2), stop_words="english")),
                ("clf", LogisticRegression(max_iter=1000, class_weight="balanced", C=2.0)),
            ]
        )
        eval_pipe.fit(X_train, y_train)
        y_pred = eval_pipe.predict(X_test)
        acc = float(accuracy_score(y_test, y_pred))
        macro_f1 = float(f1_score(y_test, y_pred, average="macro", zero_division=0))

        # Fit final model on full available dataset after reporting honest holdout metrics
        final_pipe = Pipeline(
            [
                ("tfidf", TfidfVectorizer(ngram_range=(1, 2), stop_words="english")),
                ("clf", LogisticRegression(max_iter=1000, class_weight="balanced", C=2.0)),
            ]
        )
        final_pipe.fit(X, y)
        self.pipeline = final_pipe

        feedback_count = int((df["source"] == "committee_feedback").sum())
        self.metrics = {
            "model": "TfidfVectorizer + LogisticRegression",
            "datasetSource": (
                "synthetic_bootstrap_plus_committee_feedback"
                if feedback_count > 0
                else "synthetic_bootstrap_only"
            ),
            "totalSamples": int(len(df)),
            "committeeFeedbackSamples": feedback_count,
            "holdoutTestSize": int(len(X_test)),
            "holdoutAccuracy": round(acc, 4),
            "holdoutMacroF1": round(macro_f1, 4),
            "classes": sorted(list(df["category"].unique())),
            "trainedAt": datetime.now(timezone.utc).isoformat(),
            "evaluationDisclaimer": (
                "Holdout metrics reflect synthetic bootstrap complaints"
                + (f" plus {feedback_count} committee corrections." if feedback_count else "; real accuracy requires labeled production complaints.")
            ),
        }
        return self.metrics

    def predict(self, title: str, description: str = "") -> Dict[str, Any]:
        if self.pipeline is None:
            self.train()
        text = f"{title} {description}".strip().lower()
        probs = self.pipeline.predict_proba([text])[0]
        classes = list(self.pipeline.classes_)
        best_idx = int(np.argmax(probs))
        category = str(classes[best_idx])
        confidence = round(float(probs[best_idx]), 4)
        return {
            "category": category,
            "standardCategory": STANDARD_CATEGORY_MAP.get(category, "Other"),
            "confidence": confidence,
        }
