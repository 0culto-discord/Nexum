<div align="center">

# PURPUROX

**A modular, single-file LuaU project for Roblox (internal identifiers kept as NEXUM for compatibility)**

<img src="https://img.shields.io/badge/LANGUAGE-LUAU-8B5CF6?style=flat-square&logo=lua&logoColor=white" alt="LuaU">
<img src="https://img.shields.io/badge/VERSION-3.16.0-5141A8?style=flat-square" alt="Version 3.16.0">
<img src="https://img.shields.io/badge/BUILD-NEXUM_3_16_0_SURVEILLANCE_V35-5141A8?style=flat-square" alt="Build 3.16.0">

</div>

PURPUROX (displayed name) is the 3.16.0 release of the single-file LuaU application whose source stays `src/NEXUM.lua`. Internal identifiers (runtime keys, instance names, build signature, diagnostic prefixes) keep the historical NEXUM name for backward compatibility: only the visible product name, notifications and UI texts changed. The README documents the source structure and declared behavior; it does not certify that every feature works in every Roblox experience or executor.

## Contents / Sommaire

- [🇬🇧 English](#-english)
  - [Overview](#overview)
  - [Installation and loading](#installation-and-loading)
  - [Interface](#interface)
  - [Architecture and modules](#architecture-and-modules)
  - [Localization, themes and All-Off](#localization-themes-and-all-off)
  - [Keyboard shortcuts](#keyboard-shortcuts)
  - [Limitations and compatibility](#limitations-and-compatibility)
  - [Security and authorized use](#security-and-authorized-use)
- [🇫🇷 Français](#-français)
  - [Présentation](#présentation)
  - [Installation et chargement](#installation-et-chargement)
  - [Interface](#interface-fr)
  - [Architecture et modules](#architecture-et-modules)
  - [Localisation, thèmes et Tout désactiver](#localisation-thèmes-et-tout-désactiver)
  - [Raccourcis clavier](#raccourcis-clavier)
  - [Limites et compatibilité](#limites-et-compatibilité)
  - [Sécurité et utilisation autorisée](#sécurité-et-utilisation-autorisée)

---

<a id="-english"></a>

# 🇬🇧 English

## Overview

| Project metadata | Value |
|---|---|
| Displayed name | PURPUROX |
| Main source | `src/NEXUM.lua` |
| Application version | `3.16.0` |
| Build signature | `NEXUM_3_16_0_SURVEILLANCE_V35` |
| Build date | 2026-12-16 |
| Language | LuaU |
| Registered modules | 24 |
| Built-in documentation sheets | 32 (FR/EN) |

## Installation and loading

The main source is [`src/NEXUM.lua`](src/NEXUM.lua). To retrieve it from the `main` branch, the executor environment must support both `game:HttpGet` and `loadstring`.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/NEXUM.lua"))()
```

Only use the script in an experience you own or where you have explicit authorization.

<a id="interface"></a>

## Interface

The menu registers seven navigation sections plus a visual separator; **Settings is pinned at the bottom**:

| Internal ID | Displayed label (FR / EN) | Role |
| --- | --- | --- |
| `general` | Général / General | General toggles, camera & FOV, movement, jump power, chat |
| `players` | Liste des joueurs / Player list | Player list, live POV preview, spy mode, KILL action |
| `chat` | Tchat / Chat | Free message, send / loop, quick messages |
| `server_scan` | Scan serveur / Server scan | Client-side diagnostics and cheat detection |
| `commands` | Documentation / Documentation | Built-in bilingual documentation center (32 sheets, search) |
| `mm2` | MM2 / MM2 | Murder Mystery 2 role ESP, GunDrop, Auto Gun pickup |
| `settings` | Paramètres / Settings (pinned) | Language, theme, All-Off, persisted preferences |

The `commands` section becomes the Documentation center: it lists the 32 documentation sheets in 7 categories (general 3, movement 5, players 7, radar_esp 5, mm2 5, hotkeys 1, settings 6) with a bilingual FR/EN search. Each sheet is rebuilt live on language or theme change.

## Architecture and modules

### Core services

| Component | Responsibility |
| --- | --- |
| `Core.Runtime` | Session/generation management and teardown of the previous instance |
| `Core.Environment` | Roblox services access and capability checks |
| `Core.Diagnostics` | Bounded logs, `SafeCall`/`SafeConnect`, snapshots |
| `Core.ResourceManager` / `Maid` | Resource tracking and cleanup |
| `Core.EventBus` / `Core.StateStore` | Events, shared reactive state, subscriptions |
| `Core.RoleInspector` | MM2 role indicators |
| `Core.Config` | Single source of configuration and initial states |
| `Core.ModuleManager` | Registration, dependency order, lifecycle, recovery |
| `Core.Documentation` | Registry of the 32 documentation sheets (FR source + EN translations) |
| `Core.Preferences` | Persisted user preferences (`purpurox_preferences.txt` when the executor allows file writes) |
| `Core.Theme` | Dark / Light palettes, live `Theme:Changed` |
| `Core.Localization` | FR→EN dictionary, `T`/`Translate`/`TranslateTo`/`SetLanguage`/`RefreshGui`, `Locale:Changed` |
| `Core.AllOff` | Global lock: snapshot, activation/deactivation, `AllOff:Changed` |
| `UI.Feedback` / `UI.MainMenu` | Sounds, notifications, menu construction, sections, theme/language refresh |

### Registered modules (24)

CameraFOV, Invisibility, Aimbot, WalkSpeed, Noclip, ESP, Flight, HeadTracking, Stalk, ClickTeleport, Follow, Spectate, PhysicsDiagnostics, Fling, PlayerList, Radar, MM2, CheatDetector, ServerScan, Respawn, Hotkeys, ChatSender, EmotesSystem and **JumpForce (beta)**.

### Key settings and limits

- **WalkSpeed**: 0–1000 (manual value, quick presets).
- **Flight**: 10–1000 speed.
- **JumpForce (beta)**: 50–500, default 50, applied through `Humanoid.JumpPower`; the original value is restored on stop. Some games impose `JumpHeight` or rewrite the property server-side.
- **MM2 defaults**: Auto Gun pickup and Click-TP are OFF at load; Auto Gun pickup is locked and greyed for the local Murderer, and Aimbot is locked outside the Gun.

<a id="localization-themes-and-all-off"></a>

## Localization, themes and All-Off

- **Language (FR/EN)**: all visible texts (menus, module descriptions, help, errors, notifications, confirmations, scan diagnostics, surveillance cards, MM2 statuses, radar labels) go through `Core.Localization`. Switching language in Settings applies immediately, without reloading the script or recreating the menu.
- **Theme**: dark (default) and light palettes, applied live and persisted.
- **All-Off**: `TOUT DÉSACTIVER` locks modules and shortcuts; only `F8` (menu) stays active while locked, mouse clicks and `F1`–`F7` are blocked. The previous state is captured and restored on reactivation; speed and language settings are preserved.
- **Preferences**: language and theme are saved through `Core.Preferences` when the executor allows file writes.

## Keyboard shortcuts

| Input | Declared action |
| --- | --- |
| `F1` | Toggle ESP |
| `F2` | Toggle Aimbot (ignored while locked, e.g. MM2 without the Gun) |
| `F3` | Toggle Noclip through `ContextActionService` |
| `F4` | Toggle Invisibility |
| `F5` | Toggle Flight |
| `F6` | Toggle Radar |
| `F7` | Toggle Click-TP |
| `F8` | Open or close the menu (always available, even when All-Off is active) |
| Right mouse (hold) | Aimbot holding state |
| Left mouse (hold) | Click-TP hold |

## Limitations and compatibility

- **Conditional startup:** `App.Bootstrap()` returns `false` when the local player / PlayerGui environment is unavailable or UI init fails.
- **Module dependencies:** missing services or failed init can prevent a module from starting.
- **No in-game runtime test here:** this release was verified with Luau compilation and offline test benches only; real in-game rendering, input and server behavior remain to be confirmed in Roblox.
- **Remote synchronization:** finding a `RemoteEvent` with an expected name does not prove a compatible server handler exists.
- **Client-side scan:** Server Scan only shows client-observable information; it cannot establish the server's private implementation.
- **Preferences:** file persistence depends on executor capabilities; otherwise choices remain session-only.
- **No universal compatibility claim.**

## Security and authorized use

PURPUROX is an independent project and is not an official Roblox product. Use it at your own risks.

---

<a id="-français"></a>

# 🇫🇷 Français

## Présentation

PURPUROX (nom affiché) est la version 3.16.0 de l’application LuaU monofichier dont la source reste `src/NEXUM.lua`. Les identifiants internes (clés runtime, noms d’instances, signature de build, préfixes de diagnostic) conservent le nom historique NEXUM pour la compatibilité : seuls le nom visible, les notifications et les textes d’interface ont changé.

| Métadonnée | Valeur |
|---|---|
| Nom affiché | PURPUROX |
| Source principale | `src/NEXUM.lua` |
| Version de l’application | `3.16.0` |
| Signature de build | `NEXUM_3_16_0_SURVEILLANCE_V35` |
| Date de build | 2026-12-16 |
| Langage | LuaU |
| Modules enregistrés | 24 |
| Fiches de documentation intégrées | 32 (FR/EN) |

## Installation et chargement

La source principale est [`src/NEXUM.lua`](src/NEXUM.lua). L’environnement de l’executor doit prendre en charge `game:HttpGet` et `loadstring`.

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/NEXUM.lua"))()
```

Utilise le script uniquement dans une expérience que tu possèdes ou pour laquelle tu disposes d’une autorisation explicite.

<a id="interface-fr"></a>

## Interface

Le menu enregistre sept sections de navigation plus un séparateur visuel ; **Paramètres est épinglé en bas** :

| ID interne | Libellé affiché (FR / EN) | Rôle |
| --- | --- | --- |
| `general` | Général / General | Modules généraux, caméra & FOV, déplacement, force de saut, chat |
| `players` | Liste des joueurs / Player list | Liste, aperçu POV en direct, mode Spy, action KILL |
| `chat` | Tchat / Chat | Message libre, envoi / boucle, messages rapides |
| `server_scan` | Scan serveur / Server scan | Diagnostics observables côté client et détection des cheats |
| `commands` | Documentation / Documentation | Centre de documentation bilingue (32 fiches, recherche) |
| `mm2` | MM2 / MM2 | ESP des rôles MM2, GunDrop, Auto Gun Récup |
| `settings` | Paramètres / Settings (épinglé) | Langue, thème, Tout désactiver, préférences enregistrées |

La section `commands` est le centre de documentation : 32 fiches réparties en 7 catégories (general 3, movement 5, players 7, radar_esp 5, mm2 5, hotkeys 1, settings 6), avec recherche bilingue FR/EN. Chaque fiche est reconstruite à chaud au changement de langue ou de thème.

## Architecture et modules

### Services Core

| Composant | Responsabilité |
| --- | --- |
| `Core.Runtime` | Sessions/générations et nettoyage de l’instance précédente |
| `Core.Environment` | Accès aux services Roblox et vérification des capacités |
| `Core.Diagnostics` | Journaux bornés, `SafeCall`/`SafeConnect`, instantanés |
| `Core.ResourceManager` / `Maid` | Suivi et nettoyage des ressources |
| `Core.EventBus` / `Core.StateStore` | Événements, état partagé réactif, abonnements |
| `Core.RoleInspector` | Indicateurs de rôles MM2 |
| `Core.Config` | Source unique de configuration et états initiaux |
| `Core.ModuleManager` | Enregistrement, ordre des dépendances, cycle de vie, récupération |
| `Core.Documentation` | Registre des 32 fiches (source FR + traductions EN) |
| `Core.Preferences` | Préférences persistées (`purpurox_preferences.txt` si l’executor autorise l’écriture) |
| `Core.Theme` | Palettes sombre / claire, `Theme:Changed` en direct |
| `Core.Localization` | Dictionnaire FR→EN, `T`/`Translate`/`TranslateTo`/`SetLanguage`/`RefreshGui`, `Locale:Changed` |
| `Core.AllOff` | Verrou global : capture, activation/désactivation, `AllOff:Changed` |
| `UI.Feedback` / `UI.MainMenu` | Sons, notifications, construction du menu, sections, rafraîchissement thème/langue |

### Modules enregistrés (24)

CameraFOV, Invisibility, Aimbot, WalkSpeed, Noclip, ESP, Flight, HeadTracking, Stalk, ClickTeleport, Follow, Spectate, PhysicsDiagnostics, Fling, PlayerList, Radar, MM2, CheatDetector, ServerScan, Respawn, Hotkeys, ChatSender, EmotesSystem et **JumpForce (bêta)**.

### Réglages et limites clés

- **Vitesse de marche** : 0–1000 (valeur manuelle, préréglages rapides).
- **Vol** : vitesse 10–1000.
- **Force de saut (bêta)** : 50–500, défaut 50, appliquée via `Humanoid.JumpPower` ; la valeur d’origine est restaurée à l’arrêt. Certains jeux imposent `JumpHeight` ou réécrivent la propriété côté serveur.
- **Défauts MM2** : Auto Gun Récup et Clic-TP sont OFF au chargement ; Auto Gun Récup est verrouillé et grisé pour le Murderer local, et l’Aimbot est verrouillé sans le Gun.

<a id="localisation-thèmes-et-tout-désactiver"></a>

## Localisation, thèmes et Tout désactiver

- **Langue (FR/EN)** : tous les textes visibles (menus, descriptions de modules, aides, erreurs, notifications, confirmations, diagnostics du scan, cartes de surveillance, statuts MM2, libellés du radar) passent par `Core.Localization`. Changer de langue dans Paramètres s’applique immédiatement, sans recharger le script ni recréer le menu.
- **Thème** : palettes sombre (défaut) et claire, appliquées à chaud et conservées.
- **Tout désactiver** : `TOUT DÉSACTIVER` verrouille modules et raccourcis ; seul `F8` (menu) reste actif pendant le verrou, les clics souris et `F1`–`F7` sont bloqués. L’état précédent est capturé puis restauré à la réactivation ; vitesse et langue sont conservées.
- **Préférences** : langue et thème sont enregistrés via `Core.Preferences` quand l’executor autorise l’écriture de fichiers.

## Raccourcis clavier

| Entrée | Action déclarée |
| --- | --- |
| `F1` | Basculer ESP |
| `F2` | Basculer Aimbot (ignoré si verrouillé, ex. MM2 sans Gun) |
| `F3` | Basculer Noclip via `ContextActionService` |
| `F4` | Basculer Invisibilité |
| `F5` | Basculer Vol |
| `F6` | Basculer Radar |
| `F7` | Basculer Clic-TP |
| `F8` | Ouvrir ou fermer le menu (toujours disponible, même avec Tout désactiver actif) |
| Clic droit maintenu | État de maintien de l’Aimbot |
| Clic gauche maintenu | Maintien Clic-TP |

## Limites et compatibilité

- **Démarrage conditionnel** : `App.Bootstrap()` renvoie `false` si l’environnement joueur local / PlayerGui est indisponible ou si l’init UI échoue.
- **Dépendances** : des services manquants ou un échec d’init peuvent empêcher un module de démarrer.
- **Pas de test en jeu ici** : cette version est vérifiée par compilation Luau et bancs hors ligne uniquement ; le rendu réel, les entrées et le comportement serveur restent à confirmer dans Roblox.
- **Synchronisation distante** : trouver un `RemoteEvent` au nom attendu ne prouve pas qu’un gestionnaire serveur compatible existe.
- **Scan serveur** : uniquement des informations observables côté client ; il ne peut pas établir l’implémentation privée du serveur.
- **Préférences** : la persistance fichier dépend des capacités de l’executor ; sinon les choix restent valables pour la session.
- **Aucune compatibilité universelle revendiquée.**

## Sécurité et utilisation autorisée

PURPUROX est un projet indépendant et n’est pas un produit officiel Roblox. Utilisation à tes risques.

---

**PURPUROX** (NEXUM) · LuaU · Version 3.16.0 · `NEXUM_3_16_0_SURVEILLANCE_V35`
