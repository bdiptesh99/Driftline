from datetime import datetime, timedelta, timezone

from driftline.domain import (
    EdgeKind,
    EdgeStatus,
    StateOrigin,
    Thought,
    ThoughtState,
)
from driftline.inference.llm import NoOpEnricher
from driftline.inference.rules import (
    InferenceConfig,
    classify_state,
    generate_edge_suggestions,
)
from driftline.inference.service import InferenceService
from driftline.inference.similarity import SimilarityIndex, tokenize
from driftline.store.repository import Repository

BASE = datetime(2026, 12, 1, 9, 0, tzinfo=timezone.utc)


def _thought(
    content: str,
    state: ThoughtState,
    day: float,
    *,
    thought_id: str | None = None,
    temperature: int | None = None,
) -> Thought:
    return Thought(
        id=thought_id or content[:12],
        content=content,
        content_hash="0" * 40,
        created_at=BASE + timedelta(days=day),
        state=state,
        state_origin=StateOrigin.inferred,
        state_confidence=0.7,
        temperature=temperature,
    )


def test_tokenize_filters_stopwords_and_light_stems():
    tokens = tokenize("The mornings are walking through my worries and thoughts.")
    assert "the" not in tokens
    assert "morning" in tokens
    assert "walk" in tokens
    assert "worry" in tokens or "worries" in tokens
    assert "thought" in tokens


def test_similarity_index_ranks_shared_theme_above_unrelated():
    index = SimilarityIndex(
        {
            "a": "Quiet morning walk by the ocean cleared my head.",
            "b": "Morning walk by the ocean helped me think clearly.",
            "c": "The database migration needs a rollback plan.",
        }
    )
    assert index.cosine("a", "b") > 0.35
    assert index.cosine("a", "c") == 0.0
    assert index.cosine("a", "a") == 1.0
    shared = index.shared_terms("a", "b")
    assert "morning" in shared and "walk" in shared


def test_classify_state_recognizes_all_four_and_defaults_to_spark():
    decision = classify_state("I decided to leave the job and commit to mornings.")
    tension = classify_state("I am worried and stuck on whether I should take the job.")
    anchor = classify_state("A calm walk grounded me; I feel clear and steady.")
    spark = classify_state("What if I tried painting on Sundays? A curious idea.")
    default = classify_state("The sky was grey this afternoon.")

    assert decision.state is ThoughtState.decision
    assert tension.state is ThoughtState.tension
    assert anchor.state is ThoughtState.anchor
    assert spark.state is ThoughtState.spark
    assert default.state is ThoughtState.spark
    assert default.confidence <= 0.4
    assert decision.confidence >= 0.55


def test_generate_edge_suggestions_covers_all_four_kinds():
    thoughts = [
        _thought("I am worried I will never sleep well before work.", ThoughtState.tension, 0),
        _thought(
            "A slow evening walk calmed me; I feel clear about sleep.",
            ThoughtState.anchor,
            2,
        ),
        _thought(
            "Maybe I should leave my job for a calmer life.",
            ThoughtState.tension,
            1,
        ),
        _thought(
            "I decided to leave my job and choose a calmer life.",
            ThoughtState.decision,
            4,
        ),
        _thought(
            "I want a quiet morning but I keep checking email.",
            ThoughtState.spark,
            5,
        ),
        _thought(
            "I crave a quiet morning however I still check email.",
            ThoughtState.spark,
            8,
        ),
        _thought(
            "The lighthouse keeps appearing in my dreams by the ocean.",
            ThoughtState.spark,
            10,
        ),
        _thought(
            "A lighthouse by the ocean returned in another dream.",
            ThoughtState.spark,
            12,
        ),
    ]
    suggestions = generate_edge_suggestions(thoughts, config=InferenceConfig())
    kinds = {suggestion.kind for suggestion in suggestions}
    assert kinds == {
        EdgeKind.echoes,
        EdgeKind.pulls_toward,
        EdgeKind.rubs_against,
        EdgeKind.steadies,
    }
    for suggestion in suggestions:
        assert suggestion.status if hasattr(suggestion, "status") else True
        assert suggestion.inference_version == "v0-rules-1"
        assert suggestion.reason
        assert 0 <= suggestion.confidence <= 1
        assert suggestion.evidence["similarity"] >= 0
        assert suggestion.from_thought_id != suggestion.to_thought_id

    steadies = next(s for s in suggestions if s.kind is EdgeKind.steadies)
    assert steadies.from_thought_id == thoughts[1].id
    assert steadies.to_thought_id == thoughts[0].id

    pulls = next(s for s in suggestions if s.kind is EdgeKind.pulls_toward)
    assert pulls.from_thought_id == thoughts[2].id
    assert pulls.to_thought_id == thoughts[3].id


def test_inference_service_capture_defaults_and_protects_decisions(tmp_path):
    repo = Repository(tmp_path / "driftline.db")
    service = InferenceService(repo, enricher=NoOpEnricher())
    first = service.capture_thought(
        content="I am worried about the meeting tomorrow.", temperature=2
    )
    second = service.capture_thought(
        content="Still worried about the meeting tomorrow at work."
    )
    assert second.id
    assert first.state is ThoughtState.tension
    assert first.state_origin is StateOrigin.inferred
    assert first.temperature == 2
    assert first.content_hash

    default_thought = service.capture_thought(content="The room was quiet.")
    assert default_thought.state is ThoughtState.spark
    assert default_thought.state_confidence <= 0.4

    edges = repo.list_edges()
    assert edges, "capture should run local inference suggestions"
    edge = edges[0]
    repo.decide_edge(edge.id, EdgeStatus.rejected)

    result = service.run_inference(now=datetime.now(timezone.utc))
    assert result.thought_count >= 3
    edges_after = repo.list_edges()
    assert len(edges_after) == len(edges)
    decided = repo.get_edge(edge.id)
    assert decided.status is EdgeStatus.rejected
