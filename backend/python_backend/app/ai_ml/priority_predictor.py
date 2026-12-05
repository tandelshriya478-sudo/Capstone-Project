from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Dict, List

import numpy as np
from scipy.sparse import csr_matrix, hstack
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import accuracy_score, f1_score
from sklearn.model_selection import train_test_split

from app.ai_ml.dataset import load_complaint_dataframe

HIGH_URGENCY_TERMS = {
    "urgent", "emergency", "fire", "spark", "sparks", "short", "circuit",
    "stuck", "flooding", "flood", "seepage", "leakage", "broken", "hazard",
    "overflowing", "failed", "offline", "suspicious", "fire", "dangerously",
}
MEDIUM_URGENCY_TERMS = {
    "blocked", "flickering", "foul", "smell", "unauthorized", "malfunctioning",
    "jerking", "slow", "drilling", "noise", "party", "absent", "tripping",
}


class PriorityPredictor:
    """Scikit-learn complaint priority predictor combining TF-IDF + urgency features."""

    def __init__(self) -> None:
        self.vectorizer: TfidfVectorizer | None = None
        self.model: LogisticRegression | None = None
        self.metrics: Dict[str, Any] = {}
        self.train()

    @staticmethod
    def _numeric_features(texts: List[str], categories: List[str]) -> csr_matrix:
        rows = []
        for txt, cat in zip(texts, categories):
            words = set(txt.lower().split())
            high_hits = float(len(words & HIGH_URGENCY_TERMS))
            med_hits = float(len(words & MEDIUM_URGENCY_TERMS))
            is_safety_cat = 1.0 if cat in {"electrical", "security", "lift"} else 0.0
            rows.append([high_hits, med_hits, is_safety_cat, min(len(txt) / 200.0, 2.0)])
        return csr_matrix(np.array(rows, dtype=np.float64))

    def _featurize(self, texts: List[str], categories: List[str], *, fit: bool = False):
        assert self.vectorizer is not None
        tfidf = (
            self.vectorizer.fit_transform(texts)
            if fit
            else self.vectorizer.transform(texts)
        )
        num = self._numeric_features(texts, categories)
        return hstack([tfidf, num])

    def train(self, feedback_records: List[dict] | None = None) -> Dict[str, Any]:
        df = load_complaint_dataframe(feedback_records)
        X_text = df["text_clean"].tolist()
        X_cat = df["category"].tolist()
        y = df["priority"].tolist()

        idx = np.arange(len(df))
        train_idx, test_idx = train_test_split(
            idx, test_size=0.25, random_state=42, stratify=y
        )

        self.vectorizer = TfidfVectorizer(ngram_range=(1, 2), stop_words="english")
        X_train = self._featurize(
            [X_text[i] for i in train_idx],
            [X_cat[i] for i in train_idx],
            fit=True,
        )
        X_test = self._featurize(
            [X_text[i] for i in test_idx],
            [X_cat[i] for i in test_idx],
            fit=False,
        )
        y_train = [y[i] for i in train_idx]
        y_test = [y[i] for i in test_idx]

        eval_clf = LogisticRegression(max_iter=1000, class_weight="balanced", C=1.5)
        eval_clf.fit(X_train, y_train)
        y_pred = eval_clf.predict(X_test)
        acc = float(accuracy_score(y_test, y_pred))
        macro_f1 = float(f1_score(y_test, y_pred, average="macro", zero_division=0))

        # Fit final estimator on complete available dataset
        self.vectorizer = TfidfVectorizer(ngram_range=(1, 2), stop_words="english")
        X_all = self._featurize(X_text, X_cat, fit=True)
        self.model = LogisticRegression(max_iter=1000, class_weight="balanced", C=1.5)
        self.model.fit(X_all, y)

        self.metrics = {
            "model": "TF-IDF + NumPy Urgency Features + LogisticRegression",
            "datasetSource": "synthetic_bootstrap_only"
            if not feedback_records
            else "synthetic_bootstrap_plus_committee_feedback",
            "totalSamples": len(df),
            "holdoutTestSize": len(test_idx),
            "holdoutAccuracy": round(acc, 4),
            "holdoutMacroF1": round(macro_f1, 4),
            "classes": sorted(list(set(y))),
            "trainedAt": datetime.now(timezone.utc).isoformat(),
            "evaluationDisclaimer": (
                "Metrics measured on synthetic holdout split; continuous feedback from resolved complaints is needed for production validation."
            ),
        }
        return self.metrics

    def predict(
        self, title: str, description: str = "", category: str = "other"
    ) -> Dict[str, Any]:
        if self.model is None or self.vectorizer is None:
            self.train()
        assert self.model is not None
        text = f"{title} {description}".strip().lower()
        features = self._featurize([text], [category], fit=False)
        probs = self.model.predict_proba(features)[0]
        classes = list(self.model.classes_)
        best_idx = int(np.argmax(probs))
        return {
            "priority": str(classes[best_idx]),
            "confidence": round(float(probs[best_idx]), 4),
        }
