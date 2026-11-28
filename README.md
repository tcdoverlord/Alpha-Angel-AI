# Alpha Angel AI 5.0

**Local-first intelligence. Persistent knowledge. Interchangeable reasoning engines.**

![Alpha Angel AI — AMD Alpha 3.1](assets/alpha-angel-banner.svg)

![Version](https://img.shields.io/badge/version-5.0.0--alpha3.1-3678b5) ![Status](https://img.shields.io/badge/status-development%20alpha-e1a63d) ![Platform](https://img.shields.io/badge/platform-Windows%20%2B%20Docker-3678b5) ![AMD](https://img.shields.io/badge/AMD-ROCm%20detected-27966a)

[![Official project website](https://img.shields.io/badge/Official%20Website-Visit%20Alpha%20Angel%20AI-27966a?style=for-the-badge&logo=github)](https://tcdoverlord.github.io/Alpha-Angel-AI/)

**[Visit the official Alpha Angel AI website](https://tcdoverlord.github.io/Alpha-Angel-AI/)** · [GitHub repository](https://github.com/tcdoverlord/Alpha-Angel-AI)

Developed by [TCDOVERLORD](https://github.com/tcdoverlord) / Talented Creative Design.

Alpha Angel AI is a standalone local AI workspace that separates assistant identity, conversations, searchable knowledge and application controls from Ollama's interchangeable language models. The project aims to make local AI practical, maintainable and transparent, without requiring a paid cloud inference service.

## Project maturity

![Project maturity assessment](assets/project-maturity.svg)

These percentages are **qualitative development estimates** from the November 28, 2026 milestone, not test coverage, benchmark scores or production-readiness guarantees.

## Current milestone — AMD Alpha 3.1

| Component | Status |
| --- | --- |
| Standalone architecture | Working in local testing |
| Persistent conversations | Previous conversations retained |
| Knowledge library | Retrieval working; 429 documents reported in the creator's installation |
| LLM discovery | Restored in initial testing |
| Live model switching | Implemented; further cross-model testing needed |
| AMD ROCm hardware detection | RX 7700S detected with 8 GiB dedicated VRAM |
| Operational controls | Complete shutdown verified; Docker Desktop integration remains experimental in AMD mode |
| GPU resource release | No Ollama processes or inference listeners after shutdown; VRAM not directly measured |
| GPU inference performance | Benchmark pending |
| Natural conversation and identity | Needs refinement |
| Knowledge conflict resolution | Needs refinement |
| Local time and weather | Needs refinement |

## Architecture

![Alpha Angel architecture](assets/architecture.svg)

Angel runs as a Docker-hosted application. In CPU mode, Ollama runs in a separate container. In AMD mode, Angel communicates with native Windows Ollama using a local endpoint; a session-scoped supervisor is designed to link the native process to Docker Desktop controls. Native ROCm discovery and Vulkan support are available through Ollama, subject to hardware/runtime compatibility. Only one backend should manage the shared model directory at a time.

## Features

- Persistent conversations, projects, knowledge imports and saved model selection.
- Local Ollama model discovery, cached catalog and reconnection polling.
- Streaming responses and request cancellation.
- Separate selected/loaded model indicators and inference diagnostics.
- CPU fallback and experimental native AMD acceleration.
- Shared model storage, one loaded model at a time and configurable retention.
- Built-in educational and technical references; user-imported knowledge remains separate.
- Backup and recovery utilities.

## Models tested or detected

| Model | Approximate stored size | Status |
| --- | --- | --- |
| `gemma4:26b` | 18 GB | CPU inference verified; hybrid GPU benchmark pending |
| `deepseek-r1:8b` | 5.2 GB | Local model detected and loaded in CPU testing |
| `llama3.2:3b` | 2 GB | Local model detected; lightweight test model |

Cloud model entries may be detected, but cloud inference is disabled in the supplied configuration. Models are not included in the source repository. Actual availability depends on the local Ollama library.

## Quick start (Windows)

Requirements: Docker Desktop running with Linux containers, native Ollama for AMD mode, compatible drivers, adequate disk/RAM, and installed models. Review `.env.example` and configure a local `.env` with your own paths before launch. Do not commit `.env`.

1. Stop any previous Angel session and back up the persistent data directory while stopped. Retain the previous source build.
2. Choose **one** backend: `START_AMD.bat` for experimental native AMD inference, or `START_CPU.bat` for the Docker CPU route (use `INSTALL_ANGEL.bat` for initial CPU installation if needed).
3. Open [http://127.0.0.1:8765](http://127.0.0.1:8765). Select an installed model and begin with a short prompt.
4. In AMD mode run `DIAGNOSE_AMD.bat` to verify actual GPU allocation; `BENCHMARK_AMD.bat` provides a benchmark. Detection alone is not proof of offloading.

Docker Desktop is the preferred daily start/stop interface. In AMD mode this depends on the session supervisor running; use `STOP_AMD.bat` for a complete AMD shutdown, before switching modes, or to recover stale session metadata. Do not delete volumes or models to stop the app.

See [Alpha 3.1 hotfix notes](ALPHA31_HOTFIX.md), [acceptance tests](ALPHA3_ACCEPTANCE.md) and [validation report](VALIDATION.md) for details. The original installation documentation may be retained separately for advanced configuration.

## Validation and limitations

The Alpha 3 release reported 38 selected automated tests passed; Alpha 3.1 reported 17 targeted tests passed, including model catalog persistence/reconnection, cancellation and knowledge imports. These are separate test runs, not an aggregate coverage metric. Simulated inference was used where applicable. Full historical regression testing, real GPU performance, and all Windows lifecycle cases have not been validated.

Live observations include successful Gemma CPU inference, ROCm detection of the Radeon RX 7700S, initial native backend connectivity, preserved conversations, subsequent Alpha 3.1 responses, and complete process shutdown. Conversation tests also revealed overzealous evidence reporting, incorrect greeting routing, UTC time display and incomplete runtime model awareness.

## Next milestone — Alpha 3.2 (proposed)

- Preserve the AMD route and model discovery baseline.
- Benchmark actual GPU offloading and generation speed.
- Ground identity, active model and capabilities in runtime facts.
- Improve conversational routing, context selection and knowledge conflict handling.
- Correct timezone and weather behavior; keep diagnostics separate from normal replies.
- Validate cancellation, model switching and Docker Desktop lifecycle on Windows.

## Data and privacy

User-imported knowledge, personal profiles, chats, databases, model weights and local configuration belong in persistent local storage, not Git history. The reported 429 documents describe one local installation, not the number distributed with this repository. Review redistribution rights and remove private information before publishing additional knowledge packs. Both inference modes share model storage; deleting a model may remove it from both modes. Keep backups before upgrades.

## License

See [LICENSE.md](LICENSE.md) for applicable terms. This is a development alpha, not a production-ready release.
