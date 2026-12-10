# UltimateMenu

Private repository for versioning and documenting the Roblox Player Control project.

## Source

- `src/PlayerControl.lua`: original script imported as the initial baseline.
- The initial import preserves the supplied source without refactoring.

## Project rules

- Use only in Roblox experiences you own or in environments where you have explicit permission to test.
- Do not use features to disrupt other players or gain an unfair advantage in public experiences.
- Keep changes small and reviewable.
- Record every meaningful change in `CHANGELOG.md`.
- Test changes in a controlled Roblox Studio place before treating them as stable.
- Never commit account credentials, session cookies, API keys, or other secrets.

## Versioning

The first commit establishes the source baseline. Future stable milestones should be tagged with semantic versions (for example, `v0.1.0`).

## Structure

```
.
├── README.md
├── CHANGELOG.md
├── src/
│   └── PlayerControl.lua
└── docs/
    └── architecture.md
```
