# Architecture

## Current source layout

The initial source file is organized into numbered sections. Its header describes the intended grouping:

1. Environment and dependencies
2. Initialization and prior cleanup
3. Global state
4. UI and shared helpers
5. Feature modules and their controls
6. Keyboard shortcuts and radar
7. Respawn handling and initialization
8. MM2-related section
9. Final cleanup and disconnection

The exact section boundaries and implementation details remain in `src/PlayerControl.lua`. This document is a navigation aid, not a substitute for reviewing the source.

## Change discipline

- Keep the initial imported file as a recoverable baseline.
- Make feature changes in isolated, reviewable commits.
- Document behavior changes and test conditions in the changelog.
- Prefer testing in a private Roblox Studio experience with explicit authorization.
