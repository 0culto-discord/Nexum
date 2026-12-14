# Changelog

All notable project changes are recorded here.

## 2026-12-14 — Construction 3.8.3 (section Emotes <-> roue synchronisees, aucun raccourci)

- **Section Emotes ouverte = roue visible ; fermee/autre section/menu ferme = roue masquee immediatement** : ajout de `hideMainEmotesWheel()` (symetrique de `showMainEmotesWheel()`, meme mecanisme existant `GuiService:SetEmotesMenuOpen(false)` + `EmotesWheel.Visible = false`). Branchements : `UI:SectionChanged` (section != "emotes" -> masque) et `Menu:Toggled` (menu ferme -> masque). Aucune autre section modifiee, aucun nouveau composant.
- **Raccourci `:`** : la touche `:` est le raccourci natif Roblox de la roue emotes — aucun bind dedie n'existait dans NEXUM. Correction : bind ContextActionService haute priorite `NEXUM_EmoteWheelColonBlock` sur `Enum.KeyCode.Period` (meme pattern que le F3 Noclip existant, enregistre via `Core.Runtime.RegisterAction`, desinscrit dans `App.Destroy`) : hors section Emotes -> roue masquee + `Sink` (aucun effet) ; dans la section Emotes -> `Pass`. Supprime ainsi tout effet de `:` hors section, sans toucher aux autres raccourcis.
- Version 3.8.3 / `NEXUM_3_8_3_SURVEILLANCE_V24`. Banc Emotes etendu (36-> cas section/roue).

## 2026-12-14 — Construction 3.8.2 (Aimbot auto quand sheriff MM2)

