from __future__ import annotations

from typing import Dict, List, Tuple

import pandas as pd

STANDARD_CATEGORY_MAP: Dict[str, str] = {
    "plumbing": "Plumbing",
    "electrical": "Electrical",
    "security": "Security",
    "housekeeping": "Cleaning",
    "lift": "Maintenance",
    "parking": "Maintenance",
    "noise": "Other",
    "other": "Other",
}

# Labeled synthetic bootstrap examples used only when real society history is scarce.
# Evaluation metrics always report dataset provenance transparently.
BOOTSTRAP_COMPLAINTS: List[Tuple[str, str, str]] = [
    # Plumbing
    ("Water leakage from bathroom ceiling pipe urgent flooding", "plumbing", "high"),
    ("Severe water seepage in Wing A shaft near fourth floor", "plumbing", "high"),
    ("Main overhead water tank valve overflowing on terrace", "plumbing", "high"),
    ("Kitchen sink drain pipe blocked and leaking foul water", "plumbing", "medium"),
    ("Flush tank continuously dripping inside washroom", "plumbing", "low"),
    ("Low water pressure in morning supply tap", "plumbing", "low"),
    ("Broken PVC plumbing joint near parking pillar", "plumbing", "medium"),
    ("Tap washer needs replacement in balcony utility area", "plumbing", "low"),
    # Electrical
    ("Short circuit and sparks in ground floor meter room", "electrical", "high"),
    ("Power outage and tripping MCB inside entire wing", "electrical", "high"),
    ("Emergency backup generator failed during power cut", "electrical", "high"),
    ("Lobby tube light flickering on third floor corridor", "electrical", "medium"),
    ("Basement parking LED street lamp not working", "electrical", "medium"),
    ("Exhaust fan switch loose in clubhouse gym", "electrical", "low"),
    ("Intercom buzzer wire disconnected near entrance", "electrical", "low"),
    ("Voltage fluctuation damaging appliances in Wing B", "electrical", "high"),
    # Security
    ("Main gate boom barrier broken unknown vehicle entered", "security", "high"),
    ("CCTV camera offline near rear boundary wall", "security", "high"),
    ("Suspicious stranger loitering without visitor pass", "security", "high"),
    ("Night watchman absent at pedestrian entry gate", "security", "medium"),
    ("Visitor log register not checked for delivery agent", "security", "medium"),
    ("RFID sticker scanner slow at exit lane", "security", "low"),
    ("Fire exit door lock jammed on staircase", "security", "high"),
    ("Intercom verification skipped by gate guard", "security", "medium"),
    # Housekeeping / Cleaning
    ("Garbage overflowing and foul smell near basement chute", "housekeeping", "medium"),
    ("Staircase lobby not swept and mopped for three days", "housekeeping", "medium"),
    ("Broken glass hazard on central garden walkway", "housekeeping", "high"),
    ("Dustbins in children play area need sanitization", "housekeeping", "low"),
    ("Dead rodent and stagnant water in basement drain", "housekeeping", "high"),
    ("Cobwebs and dust accumulation near meter cabinets", "housekeeping", "low"),
    ("Dry leaves clogging courtyard storm water drain", "housekeeping", "low"),
    ("Spill inside clubhouse corridor needs mopping", "housekeeping", "medium"),
    # Lift & Common Area
    ("Passenger lift stuck between second and third floor with resident", "lift", "high"),
    ("Elevator door sensors malfunctioning and closing abruptly", "lift", "high"),
    ("Lift alarm button and emergency fan not working", "lift", "high"),
    ("Service elevator jerking while stopping on floors", "lift", "medium"),
    ("Fifth floor call button light fused in Wing B lift", "lift", "low"),
    ("Clubhouse terrace door hinge broken", "lift", "low"),
    ("Railing loose on common podium staircase", "lift", "medium"),
    ("Gym treadmill display showing error code", "lift", "low"),
    # Parking
    ("Unauthorized car parked in my allotted slot blocking exit", "parking", "medium"),
    ("EV charging socket tripping at basement pillar B2", "parking", "medium"),
    ("Visitor bike parked in fire engine emergency lane", "parking", "high"),
    ("Oil leak puddle from truck in visitor parking bay", "parking", "low"),
    ("Missing painted slot number markings in stilt parking", "parking", "low"),
    ("Two cars double parked obstructing basement ramp", "parking", "high"),
    ("EV charging RFID reader not scanning card", "parking", "medium"),
    ("Damaged wheel stopper in slot P1-A402", "parking", "low"),
    # Noise & Rules
    ("Loud DJ party music past midnight violating society rules", "noise", "medium"),
    ("Continuous heavy drilling renovation work on Sunday afternoon", "noise", "medium"),
    ("Firecrackers burst inside basement ramp threatening safety", "noise", "high"),
    ("Residents leaving shoe racks blocking corridor fire path", "noise", "medium"),
    ("Pet owner not cleaning common lawn litter", "noise", "low"),
    ("Early morning horn honking near podium bedroom side", "noise", "low"),
    ("Unauthorized commercial hoarding tied to balcony grille", "noise", "low"),
    ("Late night construction hammering disturbing senior citizens", "noise", "medium"),
    # Other / General
    ("Society mobile app notice email delivery delayed", "other", "low"),
    ("Incorrect flat name spelling on lobby directory board", "other", "low"),
    ("Request duplicate maintenance receipt printout", "other", "low"),
    ("Suggestion to install extra parcel dropbox at reception", "other", "low"),
    ("Update tenant police verification form copy on office desk", "other", "medium"),
    ("Tree branch leaning dangerously on compound gate arch", "other", "high"),
    ("Stray dog menace near children cycle stand", "other", "medium"),
    ("Mailbox lock stuck in Wing A letterbox cabinet", "other", "low"),
]


def load_complaint_dataframe(feedback_records: List[dict] | None = None) -> pd.DataFrame:
    """Builds a cleaned Pandas DataFrame combining bootstrap data and committee feedback."""
    rows = [
        {
            "text": text.strip(),
            "category": category,
            "priority": priority,
            "source": "synthetic_bootstrap",
        }
        for text, category, priority in BOOTSTRAP_COMPLAINTS
    ]
    if feedback_records:
        for fb in feedback_records:
            text = (fb.get("text") or "").strip()
            corrected_cat = fb.get("correctedCategory")
            corrected_prio = fb.get("correctedPriority") or "medium"
            if text and corrected_cat:
                rows.append(
                    {
                        "text": text,
                        "category": corrected_cat,
                        "priority": corrected_prio,
                        "source": "committee_feedback",
                    }
                )
    df = pd.DataFrame(rows)
    df["text_clean"] = df["text"].str.lower().str.replace(r"[^a-z0-9\s]", " ", regex=True)
    return df
