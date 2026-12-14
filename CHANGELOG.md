# Changelog

All notable project changes are recorded here.

## 2026-12-13 — Construction 3.7.3 (Fling : impact réel + prédiction 3D complète)

- **Approche réelle jusqu'au contact** : `flyToPredicted` vole vers le point prédit à grande vitesse, re-visée chaque frame, burst au contact (`Touched` ou distance ≤ 3,2 studs, tolérance latence 5 studs). Le vol ne casse plus dès que la cible est "en vol" : une cible volante est percutée dans les airs.
- **Prédiction 3D pleine** (nouveau noyau pur `Predict3D`) : `pos + vel·t + acc·t²/2` avec vitesse mesurée (régression) complète — Y incluse (sauts suivis). Suppression du plafond adaptatif et de la réduction quand la cible tourne (l'ancien code visait derrière elle). Interception `reach` le long de la course 3D complète : on se place devant la trajectoire, horizontal comme vertical.
- **Vitesses d'approche réalistes** : croisière 120–200 studs/s loin (stables à 60 fps), `dist×55` en précision (contact franc sans traverser). L'ancien 90–400 studs/s dépassait le pas de simulation et ratait la cible.
- **Arrêt / retour** inchangés et vérifiés : ré-appui sur la même cible (mode continu) → `Mod.Stop` coupe la salve, annule le thread, restaure collisions + FPDH et ramène exactement à `oldPos` (position de départ sauvegardée), renforcé ~0,28 s. Le mode sniper fait un seul impact (même mécanique) puis retour immédiat.
- Banc : `tools/test-fling3.sh` (16 vérifications, noyau `Predict3D` extrait du vrai fichier). Compilation Luau OK ; inventaire inchangé (23 modules, 6 sections, F1–F8).


## 2026-12-13 — Construction 3.7.2 (vol : traînée violette supprimée)

- Suppression complète des deux `Trail` violets de vol (`UI.Feedback.createAerodynamicTrail`, attachments `FlightTrail*`, variables et animation dédiées) : aucune instance n'est plus créée.
- Conservés intacts : aura violette du vol, particules de vent (`CyberFlightTrail`), son de vent, animations Hover/Movement, roulis latéral, contraintes physiques, nettoyage.
- Compilation Luau OK ; inventaire inchangé (23 modules, 6 sections, F1–F8).


## 2026-12-13 — Construction 3.7.1 (Radar : marqueurs figés corrigés)

- Les membres non représentants d'un cluster sont masqués proprement ; un marqueur redevenu représentant se resynchronise immédiatement sur la position courante du joueur.
- Diagnostics d'état `MARKER_CLAMPED` / `MARKER_REENTERED_RANGE` / `MARKER_HIDDEN` / `MARKER_DESTROYED` (transitions seulement).
- Banc : `tools/test-radar.sh`. Compilation OK, inventaire inchangé.


## 2026-12-13 — Construction 3.7.0 (Radar : densité, bip synchronisé, profondeur)

- Regroupement visuel des marqueurs proches (pastille de comptage), labels rationnés aux plus proches.
- Couleur des marqueurs selon `|deltaY|` (6/24/60 studs, interpolation continue vers le gris).
- Bip du scanner déclenché par l'angle du faisceau (`BeepAngleStepDeg`), plus de timer indépendant.
- Nouveaux paramètres dans `Core.Config.Radar`. Compilation OK, inventaire inchangé (23 modules, 6 sections, F1–F8).


## 2026-12-13 — Construction 3.6.0 (refonte architecturale Phase 3/4)

- `Core.ModuleManager` : contrat tracé à l'enregistrement (`meta.contract`),
  lectures `GetMeta`/`GetContract`/`GetDiagnostics`, `ctx.GetModuleContract`.
- `Core.Config.Validate()` (non bloquante) appelée au Boot ; `Core.EventBus`
  anti-doublon + `UnsubscribeModule` + `GetDiagnostics`.
- `UI.MainMenu` n'accède plus aux modules que via `ModuleManager.GetModule`.
- Documentation : `docs/architecture.md` (cartographie, contrat module,
  checklist d'extension). Banc : `tools/test-refonte.sh` (18 vérifications).
- Aucune fonctionnalité supprimée ; 23 modules, 6 sections, F1–F8 inchangés.


## 2026-12-13

### NEXUM identity and versioning

- Renamed the public project identity from **UltimateMenu** to **NEXUM**.
- Renamed the primary LuaU entry point from `src/UltimateMenu.lua` to `src/NEXUM.lua`.
- Set `App.Version` to `1.0.0` using Semantic Versioning for the new project identity.
- Set `App.BuildSignature` to `NEXUM_1_0_0_REF_02A470F`, retaining the reference commit identifier in the build signature.
- Updated the bilingual README, source badges, loading examples, repository tree and architecture documentation.
- Retained legacy runtime identity strings where needed to recognize and clean up previously launched instances.
- Reference baseline: [`02a470f`](https://github.com/0culto-discord/UltimateMenu/commit/02a470f5b85d171e8e5a41eea3c4213503d8f5b1).

### Earlier history

- Imported the supplied Player Control Lua source as the initial baseline.
- Added repository documentation and project rules.
- Updated the previous build identifier and synchronized the README.