- **Activation automatique** : dans le scan de roles MM2 existant, des que le joueur local est detecte sheriff (arme sheriff dans le Backpack / personnage, meme detection que l'ESP), l'Aimbot est active via son API publique (`SetEnabled(true, true)`). Une seule fois par accession au role ; re-arme a la manche suivante si le joueur redevient sheriff. Aucune desactivation forcee : l'utilisateur peut le couper a la main a tout moment, et le bouton Aimbot reflete l'etat.
- Version 3.8.2 / `NEXUM_3_8_2_SURVEILLANCE_V23`. Banc : `tools/test-mm2autoaim.sh`.

## 2026-12-14 — Construction 3.8.1 (ouverture section Emotes -> cercle principal)

- **Declencheur simple et cible** : a l'ouverture de la section Emotes, le cercle principal de chargement des emotes (la roue Roblox existante) s'affiche immediatement, via le mecanisme deja utilise par le moteur isole — `GuiService:SetEmotesMenuOpen(true)` puis `EmotesWheel.Visible = true` sur l'instance existante. Branchement sur l'evenement `UI:SectionChanged` deja emis par le menu, filtre `sectionId == "emotes"` : aucune autre section touchee, aucun nouveau composant ni logique de chargement creee, chargement des emotes inchange.
- Version 3.8.1 / `NEXUM_3_8_1_SURVEILLANCE_V22`. Banc Emotes etendu (declencheur).

## 2026-12-14 — Construction 3.8.0 (section Emotes dediee, moteur externe adapte au menu)

- **Nouvelle section « Emotes »** (sidebar, order 7, 7 sections desormais) construite avec les helpers NEXUM (`createCard`/`createButton`/`createToggleButton`/`createSlider`/`createStyledTextBox`, couleurs `C.*`) : controles (mode Emotes/Animations, aleatoire, arret, rechargement catalogue, gel/walk, vitesse, mode favoris, auto-reload), catalogue de la page courante (boutons nommes + etoile favori, recherche nom/ID, pagination precedent/suivant/aller-a), roue & theme (slider de vitesse 0.1-5.0, editeur HUD de la roue, nettoyage des favoris supprimes, cycle de themes precedent/suivant, pages de favoris), reglages avances de la roue (notifications, emotes authentiques page 1, visibilites recherche/favoris/mode/gel/vitesse/navigation/discord, source aleatoire Tous/Favoris). La roue Roblox et l'editeur HUD d'origine restent fonctionnels en parallele : la section les pilote, elle ne les remplace pas.
- **Pont d'API propre** : le wrapper `Modules.EmotesSystem` publie des alias stables (`publishEmotesApi`) vers l'environnement isole du script externe — aucun identifiant historique renomme, persistance `7yd7/…` conservee. API publique : `IsReady`, `PlayEmoteById`, `PlayRandom`, `PlayItem`, `StopEmote`, `ToggleEmoteMode`, `ToggleFreeze`, `ToggleSpeed`, `ToggleFavoritesMode`, `ToggleAutoReload`, `Search`, `NextPage`/`PreviousPage`/`GoToPage`, `RefreshCatalog`, `SetHudEditor`, `CleanDeletedFavorites`, `GetThemeNames`, `ApplyThemeByName`, `SetConfigValue` (cles scalaires connues uniquement), `SetEmoteSpeed`, `SetRandomMode`, `GetEmotePages`, `SwitchEmotePage`, `GetCurrentPageItems`, `ToggleFavoriteItem`, `IsFavoriteItem`, `GetState`. Chaque appel refuse proprement (false + raison) si le moteur n'est pas pret, au lieu d'echouer silencieusement. Nouveaux helpers dans le corps isole : `getCurrentPageItemsNexum` (meme decoupage que la roue : categories authentiques/favoris/normaux, slot aleatoire en tete de 1re page) et `toggleModeNexum` (reprend a l'identique la sequence du bouton Changepage de la roue).
- **Limites honnetes** : la section ne fait que piloter le moteur isole existant — jouer un emote/animation, la roue, les themes personnalises et l'editeur HUD dependent toujours de ce moteur et de son chargement reseau (catalogues distants) ; rien n'est presente comme replique serveur. `CleanDeletedFavorites`/`ApplyThemeByName` dependent des references publiees du corps isole et refusent proprement si indisponibles.
- Banc : `tools/test-emotes.sh` (66 verifications). Compilation Luau OK ; inventaire confirme : 23 modules, 7 sections, F1-F8 inchanges ; bancs Fling (47), Radar (9) et refonte (18) toujours verts.

## 2026-12-13 — Construction 3.7.6 (Fling discret : diagnostic + corps invisible répliqué)

- **Diagnostic du mode discret 3.7.5 (pourquoi personne n'était projeté)** : le bloc de percussion était une instance créée côté client sous `workspace`. Sous FilteringEnabled, le serveur détruit toute instance cliente avant sa réplication : le bloc n'existait donc **jamais** pour le serveur ni pour la cible, aucun contact ne pouvait être répliqué — d'où « on ne voit rien, et personne n'est projeté ». Deuxième faute : son impulsion ~1e8 dépassait largement le pas de simulation physique (~1/240 s), donc même localement le bloc traversait la cible par tunneling sans contact franc.
- **Nouvelle approche** : la frappe discrète est la **vraie frappe du corps** (la seule mécanique qui transfère réellement de l'énergie à la cible, identique au mode continu : pose prédite chaque frame, impulsion massive réaffirmée), enveloppée d'une **invisibilité répliquée** : `BasePart.Transparency = 1` sur tout le personnage pendant la tenue du contact (cette propriété se réplique aux autres joueurs, contrairement à `LocalTransparencyModifier` qui est local), restaurée avant le retour à `oldPos`. Les autres joueurs ne voient personne percuter la cible, qui part dans le vide toute seule ; entre les frappes, le corps réapparaît à sa position d'origine.
- **Limites honnêtes** : (1) si le jeu bloque la réplication de `Transparency` sur les personnages, le corps reste visible pendant la frappe — dégradation propre en mode continu, jamais en échec silencieux ; (2) la projection elle-même dépend toujours des règles de collision du jeu (groupe Players↔Players, FilteringEnabled) : aucun script client ne peut projeter une cible que le serveur refuse de collisionner ; (3) la position du corps se réplique toujours vers la cible pendant la frappe — un observateur attentif peut voir un personnage « clignoter », mais jamais le contact.
- Ancien bloc client intégralement supprimé. Banc : `tools/test-fling3.sh` (47 vérifications). Compilation Luau OK ; inventaire inchangé (23 modules, 6 sections, F1–F8).

## 2026-12-13 — Construction 3.7.5 (Fling : mode discret par bloc transparent)

- **Nouveau mode DISCRET** (sélecteur CONTINU/DISCRET dans la carte Systèmes) : le personnage **ne bouge jamais** — aucun téléport, aucun `PlatformStand`, aucun bypass de collision sur le corps. Un bloc physique créé sous `workspace` (propriété réseau locale, `Transparency = 1` répliqué donc invisible pour tout le monde, rangé à Y=-500 entre les frappes) est posé chaque frame sur la position **prédite** de la cible et propulsé avec la même impulsion massive + spin que le mode continu : c'est le bloc qui percute, pas le joueur. Pour les autres joueurs, le personnage reste sur place ; seul l'envol de la cible est visible.
- Réutilise intégralement la visée du mode continu (`contactAimPosition`, `targetCourseFrame`, poses, `FLING_LEAD_STEPS`) : cible fixe = contact direct, cible mobile = interception prédite devant sa course, horizontale et verticale. Tenue du bloc : 4 frames, re-visée + réaffirmation de l'impulsion chaque frame.
- **Arrêt** : ré-appui sur KILL détruit le bloc immédiatement (`DISCREET_STOP`) sans toucher au personnage ; en fin de salve, le bloc est détruit et aucun retour de personnage n'est effectué (`DISCREET_DONE`). Le mode continu est inchangé (retour exact à `oldPos`).
- API module : `SetMode`/`GetMode` restaurés (continu/discret uniquement), boutons connectés dans `Init`, statut exposant `mode`/`discreet`, diagnostic `discretePartActive`. Banc : `tools/test-fling3.sh` (46 vérifications). Compilation Luau OK ; inventaire inchangé (23 modules, 6 sections, F1–F8).

## 2026-12-13 — Construction 3.7.4 (Fling : retour à l'original durci, sniper supprimé)

- **Retour au fling original** (3.5.3, ZIP `UltimateMenu-main`) : le module Fling a été restauré intégralement — pose du corps sur la position **prédite** de la cible (latence mesurée + frame + marge, régression de vitesse, accélération, arc de virage, plafond d'avance adaptatif), 6 poses directionnelles alignées sur la course, impulsion massive (~1e8) + spin, salve sans plafond jusqu'à envol confirmé ou ré-appui. Le code 3.7.3 (vol d'approche à vitesse bornée) est intégralement retiré : c'est lui qui ne touchait plus la cible.
- **Durcissement façon scripts fling reconnus** (orbit/touch fling) : chaque frame de contact, le corps est **reposé** sur le point prédit (re-visée sur la cible qui vient de bouger) et l'impulsion + la rotation sont **réaffirmées**, pendant 3 frames au lieu de 2 — au lieu de poser une fois puis attendre (la cible mobile sortait de la zone touchée avant le traitement serveur). Impulsion horizontale dirigée depuis la cible vers l'extérieur (sens de la pose), verticale dominante conservée.
- **Mode SNIPER supprimé partout** : séquence `runSniperSequence`/`touchFlingBurst`, mode/`SetMode`/`ToggleEmoteMode`, boutons CONTINU/SNIPER et caption de la carte Systèmes, signature `StartFling(targetPlayer)` simple, branche sniper de `Toggle`, connexions et champ `mode` du statut. Un seul mode désormais : appui = salve, ré-appui sur la même cible = arrêt + retour exact à la position de départ (`savedOriginCFrame`), comme l'original.
- Conservés : prédiction d'origine complète (régression, arc, interception devant la course), bypass collision local + restauration, `FallenPartsDestroyHeight`, diagnostics, nettoyage. Banc : `tools/test-fling3.sh` (30 vérifications). Compilation Luau OK ; inventaire inchangé (23 modules, 6 sections, F1–F8).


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
