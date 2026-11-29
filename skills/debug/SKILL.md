---
name: debug
description: Use when a test fails unexpectedly, a bug is reported, or a fix didn't work. Reproduce first, then one hypothesis at a time, and escalate to Codex for root cause after 2 failed fixes.
---

# debug: systematic debugging

1. **Reproduce.** Run the failing command and show the actual output. If you can't reproduce it, say so and gather more information. Don't guess.
2. **Read the error fully.** Check the stack trace, line numbers, and recent changes (`git diff`, `git log -5 --oneline`).
3. **One hypothesis.** State it in one sentence ("X is null because Y runs before Z"), then confirm it with a print, log, or assertion before changing any code.
4. **One change.** Fix only what the hypothesis says, then re-run the reproduction.
5. **After 2 failed fixes, stop guessing.** Revert the failed attempts, then ask Codex for the root cause:

   ```bash
   codex exec -s read-only ${DEVFLOW_CODEX_MODEL:+-m "$DEVFLOW_CODEX_MODEL"} "Bug: <one-line description>. Repro: <command>. Error: <key lines>. Already tried: <attempt 1>, <attempt 2>. Find the root cause. Do not edit files. Answer with: root cause, evidence (file:line), suggested fix."
   ```

   Judge the answer the same way the `review` skill does, before acting on it.
6. **Lock it in.** Add a test that fails without the fix and passes with it, using `tdd` strict mode.
7. **Report:** root cause, fix, and test, in 3 lines.

Never paper over a symptom with a broad try/except, a sleep, or a disabled test. If that's truly the right call, say so explicitly.
