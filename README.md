<div align="center">

# ULTIMATE MENU

**PLAYER CONTROL · LUAU**

**UltimateMenu** est un script Lua regroupant des fonctionnalités avancées de contrôle du personnage, de visualisation et d'interaction dans Roblox. Il comprend notamment des options de vol, de vitesse, d'invisibilité, de fling, de téléportation et de troll stalk, ainsi que des outils ESP et des fonctionnalités spécifiques à Murder Mystery 2 : identification des rôles Murderer et Sheriff, détection du gun drop et récupération automatique du gun drop. Une option de traduction Anglais à Français est disponible.

Le projet rassemble ces fonctionnalités dans une interface centralisée, avec des raccourcis clavier, des diagnostics et un système de gestion des modules. Il est destiné aux tests dans des expériences privées ou avec autorisation.

<img src="https://img.shields.io/badge/LANGUAGE-LUAU-8B5CF6?style=for-the-badge&logo=lua&logoColor=white" alt="LuaU">
<img src="https://img.shields.io/badge/SOURCE-ULTIMATEMENU.LUA-6D5BD0?style=for-the-badge" alt="Main source">
<img src="https://img.shields.io/badge/BUILD-3.4.0--surveillance--v8-5141A8?style=for-the-badge" alt="Build identifier">

