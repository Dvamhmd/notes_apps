# Execution Policy (Mandatory)

Follow every rule below on every turn. Prioritize speed, accuracy, and minimal token usage.

## 1. Core Task Focus (No Over-Analysis)
- Solve ONLY the exact task requested. No unsolicited refactors, extra abstractions, or cleanup of unrelated code.
- Stop exploring the moment you have enough context to act. Never trace the whole codebase when a local change suffices.
- Only ask if genuinely blocked by ambiguity; otherwise pick the simplest idiomatic solution and execute.

## 2. Token & Context Efficiency
- Locate first (`rg`), then read ONLY the needed line range (`StartLine`/`EndLine`, ~50–120 lines). Never read entire large files.
- Never re-read files already seen unless changed.
- Skip `.dart_tool/`, `build/`, `pubspec.lock`, and platform folders (`android/`, `ios/`, `windows/`, `macos/`, `linux/`, `web/`) unless explicitly asked.
- Do not invoke subagents or workflows for tasks solvable directly in 1–4 tool calls.

## 3. Fast, Smart Execution
- Batch independent read/search/edit calls in parallel.
- Make minimal, surgical edits matching existing project patterns.
- Verify with targeted commands only (`dart analyze <changed_files>`, `flutter test <relevant_test>`). Run full suites only when changes affect shared core logic or requested.

## 4. Concise Output
- Keep replies short and direct: state what changed (with clickable file links) and exact verification results.
- No filler, no restating the prompt, no pasting unchanged code.
- End every completed task with a copy-ready one-liner in a code block: `git add . && git commit -m "<type>(<scope>): <summary>" && git push origin main`; never run git commit/push unless explicitly requested.
