# ChatGPT → GitHub Issues → Codex

## Current state
GitHub Issues are the persistent task queue. ChatGPT may create/update Issues via its connected GitHub tools. This **does not automatically launch Codex**. A supported Codex invocation mechanism must be separately configured and tested.

## Working agreement
1. Discuss decisions in chat.
2. Create/update a specific Issue with scope, acceptance criteria, tests, risks and exclusions.
3. Owner authorizes execution; until automation is verified, open Codex Cloud with the repository and request: "Implement GitHub Issue #N in a dedicated branch, obey AGENTS.md, run feasible tests, and open a PR; do not merge."
4. Review PR and test results; merge only after owner approval.
5. Update/close Issue after verification.

## Automation acceptance checklist
- Officially supported Codex invocation verified; no unsupported API assumptions.
- Only owner-authorized Issues trigger execution. Public Issue text is untrusted.
- Least-privilege credentials; no tokens committed or echoed.
- Avoid duplicate runs and runaway job loops; enforce concurrency and cost limits.
- All changes via PR, no automatic merge to main.
- Demonstrate one harmless end-to-end test and record its outcome.
- Provide manual fallback if no supported trigger exists.

## Safety
Never wire GitHub's public issue_opened event directly to a privileged AI coding agent. External users can open Issues. Use trusted authorization checks and explicit owner-controlled gating.
