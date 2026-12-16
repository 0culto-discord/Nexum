# Purpurox — Architecture & guide d'extension

Monofichier autonome (`src/Purpurox.lua`, ~32k lignes). Aucun `require` externe :
le script doit se charger seul dans un executor. Les anciens identifiants NEXUM restent reconnus uniquement pour la migration et le nettoyage des instances précédentes. La modularité est donc
**interne** : namespaces + registres, pas de fichiers séparés.

## Cartographie actuelle (audit Phase 1)

| Composant | Lignes (env.) | Responsabilité |
|---|---|---|
| `App` | 225 | identité build (`Version`, `BuildSignature`, `RuntimeKey`), `Bootstrap`, `Destroy` |
| `Core.Runtime` | 252 | session, teardown instance précédente, nettoyage orphelins |
| `Core.Config` | 818 | **source unique** : UI/couleurs, sons, CameraFOV, Aimbot, WalkSpeed, Flight (dont Bank), ClickTeleport, Stalk, Invisibility, Radar, CheatDetector, ESP, HeadTracking, Chat, InitialStates, Diagnostics |
| `Core.Environment` | 1088 | services, capacités explorer, détection |
| `Core.Diagnostics` | 1247 | logs bornés, `SafeCall`/`SafeConnect`, providers, snapshot |
| `Core.ResourceManager` | 1564 | Maid par propriétaire (module, UI, App) |
| `Core.EventBus` | 1772 | `On/Once/Emit`, anti-doublon, `UnsubscribeModule`, diagnostics |
| `Core.StateStore` | 1846 | état réactif centralisé + `InitialStates` |
| `Core.RoleInspector` | 1979 | inspection rôles (MM2) |
| `Core.ModuleManager` | 2164 | registre, dépendances, cycle de vie, `RecoverModule` |
| `UI.Feedback` | 2605 | sons, effets, notifications |
| `Core.Documentation` | 3486 | registre doc in-game (sections Commandes) |
| `UI.MainMenu` | 3916 | menu 1080×720, sidebar 6 sections via `Menu.RegisterSection`, builders `buildGeneralSection`… |
| `Modules.*` (23) | 9469+ | fonctionnalités autonomes (voir contrat ci-dessous) |
| `App.Bootstrap` | fin | ordre : Runtime → Env → Config.Validate → UI → `M.Register`×23 → `InitAll` |

Modules (23) : CameraFOV, Invisibility, Aimbot, WalkSpeed, Noclip, ESP,
Flight, HeadTracking, ClickTeleport, Follow, Stalk, Spectate,
PhysicsDiagnostics, Fling, PlayerList, Radar, MM2, ServerScan,
CheatDetector, Respawn, Hotkeys, ChatSender, EmotesSystem.
Sections menu (6) : general, players, mm2, server_scan, commands, chat.
Raccourcis : F1–F8 (Hotkeys).

### Couplages connus (documentés, non masqués)
- `UI.MainMenu` accède aux modules via `Core.ModuleManager.GetModule(name)`
  (migré Phase 4 ; un module FAULTED renvoie `nil` → l'UI dégrade proprement).
- `ServerScan`/`PlayerList` déclarent leurs dépendances au registre ;
  l'ordre d'init est topologique (`InitAll`), cycles détectés et journalisés.
- `EmotesSystem` (~9k lignes) concentre UI + logique de sa fenêtre détachée :
  risque principal de régression, à ne toucher qu'en isolation.
- ~425 `pcall` : majoritairement du nettoyage défensif (Destroy/Unbind)
  légitime ; le chemin nominal passe par `SafeCall`/`SafeConnect`.

## Contrat standard d'un module

```lua
local MonModule = (function()
    local Mod = {}
    local ctx = nil -- rempli par Init

    function Mod.Init(c)            -- reçoit le contexte Core
        ctx = c
        -- config : ctx.Config.MonModule.*  (ajoute-la dans Core.Config)
        -- connexions : toujours via ctx.Maid / ctx.Diag.SafeConnect
        return true
    end
    function Mod.Start() return true end          -- optionnel
    function Mod.Stop() end                        -- optionnel, idempotent
    function Mod.Destroy() end                     -- optionnel, idempotent
    function Mod.Update(dt) end                    -- optionnel (rare)
    function Mod.GetStatus() return {} end         -- optionnel
    function Mod.GetDiagnostics() return {} end    -- optionnel
    return Mod
end)()
Modules.MonModule = MonModule
```

Règles : `Stop()` et `Destroy()` **idempotents** ; toute connexion/instance
créée est donnée au `Maid` du module ou au `Maid` d'UI dédié ; jamais d'accès
direct aux internes d'un autre module — passer par
`ctx.GetModule("Nom")`, `ctx.Bus` (événements nommés) ou `ctx.State`.

## Ajouter un module (checklist)

1. **Config** : ajoute une clé `MonModule = { ... }` dans `Core.Config`
   (source unique). Ajoute sa validation dans `Core.Config.Validate` si
   des invariants comptent (bornes, tables requises).
2. **Module** : définis `Modules.MonModule` selon le contrat ci-dessus.
3. **Enregistrement** : une ligne dans `App.Bootstrap`, à côté des 23 autres :
   ```lua
   M.Register("MonModule", Modules.MonModule, {
       dependencies = { "AutreModule" },          -- dures : peuvent bloquer Init
       optionalDependencies = { "Optionnel" },    -- souples : WARN seulement
       requiredServices = { "RunService" },
       autoStart = true,
   })
   ```
   L'ordre d'init suit le graphe de dépendances, pas l'ordre d'écriture.
4. **(Optionnel) Section menu** : `Menu.RegisterSection({ id, label, subtitle,
   order, buildContent = function(container, entry) ... end })` — voir la
   question « ajouter une section » ; builder en positions absolues 851×667,
   helpers `createCard`/`createButton` existants.
5. **(Optionnel) Événements** : `ctx.Bus.On("MonEvt", "MonModule", fn)` ;
   déconnexion par le `Maid` ou `ctx.Bus.UnsubscribeModule("MonModule")`.
6. **Vérifier** : `luau-compile src/Purpurox.lua` + inventaire (modules/sections/F1–F8)
   + banc `tools/test-refonte.sh`. Bump `Version` **et** `BuildSignature`
   ensemble, entrée CHANGELOG en tête du fichier.

## Diagnostics d'exécution

`App.GetDiagnostics()` agrège : `modules` (contrat, état, dépendances
manquantes, erreurs par module), `eventbus` (abonnements par événement),
`resources`, `state`, `keybinds`, `instances`, `runtime`. Un module en échec
passe `FAULTED`, est nettoyé par son Maid, et n'est plus exposé aux autres
(`GetModule` → `nil`). `App.RecoverModule(name)` rejoue Init/Start proprement.

## Limites assumées

- Monofichier : pas de chargement paresseux possible ; la taille (~1,4 Mo)
  est le prix de l'autonomie executor.
- Réplication : aucun envoi inventé. Sur un serveur tiers FilteringEnabled,
  tout reste `LOCAL_ONLY` ou explicitement déclaré — voir le bloc
  `replication` de chaque module concerné.
