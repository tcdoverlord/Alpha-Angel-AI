# Alpha 3.1 — native AMD connectivity and model discovery

This is a narrow replacement build based on Alpha 3. Existing model files, model selection, knowledge and conversation storage are preserved. Native Ollama still uses the original acceleration settings, including Vulkan enabled by default and automatic ROCm discovery. The RX 7700S was detected by Ollama in the user's Alpha 3 log, but GPU inference has not yet been verified.

## Upgrade
1. In the old Alpha 3 folder, run STOP_AMD.bat to stop the old supervisor and its owned Ollama process. Confirm success. Do not delete persistent storage or Docker volumes.
2. Back up the persistent Angel_AI_Standalone folder while stopped. Extract this archive into a new directory. Its .env retains the original user's storage configuration; verify it if paths have changed.
3. Run START_AMD.bat in the new directory. Re-sign changed PowerShell scripts if your local signing workflow requires it.
4. Open http://127.0.0.1:8765 and hard-refresh. Model Manager should list three local models and mark the cloud entry blocked, provided the native model library remains unchanged.
5. Select Llama, send a short message, and run DIAGNOSE_AMD.bat. GPU allocation must be observed before claiming acceleration. Switch to DeepSeek and Gemma in turn.
6. Docker Desktop Stop/Start should stop/restart the native process while the supervisor is running. If Docker inspection is unavailable, the supervisor now preserves Ollama rather than mistaking the failure for an explicit stop; use STOP_AMD.bat to release memory in that case.

## Changes
- Docker inspection uses narrow formatted output, distinguishes running/stopped/unknown, and retries unexpected failures without killing Ollama.
- The live startup model check primes a persistent last-known catalog, separate for native and CPU modes. An offline catalog remains visible but is not treated as proof of connectivity. Selection/removal require live discovery. Automatic polling resumes when connectivity returns.
- No changes to GPU library selection, model storage mounts, or database schema.

## Validation
17 targeted Python tests passed in Linux, including model catalog disconnect/reconnect, persisted cache, inference cancellation, switching, HTTP error handling and knowledge imports. JavaScript syntax and Python compilation passed. Native Windows PowerShell supervisor, Docker Desktop lifecycle, and AMD GPU inference could not be executed here. Root cause of the observed native server disappearance remains provisional until supervisor logs or a live test confirm it.
