from __future__ import annotations

from typing import List

from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.metrics.pairwise import cosine_similarity

from app.models.schemas import DocumentMatchOut, DocumentOut
from app.nlp.preprocessor import NltkTextPreprocessor


class NlpDocumentSearch:
    """NLTK-preprocessed TF-IDF + keyword document search scoped to one society."""

    def __init__(self, preprocessor: NltkTextPreprocessor | None = None) -> None:
        self.prep = preprocessor or NltkTextPreprocessor()

    def search(self, query: str, docs: List[DocumentOut]) -> List[DocumentMatchOut]:
        if not docs:
            return []
        tokens = self.prep.preprocess(query, stem=False)
        stemmed_tokens = self.prep.preprocess(query, stem=True)
        if not tokens:
            return [
                DocumentMatchOut(
                    document=d,
                    relevanceScore=1.0,
                    matchedSnippet=d.summary,
                    matchedKeywords=d.tags[:3],
                )
                for d in docs
            ]

        corpus = [
            self.prep.normalize_for_vectorization(
                f"{d.title} {d.summary} {' '.join(d.tags)} {d.content}"
            )
            for d in docs
        ]
        query_norm = " ".join(stemmed_tokens)
        vec = TfidfVectorizer()
        matrix = vec.fit_transform(corpus + [query_norm])
        sims = cosine_similarity(matrix[-1], matrix[:-1])[0]

        matches: List[DocumentMatchOut] = []
        for idx, doc in enumerate(docs):
            sim = float(sims[idx])
            lower_blob = f"{doc.title} {doc.summary} {' '.join(doc.tags)} {doc.content}".lower()
            matched_kw = [t for t in tokens if t in lower_blob]
            if sim > 0.02 or matched_kw:
                kw_boost = 0.15 * len(matched_kw)
                score = round(min(0.99, max(0.35, sim + kw_boost)), 4)
                snippet = self._extract_snippet(doc, tokens)
                matches.append(
                    DocumentMatchOut(
                        document=doc,
                        relevanceScore=score,
                        matchedSnippet=snippet,
                        matchedKeywords=matched_kw,
                    )
                )

        matches.sort(key=lambda m: m.relevanceScore, reverse=True)
        return matches

    @staticmethod
    def _extract_snippet(doc: DocumentOut, tokens: List[str]) -> str:
        for line in doc.content.splitlines():
            clean = line.strip()
            if not clean:
                continue
            low = clean.lower()
            if any(t in low for t in tokens):
                return clean[:240]
        return doc.summary[:240]