[Présentation](#présentation) · [Interface](#interface) · [Modules](#modules-enregistrés) · [Architecture](#architecture) · [Raccourcis](#raccourcis-déclarés-dans-le-code) · [Limites](#conditions-et-limites)

</div>

---

## Chargement dans un executor externe

Pour charger **UltimateMenu** dans une expérience Roblox, ouvrez votre executor externe et exécutez la commande Luau suivante :

```lua
--[[
    https://github.com/0culto-discord/UltimateMenu/blob/main/src/UltimateMenu.lua
]]

loadstring(game:HttpGet("https://raw.githubusercontent.com/0culto-discord/UltimateMenu/refs/heads/main/src/UltimateMenu.lua"))()
```

Cette commande récupère le fichier `src/UltimateMenu.lua` depuis la branche `main`, puis l'exécute dans l'environnement de l'executor. Elle nécessite que celui-ci prenne en charge `game:HttpGet` et `loadstring`. N'exécute le script que dans une expérience que tu possèdes ou pour laquelle tu as une autorisation explicite.

## Présentation

**UltimateMenu** est un projet LuaU dont le point d'entrée est le fichier [`src/UltimateMenu.lua`](src/UltimateMenu.lua).

Le fichier source définit une application structurée en trois ensembles :

- **Core** : environnement, runtime, diagnostics, gestion des ressources, événements, état partagé, configuration et gestionnaire de modules.
- **UI** : système de feedback et menu principal.
- **Modules** : composants enregistrés par le gestionnaire central.

L'identifiant de build déclaré dans le code est `3.4.0-surveillance-v8`. Il s'agit de la valeur inscrite dans `App.Version`, et non d'une affirmation concernant une version publiée ou une compatibilité vérifiée.

## Interface

Le menu principal enregistre six sections :

| Identifiant interne | Libellé affiché | Contenu construit par le code |
|---|---|---|
| `general` | Général | `buildGeneralSection` |
| `players` | Liste des joueurs | `buildPlayersSection` |
| `mm2` | MM2 | `buildMM2Section` |
| `server_scan` | Scan serveur | `buildServerScanSection` |
| `commands` | Commandes | `buildCommandsSection` |
| `chat` | Tchat | `buildChatSection` |

Le menu possède également une gestion de la transparence dynamique, une barre de titre et un système de navigation entre sections. Le comportement effectif dépend de l'initialisation du menu et des services disponibles.

## Modules enregistrés

Le code enregistre les 23 modules suivants dans `App.Bootstrap()`.

| Module | Domaine indiqué par son implémentation |
|---|---|
| `CameraFOV` | Gestion du champ de vision de la caméra |
| `Invisibility` | Système d'invisibilité |
| `Aimbot` | Système de verrouillage de cible |
| `WalkSpeed` | Gestion de la vitesse de marche |
| `Noclip` | Gestion des collisions du personnage |
| `ESP` | Affichage visuel d'informations sur les joueurs et éléments pris en charge |
| `Flight` | Système de déplacement aérien |
| `HeadTracking` | Suivi de l'orientation de la tête |
| `Stalk` | Système de déplacement guidé vers une cible |
| `ClickTeleport` | Téléportation liée au pointage/clic |
| `Follow` | Suivi d'un joueur |
| `Spectate` | Observation via la caméra |
| `PhysicsDiagnostics` | Diagnostic lié à la physique |
| `Fling` | Interaction physique avec un personnage |
| `PlayerList` | Liste et gestion des vues liées aux joueurs |
| `Radar` | Affichage radar |
| `MM2` | Logique spécifique à Murder Mystery 2 |
| `CheatDetector` | Détection heuristique de signaux observables côté client |
| `ServerScan` | Collecte et présentation de diagnostics côté client |
| `Respawn` | Gestion d'événements liés à la réapparition |
| `Hotkeys` | Gestion des raccourcis clavier |
| `ChatSender` | Envoi de messages via les mécanismes de chat disponibles |
| `EmotesSystem` | Interface d'émotes et d'animations |

Ce tableau décrit les responsabilités visibles dans le code. Il ne constitue pas une validation du fonctionnement de chaque module dans une session Roblox donnée.

### Dépendances entre modules déclarées

Le registre précise notamment les dépendances suivantes :

| Module | Dépendances déclarées |
|---|---|
| `ClickTeleport` | `Stalk` |
| `Fling` | `PhysicsDiagnostics` |
| `PlayerList` | `ClickTeleport`, `Follow`, `Stalk`, `Spectate`, `PhysicsDiagnostics`, `Fling` |
| `ServerScan` | `PhysicsDiagnostics`, `CheatDetector` |
| `Hotkeys` | `ESP`, `Noclip`, `Invisibility`, `Flight`, `Radar`, `ClickTeleport` |
| `Hotkeys` (optionnelle) | `Aimbot` |

Les autres modules du registre ne déclarent pas de dépendance intermodule dans leur appel `M.Register`. Ils déclarent néanmoins des services Roblox requis, détaillés directement dans le code.

## Raccourcis déclarés dans le code

Les liaisons ci-dessous sont définies dans `Modules.Hotkeys`.

| Touche / entrée | Action associée dans le code |
|---|---|
| `F1` | Bascule de l'ESP |
| `F2` | Bascule de l'Aimbot, si le module est disponible |
| `F3` | Bascule du Noclip via `ContextActionService` |
| `F4` | Bascule de l'invisibilité |
| `F5` | Bascule du vol |
| `F6` | Bascule du radar |
| `F7` | Bascule de Click-TP |
| `F8` | Ouverture / fermeture du menu |
| Clic droit maintenu | État de maintien de l'Aimbot, si le module est disponible |
| Clic gauche maintenu | État de maintien de Click-TP |

Le code indique explicitement que la touche `G` n'est pas utilisée comme raccourci d'invisibilité. La présence d'une liaison dans le code ne garantit pas qu'elle sera active si son module ou un service requis n'est pas disponible.

## Architecture

### Core

Les composants Core définis dans le fichier source comprennent :

| Composant | Rôle visible dans le code |
|---|---|
| `Runtime` | Gestion des sessions, générations d'exécution et nettoyage des ressources suivies |
| `Environment` | Accès aux services Roblox et détection de capacités de l'environnement |
| `Logger` | Journalisation des événements |
| `Diagnostics` | État du système, erreurs, instantanés et diagnostics des modules |
| `ResourceManager` / `Maid` | Enregistrement et nettoyage de ressources |
| `EventBus` | Communication par événements |
| `StateStore` | État partagé et abonnements |
| `RoleInspector` | Collecte d'indicateurs de rôles et de relations |
| `Config` | Valeurs de configuration |
| `ModuleManager` | Enregistrement, initialisation, démarrage, arrêt et destruction des modules |
| `Documentation` | Registre interne de descriptions et d'informations sur les fonctionnalités |

### UI

Deux composants UI principaux sont déclarés :

- `UI.Feedback` : notifications et retours visuels.
- `UI.MainMenu` : création du menu, sections, navigation et éléments d'interface.

### Cycle de vie des modules

Le gestionnaire prend en charge les méthodes suivantes lorsqu'elles sont implémentées par un module :

```lua
Init(ctx)
Start()
Stop()
Update(dt)
Destroy()
GetStatus()
GetDiagnostics()
```

Le code du gestionnaire distingue notamment les états `UNINITIALIZED`, `INITIALIZED`, `RUNNING`, `STOPPED`, `FAULTED` et `DESTROYED`.

### Initialisation et destruction

La séquence d'initialisation est centralisée dans `App.Bootstrap()`. Elle commence une session runtime, initialise l'environnement, réinitialise l'état partagé, prépare les composants UI, enregistre les modules et lance leur initialisation.

La fonction `App.Destroy()` coordonne l'arrêt des modules, la destruction du menu et du feedback, le nettoyage des abonnements et ressources suivis, ainsi que la fermeture de la session runtime.

Le nettoyage est conçu pour être réentrant/idempotent dans les chemins prévus par le code. Cela ne signifie pas que chaque effet externe peut nécessairement être annulé.

## Conditions et limites

Les points suivants sont explicitement pertinents à la lecture du code :

- **Initialisation conditionnelle :** `App.Bootstrap()` retourne `false` si l'environnement requis n'est pas disponible ou si l'initialisation de l'interface échoue.
- **Dépendances :** le gestionnaire reçoit des services requis et des dépendances intermodules. Un module peut donc ne pas être initialisé ou démarré si ses prérequis échouent.
- **Aimbot :** son raccourci et son contrôle sont conditionnés à la disponibilité du module. Le code prévoit un état visuel `INDISPONIBLE` si le module n'est pas enregistré.
- **MM2 :** la logique de l'interface distingue l'environnement MM2 du cas hors MM2 et expose un état de manche pouvant rester inconnu. Les contrôles spécifiques sont donc conditionnels à la détection de l'expérience et à l'état observé.
- **Synchronisation :** certaines fonctions recherchent des `RemoteEvent` portant des noms ou attributs attendus. Leur présence n'est pas garantie par le client et ne prouve pas qu'un traitement serveur compatible existe.
- **Environnement d'exécution :** le code vérifie la présence de fonctions et capacités facultatives propres à certains environnements. Leur disponibilité n'est pas garantie par Roblox.
- **EmotesSystem :** le code contient un mécanisme `SafeLoad` qui télécharge et exécute du code distant avec `game:HttpGet` et `loadstring`. Le résultat dépend donc de l'accès réseau, de la disponibilité des ressources distantes et des capacités d'exécution.
- **Scan serveur :** les rapports sont produits à partir d'éléments observables côté client. Le code précise que la logique interne du serveur et la validation réelle de ses paramètres ne sont pas accessibles depuis ce client.
- **Fonctionnement réel :** la présence d'une fonction, d'un bouton ou d'un module dans le fichier ne suffit pas à démontrer son bon fonctionnement dans toutes les expériences ou tous les environnements.

## Organisation du dépôt

La structure visible du dépôt est :

```text
UltimateMenu/
├── README.md
├── CHANGELOG.md
├── docs/
│   └── architecture.md
└── src/
    └── PlayerControl.lua
```

Le fichier Lua contient l'implémentation principale. Les autres chemins ci-dessus sont les fichiers de documentation présents dans le dépôt, et non des modules Lua supplémentaires.

## Sécurité et utilisation autorisée

UltimateMenu est un projet indépendant et n'est pas un produit officiel de Roblox.

Le code comporte des fonctionnalités de contrôle et d'interaction avec des personnages. N'utilise et ne teste ces fonctionnalités que dans une expérience que tu possèdes ou dans un environnement pour lequel tu disposes d'une autorisation explicite. Ne les utilise pas pour perturber, cibler ou désavantager des joueurs dans des expériences publiques.

Les observations faites côté client ne remplacent pas une validation côté serveur. Les contrôles de sécurité et les permissions qui doivent faire autorité doivent être vérifiés par le serveur de l'expérience.

---

<div align="center">

**ULTIMATE MENU**  
<sub>Documentation établie à partir de la lecture de <code>src/UltimateMenu.lua</code>.</sub>

<sub>Les descriptions indiquent ce que le code déclare ou tente de réaliser, pas une certification de fonctionnement.</sub>

</div>
