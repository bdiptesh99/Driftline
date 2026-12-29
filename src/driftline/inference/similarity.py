from __future__ import annotations

import math
import re
from collections import Counter
from collections.abc import Mapping

TOKEN_RE = re.compile(r"[a-z0-9]+")

STOPWORDS = frozenset(
    {
        "a",
        "about",
        "above",
        "after",
        "again",
        "another",
        "all",
        "also",
        "am",
        "an",
        "and",
        "any",
        "are",
        "as",
        "at",
        "be",
        "because",
        "been",
        "before",
        "being",
        "below",
        "between",
        "both",
        "but",
        "by",
        "can",
        "could",
        "did",
        "do",
        "does",
        "doing",
        "down",
        "during",
        "each",
        "feel",
        "few",
        "for",
        "from",
        "further",
        "had",
        "has",
        "have",
        "having",
        "he",
        "her",
        "here",
        "hers",
        "herself",
        "him",
        "himself",
        "his",
        "how",
        "however",
        "i",
        "if",
        "in",
        "into",
        "is",
        "it",
        "its",
        "itself",
        "just",
        "like",
        "look",
        "maybe",
        "me",
        "more",
        "most",
        "my",
        "myself",
        "no",
        "nor",
        "not",
        "of",
        "off",
        "on",
        "once",
        "only",
        "or",
        "other",
        "our",
        "ours",
        "ourselves",
        "out",
        "over",
        "own",
        "same",
        "she",
        "should",
        "so",
        "some",
        "still",
        "such",
        "than",
        "that",
        "the",
        "their",
        "theirs",
        "them",
        "themselves",
        "then",
        "there",
        "these",
        "they",
        "this",
        "those",
        "through",
        "to",
        "too",
        "under",
        "until",
        "up",
        "very",
        "was",
        "we",
        "were",
        "what",
        "when",
        "where",
        "which",
        "while",
        "who",
        "whom",
        "why",
        "will",
        "with",
        "would",
        "you",
        "your",
        "yours",
        "yourself",
        "yourselves",
    }
)


NO_STEM = frozenset(
    {
        "anything",
        "being",
        "bring",
        "building",
        "ceiling",
        "during",
        "evening",
        "everything",
        "feeling",
        "king",
        "meaning",
        "meeting",
        "morning",
        "nothing",
        "opening",
        "ring",
        "sing",
        "something",
        "spring",
        "string",
        "thing",
        "warning",
        "wing",
    }
)


def _stem(token: str) -> str:
    if token in NO_STEM:
        return token
    if len(token) > 4 and token.endswith("ies"):
        return token[:-3] + "y"
    if len(token) > 5 and token.endswith("ing"):
        base = token[:-3]
        if len(base) >= 3:
            return base
    if len(token) > 4 and token.endswith("ed"):
        base = token[:-2]
        if len(base) >= 3:
            return base
    if len(token) > 3 and token.endswith("s") and not token.endswith("ss"):
        return token[:-1]
    return token


def tokenize(text: str) -> list[str]:
    tokens: list[str] = []
    for raw in TOKEN_RE.findall(text.casefold()):
        if len(raw) < 2 or raw in STOPWORDS:
            continue
        stemmed = _stem(raw)
        if len(stemmed) >= 2 and stemmed not in STOPWORDS:
            tokens.append(stemmed)
    return tokens


class SimilarityIndex:
    """Small deterministic TF-IDF cosine index over a set of documents."""

    def __init__(self, documents: Mapping[str, str]) -> None:
        self.documents = dict(documents)
        self.tokens: dict[str, list[str]] = {
            doc_id: tokenize(text) for doc_id, text in self.documents.items()
        }
        doc_count = len(self.documents)
        document_frequency: Counter[str] = Counter()
        for tokens in self.tokens.values():
            document_frequency.update(set(tokens))

        self.idf: dict[str, float] = {
            term: math.log((1 + doc_count) / (1 + df)) + 1.0
            for term, df in document_frequency.items()
        }
        self.vectors: dict[str, dict[str, float]] = {}
        self.norms: dict[str, float] = {}
        for doc_id, tokens in self.tokens.items():
            counts = Counter(tokens)
            vector = {
                term: (1.0 + math.log(count)) * self.idf[term]
                for term, count in counts.items()
            }
            self.vectors[doc_id] = vector
            self.norms[doc_id] = math.sqrt(sum(weight * weight for weight in vector.values()))

    def cosine(self, first_id: str, second_id: str) -> float:
        if first_id == second_id:
            return 1.0 if self.tokens.get(first_id) else 0.0
        first = self.vectors.get(first_id, {})
        second = self.vectors.get(second_id, {})
        if not first or not second:
            return 0.0
        if len(first) > len(second):
            first, second = second, first
        dot = sum(weight * second.get(term, 0.0) for term, weight in first.items())
        if dot == 0.0:
            return 0.0
        denominator = self.norms.get(first_id, 0.0) * self.norms.get(second_id, 0.0)
        if denominator == 0.0:
            return 0.0
        return round(min(1.0, dot / denominator), 4)

    def shared_terms(self, first_id: str, second_id: str, limit: int = 5) -> list[str]:
        first_tokens = set(self.tokens.get(first_id, []))
        second_tokens = set(self.tokens.get(second_id, []))
        shared = first_tokens & second_tokens
        if not shared:
            return []
        ranked = sorted(
            shared,
            key=lambda term: (
                -(self.idf.get(term, 0.0)),
                term,
            ),
        )
        return ranked[:limit]
