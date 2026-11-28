# Alpha 3 validation — 2026-11-28

## Completed in development environment
- 38 selected automated tests passed (4.83 seconds), including inference cancellation and streaming, HTTP error handling, saved model selection, weather routing, knowledge ZIP imports, chat, context, database and conversation summary checks. Inference and external dependencies were simulated where applicable.
- Python compile checks and JavaScript syntax checks passed.
- All three Compose YAML files parsed successfully. YAML parsing is not a Docker deployment test.

## Not verified
- Windows PowerShell launchers and session supervisor, real Docker Compose startup, Docker Desktop start/stop lifecycle, native Ollama connectivity, Radeon/Vulkan/ROCm offloading and GPU performance.
- The live user database, imported K–12 library, actual weather service and real model switching/cancellation on the target machine.
- Full historical regression suite was not run.

See ALPHA3_ACCEPTANCE.md for the target-machine tests. No confirmed GPU performance gain is claimed.
