<div align="center">

# ULTIMATE MENU

**PLAYER CONTROL · LUAU**

[🇬🇧 English documentation](#-english) · [🇫🇷 Documentation française](#-français)

</div>

---

## Table of contents / Sommaire

- [🇬🇧 English](#-english)
  - [Overview](#overview)
  - [Loading with an external executor](#loading-with-an-external-executor)
  - [Interface](#interface)
  - [Registered modules](#registered-modules)
  - [Architecture](#architecture)
  - [Shortcuts](#shortcuts-declared-in-the-code)
  - [Conditions and limitations](#conditions-and-limitations)
  - [Security and authorized use](#security-and-authorized-use)
- [🇫🇷 Français](#-français)
  - [Présentation](#présentation)
  - [Chargement avec un executor externe](#chargement-avec-un-executor-externe)
  - [Interface](#interface-1)
  - [Modules enregistrés](#modules-enregistrés)
  - [Architecture](#architecture-1)
  - [Raccourcis](#raccourcis-déclarés-dans-le-code)
  - [Conditions et limites](#conditions-et-limites)
  - [Sécurité et utilisation autorisée](#sécurité-et-utilisation-autorisée)

---

<a id="-english"></a>

<div align="center">

# 🇬🇧 ULTIMATE MENU

**ENGLISH DOCUMENTATION**

</div>

<div align="center">

# ULTIMATE MENU

**PLAYER CONTROL · LUAU**

**UltimateMenu** is a single-file LuaU script that brings together character controls, visual tools and interaction systems for Roblox. Its feature set includes flight, movement speed, invisibility, fling, teleportation and stalk, alongside ESP and Murder Mystery 2-specific features such as Murderer and Sheriff role indicators, gun-drop detection and automatic gun-drop pickup. An English-to-French translation option is also available.

These features are presented through a centralized interface with keyboard shortcuts, diagnostics and a module management system. Use and test the script only in private experiences you own or in environments where you have explicit authorization.

<img src="https://img.shields.io/badge/LANGUAGE-LUAU-8B5CF6?style=for-the-badge&logo=lua&logoColor=white" alt="LuaU">
<img src="https://img.shields.io/badge/SOURCE-ULTIMATEMENU.LUA-6D5BD0?style=for-the-badge" alt="Main source">
<img src="https://img.shields.io/badge/BUILD-02a470f-5141A8?style=for-the-badge" alt="Build identifier">

[Overview](#overview) · [Interface](#interface) · [Registered modules](#registered-modules) · [Architecture](#architecture) · [Declared shortcuts](#shortcuts-declared-in-the-code) · [Conditions and limitations](#conditions-and-limitations)

</div>

---

## Loading with an external executor

To load **UltimateMenu** in a Roblox experience, open your external executor and run the following Luau command:

```lua
--[[
    https://github.com/0culto-discord/UltimateMenu/blob/main/src/UltimateMenu.lua
]]

loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/UltimateMenu.lua"))()
```

This command retrieves `src/UltimateMenu.lua` from the `main` branch and executes it in the executor environment. The executor must support `game:HttpGet` and `loadstring`. Run the script only in an experience you own or in an environment for which you have explicit authorization.

## Overview

**UltimateMenu** is a LuaU project whose entry point is [`src/UltimateMenu.lua`](src/UltimateMenu.lua).

The source file organizes the application into three areas:

- **Core**: environment access, runtime, diagnostics, resource management, events, shared state, configuration and module management.
- **UI**: feedback system and main menu.
- **Modules**: components registered with the central module manager.

The build identifier declared in the code is `02a470f`. This is the value assigned to `App.Version`; it is not a claim that this is a published release or that compatibility has been verified.

## Interface

The main menu registers six sections:

| Internal ID | Display label | UI builder |
|---|---|---|
| `general` | General | `buildGeneralSection` |
| `players` | Player List | `buildPlayersSection` |
| `mm2` | MM2 | `buildMM2Section` |
| `server_scan` | Server Scan | `buildServerScanSection` |
| `commands` | Commands | `buildCommandsSection` |
| `chat` | Chat | `buildChatSection` |

The menu also includes dynamic transparency handling, a title bar and section navigation. Actual behavior depends on successful menu initialization and the services available in the runtime environment.

## Registered modules

`App.Bootstrap()` registers the following 23 modules:

| Module | Responsibility indicated by its implementation |
|---|---|
| `CameraFOV` | Camera field-of-view control |
| `Invisibility` | Invisibility system |
| `Aimbot` | Target-locking system |
| `WalkSpeed` | Character walking-speed control |
| `Noclip` | Character collision control |
| `ESP` | Visual display of supported information about players and objects |
| `Flight` | Aerial movement system |
| `HeadTracking` | Head orientation tracking |
| `Stalk` | Guided movement toward a target |
| `ClickTeleport` | Point-and-click teleportation |
| `Follow` | Player following |
| `Spectate` | Camera-based observation |
| `PhysicsDiagnostics` | Physics-related diagnostics |
| `Fling` | Character physics interaction |
| `PlayerList` | Player list and player-related views |
| `Radar` | Radar display |
| `MM2` | Murder Mystery 2-specific logic |
| `CheatDetector` | Heuristic detection of client-observable signals |
| `ServerScan` | Collection and presentation of client-side diagnostics |
| `Respawn` | Respawn-related event handling |
| `Hotkeys` | Keyboard shortcut handling |
| `ChatSender` | Message sending through available chat mechanisms |
| `EmotesSystem` | Emote and animation interface |

This table describes responsibilities visible in the source. It does not certify that every module will work in every Roblox session.

### Declared module dependencies

The module registry declares, among others, the following dependencies:

| Module | Declared dependencies |
|---|---|
| `ClickTeleport` | `Stalk` |
| `Fling` | `PhysicsDiagnostics` |
| `PlayerList` | `ClickTeleport`, `Follow`, `Stalk`, `Spectate`, `PhysicsDiagnostics`, `Fling` |
| `ServerScan` | `PhysicsDiagnostics`, `CheatDetector` |
| `Hotkeys` | `ESP`, `Noclip`, `Invisibility`, `Flight`, `Radar`, `ClickTeleport` |
| `Hotkeys` (optional) | `Aimbot` |

The other modules do not declare inter-module dependencies in their `M.Register` calls. They may still require Roblox services, as specified in the source.

## Shortcuts declared in the code

The bindings below are defined in `Modules.Hotkeys`.

| Key / input | Action assigned in the source |
|---|---|
| `F1` | Toggle ESP |
| `F2` | Toggle Aimbot, if the module is available |
| `F3` | Toggle Noclip through `ContextActionService` |
| `F4` | Toggle Invisibility |
| `F5` | Toggle Flight |
| `F6` | Toggle Radar |
| `F7` | Toggle Click-TP |
| `F8` | Open / close the menu |
| Right mouse button held | Aimbot hold state, if the module is available |
| Left mouse button held | Click-TP hold state |

The source explicitly states that `G` is not used as the invisibility shortcut. A binding being present in the source does not guarantee that it will be active when its module or a required service is unavailable.

## Architecture

### Core

The Core components defined in the source include:

| Component | Role visible in the code |
|---|---|
| `Runtime` | Session and runtime-generation management, plus cleanup of tracked resources |
| `Environment` | Roblox service access and environment capability checks |
| `Logger` | Event logging |
| `Diagnostics` | System state, errors, snapshots and module diagnostics |
| `ResourceManager` / `Maid` | Resource registration and cleanup |
| `EventBus` | Event-based communication |
| `StateStore` | Shared state and subscriptions |
| `RoleInspector` | Collection of role and relationship indicators |
| `Config` | Configuration values |
| `ModuleManager` | Module registration, initialization, starting, stopping and destruction |
| `Documentation` | Internal registry of feature descriptions and information |

### UI

Two main UI components are declared:

- `UI.Feedback`: notifications and visual feedback.
- `UI.MainMenu`: menu creation, sections, navigation and interface elements.

### Module lifecycle

The manager supports the following methods when a module implements them:

```lua
Init(ctx)
Start()
Stop()
Update(dt)
Destroy()
GetStatus()
GetDiagnostics()
```

The manager distinguishes states including `UNINITIALIZED`, `INITIALIZED`, `RUNNING`, `STOPPED`, `FAULTED` and `DESTROYED`.

### Initialization and teardown

Initialization is centralized in `App.Bootstrap()`. It starts a runtime session, initializes the environment, resets shared state, prepares the UI components, registers the modules and runs their initialization.

`App.Destroy()` coordinates module shutdown, menu and feedback destruction, cleanup of tracked subscriptions and resources, and closure of the runtime session.

Cleanup is designed to be re-entrant/idempotent along the code paths provided for it. This does not mean every external side effect can necessarily be reversed.

## Conditions and limitations

The following points are directly relevant when reading the source:

- **Conditional initialization:** `App.Bootstrap()` returns `false` if a required environment component is unavailable or UI initialization fails.
- **Dependencies:** the manager receives required services and inter-module dependencies. A module may therefore fail to initialize or start when a prerequisite is unavailable.
- **Aimbot:** its shortcut and controls depend on module availability. The source provides an `UNAVAILABLE` visual state if the module is not registered.
- **MM2:** the interface logic distinguishes the MM2 environment from non-MM2 sessions and exposes a round state that may remain unknown. Specific controls therefore depend on experience detection and the observed state.
- **Synchronization:** some functions search for `RemoteEvent` instances with expected names or attributes. Their presence is not guaranteed by the client and does not prove that a compatible server-side handler exists.
- **Execution environment:** the source checks for optional functions and capabilities associated with certain execution environments. Roblox does not guarantee their availability.
- **EmotesSystem:** the source contains a `SafeLoad` mechanism that downloads and executes remote code using `game:HttpGet` and `loadstring`. Its outcome depends on network access, remote resource availability and execution capabilities.
- **Server Scan:** reports are generated from information observable by the client. The source states that the server's internal logic and actual parameter validation are not accessible from this client.
- **Runtime behavior:** the presence of a function, button or module in the file does not prove it will work in every experience or execution environment.

## Repository structure

The repository structure visible in the project is:

```text
UltimateMenu/
├── README.md
├── CHANGELOG.md
├── docs/
│   └── architecture.md
└── src/
    └── UltimateMenu.lua
```

The Lua file contains the main implementation. The other paths above are documentation files in the repository, not additional Lua modules.

## Security and authorized use

UltimateMenu is an independent project and is not an official Roblox product.

The code includes character-control and interaction features. Use and test these features only in an experience you own or in an environment for which you have explicit authorization. Do not use them to disrupt, target or disadvantage players in public experiences.

Client-side observations do not replace server-side validation. Security checks and permissions that must be authoritative need to be verified by the experience server.

---

<div align="center">

**ULTIMATE MENU**  
<sub>Documentation based on reading <code>src/UltimateMenu.lua</code>.</sub>

<sub>Descriptions reflect what the code declares or attempts to do, not a certification of runtime behavior.</sub>

</div>

---

<a id="-français"></a>

<div align="center">

# 🇫🇷 ULTIMATE MENU

**DOCUMENTATION FRANÇAISE**

</div>

<div align="center">

# ULTIMATE MENU

**CONTRÔLE DU JOUEUR · LUAU**

**UltimateMenu** est un script LuaU monofichier qui regroupe des commandes de personnage, des outils visuels et des systèmes d'interaction pour Roblox. Il comprend notamment le vol, le réglage de la vitesse, l'invisibilité, le fling, la téléportation et les interactions de type stalk/troll, ainsi que l'ESP et des fonctionnalités propres à Murder Mystery 2 : indicateurs des rôles Murderer et Sheriff, détection du gun drop et récupération automatique du gun drop. Une option de traduction de l'anglais vers le français est également disponible.

Ces fonctionnalités sont réunies dans une interface centralisée avec des raccourcis clavier, des diagnostics et un système de gestion des modules. Utilise et teste le script uniquement dans des expériences privées que tu possèdes ou dans des environnements pour lesquels tu disposes d'une autorisation explicite.

<img src="https://img.shields.io/badge/LANGUAGE-LUAU-8B5CF6?style=for-the-badge&logo=lua&logoColor=white" alt="LuaU">
<img src="https://img.shields.io/badge/SOURCE-ULTIMATEMENU.LUA-6D5BD0?style=for-the-badge" alt="Source principale">
<img src="https://img.shields.io/badge/BUILD-02a470f-5141A8?style=for-the-badge" alt="Identifiant de build">

[Présentation](#présentation) · [Interface](#interface) · [Modules enregistrés](#modules-enregistrés) · [Architecture](#architecture) · [Raccourcis déclarés](#raccourcis-déclarés-dans-le-code) · [Conditions et limites](#conditions-et-limites)

</div>

---

## Chargement avec un executor externe

Pour charger **UltimateMenu** dans une expérience Roblox, ouvre ton executor externe et exécute la commande Luau suivante :

```lua
--[[
    https://github.com/0culto-discord/UltimateMenu/blob/main/src/UltimateMenu.lua
]]

loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/UltimateMenu.lua"))()
```

Cette commande récupère le fichier `src/UltimateMenu.lua` depuis la branche `main`, puis l'exécute dans l'environnement de l'executor. Celui-ci doit prendre en charge `game:HttpGet` et `loadstring`. N'exécute le script que dans une expérience que tu possèdes ou dans un environnement pour lequel tu disposes d'une autorisation explicite.

## Présentation

**UltimateMenu** est un projet LuaU dont le point d'entrée est le fichier [`src/UltimateMenu.lua`](src/UltimateMenu.lua).

Le fichier source organise l'application en trois ensembles :

- **Core** : accès à l'environnement, runtime, diagnostics, gestion des ressources, événements, état partagé, configuration et gestion des modules.
- **UI** : système de feedback et menu principal.
- **Modules** : composants enregistrés auprès du gestionnaire central.

L'identifiant de build déclaré dans le code est `02a470f`. Il s'agit de la valeur affectée à `App.Version`, et non d'une affirmation concernant une version publiée ou une compatibilité vérifiée.

## Interface

Le menu principal enregistre six sections :

| Identifiant interne | Libellé affiché | Constructeur UI |
|---|---|---|
| `general` | Général | `buildGeneralSection` |
| `players` | Liste des joueurs | `buildPlayersSection` |
| `mm2` | MM2 | `buildMM2Section` |
| `server_scan` | Scan serveur | `buildServerScanSection` |
| `commands` | Commandes | `buildCommandsSection` |
| `chat` | Tchat | `buildChatSection` |

Le menu intègre également une gestion dynamique de la transparence, une barre de titre et une navigation entre les sections. Le comportement effectif dépend de la bonne initialisation du menu et des services disponibles dans l'environnement d'exécution.

## Modules enregistrés

`App.Bootstrap()` enregistre les 23 modules suivants :

| Module | Responsabilité indiquée par son implémentation |
|---|---|
| `CameraFOV` | Gestion du champ de vision de la caméra |
| `Invisibility` | Système d'invisibilité |
| `Aimbot` | Système de verrouillage de cible |
| `WalkSpeed` | Gestion de la vitesse de marche du personnage |
| `Noclip` | Gestion des collisions du personnage |
| `ESP` | Affichage visuel des informations prises en charge sur les joueurs et les objets |
| `Flight` | Système de déplacement aérien |
| `HeadTracking` | Suivi de l'orientation de la tête |
| `Stalk` | Déplacement guidé vers une cible |
| `ClickTeleport` | Téléportation par pointage et clic |
| `Follow` | Suivi d'un joueur |
| `Spectate` | Observation via la caméra |
| `PhysicsDiagnostics` | Diagnostics liés à la physique |
| `Fling` | Interaction physique avec un personnage |
| `PlayerList` | Liste des joueurs et vues associées |
| `Radar` | Affichage radar |
| `MM2` | Logique propre à Murder Mystery 2 |
| `CheatDetector` | Détection heuristique de signaux observables côté client |
| `ServerScan` | Collecte et présentation de diagnostics côté client |
| `Respawn` | Gestion des événements liés à la réapparition |
| `Hotkeys` | Gestion des raccourcis clavier |
| `ChatSender` | Envoi de messages via les mécanismes de chat disponibles |
| `EmotesSystem` | Interface d'émotes et d'animations |

Ce tableau décrit les responsabilités visibles dans le code. Il ne certifie pas que chaque module fonctionnera dans toutes les sessions Roblox.

### Dépendances entre modules déclarées

Le registre des modules déclare notamment les dépendances suivantes :

| Module | Dépendances déclarées |
|---|---|
| `ClickTeleport` | `Stalk` |
| `Fling` | `PhysicsDiagnostics` |
| `PlayerList` | `ClickTeleport`, `Follow`, `Stalk`, `Spectate`, `PhysicsDiagnostics`, `Fling` |
| `ServerScan` | `PhysicsDiagnostics`, `CheatDetector` |
| `Hotkeys` | `ESP`, `Noclip`, `Invisibility`, `Flight`, `Radar`, `ClickTeleport` |
| `Hotkeys` (optionnelle) | `Aimbot` |

Les autres modules ne déclarent pas de dépendance intermodule dans leurs appels à `M.Register`. Ils peuvent néanmoins nécessiter des services Roblox, comme indiqué dans le code source.

## Raccourcis déclarés dans le code

Les liaisons ci-dessous sont définies dans `Modules.Hotkeys`.

| Touche / entrée | Action associée dans le code |
|---|---|
| `F1` | Activer / désactiver l'ESP |
| `F2` | Activer / désactiver l'Aimbot, si le module est disponible |
| `F3` | Activer / désactiver le Noclip via `ContextActionService` |
| `F4` | Activer / désactiver l'invisibilité |
| `F5` | Activer / désactiver le vol |
| `F6` | Activer / désactiver le radar |
| `F7` | Activer / désactiver Click-TP |
| `F8` | Ouvrir / fermer le menu |
| Clic droit maintenu | État de maintien de l'Aimbot, si le module est disponible |
| Clic gauche maintenu | État de maintien de Click-TP |

Le code précise explicitement que la touche `G` n'est pas utilisée comme raccourci d'invisibilité. La présence d'une liaison dans le code ne garantit pas son activation si le module ou un service requis est indisponible.

## Architecture

### Core

Les composants Core définis dans le code source comprennent :

| Composant | Rôle visible dans le code |
|---|---|
| `Runtime` | Gestion des sessions et générations d'exécution, ainsi que nettoyage des ressources suivies |
| `Environment` | Accès aux services Roblox et détection des capacités de l'environnement |
| `Logger` | Journalisation des événements |
| `Diagnostics` | État du système, erreurs, instantanés et diagnostics des modules |
| `ResourceManager` / `Maid` | Enregistrement et nettoyage des ressources |
| `EventBus` | Communication par événements |
| `StateStore` | État partagé et abonnements |
| `RoleInspector` | Collecte d'indicateurs de rôles et de relations |
| `Config` | Valeurs de configuration |
| `ModuleManager` | Enregistrement, initialisation, démarrage, arrêt et destruction des modules |
| `Documentation` | Registre interne des descriptions et informations sur les fonctionnalités |

### UI

Deux composants UI principaux sont déclarés :

- `UI.Feedback` : notifications et retours visuels.
- `UI.MainMenu` : création du menu, sections, navigation et éléments d'interface.

### Cycle de vie des modules

Le gestionnaire prend en charge les méthodes suivantes lorsqu'un module les implémente :

```lua
Init(ctx)
Start()
Stop()
Update(dt)
Destroy()
GetStatus()
GetDiagnostics()
```

Le gestionnaire distingue notamment les états `UNINITIALIZED`, `INITIALIZED`, `RUNNING`, `STOPPED`, `FAULTED` et `DESTROYED`.

### Initialisation et nettoyage

L'initialisation est centralisée dans `App.Bootstrap()`. Cette fonction démarre une session runtime, initialise l'environnement, réinitialise l'état partagé, prépare les composants UI, enregistre les modules et lance leur initialisation.

`App.Destroy()` coordonne l'arrêt des modules, la destruction du menu et du système de feedback, le nettoyage des abonnements et ressources suivis, ainsi que la fermeture de la session runtime.

Le nettoyage est conçu pour être réentrant/idempotent dans les chemins prévus par le code. Cela ne signifie pas que chaque effet externe peut nécessairement être annulé.

## Conditions et limites

Les points suivants sont directement pertinents à la lecture du code :

- **Initialisation conditionnelle :** `App.Bootstrap()` renvoie `false` si un élément requis de l'environnement est indisponible ou si l'initialisation de l'interface échoue.
- **Dépendances :** le gestionnaire reçoit des services requis et des dépendances intermodules. Un module peut donc ne pas s'initialiser ou démarrer si un prérequis est indisponible.
- **Aimbot :** son raccourci et ses contrôles dépendent de la disponibilité du module. Le code prévoit un état visuel `INDISPONIBLE` si le module n'est pas enregistré.
- **MM2 :** la logique de l'interface distingue l'environnement MM2 des sessions hors MM2 et expose un état de manche qui peut rester inconnu. Les contrôles spécifiques dépendent donc de la détection de l'expérience et de l'état observé.
- **Synchronisation :** certaines fonctions recherchent des instances `RemoteEvent` portant des noms ou attributs attendus. Leur présence n'est pas garantie par le client et ne prouve pas qu'un gestionnaire côté serveur compatible existe.
- **Environnement d'exécution :** le code vérifie la présence de fonctions et capacités facultatives propres à certains environnements d'exécution. Roblox ne garantit pas leur disponibilité.
- **EmotesSystem :** le code contient un mécanisme `SafeLoad` qui télécharge et exécute du code distant avec `game:HttpGet` et `loadstring`. Le résultat dépend de l'accès réseau, de la disponibilité des ressources distantes et des capacités d'exécution.
- **Scan serveur :** les rapports sont générés à partir d'informations observables côté client. Le code précise que la logique interne du serveur et la validation réelle de ses paramètres ne sont pas accessibles depuis ce client.
- **Comportement à l'exécution :** la présence d'une fonction, d'un bouton ou d'un module dans le fichier ne prouve pas son bon fonctionnement dans toutes les expériences ou tous les environnements d'exécution.

## Organisation du dépôt

La structure visible du dépôt est la suivante :

```text
UltimateMenu/
├── README.md
├── CHANGELOG.md
├── docs/
│   └── architecture.md
└── src/
    └── UltimateMenu.lua
```

Le fichier Lua contient l'implémentation principale. Les autres chemins indiqués ci-dessus sont des fichiers de documentation du dépôt, et non des modules Lua supplémentaires.

## Sécurité et utilisation autorisée

UltimateMenu est un projet indépendant et n'est pas un produit officiel de Roblox.

Le code comprend des fonctionnalités de contrôle et d'interaction avec des personnages. Utilise et teste ces fonctionnalités uniquement dans une expérience que tu possèdes ou dans un environnement pour lequel tu disposes d'une autorisation explicite. Ne les utilise pas pour perturber, cibler ou désavantager des joueurs dans des expériences publiques.

Les observations côté client ne remplacent pas la validation côté serveur. Les contrôles de sécurité et les permissions qui doivent faire autorité doivent être vérifiés par le serveur de l'expérience.

---

<div align="center">

**ULTIMATE MENU**  
<sub>Documentation établie à partir de la lecture de <code>src/UltimateMenu.lua</code>.</sub>

<sub>Les descriptions indiquent ce que le code déclare ou tente de réaliser, et ne constituent pas une certification du comportement à l'exécution.</sub>

</div>

