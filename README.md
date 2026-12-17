<div align="center">

# Purpurox

**Application LuaU monofichier pour Roblox — architecture modulaire, thèmes centralisés, documentation intégrée.**

<img src="https://img.shields.io/badge/LANGAGE-LuaU-8B5CF6?style=flat-square&logo=lua&logoColor=white" alt="LuaU">
<img src="https://img.shields.io/badge/VERSION-3.18.0-5141A8?style=flat-square" alt="Version 3.18.0">
<img src="https://img.shields.io/badge/BUILD-PURPUROX__3__18__0__SURVEILLANCE__V37-5141A8?style=flat-square" alt="Build PURPUROX_3_18_0_SURVEILLANCE_V37">
<img src="https://img.shields.io/badge/MODULES-24-6D4AE0?style=flat-square" alt="24 modules">

[Français](#fr) · [English](#en)

</div>

---

<table>
<tr><th align="left">Sommaire — Français</th><th align="left">Contents — English</th></tr>
<tr><td>

1. [Présentation](#fr-presentation)
2. [Objectif](#fr-objectif)
3. [Fonctionnalités principales](#fr-fonctionnalites)
4. [Organisation des modules](#fr-modules)
5. [Architecture](#fr-architecture)
6. [Particularités techniques](#fr-technique)
7. [Compatibilité et prérequis](#fr-compatibilite)
8. [Installation et utilisation](#fr-installation)
9. [Configuration et personnalisation](#fr-configuration)
10. [Sécurité et limitations](#fr-limites)
11. [Versions](#fr-versions)
12. [Historique des modifications](#fr-historique)
13. [Informations complémentaires](#fr-infos)

</td><td>

1. [Overview](#en-overview)
2. [Purpose](#en-purpose)
3. [Key features](#en-features)
4. [Module organisation](#en-modules)
5. [Architecture](#en-architecture)
6. [Technical details](#en-technical)
7. [Compatibility and requirements](#en-compatibility)
8. [Installation and usage](#en-installation)
9. [Configuration and customization](#en-configuration)
10. [Security and limitations](#en-limitations)
11. [Versions](#en-versions)
12. [Changelog](#en-changelog)
13. [Further information](#en-more)

</td></tr>
</table>

---

<a id="fr"></a>

## Français

<a id="fr-presentation"></a>

### Présentation

Purpurox est une application LuaU monofichier pour Roblox : un panneau de contrôle unique (1080 × 720) qui réunit 24 modules autonomes, un centre de documentation bilingue intégré et deux thèmes complets. La modularité est portée par des services et des registres internes, de sorte que l'ensemble se charge en un seul fichier, [`src/PURPUROX.lua`](src/PURPUROX.lua), sans aucune dépendance externe.

| Métadonnée | Valeur |
| --- | --- |
| Nom | Purpurox |
| Source principale | [`src/PURPUROX.lua`](src/PURPUROX.lua) (~36 000 lignes) |
| Version | `3.18.0` |
| Signature de build | `PURPUROX_3_18_0_SURVEILLANCE_V37` |
| Date de build | 2026-12-16 |
| Langage | LuaU (Roblox) |
| Modules enregistrés | 24 |
| Sections du menu | 7 + séparateur visuel (Paramètres épinglé en bas) |
| Documentation intégrée | 33 fiches FR/EN, 7 catégories |
| Atelier compagnon | [`src/FlingPhysicsLab.lua`](src/FlingPhysicsLab.lua) |

<a id="fr-objectif"></a>

### Objectif

Purpurox rassemble des outils client dans un ensemble cohérent, prévisible et lisible, au format le plus simple à charger et à maintenir : un fichier unique, exécuté dans un executor.

- **Autonomie** — aucun `require`, aucune bibliothèque externe. La structure modulaire repose sur des namespaces, des registres et des services internes plutôt que sur des fichiers séparés.
- **État maîtrisé** — configuration centralisée, cycle de vie explicite des modules, nettoyage systématique des ressources à l'arrêt ou au rechargement, reprise propre d'une instance précédente.
- **Cohérence** — deux thèmes complets et une interface bilingue FR/EN appliqués à chaud, sans reconstruire le menu ni recharger le script.
- **Transparence** — chaque module déclare ses services requis, ses dépendances et ses limites. Ce qui n'est pas garanti est écrit tel quel, dans ce README comme dans la documentation intégrée.

Purpurox ne suppose aucun protocole serveur : les actions restent locales ou strictement déclarées.

<a id="fr-fonctionnalites"></a>

### Fonctionnalités principales

| Domaine | Ce que propose Purpurox |
| --- | --- |
| Modules | 24 modules enregistrés, répartis en 7 sections de navigation ; activation indépendante, dépendances déclarées, récupération possible d'un module en échec. |
| Documentation | Centre de documentation intégré : 33 fiches en 7 catégories, recherche FR/EN, champs détaillés (utilité, emplacement, conditions, paramètres clés, limites), reconstruction à chaud au changement de langue ou de thème ; clic droit sur un élément documenté (carte, bouton, champ, y compris MM2) → fiche correspondante affichée seule avec retour vers la section d'origine. |
| Thèmes | Palettes sombre (défaut) et claire définies dans `Core.Config.UI.Palettes` (49 rôles chacune), copiées dans la table partagée `UI.Colors` ; bascule à chaud et préférence persistée. |
| ESP | Palette dédiée et fixe — blanc pour le contour et le texte, rose-rouge pour le remplissage — hors des palettes de thème : une bascule sombre ↔ clair ne la retinte jamais. |
| Langues | Interface FR/EN complète (839 entrées et des règles de substitution pour les textes formatés) ; changement immédiat, sans rechargement. |
| Tout désactiver | Verrou global : instantané de l'état actif, arrêt de tous les modules, blocage des contrôles et des raccourcis, restauration exacte à la réactivation (`F8` reste disponible). |
| Préférences | Langue et thème enregistrés dans `purpurox_preferences.txt` lorsque l'executor autorise l'écriture de fichiers ; sinon conservés pour la session. |
| Diagnostics | Journaux bornés, `App.GetDiagnostics()`, handle global `PURPUROXApp`, isolation des modules en échec. |
| Vérification | 11 bancs hors ligne (810 vérifications) exécutés avec Luau CLI, en complément de la compilation du source. |

<a id="fr-modules"></a>

### Organisation des modules

Les 24 modules sont enregistrés auprès de `Core.ModuleManager` avec leurs services requis, leurs dépendances et leur état initial. Chaque fiche du centre de documentation intégré (section Documentation) précise l'utilité, l'emplacement, l'activation, les conditions et les limites ; les éléments ci-dessous en donnent l'essentiel.

**Caméra & visée**

- **`CameraFOV`** — règle le champ de vision entre 40° et 120° (défaut 70°) et le maintient à chaque image, en dernier dans l'ordre de rendu (`RenderPriority.Last`).
- **`Aimbot`** — suit la tête ou le torse supérieur de la cible la plus proche du curseur tant que le clic droit est maintenu. Ignoré lorsque Tout désactiver est actif ; verrouillé en MM2 sans Gun.
- **`HeadTracking`** — oriente uniquement le `Motor6D` Neck vers la caméra (R6 et R15), avec limites anatomiques et transitions douces ; synchronisation serveur optionnelle.

**Déplacement**

- **`WalkSpeed`** — vitesse de marche de 0 à 1000 (défaut 16) par curseur, saisie directe ou préréglages ; la valeur du menu est la référence permanente (état `walkSpeed`, jamais relue depuis `getgenv`), maintenue au sol et après chaque réapparition. Le vol ne la modifie jamais : elle est réaffirmée immédiatement à sa sortie. « Tout désactiver » suspend son application puis la restaure sans l'effacer.
- **`Flight`** — vol R15 orienté caméra (`LinearVelocity`, `AlignOrientation`), vitesse 10 à 1000 (défaut 50), animations Hover/Movement et roulis latéral proportionnel au strafe. Ne touche jamais à `WalkSpeed` : à l'arrêt du vol (sortie de `PlatformStand`/`GettingUp`), il demande seulement à `WalkSpeed` de réaffirmer sa valeur de référence.
- **`Noclip`** — désactive les collisions du personnage à chaque pas physique (`Stepped`), avec un contour phasé discret.
- **`JumpForce`** — module toujours actif (même principe que `WalkSpeed`, sans bouton d'activation ni « Appliquer ») : applique `Humanoid.JumpPower` entre 50 et 500 dès qu'une valeur change (curseur, champ, préréglage) et la maintient après chaque réapparition. Préréglages 100 % numériques : la valeur normale détectée sur le `Humanoid` local (`JumpPower` au chargement, repli 50) puis 75, 100, 150, 250. `Tout désactiver` le suspend et restaure la valeur d'origine, puis le relance automatiquement. Limite : les jeux qui imposent `JumpHeight` ou réécrivent la propriété côté serveur.
- **`ClickTeleport`** — clic gauche maintenu 0,5 s : anneau de charge, trajectoire, téléportation au point visé. Désactivé au chargement.
- **`Stalk`** — trace un chemin pointillé 3D vers la cible et guide le personnage avec `MoveTo` (ou la caméra si le personnage est invisible).

**Perception**

- **`ESP`** — `Highlight` AlwaysOnTop et `BillboardGui` (nom, distance en studs, points de vie). Palette fixe blanc + rose-rouge ; les rôles MM2, Admin/Mod, les amis et la cible verrouillée ont leurs propres couleurs.
- **`Radar`** — mini-carte circulaire 348 × 348, portée 30 à 350 studs (défaut 130), marqueurs bornés au disque, regroupement visuel, alertes de proximité ; les couleurs suivent le thème actif.

**Joueurs**

- **`PlayerList`** — recherche instantanée, aperçus POV en direct, priorité aux rôles vérifiés et aux amis ; une seule sélection active à la fois.
- **`Spectate`** — active le véritable mode Spy sur le joueur ciblé (double-clic sur un aperçu POV), indépendamment des autres modules.
- **`Follow`** — maintient le personnage local derrière le joueur sélectionné à chaque image (`RenderStepped`).
- **`Invisibility`** — applique la transparence des pièces et décals avec une impulsion initiale non bloquante et un décalage vertical contrôlé.

**MM2**

- **`MM2`** — détecte le jeu (GameId, PlaceId, structure), colore Murderer, Sheriff et GunDrop dans l'ESP et verrouille la section hors MM2. Auto Gun Récup suspend l'invisibilité, récupère l'arme puis restaure la position.
- **`Fling`** — corps local non ancré téléporté au contact de la cible (toute distance) avec rotation extrême du `HumanoidRootPart` local (contrainte `AngularVelocity`) pour envoyer la cible dans le vide, puis retour à l'origine.

**Diagnostic & session**

- **`PhysicsDiagnostics`** — observe les services, contraintes et comportements du moteur physique utiles aux autres modules.
- **`CheatDetector`** — surveille en temps réel des anomalies observables et calcule un score de confiance avec historique.
- **`ServerScan`** — tableau de bord (capacités FilteringEnabled, sécurité, télémétrie) fondé uniquement sur ce qui est observable côté client.
- **`Respawn`** — surveille les réapparitions du personnage, réinitialise les touches maintenues, réémet `Character:Added` et réapplique la vitesse de marche.

**Interaction**

- **`Hotkeys`** — raccourcis F1–F8 et maintien souris ; F3 passe par `ContextActionService` ; F8 reste actif sous Tout désactiver.
- **`ChatSender`** — message libre, envoi unique ou en boucle, messages rapides ; 200 caractères maximum ; s'appuie sur le chat officiel de l'expérience.
- **`EmotesSystem`** — moteur silencieux pilotant la roue Roblox (`EmotesWheel`) : catalogue paginé, favoris, recherche, thèmes de roue, éditeur de HUD ; exposé par une API publique (`PlayEmoteById`, `ToggleFavoriteItem`, `GetCurrentPageItems`, `GetThemeNames`, `GetState`, …).

<a id="fr-architecture"></a>

### Architecture

Le code est organisé en trois couches — `Core` (services), `UI` (interface) et `Modules` (fonctionnalités) — reliées par des registres et par un contexte unique remis à chaque module à son initialisation.

#### Services Core

| Composant | Responsabilité |
| --- | --- |
| `App` | identité de build (`Version`, `BuildSignature`, `BuildDate`, `RuntimeKey`), `Bootstrap`, `Destroy` |
| `Core.Runtime` | sessions et générations, démontage de l'instance précédente, nettoyage des orphelins |
| `Core.Environment` | accès aux services Roblox et vérification des capacités |
| `Core.Config` | source unique de configuration, de validation et des états initiaux |
| `Core.Diagnostics` | journaux bornés, `SafeCall`/`SafeConnect`, instantanés |
| `Core.ResourceManager` | `Maid` par propriétaire (module, interface, application) |
| `Core.EventBus` | événements, anti-doublon, désabonnement par module |
| `Core.StateStore` | état réactif partagé |
| `Core.RoleInspector` | inspection des rôles MM2 |
| `Core.ModuleManager` | enregistrement, ordre des dépendances, cycle de vie, récupération |
| `Core.Preferences` | préférences persistées (`purpurox_preferences.txt`) |
| `Core.Theme` | palettes centralisées, application à chaud, événement `Theme:Changed` |
| `Core.Localization` | dictionnaire FR→EN, `T`/`Translate`/`TranslateTo`/`SetLanguage`/`RefreshGui`, événement `Locale:Changed` |
| `Core.AllOff` | verrou global Tout désactiver : instantané, activation, restauration |
| `Core.Documentation` | registre des 33 fiches bilingues |
| `UI.Feedback` / `UI.MainMenu` | sons, notifications, construction du menu, rafraîchissement thème/langue |

`App.Bootstrap()` enchaîne : Runtime → Environnement → validation de la configuration → services → interface → enregistrement des 24 modules → `InitAll`.

#### Contrat d'un module

```lua
local MonModule = (function()
    local Mod = {}
    local ctx = nil                  -- contexte fourni par Init

    function Mod.Init(context)        -- reçoit les services Core
        ctx = context
        return true
    end
    function Mod.Start() return true end
    function Mod.Stop() end
    function Mod.Destroy() end
    function Mod.GetStatus() return {} end
    function Mod.GetDiagnostics() return {} end

    return Mod
end)()
Modules.MonModule = MonModule
```

`Stop()` et `Destroy()` sont idempotents. Toute connexion ou instance créée est confiée au `Maid` du module ; un module n'accède jamais aux internes d'un autre et passe par `ctx.GetModule`, `ctx.Bus` ou `ctx.State`. `docs/architecture.md` détaille le guide d'extension.

<a id="fr-technique"></a>

### Particularités techniques

#### Thèmes centralisés

`Core.Config.UI.Palettes` est la seule source des couleurs d'interface : elle contient la palette `dark` (défaut) et la palette `light`. `Core.Theme` en clone le contenu à l'initialisation — via `Color3.new`, les composantes `Color3` étant normalisées entre 0 et 1 — puis recopie la palette active dans `Core.Config.UI.Colors`. Les composants continuent de lire `C.<ROLE>` sans changement.

- Un rôle absent d'une palette est repris de la palette sombre de référence ; une palette ou une valeur invalide fait retomber le thème sur le sombre.
- La table de correspondance utilisée pour retinter l'existant est construite depuis les rôles présents dans les palettes : un rôle ajouté est pris en compte sans modifier les composants.
- API : `Theme.Get`, `Theme.GetPalette`, `Theme.GetAvailable`, `Theme.IsValidName`, `Theme.Apply`, `Theme.Toggle`, `Theme.Init`.

#### ESP à palette fixe

Les couleurs des ESP ne dépendent pas du thème. Elles sont déclarées dans `Core.Config.ESP.Colors` et lues directement par le module `ESP` ; la fonction de retint des thèmes ignore explicitement `LocalESPContainer`, `LocalESPHighlight`, `LocalESPNameTag`, `LocalGunDropESP` ainsi que tout porteur de l'attribut `PC_ThemeExempt`. Une bascule sombre ↔ clair ne modifie donc jamais un ESP, y compris lors de la restauration par Tout désactiver.

#### Localisation

Le dictionnaire de `Core.Localization` associe à chaque texte source français sa traduction anglaise ; les textes dynamiques passent par des gabarits ou des motifs. Au changement de langue, `RefreshGui` réapplique les traductions au menu et au radar sans recréer les instances. Les journaux internes de diagnostic restent en français : ils ne sont pas affichés dans l'interface.

#### Tout désactiver

`Core.AllOff` capture un instantané exact des modules et options actifs, arrête les modules, grise les contrôles et bloque les raccourcis. `F8` est traité avant le verrouillage et reste donc toujours disponible ; `F1`–`F7` et les maintiens souris sont ignorés. À la réactivation, l'instantané est restauré ; vitesse et langue sont conservées.

#### Cycle de vie et diagnostics

`Core.Runtime` identifie la session courante, démonte proprement toute instance précédente et nettoie les instances orphelines. Un module en échec passe en `FAULTED`, libère ses ressources via son `Maid` et peut être relancé par `App.RecoverModule(nom)`. `App.GetDiagnostics()` agrège l'état des modules, l'`EventBus`, les ressources, l'état, les raccourcis, les instances et la session.

Tous les identifiants écrits portent le nom Purpurox : clé runtime `__PURPUROX_RUNTIME_V4`, handle global `PURPUROXApp`, attribut `PC_ScriptTag="PURPUROX"`, noms d'instances et de remotes, noms de RenderStep, journaux `[PURPUROX]`. Les marqueurs des versions antérieures sont acceptés en lecture seule le temps du nettoyage, puis remplacés par les nouveaux.

#### Outils de vérification

Chaque banc est un script autonome (`tools/test-*.sh`) qui charge le source réel, l'exécute avec des API Roblox simulées et vérifie des comportements précis.

| Banc | Objet | Vérifications |
| --- | --- | --- |
| `test-theme` | palettes, repli sombre, ajout de palette, ESP fixe | 133 |
| `test-walkspeed-flight` | interaction Vol / Vitesse de marche : vitesse au sol, cycles vol on/off, modification en vol, Tout désactiver, respawn, source de vérité, filet de sécurité | 37 |
| `test-purpurox` | documentation, localisation, identité, version, séparation Vol / WalkSpeed | 219 |
| `test-flinglab-static` | atelier Fling : noyau, gardes, bornes | 112 |
| `test-fling3` | Fling ciblé (contact en rotation, non ancré, toute distance) et interface associée | 83 |
| `test-fling-contact` | Fling comportemental : cible à 39,2 puis 200 studs, contrainte `AngularVelocity`, non-ancrage, origine restaurée, arrêt, aucune écriture cible | 43 |
| `test-mm2autoaim` | MM2 et Aimbot | 58 |
| `test-hover` | surbrillance unifiée sans changement de taille | 53 |
| `test-emotes` | API du moteur d'emotes | 30 |
| `test-radar` | structure et logique du radar | 24 |
| `test-refonte` | services Core et interface | 18 |

La compilation des sources s'ajoute à ces bancs (`luau-compile src/PURPUROX.lua`, `luau-compile src/FlingPhysicsLab.lua`). Aucun banc ne remplace une vérification en jeu.

<a id="fr-compatibilite"></a>

### Compatibilité et prérequis

- **Environnement** — Roblox ; un executor capable d'exécuter du LuaU et de fournir `loadstring`, `game:HttpGet`, `Players`, `PlayerGui` et `RunService`. Chaque module déclare les services dont il a besoin.
- **Démarrage conditionnel** — `App.Bootstrap()` renvoie `false` si le joueur local ou `PlayerGui` est indisponible, ou si l'initialisation de l'interface échoue.
- **Dépendances de modules** — l'absence d'un service requis ou un échec d'initialisation empêche le module de démarrer ; il est isolé sans bloquer les autres.
- **Synchronisation distante** — trouver un `RemoteEvent` portant un nom attendu ne prouve pas qu'un gestionnaire serveur compatible existe.
- **Aucune compatibilité universelle n'est revendiquée** — le comportement dépend de l'expérience, de ses protections et des capacités de l'executor.

<a id="fr-installation"></a>

### Installation et utilisation

La source principale est [`src/PURPUROX.lua`](src/PURPUROX.lua). La récupérer depuis la branche `main` suppose `game:HttpGet` et `loadstring` :

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/PURPUROX.lua"))()
```

L'atelier [`src/FlingPhysicsLab.lua`](src/FlingPhysicsLab.lua) est autonome et se charge séparément ; il ne fait pas partie du menu principal.

N'utilisez Purpurox que dans une expérience que vous possédez ou pour laquelle vous disposez d'une autorisation explicite.

#### Interface

Le menu enregistre sept sections de navigation plus un séparateur visuel ; **Paramètres est épinglé en bas**.

| ID interne | Libellé (FR / EN) | Rôle |
| --- | --- | --- |
| `general` | Général / General | Modules généraux, caméra et FOV, déplacement, force de saut, chat |
| `players` | Joueur / Player | Liste, aperçus POV en direct, mode Spy, action KILL |
| `chat` | Tchat / Chat | Message libre, envoi unique ou en boucle, messages rapides |
| `server_scan` | Scan serveur / Server scan | Diagnostics observables côté client et détection défensive |
| `commands` | Documentation / Documentation | Centre de documentation bilingue (33 fiches, recherche) |
| `mm2` | MM2 / MM2 | ESP des rôles MM2, Gun Drop, Auto Gun Récup |
| `settings` | Paramètres / Settings *(épinglé)* | Langue, thème, Tout désactiver, sons de l'interface, préférences enregistrées |

La section `commands` héberge le centre de documentation : 33 fiches dans 7 catégories (general 3, movement 5, players 7, radar_esp 5, mm2 5, hotkeys 1, settings 7), recherche bilingue FR/EN et reconstruction à chaud au changement de langue ou de thème.

#### Raccourcis clavier

| Entrée | Action |
| --- | --- |
| `F1` | Basculer l'ESP |
| `F2` | Basculer l'Aimbot (ignoré si verrouillé, par exemple en MM2 sans Gun) |
| `F3` | Basculer le Noclip (via `ContextActionService`) |
| `F4` | Basculer l'Invisibilité |
| `F5` | Basculer le Vol |
| `F6` | Basculer le Radar |
| `F7` | Basculer le Clic-TP |
| `F8` | Ouvrir ou fermer le menu (toujours disponible, même sous Tout désactiver) |
| Clic droit maintenu | Maintien de l'Aimbot |
| Clic gauche maintenu | Maintien du Clic-TP |

<a id="fr-configuration"></a>

### Configuration et personnalisation

#### Préférences

`Core.Preferences` lit et écrit `purpurox_preferences.txt` dans le dossier de travail de l'executor lorsqu'il est disponible ; en cas de refus, les préférences restent valables pour la session. Trois clés sont persistées : `language` (`fr` ou `en`), `theme` (identifiant de palette, validé par `Core.Theme` ; toute valeur inconnue retombe sur `dark`) et `sounds` (`true` ou `false`, activé par défaut).

#### Thèmes et palettes

Chaque palette compte 49 rôles. Les principales valeurs :

| Rôle | Sombre | Clair |
| --- | --- | --- |
| `DARK` — fond | 5, 6, 10 | 232, 230, 243 |
| `PANEL` — panneau | 10, 11, 17 | 247, 246, 252 |
| `SURFACE` — carte | 18, 20, 31 | 253, 252, 255 |
| `SURFACE_ALT` — carte secondaire | 25, 28, 43 | 243, 241, 251 |
| `BORDER` — bordure | 62, 68, 98 | 188, 184, 214 |
| `WHITE` — texte principal | 240, 242, 250 | 28, 24, 44 |
| `MUTED` — texte secondaire | 198, 202, 220 | 74, 70, 100 |
| `ELECTRIC_VIOLET` — accent | 140, 112, 255 | 106, 72, 214 |
| `DEEP_VIOLET` — état actif | 64, 48, 132 | 222, 214, 250 |
| `TOGGLE_OFF` — interrupteur inactif | 88, 94, 124 | 168, 164, 192 |

Le thème sombre est le thème par défaut. Le thème clair est une palette propre — fonds lavande cassés, surfaces blanches douces, accents violets profonds, textes foncés — et non une inversion du sombre. Les deux partagent exactement les mêmes dimensions, espacements, formes et animations.

Pour ajouter un thème, il suffit de déclarer une palette avant l'initialisation de `Core.Theme` ; les rôles omis sont repris de la référence sombre :

```lua
Core.Config.UI.Palettes.midnight = {
    DARK = Color3.fromRGB(8, 10, 20),
    ELECTRIC_VIOLET = Color3.fromRGB(120, 140, 255),
    -- les autres rôles sont complétés depuis la palette sombre
}
```

La palette apparaît alors dans `Core.Theme.GetAvailable()` et s'applique avec `Core.Theme.Apply("midnight")`, sans modifier les composants.

#### Couleurs ESP

| Usage | Couleur (RGB) |
| --- | --- |
| Contour et texte d'un joueur standard | 244, 245, 250 — blanc |
| Remplissage d'un joueur standard | 214, 92, 117 — rose-rouge |
| Remplissage d'un joueur mort | 100, 45, 65 |
| Cible verrouillée (remplissage / contour / texte) | 255, 0, 0 / 255, 40, 40 / 255, 60, 60 |
| Étiquette du GunDrop | 242, 190, 100 |

Ces valeurs vivent dans `Core.Config.ESP.Colors` et restent fixes quel que soit le thème. Les couleurs MM2 (Murderer, Sheriff), Admin/Mod et Amis sont définies séparément dans la configuration et n'ont pas changé.

#### Réglages clés

| Réglage | Plage et défaut |
| --- | --- |
| Vitesse de marche | 0–1000, défaut 16 ; préréglages 16, 18, 20, 22, 24 |
| Vol | 10–1000, défaut 50 |
| Force de saut | 50–500, repli 50 ; module toujours actif, préréglages numériques : valeur normale détectée sur le Humanoid (`JumpPower` au chargement) puis 75, 100, 150, 250 |
| Champ de vision | 40–120, défaut 70 |
| Radar | portée 30–350, défaut 130 ; diamètre 348 ; 24 cibles suivies au maximum |
| Tchat | 200 caractères par message |
| MM2 | Murderer, Sheriff et GunDrop ESP activés ; Auto Gun Récup et Clic-TP désactivés au chargement ; Auto Gun Récup verrouillé pour le Murderer local, Aimbot verrouillé sans Gun |

<a id="fr-limites"></a>

### Sécurité et limitations

- **Usage autorisé uniquement** — Purpurox est un projet indépendant, sans lien avec Roblox Corporation. Utilisez-le exclusivement dans une expérience que vous possédez ou pour laquelle vous êtes autorisé, et à vos propres risques.
- **Vérification hors jeu** — cette version est vérifiée par compilation Luau et bancs hors ligne ; le rendu réel des thèmes, les entrées clavier/souris, la persistance des fichiers et le comportement serveur restent à confirmer dans Roblox.
- **Scan serveur** — le scan n'affiche que ce qui est observable côté client ; il ne peut pas établir l'implémentation privée d'un serveur.
- **Synchronisation distante** — un `RemoteEvent` au nom attendu peut ne correspondre à aucun gestionnaire serveur compatible.
- **Préférences** — la persistance fichier dépend des capacités de l'executor ; à défaut, les choix restent propres à la session.
- **Force de saut** — dépend de `Humanoid.JumpPower` face à `JumpHeight` et aux réécritures éventuelles côté serveur ; si `UseJumpPower` vaut `false` ou si `JumpPower` n'est pas numérique, la valeur normale affichée retombe sur 50.
- **Monofichier** — aucun chargement paresseux possible ; l'autonomie a pour prix la taille du fichier (~36 000 lignes).
- **Journaux internes** — certains messages de diagnostic restent en français ; ils ne sont pas affichés dans l'interface.

<a id="fr-versions"></a>

### Versions

La version suit SemVer (`MAJOR.MINOR.PATCH`) et un canal de build. `Version`, `BuildSignature` et `BuildDate` sont incrémentés ensemble : la signature distingue deux fichiers portant le même numéro et sert à classer l'instance précédente lors du nettoyage.

| Champ | Valeur actuelle |
| --- | --- |
| Version | `3.18.0` |
| Canal | `surveillance` |
| Signature | `PURPUROX_3_18_0_SURVEILLANCE_V37` |
| Date de build | 2026-12-16 |
| Clé runtime | `__PURPUROX_RUNTIME_V4` |

Tous les identifiants écrits par le script portent le nom Purpurox. Les marqueurs laissés par les versions antérieures (clé runtime, handle global, tag d'instance, noms de RenderStep, de notification et de remotes) sont reconnus en lecture seule, puis nettoyés au démarrage ou remplacés par les noms actuels.

<a id="fr-historique"></a>

### Historique des modifications

Le détail version par version est consigné dans [`CHANGELOG.md`](CHANGELOG.md). Repères récents :

| Version | Apport principal |
| --- | --- |
| `3.18.0` | Palettes centralisées sombre + claire, ESP à palette fixe, identité Purpurox sur tous les identifiants écrits |
| `3.16.0` | Documentation intégrée bilingue, localisation complète, thèmes, Tout désactiver, Force de saut bêta |
| `3.15.0` | Fling ciblé : la cible part, jamais le joueur local |
| `3.14.0` | Bancs radar et MM2/Aimbot étendus |

<a id="fr-infos"></a>

### Informations complémentaires

| Chemin | Contenu |
| --- | --- |
| [`src/PURPUROX.lua`](src/PURPUROX.lua) | application complète : Core, interface, 24 modules, documentation intégrée |
| [`src/FlingPhysicsLab.lua`](src/FlingPhysicsLab.lua) | atelier autonome d'étude de la physique du Fling |
| [`docs/architecture.md`](docs/architecture.md) | cartographie des services, contrat de module, guide d'extension |
| [`CHANGELOG.md`](CHANGELOG.md) | historique versionné |
| [`tools/`](tools) | 11 bancs de vérification hors ligne et leurs lanceurs `.sh` |
| [`test-results/`](test-results) | journaux des derniers passages |

- **Étendre le projet** — l'ajout d'un module, d'une fiche de documentation ou d'un texte traduit suit une procédure décrite dans `docs/architecture.md`.
- **Licence** — aucune licence explicite n'est fournie dans ce dépôt.
- **Documentation** — ce README sert de porte d'entrée ; le fonctionnement détaillé de chaque fonctionnalité est dans le centre de documentation intégré et dans `docs/architecture.md`.

---

<a id="en"></a>

## English

<a id="en-overview"></a>

### Overview

Purpurox is a single-file LuaU application for Roblox: one control panel (1080 × 720) that brings together 24 self-contained modules, an integrated bilingual documentation centre and two complete themes. Modularity is carried by internal services and registries, so the whole project loads from a single file, [`src/PURPUROX.lua`](src/PURPUROX.lua), with no external dependency.

| Metadata | Value |
| --- | --- |
| Name | Purpurox |
| Main source | [`src/PURPUROX.lua`](src/PURPUROX.lua) (~36,000 lines) |
| Version | `3.18.0` |
| Build signature | `PURPUROX_3_18_0_SURVEILLANCE_V37` |
| Build date | 2026-12-16 |
| Language | LuaU (Roblox) |
| Registered modules | 24 |
| Menu sections | 7 + visual separator (Settings pinned at the bottom) |
| Built-in documentation | 33 sheets FR/EN, 7 categories |
| Companion lab | [`src/FlingPhysicsLab.lua`](src/FlingPhysicsLab.lua) |

<a id="en-purpose"></a>

### Purpose

Purpurox brings client-side tools together into a coherent, predictable and readable set, in the simplest format to load and maintain: a single file executed in an executor.

- **Self-contained** — no `require`, no external library. Modular structure lives in namespaces, registries and internal services rather than in separate files.
- **Controlled state** — centralised configuration, explicit module lifecycle, systematic resource cleanup on stop or reload, clean takeover of a previous instance.
- **Consistency** — two complete themes and a FR/EN interface applied live, without rebuilding the menu or reloading the script.
- **Transparency** — every module declares the services it needs, its dependencies and its limits. What is not guaranteed is stated plainly, here and in the built-in documentation.

Purpurox assumes no server protocol: actions stay local or strictly declared.

<a id="en-features"></a>

### Key features

| Area | What Purpurox provides |
| --- | --- |
| Modules | 24 registered modules across 7 navigation sections; independent activation, declared dependencies, recovery of a failed module. |
| Documentation | Built-in documentation centre: 33 sheets in 7 categories, FR/EN search, detailed fields (utility, location, conditions, key parameters, limits), rebuilt live on language or theme change; right-click on a documented element (card, button, field, including MM2) → that single sheet with a back button to the original section. |
| Themes | Dark (default) and light palettes defined in `Core.Config.UI.Palettes` (49 roles each) and copied into the shared `UI.Colors` table; live switch and persisted preference. |
| ESP | Dedicated fixed palette — white for outline and text, rose-red for fill — kept outside theme palettes: switching dark ↔ light never retints it. |
| Languages | Complete FR/EN interface (839 entries plus substitution rules for formatted texts); immediate switch, no reload. |
| Disable all | Global lock: snapshot of the active state, all modules stopped, controls and shortcuts blocked, exact restore on release (`F8` stays available). |
| Preferences | Language and theme saved to `purpurox_preferences.txt` when the executor allows file writes; otherwise kept for the session. |
| Diagnostics | Bounded logs, `App.GetDiagnostics()`, global `PURPUROXApp` handle, isolation of failed modules. |
| Verification | 11 offline benches (810 checks) run with the Luau CLI, in addition to source compilation. |

<a id="en-modules"></a>

### Module organisation

All 24 modules are registered with `Core.ModuleManager` along with their required services, dependencies and initial state. Each sheet in the built-in documentation centre (Documentation section) details utility, location, activation, conditions and limits; the summary below covers the essentials.

**Camera & aiming**

- **`CameraFOV`** — sets the field of view between 40° and 120° (default 70°) and keeps it applied every frame, last in the render order (`RenderPriority.Last`).
- **`Aimbot`** — tracks the head or upper torso of the target closest to the cursor while the right mouse button is held. Ignored while Disable all is active; locked in MM2 without the Gun.
- **`HeadTracking`** — rotates only the `Motor6D` Neck towards the camera (R6 and R15), with anatomical limits and smooth transitions; optional server synchronisation.

**Movement**

- **`WalkSpeed`** — walk speed from 0 to 1000 (default 16) via slider, direct input or presets; the menu value is the permanent reference (`walkSpeed` state, never read back from `getgenv`), kept on the ground and after every respawn. Flight never changes it: it is immediately reasserted when flight ends. `Disable all` suspends its application then restores it without erasing it.
- **`Flight`** — camera-oriented R15 flight (`LinearVelocity`, `AlignOrientation`), speed 10 to 1000 (default 50), Hover/Movement animations and lateral roll proportional to strafing. Never touches `WalkSpeed`: when flight stops (leaving `PlatformStand`/`GettingUp`), it only asks `WalkSpeed` to reassert its reference value.
- **`Noclip`** — disables character collisions on every physics step (`Stepped`), with a discreet phased outline.
- **`JumpForce`** — always-active module (same principle as `WalkSpeed`, with no enable or Apply button): applies `Humanoid.JumpPower` between 50 and 500 as soon as a value changes (slider, input, preset) and keeps it after each respawn. 100% numeric presets: the normal value detected on the local `Humanoid` (`JumpPower` on load, fallback 50), then 75, 100, 150, 250. `Disable all` suspends it and restores the original value, then restarts it automatically. Limit: games that enforce `JumpHeight` or rewrite the property server-side.
- **`ClickTeleport`** — left mouse button held for 0.5 s: charge ring, trajectory, teleport to the targeted point. Off at load.
- **`Stalk`** — draws a 3D dotted path to the target and guides the character with `MoveTo` (or the camera if the character is invisible).

**Perception**

- **`ESP`** — AlwaysOnTop `Highlight` and `BillboardGui` (name, distance in studs, health). Fixed white + rose-red palette; MM2 roles, Admin/Mod, friends and the locked target each have their own colours.
- **`Radar`** — circular 348 × 348 mini-map, range 30 to 350 studs (default 130), markers clamped to the disc, visual clustering, proximity alerts; colours follow the active theme.

**Players**

- **`PlayerList`** — instant search, live POV previews, verified roles and friends placed first; a single active selection at a time.
- **`Spectate`** — enables the real Spy mode on the targeted player (double-click on a POV preview), independently of other modules.
- **`Follow`** — keeps the local character behind the selected player every frame (`RenderStepped`).
- **`Invisibility`** — applies part and decal transparency with a non-blocking initial pulse and a controlled vertical offset.

**MM2**

- **`MM2`** — detects the game (GameId, PlaceId, structure), colours Murderer, Sheriff and GunDrop in the ESP and locks the section outside MM2. Auto Gun Pickup suspends invisibility, collects the weapon and restores the position.
- **`Fling`** — unanchored local body teleported into contact with the target (any distance) with extreme rotation of the local `HumanoidRootPart` (`AngularVelocity` constraint) to send the target flying, then returns to origin.

**Diagnostics & session**

- **`PhysicsDiagnostics`** — observes the physics services, constraints and behaviours the other modules rely on.
- **`CheatDetector`** — monitors observable anomalies in real time and computes a confidence score with history.
- **`ServerScan`** — dashboard (FilteringEnabled capabilities, security, telemetry) based only on what the client can observe.
- **`Respawn`** — watches character respawns, clears held keys, re-emits `Character:Added` and reapplies walk speed.

**Interaction**

- **`Hotkeys`** — F1–F8 and mouse holds; F3 goes through `ContextActionService`; F8 stays active under Disable all.
- **`ChatSender`** — free message, single send or loop, quick messages; 200 characters maximum; uses the experience's official chat.
- **`EmotesSystem`** — silent engine driving the Roblox wheel (`EmotesWheel`): paginated catalogue, favourites, search, wheel themes, HUD editor; exposed through a public API (`PlayEmoteById`, `ToggleFavoriteItem`, `GetCurrentPageItems`, `GetThemeNames`, `GetState`, …).

<a id="en-architecture"></a>

### Architecture

The code is organised into three layers — `Core` (services), `UI` (interface) and `Modules` (features) — linked by registries and by a single context handed to each module at initialisation.

#### Core services

| Component | Responsibility |
| --- | --- |
| `App` | build identity (`Version`, `BuildSignature`, `BuildDate`, `RuntimeKey`), `Bootstrap`, `Destroy` |
| `Core.Runtime` | sessions and generations, teardown of the previous instance, orphan cleanup |
| `Core.Environment` | Roblox services access and capability checks |
| `Core.Config` | single source of configuration, validation and initial states |
| `Core.Diagnostics` | bounded logs, `SafeCall`/`SafeConnect`, snapshots |
| `Core.ResourceManager` | per-owner `Maid` (module, UI, app) |
| `Core.EventBus` | events, duplicate guard, per-module unsubscribe |
| `Core.StateStore` | shared reactive state |
| `Core.RoleInspector` | MM2 role inspection |
| `Core.ModuleManager` | registration, dependency order, lifecycle, recovery |
| `Core.Preferences` | persisted preferences (`purpurox_preferences.txt`) |
| `Core.Theme` | centralised palettes, live application, `Theme:Changed` event |
| `Core.Localization` | FR→EN dictionary, `T`/`Translate`/`TranslateTo`/`SetLanguage`/`RefreshGui`, `Locale:Changed` event |
| `Core.AllOff` | global Disable-all lock: snapshot, activation, restore |
| `Core.Documentation` | registry of the 33 bilingual sheets |
| `UI.Feedback` / `UI.MainMenu` | sounds, notifications, menu construction, theme/language refresh |

`App.Bootstrap()` runs: Runtime → Environment → config validation → services → UI → registration of the 24 modules → `InitAll`.

#### Module contract

```lua
local MyModule = (function()
    local Mod = {}
    local ctx = nil                  -- context supplied by Init

    function Mod.Init(context)        -- receives the Core services
        ctx = context
        return true
    end
    function Mod.Start() return true end
    function Mod.Stop() end
    function Mod.Destroy() end
    function Mod.GetStatus() return {} end
    function Mod.GetDiagnostics() return {} end

    return Mod
end)()
Modules.MyModule = MyModule
```

`Stop()` and `Destroy()` are idempotent. Every connection or instance created is handed to the module `Maid`; a module never reaches into another module's internals and goes through `ctx.GetModule`, `ctx.Bus` or `ctx.State`. `docs/architecture.md` covers the extension guide.

<a id="en-technical"></a>

### Technical details

#### Centralised themes

`Core.Config.UI.Palettes` is the only source of UI colours: it holds the `dark` palette (default) and the `light` palette. `Core.Theme` clones their contents at initialisation — through `Color3.new`, since `Color3` components are normalised between 0 and 1 — then copies the active palette into `Core.Config.UI.Colors`. Components keep reading `C.<ROLE>` unchanged.

- A role missing from a palette is taken from the dark reference palette; an invalid palette or value falls back to dark.
- The lookup table used to retint existing widgets is built from the roles present in the palettes, so an added role is handled without touching components.
- API: `Theme.Get`, `Theme.GetPalette`, `Theme.GetAvailable`, `Theme.IsValidName`, `Theme.Apply`, `Theme.Toggle`, `Theme.Init`.

#### Fixed ESP palette

ESP colours do not depend on the theme. They live in `Core.Config.ESP.Colors` and are read directly by the `ESP` module; the theme retint function explicitly skips `LocalESPContainer`, `LocalESPHighlight`, `LocalESPNameTag`, `LocalGunDropESP` and anything carrying the `PC_ThemeExempt` attribute. A dark ↔ light switch therefore never alters an ESP, including when Disable all restores its snapshot.

#### Localisation

The `Core.Localization` dictionary maps each French source text to its English translation; dynamic texts go through templates or patterns. On language change, `RefreshGui` reapplies translations to the menu and radar without recreating instances. Internal diagnostic logs stay in French: they are not shown in the UI.

#### Disable all

`Core.AllOff` captures an exact snapshot of active modules and options, stops the modules, greys out controls and blocks shortcuts. `F8` is processed before the lock and therefore always stays available; `F1`–`F7` and mouse holds are ignored. On release, the snapshot is restored; speed and language are preserved.

#### Lifecycle and diagnostics

`Core.Runtime` identifies the current session, cleanly tears down any previous instance and removes orphaned instances. A failed module moves to `FAULTED`, releases its resources through its `Maid` and can be restarted with `App.RecoverModule(name)`. `App.GetDiagnostics()` aggregates module state, `EventBus`, resources, state, keybinds, instances and session.

Every written identifier carries the Purpurox name: runtime key `__PURPUROX_RUNTIME_V4`, global handle `PURPUROXApp`, attribute `PC_ScriptTag="PURPUROX"`, instance and remote names, RenderStep names, `[PURPUROX]` logs. Markers left by earlier versions are accepted for reading only during cleanup, then replaced by the current names.

#### Verification tools

Each bench is a standalone script (`tools/test-*.sh`) that loads the real source, runs it against simulated Roblox APIs and checks precise behaviour.

| Bench | Scope | Checks |
| --- | --- | --- |
| `test-theme` | palettes, dark fallback, adding a palette, fixed ESP | 133 |
| `test-walkspeed-flight` | Flight / WalkSpeed interaction: ground speed, on/off flight cycles, mid-flight change, Disable all, respawn, single source of truth, safety net | 37 |
| `test-purpurox` | documentation, localisation, identity, version, Flight / WalkSpeed separation | 219 |
| `test-flinglab-static` | Fling lab: core, guards, bounds | 112 |
| `test-fling3` | targeted Fling (rotating contact, unanchored, any distance) and related UI | 83 |
| `test-fling-contact` | Fling behaviour: target at 39.2 then 200 studs, `AngularVelocity` constraint, unanchored, origin restored, stop, no target writes | 43 |
| `test-mm2autoaim` | MM2 and Aimbot | 58 |
| `test-hover` | unified hover without size changes | 53 |
| `test-emotes` | emotes engine API | 30 |
| `test-radar` | radar structure and logic | 24 |
| `test-refonte` | Core services and UI | 18 |

Source compilation comes on top of these benches (`luau-compile src/PURPUROX.lua`, `luau-compile src/FlingPhysicsLab.lua`). No bench replaces an in-game check.

<a id="en-compatibility"></a>

### Compatibility and requirements

- **Environment** — Roblox; an executor able to run LuaU and provide `loadstring`, `game:HttpGet`, `Players`, `PlayerGui` and `RunService`. Each module declares the services it needs.
- **Conditional startup** — `App.Bootstrap()` returns `false` when the local player or `PlayerGui` is unavailable, or when UI initialisation fails.
- **Module dependencies** — a missing required service or a failed initialisation prevents the module from starting; it is isolated without blocking the others.
- **Remote synchronisation** — finding a `RemoteEvent` with an expected name does not prove that a compatible server handler exists.
- **No universal compatibility is claimed** — behaviour depends on the experience, its protections and the executor's capabilities.

<a id="en-installation"></a>

### Installation and usage

The main source is [`src/PURPUROX.lua`](src/PURPUROX.lua). Fetching it from the `main` branch requires `game:HttpGet` and `loadstring`:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/PURPUROX.lua"))()
```

The [`src/FlingPhysicsLab.lua`](src/FlingPhysicsLab.lua) lab is standalone and loaded separately; it is not part of the main menu.

Use Purpurox only in an experience you own or have explicit permission to use it in.

#### Interface

The menu registers seven navigation sections plus a visual separator; **Settings is pinned at the bottom**.

| Internal ID | Label (FR / EN) | Role |
| --- | --- | --- |
| `general` | Général / General | General modules, camera and FOV, movement, jump power, chat |
| `players` | Joueur / Player | Player list, live POV previews, Spy mode, KILL action |
| `chat` | Tchat / Chat | Free message, single send or loop, quick messages |
| `server_scan` | Scan serveur / Server scan | Client-observable diagnostics and defensive detection |
| `commands` | Documentation / Documentation | Bilingual documentation centre (33 sheets, search) |
| `mm2` | MM2 / MM2 | MM2 role ESP, Gun Drop, Auto Gun Pickup |
| `settings` | Paramètres / Settings *(pinned)* | Language, theme, Disable all, interface sounds, saved preferences |

The `commands` section hosts the documentation centre: 33 sheets across 7 categories (general 3, movement 5, players 7, radar_esp 5, mm2 5, hotkeys 1, settings 7), with FR/EN search and live rebuilding on language or theme change.

#### Keyboard shortcuts

| Input | Action |
| --- | --- |
| `F1` | Toggle ESP |
| `F2` | Toggle Aimbot (ignored while locked, e.g. in MM2 without the Gun) |
| `F3` | Toggle Noclip (through `ContextActionService`) |
| `F4` | Toggle Invisibility |
| `F5` | Toggle Flight |
| `F6` | Toggle Radar |
| `F7` | Toggle Click-TP |
| `F8` | Open or close the menu (always available, even under Disable all) |
| Right mouse hold | Aimbot hold state |
| Left mouse hold | Click-TP hold |

<a id="en-configuration"></a>

### Configuration and customization

#### Preferences

`Core.Preferences` reads and writes `purpurox_preferences.txt` in the executor's working directory when available; if the write is refused, preferences remain valid for the session. Three keys are persisted: `language` (`fr` or `en`), `theme` (palette identifier, validated by `Core.Theme`; any unknown value falls back to `dark`) and `sounds` (`true` or `false`, enabled by default).

#### Themes and palettes

Each palette contains 49 roles. Key values:

| Role | Dark | Light |
| --- | --- | --- |
| `DARK` — background | 5, 6, 10 | 232, 230, 243 |
| `PANEL` — panel | 10, 11, 17 | 247, 246, 252 |
| `SURFACE` — card | 18, 20, 31 | 253, 252, 255 |
| `SURFACE_ALT` — secondary card | 25, 28, 43 | 243, 241, 251 |
| `BORDER` — border | 62, 68, 98 | 188, 184, 214 |
| `WHITE` — primary text | 240, 242, 250 | 28, 24, 44 |
| `MUTED` — secondary text | 198, 202, 220 | 74, 70, 100 |
| `ELECTRIC_VIOLET` — accent | 140, 112, 255 | 106, 72, 214 |
| `DEEP_VIOLET` — active state | 64, 48, 132 | 222, 214, 250 |
| `TOGGLE_OFF` — inactive switch | 88, 94, 124 | 168, 164, 192 |

Dark is the default theme. The light theme is a palette of its own — soft lavender background, off-white surfaces, deep violet accents, dark text — not an inversion of dark. Both share the exact same dimensions, spacing, shapes and animations.

Adding a theme only takes a palette declared before `Core.Theme` initialises; omitted roles are taken from the dark reference:

```lua
Core.Config.UI.Palettes.midnight = {
    DARK = Color3.fromRGB(8, 10, 20),
    ELECTRIC_VIOLET = Color3.fromRGB(120, 140, 255),
    -- remaining roles are filled from the dark palette
}
```

The palette then appears in `Core.Theme.GetAvailable()` and applies with `Core.Theme.Apply("midnight")`, without touching components.

#### ESP colours

| Usage | Colour (RGB) |
| --- | --- |
| Outline and text of a standard player | 244, 245, 250 — white |
| Fill of a standard player | 214, 92, 117 — rose-red |
| Fill of a dead player | 100, 45, 65 |
| Locked target (fill / outline / text) | 255, 0, 0 / 255, 40, 40 / 255, 60, 60 |
| GunDrop label | 242, 190, 100 |

These values live in `Core.Config.ESP.Colors` and stay fixed regardless of the theme. MM2 (Murderer, Sheriff), Admin/Mod and friend colours are defined separately in the configuration and are unchanged.

#### Key settings

| Setting | Range and default |
| --- | --- |
| Walk speed | 0–1000, default 16; presets 16, 18, 20, 22, 24 |
| Flight | 10–1000, default 50 |
| Jump power | 50–500, fallback 50; always-active module, numeric presets: normal value detected on the Humanoid (`JumpPower` on load) then 75, 100, 150, 250 |
| Field of view | 40–120, default 70 |
| Radar | range 30–350, default 130; diameter 348; up to 24 tracked targets |
| Chat | 200 characters per message |
| MM2 | Murderer, Sheriff and GunDrop ESP enabled; Auto Gun Pickup and Click-TP off at load; Auto Gun Pickup locked for the local Murderer, Aimbot locked without the Gun |

<a id="en-limitations"></a>

### Security and limitations

- **Authorised use only** — Purpurox is an independent project, not affiliated with Roblox Corporation. Use it only in an experience you own or are authorised to use it in, and at your own risk.
- **Off-game verification** — this release is verified through Luau compilation and offline benches; actual theme rendering, keyboard/mouse input, file persistence and server behaviour remain to be confirmed in Roblox.
- **Server scan** — the scan only shows what the client can observe; it cannot establish a server's private implementation.
- **Remote synchronisation** — a `RemoteEvent` with an expected name may not match any compatible server handler.
- **Preferences** — file persistence depends on the executor's capabilities; otherwise choices stay session-only.
- **Jump power** — relies on `Humanoid.JumpPower` versus `JumpHeight` and on possible server-side rewrites; if `UseJumpPower` is `false` or `JumpPower` is not numeric, the displayed normal value falls back to 50.
- **Single file** — no lazy loading is possible; self-containment has the cost of file size (~36,000 lines).
- **Internal logs** — some diagnostic messages remain in French; they are not shown in the UI.

<a id="en-versions"></a>

### Versions

Versioning follows SemVer (`MAJOR.MINOR.PATCH`) plus a build channel. `Version`, `BuildSignature` and `BuildDate` are bumped together: the signature tells two files with the same number apart and is used to rank the previous instance during cleanup.

| Field | Current value |
| --- | --- |
| Version | `3.18.0` |
| Channel | `surveillance` |
| Signature | `PURPUROX_3_18_0_SURVEILLANCE_V37` |
| Build date | 2026-12-16 |
| Runtime key | `__PURPUROX_RUNTIME_V4` |

Every identifier written by the script carries the Purpurox name. Markers left by earlier versions (runtime key, global handle, instance tag, RenderStep, notification and remote names) are recognised for reading only, then cleaned up at startup or replaced by the current names.

<a id="en-changelog"></a>

### Changelog

Version-by-version details are recorded in [`CHANGELOG.md`](CHANGELOG.md). Recent milestones:

| Version | Main contribution |
| --- | --- |
| `3.18.0` | Centralised dark + light palettes, fixed ESP palette, Purpurox identity on every written identifier |
| `3.16.0` | Bilingual built-in documentation, full localisation, themes, Disable all, beta Jump power |
| `3.15.0` | Targeted Fling: the target flies, never the local player |
| `3.14.0` | Extended radar and MM2/Aimbot benches |

<a id="en-more"></a>

### Further information

| Path | Content |
| --- | --- |
| [`src/PURPUROX.lua`](src/PURPUROX.lua) | full application: Core, UI, 24 modules, built-in documentation |
| [`src/FlingPhysicsLab.lua`](src/FlingPhysicsLab.lua) | standalone lab for the physics of Fling |
| [`docs/architecture.md`](docs/architecture.md) | service map, module contract, extension guide |
| [`CHANGELOG.md`](CHANGELOG.md) | versioned history |
| [`tools/`](tools) | 10 offline verification benches and their `.sh` launchers |
| [`test-results/`](test-results) | logs from the latest runs |

- **Extending the project** — adding a module, a documentation sheet or a translated string follows a procedure described in `docs/architecture.md`.
- **Licence** — no explicit licence is provided in this repository.
- **Documentation** — this README is the entry point; in-depth behaviour for each feature lives in the built-in documentation centre and in `docs/architecture.md`.

---

**Purpurox** · LuaU · 3.18.0 · `PURPUROX_3_18_0_SURVEILLANCE_V37`
