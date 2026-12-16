<div align="center">

# Purpurox

**A modular, single-file LuaU project for Roblox**

<img src="https://img.shields.io/badge/LANGUAGE-LUAU-8B5CF6?style=flat-square&logo=lua&logoColor=white" alt="LuaU">
<img src="https://img.shields.io/badge/VERSION-3.15.0-5141A8?style=flat-square" alt="Version 3.15.0">
<img src="https://img.shields.io/badge/BUILD-PURPUROX_3_15_0_SURVEILLANCE_V35-5141A8?style=flat-square" alt="Build Purpurox 3.15.0">

</div>

Purpurox is a single-file LuaU application organized around a central runtime, a UI layer and 23 registered modules. This README documents the source structure and declared behavior; it does not certify that every feature works in every Roblox experience or execution environment. The current runtime identity is Purpurox. Previous NEXUM and PlayerControl runtime identifiers are still recognized for upgrade cleanup, and `NEXUMApp` remains as a compatibility alias for `PurpuroxApp`.

## Contents / Sommaire

- [🇬🇧 English](#-english)
  - [Overview](#overview)
  - [Installation and loading](#installation-and-loading)
  - [Interface](#interface-en)
  - [Architecture and modules](#architecture-and-modules)
  - [Keyboard shortcuts](#keyboard-shortcuts)
  - [Limitations and compatibility](#limitations-and-compatibility)
  - [Security and authorized use](#security-and-authorized-use)
- [🇫🇷 Français](#-français)
  - [Présentation](#présentation)
  - [Installation et chargement](#installation-et-chargement)
  - [Interface](#interface-fr)
  - [Architecture et modules](#architecture-et-modules)
  - [Raccourcis clavier](#raccourcis-clavier)
  - [Limites et compatibilité](#limites-et-compatibilité)
  - [Sécurité et utilisation autorisée](#sécurité-et-utilisation-autorisée)

---

<a id="-english"></a>

# 🇬🇧 English

## Overview

Purpurox is a single-file LuaU application. Its entry point is `src/Purpurox.lua`. The source separates responsibilities into Core services, UI components and registered feature modules.

| Project metadata | Value |
|---|---|
| Project | Purpurox |
| Main source | `src/Purpurox.lua` |
| Application version | `3.15.0` |
| Build signature | `PURPUROX_3_15_0_SURVEILLANCE_V35` |
| Language | LuaU |
| Registered modules | 23 |

## Installation and loading

The repository's main source is [`src/Purpurox.lua`](src/Purpurox.lua). To retrieve it from the `main` branch, the executor environment must support both `game:HttpGet` and `loadstring`.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/Purpurox/refs/heads/main/src/Purpurox.lua"))()
```

The command downloads the current file from the repository's `main` branch and executes it in the executor environment. Use the script only in an experience you own or in an environment where you have explicit authorization.

<a id="interface-en"></a>

## Interface

The UI registers six navigation sections:

| Internal ID | Displayed label | Purpose |
| --- | --- | --- |
| `general` | General | General controls and settings |
| `players` | Player List | Player list and related views |
| `mm2` | MM2 | Murder Mystery 2-specific controls |
| `server_scan` | Server Scan | Client-observable diagnostic views |
| `commands` | Commands | Command and shortcut references |
| `chat` | Chat | Chat-related interface |

The menu includes section navigation, a title bar and dynamic transparency handling. Successful display depends on UI initialization and the services available in the runtime environment.

## Architecture and modules

### Core architecture

| Component | Responsibility |
| --- | --- |
| `Runtime` | Runtime session/generation management and tracked-resource cleanup. |
| `Environment` | Roblox service access and execution-capability checks. |
| `Logger` / `Diagnostics` | Event logging, errors, snapshots and module diagnostics. |
| `ResourceManager` / `Maid` | Resource registration and cleanup. |
| `EventBus` / `StateStore` | Event communication, shared state and subscriptions. |
| `RoleInspector` | Collection of role and relationship indicators. |
| `Config` | Configuration values and initial states. |
| `ModuleManager` | Module registration, dependency checks, initialization, start, stop, recovery and destruction. |
| `Documentation` | Internal feature-description registry. |

The UI layer consists of `UI.Feedback` for notifications/visual feedback and `UI.MainMenu` for menu construction, sections, navigation and interface elements.

### Registered modules

`App.Bootstrap()` registers the following 23 modules. The descriptions summarize responsibilities indicated by their source implementation, not guaranteed runtime results.

| Module | Declared responsibility |
| --- | --- |
| CameraFOV | Camera field-of-view control |
| Invisibility | Invisibility controls |
| Aimbot | Target-locking module; in MM2 it is locked without the Gun and available when the Gun is held (unchanged elsewhere) |
| WalkSpeed | Character walking-speed control |
| Noclip | Character collision control |
| ESP | Visual overlays for supported player and object information |
| Flight | Aerial movement controls |
| HeadTracking | Head-orientation tracking |
| Stalk | Guided movement toward a target |
| ClickTeleport | Point-and-click teleportation |
| Follow | Player following |
| Spectate | Camera-based observation |
| PhysicsDiagnostics | Physics diagnostics |
| Fling | Targeted character fling: launches the target, keeps the local player pinned |
| PlayerList | Player list and related controls |
| Radar | Radar display |
| MM2 | Murder Mystery 2-specific logic |
| CheatDetector | Heuristic checks based on client-observable signals |
| ServerScan | Client-side diagnostic collection and presentation |
| Respawn | Respawn-related event handling |
| Hotkeys | Keyboard shortcut handling |
| ChatSender | Message sending through available chat mechanisms |
| EmotesSystem | Emote and animation interface |

### Declared dependencies

| Module | Dependencies |
| --- | --- |
| `ClickTeleport` | `Stalk` |
| `Fling` | `PhysicsDiagnostics` |
| `PlayerList` | `ClickTeleport`, `Follow`, `Stalk`, `Spectate`, `PhysicsDiagnostics`, `Fling` |
| `ServerScan` | `PhysicsDiagnostics`, `CheatDetector` |
| `Hotkeys` (required) | `ESP`, `Noclip`, `Invisibility`, `Flight`, `Radar`, `ClickTeleport` |
| `Hotkeys` (optional) | `Aimbot` |

Other modules do not declare inter-module dependencies in their `M.Register` calls, although they may require Roblox services listed in the source.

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

The declared states are `UNINITIALIZED`, `INITIALIZED`, `RUNNING`, `STOPPED`, `FAULTED` and `DESTROYED`. Starting a stopped module re-runs initialization because its resource maid is cleaned on stop. The manager also checks dependencies and records failures; an individual module may therefore fail even if it is registered.

Application startup is handled by `App.Bootstrap()`: it begins a runtime session, initializes the environment and shared state, initializes UI, registers the modules and runs their initialization. `App.Destroy()` coordinates module shutdown, UI destruction, resource cleanup and runtime closure.

### Aimbot in Murder Mystery 2

- **Outside MM2:** the Aimbot is available and its behavior is unchanged; no camera setting is modified.
- **MM2 without the Gun:** the Aimbot is locked and unavailable. Its toggle and target-part choices are greyed out (`Disabled`/`Unavailable`), the module is forced off with no background processing, and activation attempts (button, `F2`, right-mouse hold) are ignored.
- **MM2 with the Gun:** the Aimbot becomes available and is automatically enabled on `UpperTorso` on every new Gun acquisition; while the Gun is held, a manual toggle-off is respected (no automatic re-enable until the next acquisition). Each new Gun acquisition also triggers a one-time switch to first person (zoom limits are adjusted once by event and then restored, never per frame), after which the player can zoom back out freely. Losing the Gun disables, locks and greys the Aimbot again.
- **Gun detection and resets:** the Gun is checked as a real `Tool` instance in the local player's Backpack or character, driven by inventory, death, respawn and round-change events; losing the Gun or leaving MM2 resets the state. These are local client-side effects only.

### Auto Gun Récup and Click-TP defaults (MM2)

- **Defaults at load:** Auto Gun Récup and Click-TP are always OFF when the script loads. This is enforced by configuration and initial states, module initialization, an explicit state reset, and a final guarantee in `App.Bootstrap()` after module initialization.
- **Local Murderer:** when the local player is detected as the Murderer (a real `Tool` matching `MurderTools` in their own Backpack or character only), the Auto Gun Récup button is greyed out and unusable (`Disabled`/`Unavailable`, label `AUTO GUN RÉCUP : MURDERER`), any active pick-up is cancelled, and clicks, internal activation and pick-up attempts are refused — a Murderer cannot be Sheriff.
- **Restoration:** as soon as the local player is no longer the Murderer (new round, respawn without the knife, leaving MM2), the state resets and the button returns to its normal ON/OFF behavior; a real Sheriff or innocent player keeps Auto Gun Récup usable. Role detection and effects remain local and client-side.
- **Optimized pick-up and auto-close:** the pick-up teleports immediately to the GunDrop, listens to inventory events (Backpack/character `Tool` added) to confirm recovery the moment it happens, returns immediately to the saved position, and only then closes the menu automatically. Missing or moved GunDrop, death/respawn, timeout, invalid references and cancellation restore the position cleanly, keep the menu open and leave no residual teleport. These are local client-side effects; the actual pick-up remains subject to the game server's validation.

### Radar sound (synchronized with the scanner)

- The radar emits exactly one beep per complete rotation of the scanner, triggered by the actual wrap-around of the rotating sweep angle — the same time reference as the red sweep bar, with no independent timer. If the sweep speed changes, the beep cadence follows automatically.
- Volume and pitch are fixed when the sound is created; player proximity no longer changes beep frequency, pitch or volume. Detection, display and the sound toggle are unchanged.

### Fling (the target is launched, never the local player)

- **Local body pinned, never propelled:** the local character receives no linear velocity at all. It is pinned by CFrame onto a cycling contact pose around the target (torso, legs, head, sides — always overlapping) and only carries an extreme rotation, which is what transfers energy to the target. This removes the previous cause of the local player being sent into the void.
- **Independent safety watchdog:** a separate thread watches the local body throughout the sequence; any drift or abnormal linear speed (contact reaction) is immediately cancelled and the body is put back on the strike pose. Even if the main loop errors or stalls, the local character stays on the target and then returns to its saved origin (held stable for about 1.25 s).
- **Moving targets:** the target's position is re-read every frame with velocity prediction (latency + one frame, capped); the pose cycle covers every direction. If this client actually owns the target assembly (rare; the server usually owns other players), direct velocity writes on the target provide an extra boost; otherwise the engine ignores them and the rotation/overlap contact remains the main mechanism.
- **Confirmation and clean stop:** launch is confirmed only when speed, fall below the starting altitude, or a fast horizontal move (distance with high speed) is observed on two consecutive frames, so a local non-replicated write cannot trigger a false success. On success, stop button, target leaving or target disappearance, the sequence ends, collisions are restored and the local player returns to the saved origin. A local respawn cancels without teleporting the new character to the old position.
- **Limits:** client-side only. The actual launch depends on the game server: network ownership, server authority, anchored targets, character collision groups or disabled player collisions can prevent it. No result is guaranteed and no remote is invented.

## Keyboard shortcuts

The following bindings are declared in `Modules.Hotkeys`:

| Input | Declared action |
| --- | --- |
| `F1` | Toggle ESP. |
| `F2` | Toggle Aimbot when its module is available and not locked (ignored in MM2 without the Gun). |
| `F3` | Toggle Noclip through `ContextActionService`; requires the binding to be available. |
| `F4` | Toggle Invisibility. |
| `F5` | Toggle Flight. |
| `F6` | Toggle Radar. |
| `F7` | Toggle Click-TP. The handler is explicitly processed even when the input is marked as processed. |
| `F8` | Open or close the menu. |
| Right mouse button (hold) | Set Aimbot holding state when the module and its `SetHolding` method are available and the Aimbot is not locked. |
| Left mouse button (hold) | Begin Click-TP hold when the input is not already processed. |

F3 is bound with `ContextActionService`. Other keyboard handlers and mouse hold states depend on the Hotkeys module and required services being available. The Aimbot input is conditional on the module and its relevant methods being available, and on the Aimbot not being locked (for example in MM2 without the Gun).

## Limitations and compatibility

- **Conditional startup:** `App.Bootstrap()` returns `false` when the required local player/PlayerGui environment is unavailable or UI initialization fails.
- **Module dependencies:** missing services, failed initialization or unavailable dependencies can prevent a module from starting. A registered module is not proof of successful operation.
- **Aimbot availability:** the source includes a disabled/unavailable UI state when the module is not registered, and a locked/greyed state in MM2 while the local player has no Gun. In that state the shortcut and right-mouse hold are ignored. The one-time first-person camera switch on a new Gun acquisition is a local client setting; its in-game behavior depends on the runtime environment.
- **MM2 detection:** the source contains configured game/place identifiers and round-state logic. Detection and round state depend on the observed session and may not always be conclusive.
- **Remote synchronization:** finding a `RemoteEvent` with an expected name or attribute does not prove that a compatible server-side handler exists or that the server accepts a request.
- **Executor capabilities:** optional functions and capabilities are checked conditionally. Their availability is not guaranteed by Roblox or by every executor.
- **External code loading:** `EmotesSystem` defines `SafeLoad`, which downloads remote Lua code using `game:HttpGet` and compiles/executes it with `loadstring`. This introduces network, remote-resource and execution-environment dependencies.
- **Client-side scan:** Server Scan presents client-observable information only. It cannot establish the server's private implementation, internal state or authoritative validation.
- **No universal compatibility claim:** the presence of a control or module in the source does not establish that it will work in every experience, session or executor.

## Security and authorized use

Purpurox is an independent project and is not an official Roblox product. Use it at your own risks.

---

<a id="-français"></a>

# 🇫🇷 Français

## Présentation

Purpurox est une application LuaU monofichier organisée autour d’un runtime central, d’une couche UI et de 23 modules enregistrés. Son point d’entrée est `src/Purpurox.lua`. Le code répartit les responsabilités entre les services Core, les composants UI et les modules fonctionnels enregistrés. Les anciens identifiants runtime NEXUM et PlayerControl restent reconnus pour nettoyer correctement une ancienne instance lors de la mise à niveau ; `NEXUMApp` est conservé comme alias de compatibilité de `PurpuroxApp`.

| Métadonnée | Valeur |
|---|---|
| Projet | Purpurox |
| Source principale | `src/Purpurox.lua` |
| Version de l’application | `3.15.0` |
| Signature de build | `PURPUROX_3_15_0_SURVEILLANCE_V35` |
| Langage | LuaU |
| Modules enregistrés | 23 |

## Installation et chargement

La source principale du dépôt est [`src/Purpurox.lua`](src/Purpurox.lua). Pour la récupérer depuis la branche `main`, l’environnement de l’executor doit prendre en charge `game:HttpGet` et `loadstring`.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/Purpurox/refs/heads/main/src/Purpurox.lua"))()
```

Cette commande télécharge le fichier actuel depuis la branche `main` du dépôt et l’exécute dans l’environnement de l’executor. Utilise le script uniquement dans une expérience que tu possèdes ou dans un environnement pour lequel tu disposes d’une autorisation explicite.

<a id="interface-fr"></a>

## Interface

L’interface enregistre six sections de navigation :

| ID interne | Libellé affiché | Rôle |
| --- | --- | --- |
| `general` | Général | Commandes générales et paramètres |
| `players` | Liste des joueurs | Liste des joueurs et vues associées |
| `mm2` | MM2 | Commandes propres à Murder Mystery 2 |
| `server_scan` | Scan serveur | Vues de diagnostics observables côté client |
| `commands` | Commandes | Références des commandes et raccourcis |
| `chat` | Tchat | Interface liée au tchat |

Le menu comprend une navigation entre sections, une barre de titre et une gestion dynamique de la transparence. Son affichage effectif dépend de la réussite de l’initialisation UI et des services disponibles dans l’environnement d’exécution.

## Architecture et modules

### Architecture Core

| Composant | Responsabilité |
| --- | --- |
| `Runtime` | Gestion des sessions/générations d’exécution et nettoyage des ressources suivies. |
| `Environment` | Accès aux services Roblox et vérification des capacités d’exécution. |
| `Logger` / `Diagnostics` | Journalisation des événements, erreurs, instantanés et diagnostics des modules. |
| `ResourceManager` / `Maid` | Enregistrement et nettoyage des ressources. |
| `EventBus` / `StateStore` | Communication par événements, état partagé et abonnements. |
| `RoleInspector` | Collecte d’indicateurs de rôles et de relations. |
| `Config` | Valeurs de configuration et états initiaux. |
| `ModuleManager` | Enregistrement, vérification des dépendances, initialisation, démarrage, arrêt, récupération et destruction des modules. |
| `Documentation` | Registre interne des descriptions des fonctionnalités. |

La couche UI comprend `UI.Feedback` pour les notifications/retours visuels et `UI.MainMenu` pour la construction du menu, ses sections, sa navigation et ses éléments d’interface.

### Modules enregistrés

`App.Bootstrap()` enregistre les 23 modules suivants. Les descriptions résument les responsabilités indiquées par le code source et ne garantissent pas leur résultat à l’exécution.

| Module | Responsabilité déclarée |
| --- | --- |
| CameraFOV | Réglage du champ de vision de la caméra |
| Invisibility | Commandes d’invisibilité |
| Aimbot | Module de verrouillage de cible ; en MM2 verrouillé sans Gun, disponible avec le Gun (inchangé ailleurs) |
| WalkSpeed | Réglage de la vitesse de marche du personnage |
| Noclip | Gestion des collisions du personnage |
| ESP | Surcouches visuelles pour les informations prises en charge sur les joueurs et objets |
| Flight | Commandes de déplacement aérien |
| HeadTracking | Suivi de l’orientation de la tête |
| Stalk | Déplacement guidé vers une cible |
| ClickTeleport | Téléportation par pointage et clic |
| Follow | Suivi d’un joueur |
| Spectate | Observation par caméra |
| PhysicsDiagnostics | Diagnostics liés à la physique |
| Fling | Fling ciblé : envoie la cible, garde le joueur local épinglé |
| PlayerList | Liste des joueurs et commandes associées |
| Radar | Affichage radar |
| MM2 | Logique propre à Murder Mystery 2 |
| CheatDetector | Contrôles heuristiques fondés sur des signaux observables côté client |
| ServerScan | Collecte et présentation de diagnostics côté client |
| Respawn | Gestion des événements de réapparition |
| Hotkeys | Gestion des raccourcis clavier |
| ChatSender | Envoi de messages via les mécanismes de chat disponibles |
| EmotesSystem | Interface des émotes et animations |

### Dépendances déclarées

| Module | Dépendances |
| --- | --- |
| `ClickTeleport` | `Stalk` |
| `Fling` | `PhysicsDiagnostics` |
| `PlayerList` | `ClickTeleport`, `Follow`, `Stalk`, `Spectate`, `PhysicsDiagnostics`, `Fling` |
| `ServerScan` | `PhysicsDiagnostics`, `CheatDetector` |
| `Hotkeys` (obligatoires) | `ESP`, `Noclip`, `Invisibility`, `Flight`, `Radar`, `ClickTeleport` |
| `Hotkeys` (optionnelle) | `Aimbot` |

Les autres modules ne déclarent pas de dépendance intermodule dans leurs appels à `M.Register`, mais peuvent nécessiter des services Roblox précisés dans le code source.

### Cycle de vie des modules

Le gestionnaire prend en charge les méthodes suivantes lorsqu’un module les implémente :

```lua
Init(ctx)
Start()
Stop()
Update(dt)
Destroy()
GetStatus()
GetDiagnostics()
```

Les états déclarés sont `UNINITIALIZED`, `INITIALIZED`, `RUNNING`, `STOPPED`, `FAULTED` et `DESTROYED`. Le démarrage d’un module arrêté relance son initialisation, car son maid de ressources est nettoyé à l’arrêt. Le gestionnaire vérifie également les dépendances et enregistre les échecs : l’enregistrement d’un module ne garantit donc pas son démarrage.

Le démarrage de l’application est géré par `App.Bootstrap()` : la fonction ouvre une session runtime, initialise l’environnement et l’état partagé, initialise l’interface, enregistre les modules et lance leur initialisation. `App.Destroy()` coordonne l’arrêt des modules, la destruction de l’interface, le nettoyage des ressources et la fermeture du runtime.

### Aimbot dans Murder Mystery 2

- **Hors MM2 :** l’Aimbot est disponible et son comportement est inchangé ; aucun réglage de caméra n’est modifié.
- **MM2 sans Gun :** l’Aimbot est verrouillé et indisponible. Son bouton et ses choix de zone sont grisés (`Disabled`/`Unavailable`), le module est forcé sur OFF sans traitement en arrière-plan, et toute tentative d’activation (bouton, `F2`, maintien du clic droit) est ignorée.
- **MM2 avec le Gun :** l’Aimbot devient disponible et est activé automatiquement sur `UpperTorso` à chaque nouvelle acquisition du Gun ; tant que le Gun est possédé, une désactivation manuelle est respectée (aucune réactivation automatique avant l’acquisition suivante). Chaque nouvelle acquisition déclenche aussi une bascule unique en première personne (limites de zoom ajustées une fois par événement puis restaurées, jamais à chaque frame), après quoi le joueur peut re-zoomer librement. La perte du Gun désactive, verrouille et grise à nouveau l’Aimbot.
- **Détection du Gun et remises à zéro :** le Gun est vérifié comme une vraie instance `Tool` dans le Backpack ou le personnage du joueur local, pilotée par les événements d’inventaire, de mort, de réapparition et de changement de manche ; la perte du Gun ou la sortie de MM2 réinitialise l’état. Ces effets restent locaux côté client.

### Auto Gun Récup et Clic-TP dans Murder Mystery 2

- **Défauts au chargement :** Auto Gun Récup et Clic-TP sont toujours OFF au chargement du script. C’est garanti par la configuration et les états initiaux, l’initialisation des modules, une réinitialisation explicite et une garantie finale dans `App.Bootstrap()` après l’initialisation des modules.
- **Murderer local :** quand le joueur local est détecté comme Murderer (vraie instance `Tool` correspondant à `MurderTools` dans son propre Backpack ou son personnage uniquement), le bouton Auto Gun Récup est grisé et inutilisable (`Disabled`/`Unavailable`, libellé `AUTO GUN RÉCUP : MURDERER`), toute récupération active est annulée, et les clics, l’activation interne et les tentatives de récupération sont refusés — un Murderer ne peut pas être Sheriff.
- **Restauration :** dès que le joueur local n’est plus Murderer (nouvelle manche, réapparition sans le couteau, sortie de MM2), l’état est réinitialisé et le bouton retrouve son comportement normal ON/OFF ; un vrai Sheriff ou un innocent garde Auto Gun Récup utilisable. La détection du rôle et les effets restent locaux côté client.
- **Récupération optimisée et fermeture automatique :** la récupération se téléporte immédiatement sur le GunDrop, écoute les événements d’inventaire (ajout d’un `Tool` dans le Backpack ou le personnage) pour confirmer la récupération dès qu’elle se produit, revient immédiatement à la position sauvegardée, puis seulement ferme le menu automatiquement. GunDrop absent ou déplacé, mort/réapparition, délai dépassé, références invalides et annulation restaurent proprement la position, laissent le menu ouvert et ne laissent aucune téléportation résiduelle. Ces effets sont locaux côté client ; la récupération réelle reste soumise à la validation du serveur du jeu.

### Son du radar (synchronisé avec le scanner)

- Le radar émet exactement un bip par rotation complète du scanner, déclenché par le rebouclage réel de l’angle du faisceau rotatif — même référence temporelle que la barre rouge, sans minuterie indépendante. Si la vitesse de balayage change, la cadence des bips suit automatiquement.
- Le volume et la hauteur du son sont fixes à la création du son ; la proximité des joueurs ne modifie plus la fréquence, la hauteur ni le volume des bips. La détection, l’affichage et le bouton de son sont inchangés.

### Fling (la cible est envoyée, jamais le joueur local)

- **Corps local épinglé, jamais propulsé :** le personnage local ne reçoit aucune vitesse linéaire. Il est épinglé par CFrame sur une pose de frappe cyclique autour de la cible (torse, jambes, tête, côtés — toujours en chevauchement) et ne porte qu’une rotation extrême, qui est ce qui transfère l’énergie à la cible. C’est ce qui supprime la cause précédente du joueur local envoyé dans le vide.
- **Filet de sécurité indépendant :** un thread séparé surveille le corps local pendant toute la séquence ; toute dérive ou vitesse linéaire anormale (réaction de contact) est immédiatement annulée et le corps est replacé sur la pose de frappe. Même si la boucle principale rencontre une erreur ou un ralentissement, le personnage local reste sur la cible puis revient à son origine sauvegardée (maintenue stable environ 1,25 s).
- **Cibles en mouvement :** la position de la cible est relue à chaque frame avec une avance prédictive (latence + une frame, plafonnée) ; le cycle de poses balaie toutes les directions. Si ce client possède réellement l’assemblage de la cible (rare ; le serveur possède en général les autres joueurs), des écritures directes de vitesse sur la cible apportent un bonus ; sinon le moteur les ignore et le contact rotation/chevauchement reste le mécanisme principal.
- **Confirmation et arrêt propre :** l’envol n’est confirmé que si la vitesse, une chute sous l’altitude de départ ou un éloignement horizontal rapide (distance avec vitesse élevée) sont observés sur deux frames consécutives, afin qu’une écriture locale non répliquée ne déclenche pas un faux succès. Sur succès, nouvel appui, départ de la cible ou disparition de sa cible, la séquence s’arrête, les collisions sont restaurées et le joueur local revient à l’origine sauvegardée. Un respawn local annule sans téléporter le nouveau personnage vers l’ancienne position.
- **Limites :** côté client uniquement. L’envoi réel dépend du serveur du jeu : propriété réseau, autorité serveur, cibles ancrées, groupes de collision des personnages ou collisions entre joueurs désactivées peuvent l’empêcher. Aucun résultat n’est garanti et aucun remote n’est inventé.

## Raccourcis clavier

Les liaisons suivantes sont déclarées dans `Modules.Hotkeys` :

| Entrée | Action déclarée |
| --- | --- |
| `F1` | Activer/désactiver l’ESP. |
| `F2` | Activer/désactiver l’Aimbot si son module est disponible et non verrouillé (ignoré en MM2 sans Gun). |
| `F3` | Activer/désactiver le Noclip via `ContextActionService` ; dépend de la disponibilité de la liaison. |
| `F4` | Activer/désactiver l’invisibilité. |
| `F5` | Activer/désactiver le vol. |
| `F6` | Activer/désactiver le radar. |
| `F7` | Activer/désactiver Click-TP. Le gestionnaire traite explicitement cette touche même lorsque l’entrée est marquée comme déjà traitée. |
| `F8` | Ouvrir ou fermer le menu. |
| Clic droit (maintenu) | Définir l’état de maintien de l’Aimbot lorsque le module et sa méthode `SetHolding` sont disponibles et que l’Aimbot n’est pas verrouillé. |
| Clic gauche (maintenu) | Démarrer le maintien de Click-TP lorsque l’entrée n’est pas déjà traitée. |

F3 est lié via `ContextActionService`. Les autres gestionnaires clavier et états de maintien de la souris dépendent de la disponibilité du module Hotkeys et des services requis. Les entrées Aimbot sont conditionnées par la disponibilité du module et de ses méthodes correspondantes, ainsi que par le fait que l’Aimbot ne soit pas verrouillé (par exemple en MM2 sans le Gun).

## Limites et compatibilité

- **Démarrage conditionnel :** `App.Bootstrap()` renvoie `false` lorsque l’environnement requis `LocalPlayer/PlayerGui` est indisponible ou que l’initialisation de l’interface échoue.
- **Dépendances des modules :** un service manquant, un échec d’initialisation ou une dépendance indisponible peut empêcher un module de démarrer. L’enregistrement d’un module ne prouve pas qu’il fonctionne.
- **Disponibilité de l’Aimbot :** le code prévoit un état UI désactivé/indisponible lorsque le module n’est pas enregistré, et un état verrouillé/grisé en MM2 tant que le joueur local n’a pas le Gun. Dans cet état, le raccourci et le maintien du clic droit sont ignorés. La bascule unique en première personne lors d’une nouvelle acquisition du Gun est un réglage local de caméra ; son effet en jeu dépend de l’environnement d’exécution.
- **Détection MM2 :** le code contient des identifiants de jeux/places configurés et une logique d’état de manche. La détection et cet état dépendent de la session observée et peuvent rester incertains.
- **Synchronisation distante :** trouver un `RemoteEvent` portant un nom ou un attribut attendu ne prouve pas qu’un gestionnaire serveur compatible existe ni que le serveur accepte une requête.
- **Capacités de l’executor :** certaines fonctions et capacités facultatives sont vérifiées de manière conditionnelle. Roblox et les executors ne garantissent pas leur disponibilité.
- **Chargement de code externe :** `EmotesSystem` définit `SafeLoad`, qui télécharge du code Lua distant avec `game:HttpGet`, puis le compile/l’exécute avec `loadstring`. Son fonctionnement dépend donc du réseau, de la disponibilité de la ressource distante et de l’environnement d’exécution.
- **Scan côté client :** Server Scan ne présente que des informations observables côté client. Il ne permet pas d’établir l’implémentation privée, l’état interne ou la validation faisant autorité côté serveur.
- **Aucune compatibilité universelle garantie :** la présence d’un contrôle ou d’un module dans le code ne démontre pas son fonctionnement dans chaque expérience, session ou executor.

## Sécurité et utilisation autorisée

Purpurox est un projet indépendant et n’est pas un produit officiel de Roblox. Son utilisation se fait à vos propres risques.

---

<div align="center">

**Purpurox** · LuaU · Version 3.15.0

</div>
