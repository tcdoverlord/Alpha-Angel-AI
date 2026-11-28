"""Application-owned identity, not model-generated self-description."""
from __future__ import annotations

BUILD = "5.0.0-docker-alpha3.1"
BASELINE_COMMIT = "f4a3b96d6c648fb93ace9cee382328976b02a095"


def identity_record(configured_model: str) -> dict:
    return {
        "name": "Alpha Angel AI",
        "maintainer": "TCDOVERLORD",
        "purpose": "Local-first assistance and human-directed collaboration",
        "motto": "Peace Be The Journey",
        "build": BUILD,
        "baseline_commit": BASELINE_COMMIT,
        "parent_build": "5.0.0-docker-alpha2",
        "deployment": "Docker Angel with selectable Docker CPU or native Windows Ollama",
        "baseline_source": "Git archive comment from supplied source archive",
        "configured_model": configured_model,
        "home_base_chat_provider": "Ollama",
        "active_model": None,
        "active_model_note": "The configured model is not proof of the model used by a particular response. Consult response diagnostics.",
        "validation": "Development alpha; Docker Desktop and real-model validation pending",
    }


def identity_answer(message: str, configured_model: str) -> str | None:
    # Exact whole-request matching prevents stealing unrelated conversation turns.
    question = " ".join(message.casefold().strip().rstrip("?!. ").split())
    record = identity_record(configured_model)
    if question in {"what version are you", "what version of angel platform are you running", "what is your platform version", "what build are you running"}:
        return f"I am Alpha Angel AI, build {BUILD}. My source baseline is Git commit {BASELINE_COMMIT}. This is a development alpha, not a validated stable release."
    if question in {"what is your name and purpose", "who created you", "who is your creator"}:
        return f"I am {record['name']}, maintained by {record['maintainer']}. My purpose is {record['purpose'].lower()}. {record['motto']}."
    if question in {"which language model is currently generating your responses", "what model are you using", "what is your default model"}:
        return f"My configured default model is {configured_model}, through the Home Base Ollama chat path. This identity answer comes directly from application records, not from a language model. Other responses can use a selected model; check their runtime diagnostics."
    return None
