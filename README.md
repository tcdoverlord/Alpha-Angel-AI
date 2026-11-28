# Alpha Angel AI 5.0 — Docker Alpha 3 | AMD Acceleration

**TCDOVERLORD / Talented Creative Design** · Development alpha · 2026-11-28

This is a complete replacement source build derived from the supplied, working Alpha 2 ZIP. The app, identity, conversation/project database and knowledge importer are retained. AMD acceleration is an opt-in native Windows Ollama route; Docker CPU remains supported. The native GPU route and Windows scripts have not been run on real hardware in the development environment.

## Start here — existing Tony installation

1. Finish any chat or model download. Stop the old `alpha-angel-ai` project using the square Stop button in Docker Desktop. Keep the old source folder and a separate backup of `C:\Users\Tony\Angel_AI_Standalone` (copy only while Angel is stopped).
2. Extract this ZIP into a NEW folder. The included `.env` intentionally reuses your existing paths and model library. Do not copy older Compose files over this release. Start Docker Desktop if it is not running.
3. Quit any existing native Ollama tray app/server. The two backends must not write to the same model directory simultaneously. Double-click `START_AMD.bat` to try native AMD Vulkan. It builds the new Angel image, stops the old CPU stack, starts a loopback-only native Ollama server on port 11435, probes the connection from a temporary container, and creates the new Angel container. It removes the obsolete CPU Ollama *container* for this project only when switching modes; its named volume and all model weights are retained.
4. Open http://127.0.0.1:8765/ (the launcher opens it). The sidebar Model Manager displays backend mode, selected model, loaded model(s), Ollama-reported GPU memory, response speed and load time. Select `llama3.2:3b` first for a quick GPU test, then switch back to `gemma4:26b`. Saved selection overrides the initial Gemma default; changing the selected LLM does not require an Angel restart. Model loading can still take time. The model may use CPU or a CPU/GPU mixture.
5. Run `BENCHMARK_AMD.bat` when no chat/download is active, or generate a short reply in Angel and view Model Manager. `DIAGNOSE_AMD.bat` reports Windows GPU/driver names, Ollama `/api/ps` information, and native logs. A nonzero `size_vram` is evidence of GPU allocation; confirm which GPU was used in the logs or Task Manager. Do not infer discrete-GPU use from the mode name alone.

## Docker Desktop is the primary daily control

- **CPU mode:** Docker Desktop's `alpha-angel-ai` group includes Angel and Ollama. Click Start/Stop normally. This is the previously tested Alpha 2 architecture with Alpha 3 app changes.
- **AMD mode:** Docker Desktop runs the Angel container; Windows runs Ollama. The session-scoped `AMD_DESKTOP_WATCH.ps1` supervisor is started by `START_AMD.bat`. It observes the Angel container's running state and stops or starts its own native Ollama process in response to Desktop Stop/Start. It does not install a service or scheduled task and does not add firewall rules. It is experimental and requires Windows live testing. Check the native logs/Task Manager to confirm that a Stop releases model memory. Finish downloads before stopping.
- To exit AMD mode completely, run `STOP_AMD.bat`. This stops the supervisor, Angel container, and the native server it owns. It never intentionally stops unrelated Ollama processes. After a Windows reboot the session supervisor will no longer be running; use `STOP_AMD.bat` to clear stale session metadata, then `START_AMD.bat` again. Do not start CPU Ollama while native Ollama is still using the shared library.
- To return to the CPU route, run `STOP_AMD.bat`, then `START_CPU.bat` (or `INSTALL_ANGEL.bat` if the Alpha 3 image/volume is missing). Once the CPU stack is created, Desktop Start/Stop works directly again.

## AMD backend details and fallback

The standard Docker Desktop Windows GPU-passthrough path is NVIDIA-specific. This build uses native Windows Ollama's Vulkan support, not CUDA or a claim of direct AMD device passthrough to Linux containers. Native Ollama must already be installed and have compatible graphics drivers. Vulkan detection and offloading depend on the installed runtime and hardware; no drivers, runtimes, or models are automatically downloaded by the AMD launcher.

- Default native server: `OLLAMA_HOST=127.0.0.1:11435`, `OLLAMA_VULKAN=1`, `OLLAMA_NO_CLOUD=1`, one loaded model, one parallel request, 60-minute keep-alive. Variables are set for the launched processes only. Angel uses `http://host.docker.internal:11435`. If that loopback-only connection is blocked, startup fails safely rather than binding Ollama to all LAN interfaces.
- **Optional alternative:** if the bridge probe fails, enable Docker Desktop Settings > Resources > Network > Enable host networking (where supported), apply/restart Docker Desktop, and try `START_AMD_HOSTNET.bat`. This explicitly uses host networking with Angel and Ollama bound to localhost. It is also untested on the target machine. If either probe fails, use CPU mode instead; do not open port 11435 to the LAN.
- To try Ollama's native auto-detection/ROCm path instead of Vulkan, stop the AMD session and run from PowerShell: `powershell -NoProfile -ExecutionPolicy Bypass -File .\START_AMD.ps1 -Acceleration Auto`. This sets `OLLAMA_VULKAN=0`; it does not guarantee ROCm is supported.
- To select a Vulkan device index after identifying it from Ollama logs, use `powershell -NoProfile -ExecutionPolicy Bypass -File .\START_AMD.ps1 -VulkanDevices '1'` (replace 1 with the actual index). The script does not assume the iGPU/discrete GPU ordering. Stop AMD first.
- For a Gemma benchmark: `powershell -NoProfile -ExecutionPolicy Bypass -File .\BENCHMARK_AMD.ps1 -Model 'gemma4:26b'`. The benchmark only uses installed local models and does not save a conversation in Angel. A 26B model may exceed dedicated VRAM and require hybrid CPU/GPU inference; compare actual speed and memory usage.

