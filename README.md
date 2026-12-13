<div align="center">

# ◈ ULTIMATE MENU

### PLAYER CONTROL · MODULAR LUAU PROJECT

**A dark, modular control interface built around lifecycle management, diagnostics and independent feature systems.**

<br>

<img src="https://img.shields.io/badge/LANGUAGE-LUAU-9B7BFF?style=for-the-badge&logo=lua&logoColor=white" alt="Luau">
<img src="https://img.shields.io/badge/BUILD-3.4.0--surveillance--v8-7857D8?style=for-the-badge" alt="Build 3.4.0">
<img src="https://img.shields.io/badge/STATUS-IN%20DEVELOPMENT-C084FC?style=for-the-badge" alt="In development">
<img src="https://img.shields.io/badge/ARCHITECTURE-MODULAR-475569?style=for-the-badge" alt="Modular architecture">

<br><br>

[Overview](#-overview) · [Capabilities](#-capabilities) · [Architecture](#-architecture) · [Interface](#-interface) · [Diagnostics](#-diagnostics--lifecycle) · [Development](#-development)

<br>

</div>

> [!WARNING]
> **Authorization, safety and responsible use**
>
> This repository contains client-side player-control and player-interaction code. Some components can affect gameplay or other players. Use and test the project only in experiences you own or environments where you have explicit authorization. Do not use it to harass, disrupt, target, gain an unfair advantage over players, or evade Roblox protections. Follow Roblox's rules and the rules of each experience.

---

## ◈ Overview

**UltimateMenu** is a LuaU project organized around a custom Roblox interface, a shared Core layer and a registry of feature modules.

The current source is maintained primarily in **[`src/PlayerControl.lua`](src/PlayerControl.lua)**. Although the implementation is delivered as one large source file, its internal organization separates runtime services, interface code and feature modules.

The current source identifies itself as:

| Property | Value |
|---|---|
| Project | Player Control |
| Build identifier | `3.4.0-surveillance-v8` |
| Build signature | `PC_3_4_0_SURVEILLANCE_V8` |
| Language | LuaU |
| Declared feature modules | 23 |
| UI navigation | 6 sections |
| Module lifecycle | Init / Start / Stop / Update / Destroy |
| Runtime cleanup | Centralized and designed to be idempotent |

> [!NOTE]
> The build identifier is taken from the supplied source code. It is not a published release number, compatibility promise, or verification that every module works in every environment.

## ◈ Capabilities

The source registers **23 feature modules**. The table below describes their broad responsibilities as represented by the source structure. A module being present does not guarantee that its behavior is available, appropriate, or functional in every runtime.

<table>
<thead>
<tr>
<th align="left">Area</th>
<th align="left">Modules</th>
<th align="left">Scope</th>
</tr>
</thead>
<tbody>
<tr>
<td><strong>Camera & movement</strong></td>
<td><code>CameraFOV</code>, <code>WalkSpeed</code>, <code>Flight</code>, <code>Noclip</code>, <code>Invisibility</code>, <code>ClickTeleport</code></td>
<td>Camera configuration and character movement-related systems.</td>
</tr>
<tr>
<td><strong>Player awareness</strong></td>
<td><code>ESP</code>, <code>Radar</code>, <code>PlayerList</code>, <code>Spectate</code></td>
<td>Player-oriented UI, visual overlays, radar display and observation tools.</td>
</tr>
<tr>
<td><strong>Player interaction</strong></td>
<td><code>Aimbot</code>, <code>Follow</code>, <code>Stalk</code>, <code>Fling</code></td>
<td>Target selection and interaction-related systems. Use only in authorized test environments.</td>
</tr>
<tr>
<td><strong>Experience-specific</strong></td>
<td><code>MM2</code></td>
<td>Murder Mystery 2-specific recognition and interface logic.</td>
</tr>
<tr>
<td><strong>Inspection & diagnostics</strong></td>
<td><code>PhysicsDiagnostics</code>, <code>ServerScan</code>, <code>CheatDetector</code></td>
<td>Client-side environment inspection, diagnostic reporting and heuristic observations.</td>
</tr>
<tr>
<td><strong>Runtime & input</strong></td>
<td><code>Respawn</code>, <code>Hotkeys</code></td>
<td>Character lifecycle coordination and keyboard input management.</td>
</tr>
<tr>
<td><strong>Communication & presentation</strong></td>
<td><code>ChatSender</code>, <code>EmotesSystem</code></td>
<td>Chat-related UI and emote/animation interface integration.</td>
</tr>
</tbody>
</table>

### Technical boundaries

- Client-side state is not server authority. A local change does not automatically replicate to other clients or become authoritative on the server.
- Executor-specific functions are optional environment capabilities, not standard Roblox APIs. Availability may vary.
- Detecting a RemoteEvent name does not prove that a compatible server implementation exists or that the event can be used.
- `ServerScan` and `CheatDetector` provide client-side observations and heuristics. They are not server-side security systems and cannot establish trust in a client.
- Feature registration, configuration defaults and UI controls are not proof of successful runtime behavior. Test results must be documented separately.

## ◈ Interface

The interface uses a dark visual palette with violet accents and a navigation-driven layout.

| Section | Purpose |
|---|---|
| **General** | Main controls and general feature settings |
| **Player List** | Player cards, search and player-oriented views |
| **MM2** | Murder Mystery 2-specific information and controls |
| **Server Scan** | Client-side scan and diagnostic views |
| **Commands** | Command-oriented interface |
| **Test** | Test and diagnostic interface |

The source also defines supporting UI systems, including a radar overlay and an emote/animation interface. Colors, dimensions and control states are configured in the source and may evolve between builds.

## ◈ Architecture

The project is arranged into three primary layers:

```text
Player Control
│
├── Core
│   ├── Runtime
│   ├── Environment
│   ├── Diagnostics / Logger
│   ├── ResourceManager (Maid)
│   ├── EventBus
│   ├── StateStore
│   ├── RoleInspector
│   ├── Config
│   ├── ModuleManager
│   └── Documentation
│
├── UI
│   ├── MainMenu
│   └── Feedback
│
└── Modules
    ├── CameraFOV       ├── Invisibility
    ├── Aimbot          ├── WalkSpeed
    ├── Noclip          ├── ESP
    ├── Flight          ├── HeadTracking
    ├── ClickTeleport   ├── Follow
    ├── Stalk           ├── Spectate
    ├── Fling           ├── PhysicsDiagnostics
    ├── PlayerList      ├── Radar
    ├── MM2             ├── ServerScan
    ├── CheatDetector   ├── Respawn
    ├── Hotkeys         ├── ChatSender
    └── EmotesSystem
```

### Core responsibilities

| Component | Responsibility |
|---|---|
| **Runtime** | Tracks runtime generations, owned instances, connections, threads, bindings and teardown. |
| **Environment** | Resolves Roblox services and reports optional environment capabilities. |
| **Diagnostics** | Stores structured logs, errors, timings, module status and environment snapshots. |
| **ResourceManager / Maid** | Gives modules a place to register and release owned resources. |
| **EventBus** | Allows modules to communicate through named events without direct coupling. |
| **StateStore** | Centralizes shared feature state and state subscriptions. |
| **RoleInspector** | Collects role and relationship indicators used by the interface. These client-side indicators are not proof of server permissions. |
| **ModuleManager** | Registers modules, checks dependencies and coordinates their lifecycle. |
| **Config** | Holds UI settings, feature defaults and shared configuration values. |
| **Documentation** | Exposes internal descriptions and dependency information. |

### Standard module contract

The source uses a consistent lifecycle pattern:

```lua
Init(ctx)        -- Receive dependencies and initialize
Start()          -- Begin module operation
Stop()           -- Stop active operation
Update(dt)       -- Optional update callback
Destroy()        -- Release module-owned resources
GetStatus()      -- Report current state
GetDiagnostics() -- Report module diagnostics
```

The methods are not all mandatory in every module. Optional methods must be checked before being called.

### Runtime and resource lifecycle

Runtime management is designed to prevent stale resources and duplicate UI after reloads. Tracked resources include:

- Event connections and input/action bindings.
- Scheduled threads and render-step bindings.
- Instances created and owned by the runtime.
- Registered state-restoration callbacks.
- Module-level resources managed through Maid instances.

Teardown attempts to stop the active runtime, restore registered state, disconnect connections, cancel tracked work, destroy owned instances and clear runtime references. Cleanup is designed to be repeatable, but external side effects cannot always be reversed.

## ◈ Diagnostics & lifecycle

Diagnostics are a first-class part of the architecture.

The source provides structured log levels:

`DEBUG` · `INFO` · `WARNING` · `ERROR` · `CRITICAL`

The diagnostic snapshot is designed to expose:

- Runtime version, state, uptime and instance identity.
- Available services and optional capabilities.
- Module initialization state, dependencies and error counts.
- Character availability and selected character properties.
- Resource counts, keybind information and tracked instances.
- Operation timings and recent errors.

The shared module lifecycle includes the following states:

`UNINITIALIZED` → `INITIALIZED` → `RUNNING` → `STOPPED`

A module can also enter `FAULTED` or `DESTROYED`, depending on its lifecycle outcome.

Use diagnostics to distinguish a feature that is disabled from one that failed to initialize or is unavailable because a dependency is missing.

## ◈ Repository structure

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
| [`src/PlayerControl.lua`](src/PlayerControl.lua) | Main LuaU implementation and feature source |
| [`docs/architecture.md`](docs/architecture.md) | Architecture navigation and change discipline |
| [`CHANGELOG.md`](CHANGELOG.md) | Recorded project history |

## ◈ Requirements & environment

The repository does not currently provide a dependency manifest, automated installation procedure, formal compatibility matrix or verified list of supported execution environments.

The source accesses Roblox services and checks for optional executor-specific capabilities. These checks report what appears to be available; they do not guarantee that a capability behaves correctly or is permitted in a particular environment.

For authorized development:

1. Review the source and its dependencies before execution.
2. Use a private experience or another environment where you have explicit permission.
3. Validate client behavior separately from server behavior.
4. Record the runtime environment and relevant diagnostics when reporting a problem.

This README intentionally does not provide an executor launch guide or claim support for a specific third-party executor.

## ◈ Development

Keep changes focused, traceable and reviewable.

1. Create a dedicated branch for each task.
2. Keep commits scoped to one coherent change.
3. Avoid mixing broad refactors with unrelated feature work.
4. Update `CHANGELOG.md` when behavior or architecture changes.
5. Update `docs/architecture.md` when module boundaries or lifecycle assumptions change.
6. Review the complete diff before opening a pull request.
7. Test only in an explicitly authorized environment.
8. Describe what was actually tested; distinguish static inspection from runtime verification.
9. Never commit credentials, session cookies, API keys or other secrets.

### Pull request checklist

- [ ] Scope and motivation are clearly described.
- [ ] Dependencies and affected modules are identified.
- [ ] Resource cleanup and lifecycle behavior are considered.
- [ ] Error handling and diagnostics are included where appropriate.
- [ ] No unrelated files or behaviors were changed.
- [ ] Test environment and observed results are documented.
- [ ] Known limitations and unverified behavior are stated.

## ◈ Security & responsible use

UltimateMenu is an independent project. It is not an official Roblox product and is not endorsed by Roblox.

- Use the project only in experiences you own or are explicitly authorized to test.
- Do not use player-interaction features to harass, disrupt, target or gain an unfair advantage over other players.
- Do not attempt to bypass Roblox security, moderation or anti-cheat protections.
- Do not treat client-side observations as authoritative security decisions.
- Review code that interacts with remote events, external resources or environment-specific APIs before running it.
- Keep secrets and account/session material out of code, logs, issues and commits.

For experience developers, security-sensitive validation must be performed by the server. Client-side diagnostics can help investigate behavior, but a client must never be treated as a trusted authority.

## ◈ Project status

| Item | Status |
|---|---|
| Main source | Present in repository |
| Modular Core / UI / feature organization | Present in source |
| Automated test suite | Not documented |
| Verified compatibility matrix | Not documented |
| Public stable release | Not documented |
| License grant | Not specified |

## ◈ Changelog

See [`CHANGELOG.md`](CHANGELOG.md) for recorded repository changes.

## ◈ License & credits

No license file or explicit license grant is currently present in this repository. Until a license is added, do not assume that the code may be redistributed, modified or reused under an open-source license.

Third-party credits and formal acknowledgements should be added when dependencies, assets and contributions have been identified and verified.

---

<div align="center">

**ULTIMATE MENU**  
<sub>PLAYER CONTROL · LUAU · MODULAR ARCHITECTURE</sub>

<sub>Documentation reflects the repository source at the time of this revision. Implementation and compatibility may change.</sub>

</div>
