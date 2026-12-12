# UltimateMenu

<p align="center">
  <strong>PLAYER CONTROL · MODULAR LUAU PROJECT</strong><br>
  <em>A modular Roblox client project with a custom interface, feature modules, and runtime diagnostics.</em>
</p>

<p align="center">
  <img alt="Language" src="https://img.shields.io/badge/Lua-Luau-7C5CFF?style=for-the-badge&logo=lua&logoColor=white">
  <img alt="Status" src="https://img.shields.io/badge/status-in%20development-8B5CF6?style=for-the-badge">
  <img alt="Release" src="https://img.shields.io/badge/release-not%20published-52525B?style=for-the-badge">
</p>

<p align="center">
  <a href="#overview">Overview</a> ·
  <a href="#features">Features</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#interface">Interface</a> ·
  <a href="#development">Development</a>
</p>

> [!WARNING]
> **Authorization and responsible-use notice**
>
> This project contains client-side player-control and player-interaction functionality. Some features can provide an unfair advantage or affect other players. Use and test the code only in Roblox experiences you own or where you have explicit authorization. Do not use it to harass, disrupt, target, or gain an unfair advantage over players in public experiences, or to evade Roblox protections. Platform rules and experience-specific rules still apply.

---

## Overview

**UltimateMenu** is a Roblox Lua/Luau client-side project built around a modular feature system, shared runtime services, diagnostics, and a custom interface.

The current implementation is maintained in a single source file, `src/PlayerControl.lua`. Although the code is stored in one file, it is divided into logical layers: core services, UI components, and independently registered feature modules.

The project emphasizes lifecycle management, resource ownership, shared state, and diagnostic visibility. The inventory below reflects declarations and implementation present in the repository; it is not a promise that every feature works in every environment.

## Project status

<p>
  <img alt="Development status" src="https://img.shields.io/badge/development-active%20source%20in%20repository-7C5CFF?style=flat-square">
  <img alt="Automated tests" src="https://img.shields.io/badge/automated%20tests-not%20documented-lightgrey?style=flat-square">
  <img alt="License" src="https://img.shields.io/badge/license-not%20specified-lightgrey?style=flat-square">
</p>

- No formal public release or stable support commitment is documented.
- The source contains the internal identifier `3.2.0-surveillance-v6`; this is an in-code build label, not a published release or compatibility guarantee.
- No automated test suite or verified compatibility matrix is documented.
- No license file or explicit license grant is present in the repository.

## Features

The source registers **23 feature modules**. The categories below summarize their purpose at a high level.

| Category | Modules | What the source covers |
|---|---|---|
| Movement and camera | CameraFOV, WalkSpeed, Flight, Noclip, Invisibility, ClickTeleport | Camera settings and local character movement, collision, visibility, and teleport routines |
| Player awareness | ESP, Radar, PlayerList, Spectate | Player listings, overlays, proximity views, and camera observation |
| Player interaction | Aimbot, Follow, Stalk, Fling | Target selection, following, movement toward a selected player, and physics-based interactions |
| Experience-specific | MM2 | Murder Mystery 2 role and dropped-item recognition |
| Diagnostics | PhysicsDiagnostics, ServerScan, CheatDetector | Client-side environment and physics inspection, scan reporting, and heuristic observation |
| Runtime and input | Respawn, Hotkeys | Character lifecycle coordination and input bindings |
| Communication and presentation | ChatSender, EmotesSystem | User-triggered chat integration and emote/animation interface |

### Important technical limits

- Some code paths probe for executor-specific functions that are not part of the standard Roblox client API. Their availability is environment-dependent.
- Client-side changes are not automatically authoritative or replicated server-side. Local visibility and movement behavior may differ from what other clients or the server observe.
- Remote-event names and capability checks do not prove that a compatible server-side implementation exists.
- `ServerScan` and `CheatDetector` are client-side inspection and heuristic components. They are not substitutes for server-authoritative security controls.
- Feature presence in source code does not establish reliability, platform support, or permission to use a feature against other players.

## Interface

The primary menu uses a dark visual theme with violet accents. Its main navigation is organized into five sections:

| Section | Purpose |
|---|---|
| **General** | General controls and feature panels |
| **Player List** | Player cards, search, and player-oriented views |
| **MM2** | Murder Mystery 2-specific information and controls |
| **Server Scan** | Client-side scan and diagnostic reports |
| **Commands** | Command-oriented controls |

