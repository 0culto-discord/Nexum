# UltimateMenu

<p align="center">
  <strong>PLAYER CONTROL · MODULAR LUAU TOOLING</strong><br>
  <em>A single-file Roblox client project with a modular runtime, diagnostics, and a configurable interface.</em>
</p>

<p align="center">
  <img alt="Language: Lua" src="https://img.shields.io/badge/language-Lua%2FLuau-7C5CFF?style=flat-square">
  <img alt="Development status: Unreleased" src="https://img.shields.io/badge/status-unreleased-555555?style=flat-square">
  <img alt="Repository: public" src="https://img.shields.io/badge/repository-public-242424?style=flat-square">
</p>

> **Development and authorization notice**
>
> The source contains client-side player-control and player-interaction features, including mechanics that can provide an unfair advantage or affect other players. Use and test this code only in Roblox experiences you own or where you have explicit, documented authorization. Do not use it in public experiences to gain an advantage, interfere with other players, or evade platform protections. Roblox platform rules and experience-specific rules still apply.

---

## Contents

- [About](#about)
- [Project status](#project-status)
- [Feature inventory](#feature-inventory)
- [Interface](#interface)
- [Technical architecture](#technical-architecture)
- [Repository layout](#repository-layout)
- [Requirements and execution](#requirements-and-execution)
- [Versioning and changelog](#versioning-and-changelog)
- [Development and contributions](#development-and-contributions)
- [Security and responsible use](#security-and-responsible-use)
- [License and credits](#license-and-credits)

## About

UltimateMenu is a Roblox Lua/Luau client-side project maintained as a single source file. Its code combines a modular feature layer with shared runtime services, diagnostics, resource management, state handling, and a custom interface.

The architecture is intended to keep feature lifecycles and shared resources organized inside one script. Modules expose a common lifecycle pattern, while the core coordinates initialization, state, events, diagnostics, and teardown.

This repository documents the source as it exists. A feature being present in the code does **not** establish that it works in every experience, is supported by Roblox, or has been validated in a production environment.

## Project status

**Development status: unreleased.**

The repository changelog currently records the initial import of the Player Control source and an `Unreleased` section. The source declares the internal build identifier `3.2.0-surveillance-v6`; this is an in-code version string, not evidence of a published release or Git tag.

- No published release or stable support commitment is documented here.
- No automated test suite or verified compatibility matrix is documented.
- The project has no declared license in the repository.

## Feature inventory

The following inventory is based on module declarations and the internal documentation registry in `src/PlayerControl.lua`. It describes code areas, not a guarantee of reliability, server acceptance, or compatibility.

| Area | Modules and code areas | Scope visible in source |
|---|---|---|
| Camera and movement | Camera FOV, WalkSpeed, Flight, Noclip, Invisibility, Click Teleport | Local camera, character movement, collision, visibility, and movement-control routines |
| Player awareness | ESP, Radar, Player List, Spectate | Player overlays, proximity display, player listing, and camera observation |
| Player interaction | Aimbot, Follow, Stalk, Fling | Target selection, following, movement toward a selected player, and physics-based interaction |
| Experience-specific logic | MM2 | Role and dropped-item recognition for Murder Mystery 2 identifiers present in the source |
| Diagnostics | Physics Diagnostics, Server Scan, Cheat Detector | Client-side environment and physics inspection, scan reporting, and heuristic observation |
| Runtime and lifecycle | Respawn, Hotkeys, Module Manager | Character respawn coordination, input bindings, and module lifecycle management |
| Communication and presentation | Chat Sender, Emotes System, UI Feedback | User-triggered chat integration, emote/animation interface, notifications, sounds, and visual feedback |
| Avatar animation | Head Tracking | Neck orientation handling for R6/R15 rigs, with optional synchronization logic when a specifically marked remote is available |

### Important limitations

- Several modules depend on client or executor capabilities that are not part of the standard Roblox client API.
- Client-side changes do not imply authoritative server-side changes. For example, local transparency or movement changes may not replicate to other players.
- Remote-event names and capability checks in the source do not guarantee that a compatible server implementation exists.
- The Server Scan and Cheat Detector are client-side inspection/heuristic components. They are not a substitute for server-authoritative anti-cheat controls.
- The code includes player-affecting mechanics. Their presence should not be interpreted as permission to use them against other players.

## Interface

The source builds a custom interface with a dark, violet-accented visual system. The main menu is organized around these areas:

1. **General** — general controls and feature panels.
2. **Player List** — player cards, search, and player-oriented views.
3. **MM2** — Murder Mystery 2-specific information and controls.
4. **Server Scan** — client-side scan and diagnostic reports.
5. **Commands** — command-oriented controls.

The source also defines a separate radar overlay and an emote/animation interface. The main menu dimensions and styling are configured centrally in the source; they may change between revisions.

## Technical architecture

The current implementation is a single Lua/Luau file organized into logical layers.

### Core services

| Component | Responsibility |
|---|---|
| Runtime | Tracks the active runtime instance, generations, owned instances, connections, threads, and cleanup |
| Environment | Detects available Roblox services and optional executor capabilities |
| Logger and Diagnostics | Records status, diagnostic events, and errors |
| Maid / resource manager | Owns and releases connections and other resources |
| EventBus | Provides decoupled event communication |
| StateStore | Centralizes shared feature state |
| RoleInspector | Reads supported relationship and role information |
| ModuleManager | Coordinates module initialization, start/stop, recovery, and destruction |
| Config | Stores UI, movement, radar, MM2, diagnostics, and feature defaults |
| Documentation registry | Keeps internal feature descriptions and dependency notes |

### Module lifecycle

The source documents a shared module contract:

- `Init(ctx)` — initialize a module with its context.
- `Start()` — start its behavior.
- `Stop()` — stop active behavior.
- `Update(dt)` — optional per-frame or periodic update.
- `Destroy()` — release module-owned resources.
- `GetStatus()` — return the module's current state.
- `GetDiagnostics()` — expose module diagnostic information.

Not every module necessarily uses every optional lifecycle method.

### Runtime cleanup

The runtime tracks resources such as event connections, scheduled threads, render-step bindings, context actions, created instances, and state restorers. Teardown attempts to stop the previous runtime, restore registered state, disconnect tracked connections, cancel tracked tasks, remove owned instances, and clear runtime references.

Cleanup code is defensive and uses protected calls in several places. This design reduces the chance of stale UI or duplicate handlers after reloads, but it does not prove that every possible external side effect can be reversed.

## Repository layout

The current default-branch layout is:

```text
UltimateMenu/
├── README.md
├── CHANGELOG.md
├── docs/
│   └── architecture.md
└── src/
    └── PlayerControl.lua
```

- `src/PlayerControl.lua` — primary implementation and current feature source.
- `docs/architecture.md` — concise architecture map and change discipline.
- `CHANGELOG.md` — recorded project changes.

## Requirements and execution

The repository does not currently provide a documented, supported installation procedure, dependency manifest, automated setup script, or verified compatibility matrix.

The source uses Roblox services and also probes for optional executor-specific functions. Availability of those functions depends on the execution environment and is not guaranteed. For that reason, this README does not provide an executor launch command or claim support for a particular executor.

For authorized development, inspect the source and its environment checks first. Validate changes only in a private experience or another environment where you have explicit permission. Do not treat successful local execution as proof of server-side behavior.

## Versioning and changelog

The source contains the internal identifier `3.2.0-surveillance-v6`. The repository changelog does not yet map that identifier to a formal release, and no release policy or stable tag is documented.

All notable changes should be recorded in [CHANGELOG.md](CHANGELOG.md). Until a release process is established, treat the project as unreleased and avoid relying on the source's internal version string as a compatibility guarantee.

## Development and contributions

Changes should remain small, reviewable, and isolated.

1. Create a dedicated branch for each change.
2. Use commit messages that describe the intent and affected area.
3. Keep unrelated refactors out of feature changes.
4. Update `CHANGELOG.md` when behavior or architecture changes.
5. Review the complete diff before opening a pull request.
6. Test in a private Roblox Studio experience or another explicitly authorized environment.
7. Include the tested environment, expected behavior, observed behavior, and relevant diagnostics in bug reports.
8. Never commit credentials, session cookies, API keys, private identifiers, or other secrets.

Pull requests should explain the motivation, scope, testing performed, limitations, and any known regressions. Do not claim a fix is verified unless the relevant test was actually performed.

## Security and responsible use

UltimateMenu is not an official Roblox product and is not endorsed by Roblox.

- Use the project only in experiences you own or where you have explicit authorization to test.
- Do not use player-interaction features to harass, disrupt, target, or gain an unfair advantage over other players.
- Do not attempt to bypass Roblox security, moderation, or anti-cheat protections.
- Do not assume that client-side checks can enforce server-side security.
- Review all source code before running it, especially code that interacts with remote events or executor APIs.
- Keep credentials and session material out of source files, issues, logs, and commits.

If you maintain an experience, implement security-sensitive validation on the server. Client-side diagnostics can provide observations, but they cannot establish trust in a client.

## License and credits

No license file or explicit license grant is currently present in this repository. Unless and until a license is added, do not assume that the source is available for redistribution, modification, or reuse under an open-source license.

No third-party credits or formal acknowledgements are currently documented. Add them when dependencies, assets, or contributions are identified and verified.
