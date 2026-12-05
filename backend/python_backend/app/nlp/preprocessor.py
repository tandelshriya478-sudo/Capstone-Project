from __future__ import annotations

from typing import List, Set

from nltk.stem import PorterStemmer
from nltk.tokenize import RegexpTokenizer, word_tokenize
from sklearn.feature_extraction.text import ENGLISH_STOP_WORDS

# Preserve helpful query keywords that standard stop-word lists strip
PRESERVED_DOMAIN_WORDS: Set[str] = {"due", "bill", "not", "no", "open", "status", "when"}


class NltkTextPreprocessor:
    """NLTK tokenizer, stop-word filter, and stemmer with offline-safe fallback."""

    def __init__(self) -> None:
        self._regex_tokenizer = RegexpTokenizer(r"[A-Za-z0-9\u0900-\u0DFF]+")
        self._stemmer = PorterStemmer()
        self._stopwords: Set[str] = set(ENGLISH_STOP_WORDS) - PRESERVED_DOMAIN_WORDS
        try:
            from nltk.corpus import stopwords

            self._stopwords |= set(stopwords.words("english")) - PRESERVED_DOMAIN_WORDS
        except LookupError:
            pass

    def tokenize(self, text: str) -> List[str]:
        cleaned = text.strip().lower()
        if not cleaned:
            return []
        try:
            tokens = word_tokenize(cleaned)
        except LookupError:
            tokens = self._regex_tokenizer.tokenize(cleaned)
        return [t for t in tokens if any(ch.isalnum() for ch in t)]

    def preprocess(self, text: str, *, stem: bool = True) -> List[str]:
        tokens = self.tokenize(text)
        filtered = [t for t in tokens if t not in self._stopwords and len(t) > 1]
        if not stem:
            return filtered
        return [self._stemmer.stem(t) if t.isascii() else t for t in filtered]

    def normalize_for_vectorization(self, text: str) -> str:
        return " ".join(self.preprocess(text, stem=True))