The source also defines a separate radar overlay and an emote/animation interface. Layout dimensions, colors, and other visual settings are configured in the source and may change between revisions.

## Architecture

The implementation is a single Lua/Luau file organized into logical layers.

### Core services

| Component | Responsibility |
|---|---|
| **Runtime** | Tracks runtime generations, active instances, connections, threads, and cleanup |
| **Environment** | Detects Roblox services and optional execution-environment capabilities |
| **Logger & Diagnostics** | Records status, diagnostic events, and errors |
| **Maid / ResourceManager** | Owns and releases connections and other resources |
| **EventBus** | Provides decoupled event communication |
| **StateStore** | Centralizes shared feature state |
| **RoleInspector** | Reads supported relationship and role information |
| **ModuleManager** | Coordinates module registration, initialization, lifecycle, recovery, and destruction |
| **Config** | Holds UI, movement, radar, MM2, diagnostics, and feature defaults |
| **Documentation registry** | Stores internal feature descriptions and dependency notes |

### Module lifecycle

Modules follow a shared lifecycle contract where applicable:

```lua
Init(ctx)       -- Initialize with the module context
Start()         -- Start module behavior
Stop()          -- Stop active behavior
Update(dt)      -- Optional periodic or per-frame update
Destroy()       -- Release module-owned resources
GetStatus()     -- Expose current module state
GetDiagnostics()-- Expose module diagnostic information
```

Not every module necessarily implements every optional method.

### Runtime cleanup

The runtime tracks resources such as event connections, scheduled threads, render-step bindings, context actions, created instances, and state restorers. During teardown, it attempts to stop the previous runtime, restore registered state, disconnect tracked connections, cancel tracked tasks, remove owned instances, and clear runtime references.

This design helps reduce duplicate handlers and stale UI after reloads. It does not guarantee that every external side effect can always be reversed.

## Repository layout

```text
UltimateMenu/
├── README.md
├── CHANGELOG.md
├── docs/
│   └── architecture.md
└── src/
    └── PlayerControl.lua
```

| Path | Description |
|---|---|
| `src/PlayerControl.lua` | Main implementation and current feature source |
| `docs/architecture.md` | Short architecture map and change discipline |
| `CHANGELOG.md` | Recorded project changes |

## Requirements and execution

The repository does not currently document a supported installation procedure, dependency manifest, automated setup script, or verified compatibility matrix.

The source uses Roblox services and checks for optional executor-specific capabilities. Because compatibility is not formally established, this README does not claim support for a particular executor or provide an executor launch procedure.

For authorized development, review the source and its environment checks before running it. Validate changes only in a private experience or another environment where you have explicit permission. Successful local execution is not proof of server-side behavior.

## Development

Keep changes focused and reviewable:

1. Create a dedicated branch for each change.
2. Use commit messages that describe the intent and affected area.
3. Avoid mixing unrelated refactors with feature changes.
4. Update [CHANGELOG.md](CHANGELOG.md) when behavior or architecture changes.
5. Review the complete diff before opening a pull request.
6. Test only in a private Roblox Studio experience or another explicitly authorized environment.
7. Include the tested environment, expected behavior, observed behavior, and relevant diagnostics in bug reports.
8. Never commit credentials, session cookies, API keys, or other secrets.

Pull requests should state the motivation, scope, testing performed, limitations, and known regressions. Do not describe a change as verified unless the relevant test was actually performed.

## Security and responsible use

UltimateMenu is an independent project and is not an official Roblox product or endorsed by Roblox.

- Use the project only in experiences you own or where you have explicit authorization to test.
- Do not use player-interaction features to harass, disrupt, target, or gain an unfair advantage over other players.
- Do not attempt to bypass Roblox security, moderation, or anti-cheat protections.
- Do not assume client-side checks can enforce server-side security.
- Review source code before running it, especially code that interacts with remote events or execution-environment APIs.
- Keep credentials and session material out of source files, issues, logs, and commits.

For experience maintainers, security-sensitive validation belongs on the server. Client-side diagnostics can provide observations, but they cannot establish trust in a client.

## Changelog

See [CHANGELOG.md](CHANGELOG.md) for the recorded project history.

## License and credits

No license file or explicit license grant is currently present. Until a license is added, do not assume the source may be redistributed, modified, or reused under an open-source license.

Third-party credits and formal acknowledgements are not currently documented. Add them when dependencies, assets, or contributions have been identified and verified.