## Chat and Model Manager changes

- Stop generating is a real request-ID-based cancellation endpoint; it shuts down the active upstream HTTP socket, including during model loading before response headers. No complete assistant response is saved for a cancelled generation; the user message remains. The UI shows an explicit stopped message. Cancellation of preflight or external weather work is cooperative, and may take until the bounded operation finishes. The Ollama server's own cleanup time is runtime-dependent.
- A single generation at a time; model switching is blocked while a chat is active. Selection is saved and applied to the next request without a restart. Ollama schedules model unloading/loading with its configured one-model limit.
- Status updates distinguish selected/loaded models, generation phase, connectivity, and measured response timing. A model request HTTP 500 includes the upstream error detail; it is not labeled as the entire backend being offline. Empty visible model output is reported as a failure. Thinking tokens are not shown as the answer.
- Default inference timeout is 600 seconds per socket operation, context is 4096 tokens and keep-alive is 60 minutes. You may set `ANGEL_INFERENCE_TIMEOUT` and `ANGEL_KEEP_ALIVE` in `.env` and recreate Angel to change those application settings. CPU/GPU allocation changes require a backend mode switch, not just a model selection.
- Ordinary knowledge retrieval passes bounded, source-labeled excerpts once rather than duplicating entire document bodies in the prompt. Exact greetings skip background retrieval and use a short recent conversation context. The stored library is unchanged. This is an initial performance improvement, not a guarantee of perfect retrieval or a complete token-budget algorithm.
- Weather routing supports state-aware US city/ZIP lookup and a location-only follow-up to a weather question. It distinguishes school/technical explanations from live requests. Real provider connectivity remains untested in this build.

## Data, models, backup and rollback

| Storage | Current configured location |
|---|---|
| Angel data (memory, projects, knowledge, saved model selection) | `C:/Users/Tony/Angel_AI_Standalone` |
| Shared existing Ollama model files | `C:/Users/Tony/.ollama/models` |
| Existing Docker volume (Ollama runtime data and older model copy) | `localai-angel-github_ollama-models` |
| Compose project | `alpha-angel-ai` |
| Local interface | `http://127.0.0.1:8765/` |

No real user memory, imported K–12 documents, personality pack, database, or model binaries are included in this ZIP. They remain in your persistent host directories. There is no intentional database schema migration. Keep your existing data backup because the actual user database has not been tested here. The supplied app still contains its bundled reference library. The `.env` is customized to your working installation; edit paths for another PC. Both modes share the same model directory: **removing a model in Model Manager removes it from the shared library**, including native Windows Ollama. Cloud models are blocked by the app, and runtime cloud disablement is requested; this is not a firewall.

`BACKUP_ANGEL.bat` stops the relevant session, copies the app data to `%USERPROFILE%\Alpha_Angel_Backups\<timestamp>` and validates SQLite integrity in a temporary isolated container (model weights not included). The backup requires the Alpha 3 image; for pre-upgrade backup use the working Alpha 2 backup script or copy the stopped data folder manually. Keep the old source ZIP and image.

Rollback: stop the AMD session first, confirm no native Ollama is running, go to the original Alpha 2 directory, and run `docker compose up -d --no-build` using the original `.env`. This recreates the prior project containers if necessary. Never run two Angels against the same live database. Do not use `down -v`, volume prune, model deletion, or database deletion as upgrade steps.

## Launchers

| Launcher | Purpose |
|---|---|
| `START_AMD.bat` | Upgrade/start experimental native Vulkan route and Desktop session supervisor |
| `START_AMD_HOSTNET.bat` | Optional loopback host-network route after enabling Desktop host networking |
| `STOP_AMD.bat` | Exit the AMD session and stop its native process |
| `INSTALL_ANGEL.bat` | Install/upgrade to Alpha 3 CPU fallback |
| `START_CPU.bat` | Start installed Alpha 3 CPU stack |
| `BENCHMARK_AMD.bat` | Test local Llama and report real timings/allocation |
| `DIAGNOSE_AMD.bat` | Windows display device and Ollama native diagnostics |
| `CONTROL_CENTER.bat` | Console control panel |
| `OPEN_CONTROL_CENTER.bat` | Optional WinForms control panel; modified script is unsigned |

## References and acceptance gates

- https://docs.docker.com/desktop/features/gpu/
- https://docs.docker.com/desktop/features/networking/networking-how-tos/
- https://docs.docker.com/engine/network/drivers/host/
- https://github.com/ollama/ollama/blob/main/docs/gpu.mdx
- https://github.com/ollama/ollama/blob/main/docs/api.md

See `VALIDATION.md` for what was actually tested, and `ALPHA3_ACCEPTANCE.md` for the target-machine acceptance sequence. Historical docs/tests remain for lineage, not as evidence of live current functionality. No LocalAI or Nexus services, no host command-execution endpoint, no Docker socket mount and no module marketplace are reintroduced.
