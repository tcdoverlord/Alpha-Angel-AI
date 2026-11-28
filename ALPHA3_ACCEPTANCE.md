# Alpha 3 — target Windows acceptance checklist

Keep Alpha 2 and a stopped-data backup. Mark each check only after observing the result.

1. [ ] Extract to a new source folder; inspect `.env` and confirm original data/model paths.
2. [ ] Start AMD via `START_AMD.bat`; check native model catalog and Docker-to-host connection probe. Confirm `/api/identity` reports `5.0.0-docker-alpha3`.
3. [ ] Verify imported K–12 packs, document counts, previous conversations and projects in Knowledge Center. Do not reimport unless missing; preserve the existing library.
4. [ ] Select `llama3.2:3b`, generate a short answer, confirm GPU memory reported. Check `DIAGNOSE_AMD.bat`/Task Manager for the actual Radeon device. Record load time and tokens/s. No GPU allocation means AMD acceleration is not yet verified.
5. [ ] Select `gemma4:26b`, generate a reply without restarting the app. Confirm loaded model and measured allocation. Check Windows responsiveness and memory usage. If too slow, use DeepSeek/Llama.
6. [ ] During a long cold model load, click Stop generating. UI should acknowledge cancellation and the next chat should be possible. Stop during text streaming too. Verify no complete cancelled answer is stored.
7. [ ] Switch Gemma → DeepSeek → Llama, confirm selection applies to each subsequent request and only one model is kept resident. Verify a model switching attempt during generation is blocked.
8. [ ] Ask `What is the weather in Beech Grove Indianapolis IN 46107?`, then `Indianapolis IN`. Check the actual returned place/provider data or explicit error. Ask `Explain how weather works` and verify it is treated as education, not live weather.
9. [ ] Ask an educational K–12 question with source request. Check that the retrieved reference is relevant. A model answer alone is not proof of library retrieval.
10. [ ] In Docker Desktop, click Stop for `alpha-angel-ai`. In AMD mode, confirm the supervisor stops its own native Ollama process and releases model memory. Click Start; confirm the native process returns and Angel reconnects. If this fails, use STOP_AMD/START_AMD scripts, not model deletion.
11. [ ] Run `STOP_AMD.bat` and `START_CPU.bat`; validate CPU fallback, same data and model catalog. Desktop Start/Stop should work directly in CPU mode.
12. [ ] Capture any failures with `DIAGNOSE_AMD.bat`, `/api/status`, and Docker logs. Never describe an untested GPU route as a confirmed GPU acceleration success.
