# Changelog

All notable project changes are recorded here.

## 2026-12-16 — Construction 3.16.0 « Purpurox » (documentation intégrée bilingue, localisation complète, thèmes, Tout désactiver, Force de saut bêta)

- **Nom affiché PURPUROX** : titre du menu, notification de chargement et notifications visibles utilisent « PURPUROX ». L'en-tête commenté du fichier et le journal interne de démarrage (`BOOT_COMPLETE`) sont également passés en « PURPUROX » (identité 3.16.0 / `NEXUM_3_16_0_SURVEILLANCE_V35` / 2026-12-16, architecture décrite à jour). Les identifiants internes, fichiers, métadonnées et historiques restent inchangés (`MenuName="NEXUM"`, `RuntimeKey="__NEXUM_RUNTIME_V4"`, `RadarName="NEXUMRadar"`, `PC_ScriptTag`, `warn("[NEXUM]...")`, `src/NEXUM.lua`, signature `NEXUM_3_16_0_SURVEILLANCE_V35`), sans remplacement global.
- **Nouveaux services Core** :
  - `Core.Preferences` — préférences persistées (langue, thème) dans `purpurox_preferences.txt` quand l’executor autorise l’écriture ; sinon session seule.
  - `Core.Theme` — palettes sombre (défaut) et claire (`Apply`/`Get`/`GetPalette`/`Init`, événement `Theme:Changed`) ; la palette initiale est appliquée dès la construction du menu depuis les préférences.
  - `Core.Localization` — dictionnaire FR→EN unique (clé = texte source FR), `T`/`Translate`/`TranslateTo`/`SetLanguage`/`ToggleLanguage`/`RefreshGui`/`LocalizeInstance`, événement `Locale:Changed` ; changement de langue immédiat sans rechargement ni recréation du menu.
  - `Core.AllOff` — « Tout désactiver » : capture d’instantané, activation/désactivation, verrou UI et raccourcis (`F8` reste actif, `F1`–`F7` et clics bloqués), restauration exacte de l’état précédent, vitesse et langue conservées.
- **Documentation intégrée** : registre complété à 32 fiches (27 révisées + 5 nouvelles : Force de saut bêta, langue, thème, Tout désactiver, centre de documentation), 7 catégories inchangées (general 3, movement 5, players 7, radar_esp 5, mm2 5, hotkeys 1, settings 6). Chaque fiche est fidèle au code réel et entièrement bilingue FR/EN (243 clés EN). La section `commands` devient le centre de documentation : reconstruction complète à chaud sur `Locale:Changed` et `Theme:Changed`, recherche bilingue FR/EN, compteurs localisés, champs conditionnels (fonctionnement, conditions, paramètres clés, limitations, incompatibilités).
- **Localisation globale des textes visibles** : descriptions, aides, erreurs, notifications, toasts, confirmations, panneaux, diagnostics du scan serveur, cartes de surveillance (statuts, confiance, catégories, dernière anomalie, télémétrie), libellés joueurs, radar, statuts MM2 et messages du ChatSender passent par le dictionnaire ou des motifs dynamiques (≈ 400 entrées EN ajoutées cette version, total ≈ 900+ clés). Textes identiques FR/EN (libellés de champs, noms propres) présents explicitement dans le dictionnaire.
- **Interface** : navigation à 7 sections + séparateur, Paramètres épinglés en bas ; scroll interne des sections ; `buildCommandsSection` reconstruit ses enfants GUI via `rebuild()` et suit thème et langue. Réorganisation UI, modules et paramètres existants préservés.
- **Nouveaux réglages** : Force de saut (module `JumpForce`, bêta) avec carte et bascule verrouillée par Tout désactiver, `Humanoid.JumpPower` restauré à l’arrêt ; vitesses étendues : marche 0–1000, vol 10–1000 ; `Settings { DefaultLanguage="fr", DefaultTheme="dark", StorageFile="purpurox_preferences.txt" }`.
- **Corrections** : `Core.Theme` applique la palette initiale dès la construction (auparavant `Theme.Init` n’était jamais appelé au boot) ; motifs de traduction `toggleBase` et `État : ON/OFF` corrigés pour ne plus capturer les phrases contenant « : ON » ou « : OFF » en milieu de texte ; fuite de variable corrigée dans le motif « Boucle en cours » (3 captures pour 2 variables) ; « 1 ENTRÉE » → « 1 ENTRY » ; libellé « Paramètres » des fiches renommé « Paramètres clés » (`Key parameters`) pour ne pas le confondre avec la section Paramètres.
- **Documentation projet** : README FR/EN réécrit pour Purpurox 3.16.0 (24 modules, 7 sections, 32 fiches bilingues, thèmes, Tout désactiver, Force de saut bêta, limites, identifiants internes NEXUM conservés) ; `docs/architecture.md` actualisé (nouveaux services Core, navigation, documentation, paramètres, erreurs, distinction implémenté/expérimental).
- **Vérifications** : compilation Luau OK ; bancs hors ligne verts — `test-purpurox` 159/159, `test-hover` 53/53, `test-fling3` 69/69, `test-mm2autoaim` 58/58, `test-radar` 24/24, `test-emotes` 30/30, `test-refonte` 18/18.
- **Limites** : aucun runtime Roblox ici, donc rendu réel, entrées clavier/souris, persistance fichier et réplication serveur restent à confirmer en jeu ; quelques journaux internes de diagnostic (`Diag.Info`, `[FLING]`, `[TCHAT]`, `[OBJECTIF1]`) restent en français car non affichés dans l’interface ; aucun dépôt Git dans le workspace (pas de commit/SHA).

## 2026-12-15 — Construction 3.15.0 (Fling ciblé : la cible part dans le vide, jamais le joueur local)

- **Cause corrigée :** l’ancien Fling écrivait une vitesse linéaire extrême (`1e6`) et une projection vers le haut sur le `HumanoidRootPart` local tout en le téléportant sur la cible ; en cas de contact ou de réaction, c’était donc le joueur local qui partait dans le vide. Toute écriture de vitesse linéaire non nulle sur le corps local est supprimée.
- **Nouvelle frappe :** le corps local est épinglé par CFrame sur une pose de frappe cyclique autour de la cible (8 poses couvrant torse, jambes, tête et côtés, toujours en chevauchement) et ne reçoit qu’une rotation extrême (`FLING_MAX_SPIN = 1e6`) : le contact transmet l’énergie tangentielle à la cible sans translation propre. Position visée = position cible + avance prédictive (latence + une frame, plafonnée à 16 studs), relue chaque frame pour suivre une cible qui court, saute ou dash.
- **Filet de sécurité indépendant :** un thread `startPinWatchdog` surveille en permanence le corps local ; toute dérive au-delà de 12 studs, vitesse linéaire locale supérieure à 400 studs/s ou chute sous la pose est immédiatement annulée et le corps est replacé sur la pose de frappe (compteur `pinCorrections` dans les diagnostics). La boucle principale est enveloppée dans un `pcall` avec nettoyage garanti (`LOOP_ERROR`) ; les collisions et l’origine sont restaurées même en cas d’erreur.
- **Bonus cible :** si ce client possède réellement l’assemblage de la cible (rare, le serveur possédant en général les autres joueurs), des écritures directes de vitesse/rotation sur la cible la propulsent en plus du contact ; sinon le moteur les ignore. Aucune écriture locale non répliquée n’est présentée comme un effet serveur.
- **Détection fiable :** l’envol est confirmé sur deux frames consécutives (vitesse ≥ 500, gain ≥ 150 si déjà rapide, chute ≥ 80 sous l’Y de départ, ou éloignement ≥ 120 studs accompagné d’une vitesse ≥ 500 — une téléportation du jeu à vitesse retombée n’arrête donc pas le Fling). Si un mouvement suspecté retombe au contrôle suivant, il est classé comme local non répliqué (`LAUNCH_UNCONFIRMED`), les écritures directes sont désactivées et les frappes continuent. Cible remplacée (respawn) rebasée ; cible déconnectée/absente et mort locale gérées.
- **Arrêt et restauration :** succès, nouvel appui ou désactivation du bouton → arrêt, collisions restaurées (`PC_FlingSaved*` conservés), retour à l’origine tenu stable 1,25 s (rappel si dérive, vitesse > 6 ou chute sous l’origine). Respawn local en pleine séquence : arrêt propre sans téléporter le nouveau personnage vers l’ancienne position.
- **Conservé :** bouton 🔪 KILL/Fling et sa bascule, `PlayerList:SetFlingState`, `FLING_ON`/`FLING_OFF`, verdict `PhysicsDiagnostics` (texte de faisabilité actualisé), architecture et cycle de vie.
- Version 3.15.0 / `NEXUM_3_15_0_SURVEILLANCE_V34`. Banc Fling réécrit (tous les autres bancs revalidés). README FR/EN mis à jour.
- Limites : aucun runtime Roblox ici ; l’efficacité réelle de l’envoi de la cible dépend de la propriété réseau, de l’autorité serveur, des cibles ancrées et des collisions entre joueurs configurées par le jeu, et reste à confirmer en jeu.

## 2026-12-15 — Construction 3.14.0 (Bip radar synchronisé au tour du scanner + Auto Gun Récup optimisé et fermeture du menu)

- **Radar — logique sonore remplacée :** suppression intégrale de l’ancienne modulation (bip tous les 45°, pitch/volume et rythme variables selon la proximité, index de balayage). Le radar émet désormais un bip unique par tour complet, déclenché par le rebouclage réel de `sweepAngleDeg` (même référence temporelle que la barre rouge tournante, aucun second système temporel). `SweepSpeedDeg` reste à 85 et un changement futur de vitesse adapte automatiquement la cadence. Volume (`BeepVolume = 0.18`) et hauteur (`BeepPitch = 1.0`) sont fixés une seule fois à la création du son ; la distance des joueurs n’a plus aucune influence. Détection, affichage et bouton SON inchangés.
- **Auto Gun Récup — séquence événementielle :** téléportation initiale effectuée immédiatement (avant le thread de suivi), confirmation de récupération par écoute des événements d’inventaire (`Backpack.ChildAdded`, `Character.ChildAdded`, `Humanoid.Died`) et vérification par l’inventaire local, retour immédiat à la position initiale dès confirmation, suppression du `task.wait(0.03)` et de l’attente avant le premier saut. Cooldown d’attente réduit à 0,15 s et contourné à l’activation manuelle ; délai maximal configurable (`AutoGunPickupTimeout = 0.45`).
- **Fermeture automatique du menu :** le menu est fermé via `UI.MainMenu.Close()` uniquement après réussite confirmée (arme réellement présente dans l’inventaire local) et retour à la position initiale. Aucune fermeture en cas d’échec ou d’annulation.
- **Robustesse :** cas Gun déjà équipé, GunDrop absent/retiré (grâce de 2 frames pour laisser les signaux d’inventaire confirmer), Gun déplacé (suivi de la position courante), personnage mort/remplacé, position initiale illisible, timeout et annulation traités avec statuts clairs (`ÉCHEC`, `DISPARU`, `INACTIF`) ; connexions temporaires déconnectées ; aucune téléportation résiduelle après confirmation, échec ou annulation.
- Version 3.14.0 / `NEXUM_3_14_0_SURVEILLANCE_V33`. Bancs radar et MM2/Aimbot étendus. README FR/EN mis à jour.
- Limites : aucun runtime Roblox ici ; la synchronisation audio réelle, la confirmation serveur de récupération, le retour de position et la fermeture du menu restent à confirmer en jeu.

## 2026-12-15 — Construction 3.13.0 (Auto Gun Récup & Clic-TP OFF par défaut + verrou Murderer local)

- **Défauts au chargement :** Auto Gun Récup et Clic-TP sont explicitement OFF au chargement — valeurs par défaut de configuration, états initiaux (`InitialStates`), réinitialisation (`ResetToInitialStates`) et initialisation des modules (`MM2.Init`, `ClickTeleport.Init`) ; une garantie explicite est ajoutée dans `App.Bootstrap()` après `InitAll()` (états forcés à OFF, libellé/couleur du bouton Clic-TP remis sur OFF, libellé Auto Gun Récup remis sur OFF sans écraser le verrou Murderer s’il est déjà détecté).
- **Détection locale du Murderer :** nouvel état centralisé `mm2LocalIsMurderer` (StateStore + reset) alimenté par `syncLocalMurdererToMM2State()` à partir d’un vrai `Tool` correspondant à `Config.MM2.MurderTools` dans le Backpack ou le personnage du joueur local uniquement (`isRealRoleTool`, `hasLocalRoleTool`, `hasLocalMurdererRole`). Synchronisé au scan de manche, aux signaux d’inventaire (Backpack/personnage), à la mort, à la réapparition, à `Character:Added`, au changement d’environnement MM2 et à l’initialisation.
- **Auto Gun Récup grisé et inutilisable pour le Murderer :** quand le joueur local est Murderer en MM2, toute récupération active est annulée et remise à OFF, le bouton est grisé (`Disabled`/`Unavailable`, libellé « AUTO GUN RÉCUP : MURDERER », statut « VERROUILLÉ »), les clics sont ignorés et gardés, et l’activation est refusée dans `SetAutoGunPickupEnabled`, `attemptAutoGunPickup` et la boucle de récupération. Le verrou visuel est appliqué après `SetMM2Locked` pour ne pas être réactivé par le déverrouillage global hors MM2.
- **Restauration et Sheriff préservé :** dès que le joueur local n’est plus Murderer (nouvelle manche, réapparition sans couteau, sortie de MM2), l’état est remis à zéro et le bouton retrouve son apparence et son fonctionnement normaux (ON/OFF) ; un vrai Sheriff ou un innocent garde Auto Gun Récup utilisable. Détection et effets restent locaux côté client.
- Version 3.13.0 / `NEXUM_3_13_0_SURVEILLANCE_V32`. Banc `tools/test-mm2autoaim.sh` étendu (49 vérifications). README FR/EN mis à jour.
- Limite : aucun runtime Roblox ici ; le comportement réel en jeu (détection du rôle Murderer, grisement du bouton, défauts au chargement) reste à confirmer par l’utilisateur.

## 2026-12-15 — Construction 3.12.0 (Auto-activation Aimbot sur acquisition du Gun + section Général réorganisée)

- **Auto-activation Aimbot en MM2** : à chaque nouvelle acquisition du Gun (front montant détecté par `gunAutoArmed`, état centralisé `mm2AimbotAutoArmed`), l'Aimbot est déverrouillé, sa cible est fixée silencieusement sur `UpperTorso` puis il est activé via `SetEnabled(true, true)`. Tant que le Gun est possédé, l'activation est conservée et une désactivation manuelle n'est jamais écrasée (aucune réactivation tant qu'il n'y a pas de nouvelle acquisition). La perte du Gun, la mort, la réapparition et la sortie de MM2 remettent l'état à zéro : Aimbot désactivé, grisé/verrouillé et sans cible de visée (`targetPart = nil`). Hors MM2, comportement et caméra inchangés.
- **Visée `UpperTorso` stricte** : `resolveTargetPart` ne retombe plus sur `Head` ni `HumanoidRootPart` pour la préférence `UpperTorso` ; seul le `Torso` R6 reste accepté (zone équivalente) et l'absence temporaire de la partie ignore simplement la cible sans erreur.
- **Section Général réorganisée** : la carte unique « Modules système » (464 px, espace libre en bas) est scindée en deux cartes logiques alignées sur la colonne de gauche — « Perception & ciblage » (ESP, Aimbot + Head/UpperTorso, légende et note MM2, y 22→348) et « Déplacement & état » (Noclip, Invisible, Clic-TP, y 362→645). La carte « Vitesse de marche » est étirée à 283 px pour aligner les bas de colonnes (645). Thème, dimensions du menu, styles des boutons/toggles, survol sans changement de taille et tous les paramètres/éléments existants sont préservés.
- Version 3.12.0 / `NEXUM_3_12_0_SURVEILLANCE_V31`. Banc `tools/test-mm2autoaim.sh` étendu (32 vérifications : auto-activation, front montant, UpperTorso strict, carte Général, contrôles préservés).
- Limite : aucun runtime Roblox ici ; l'auto-activation réelle sur acquisition du Gun et le rendu final de la section Général restent à confirmer en jeu.

## 2026-12-15 — Construction 3.11.1 (Correction INIT Aimbot : fonctions locales UI.MainMenu hors portée)

- **Cause réelle** : `Modules.Aimbot` appelait `setBaseStrokeTrans` (ligne 10600) puis `applyHoverVisual` dans `syncTargetPartUI`. Ces deux fonctions sont **locales** à l'IIFE `UI.MainMenu` et n'existent pas dans la portée du module Aimbot : `setBaseStrokeTrans` était donc `nil`, ce qui produisait `attempt to call a nil value` pendant `Mod.Init` (via `syncTargetPartUI`). L'échec mettait Aimbot en état `FAULTED`, d'où l'avertissement légitime `OPTIONAL_DEPENDENCY_MISSING` de Hotkeys. Régression introduite par la centralisation du survol (3.10.x).
- **Correction à la source** : ajout de deux points d'entrée publics dans `UI.MainMenu` (`Menu.SetStrokeBaseTransparency`, `Menu.ApplyHoverVisual`), à côté de `Menu.SetButtonBaseColor`. `Modules.Aimbot` passe désormais par `UI.MainMenu.*` ; aucune locale privée n'est appelée hors de l'UI, aucun `pcall` ni faux succès ajouté.
- **Hotkeys** : aucune modification nécessaire — la dépendance optionnelle reste déclarée et les accès à Aimbot (`F2`, clic droit) sont déjà gardés contre `nil` et gèrent un module réellement en échec ; l'avertissement disparaît avec l'initialisation réussie d'Aimbot.
- Version 3.11.1 / `NEXUM_3_11_1_SURVEILLANCE_V30`. Banc MM2/Aimbot étendu à 25 vérifications.
- Limite : pas de runtime Roblox ici ; le démarrage réel (absence d'erreur INIT et de warning Hotkeys) reste à confirmer en exécution.

## 2026-12-15 — Construction 3.11.0 (Aimbot conditionne au Gun en MM2, verrouillage et caméra 1re personne)

- **Verrouillage centralise** : `aimbotAvailable` / `aimbotLockedReason` / `mm2LocalHasGun` dans le StateStore. Hors MM2, l'Aimbot reste disponible et inchangé. En MM2 sans Gun : bouton et choix de zone grisés (`Disabled` + `Unavailable`, libellé « AIMBOT : SANS GUN »), Aimbot forcé OFF, et garde interne dans `SetEnabled`, `Toggle`, `SetHolding`, `SetTargetPart`, `stepAimbot` ainsi que le raccourci F2 (tentative ignorée). Avec le Gun : disponible, libre à l'utilisateur, zone forcée sur `UpperTorso`.
- **Détection réelle du Gun local** : `hasLocalGun()` vérifie les `Tool` réels (`IsA("Tool")`) du Backpack et du personnage local portant un nom d'arme sheriff (pas un simple nom), suivis par événements d'inventaire (`Backpack`/personnage ajout/retrait, `CharacterAdded`, `Died`).
- **Caméra 1re personne événementielle** : à chaque nouvelle acquisition du Gun (une fois par personnage), les limites de zoom sont momentanément portées au mode 1re personne puis restaurées, sans aucune écriture par frame ; le joueur peut ensuite re-zoomer librement. Aucun effet caméra hors MM2. Perte du Gun / mort / changement de manche : état réinitialisé, aucune activation résiduelle.
- Version 3.11.0 / `NEXUM_3_11_0_SURVEILLANCE_V29`. Banc `tools/test-mm2autoaim.sh` réécrit (19 vérifications).
- Limite : aucun runtime Roblox n'est disponible ici ; la bascule caméra et les changements d'inventaire réels restent à confirmer en jeu.

## 2026-12-15 — Construction 3.10.1 (Correction du zoom au survol : suppression à la source)

- **Cause réelle n°1 — bouton flottant OpenEmote (script distant)** : `OpenEmote.lua`, chargé à distance via `SafeLoad` (bouton mobile d'emotes), contenait `setupHoverEffect(button)` qui agrandissait le bouton de 10 % au survol (`Size` ×1,1 mis à jour par `TweenService` en 0,2 s) puis le réduisait à la sortie. `SafeLoad` retire désormais cet appel du code avant exécution et ajoute une garde qui verrouille la taille du bouton (toute écriture de `Size` est annulée) avec une surbrillance douce par transparence uniquement.
- **Cause réelle n°2 — collisions de clés dans le Maid** : `SafeConnect` enregistre chaque connexion sous la clé `Signal_<eventName>` et `Maid:GiveTask` **replace** toute tâche existante portant la même clé. Tous les boutons partageant le même Maid avec les mêmes noms `HoverGlowEnter`/`HoverGlowLeave` (survol) et `Hover`/`HoverLeave`/`Click` (retour sonore) écrasaient mutuellement leurs connexions : seul le dernier élément créé conservait un survol fonctionnel. Chaque élément reçoit maintenant une clé unique basée sur un compteur (`HoverGlowEnter_<n>`, `HoverGlowLeave_<n>`, `HoverSizeLock_<n>`, `HoverAnchorLock_<n>`, `Hover_<n>`, `HoverLeave_<n>`, `Click_<n>`), donc tous les survols coexistent.
- **Garde géométrique dans `addHoverGlow`** : la taille et le point d'ancrage sont mémorisés à l'entrée du survol ; toute tentative de modification de `Size` ou `AnchorPoint` pendant que l'élément est survolé (code hérité, tween indirect, composant tiers) est immédiatement annulée. Combinée à l'absence totale d'écriture dimensionnelle dans `applyHoverVisual`/`tweenHoverProp` (seuls `BackgroundColor3` et la transparence du contour sont animés), aucune transformation dimensionnelle ne peut subsister au survol.
- **Vérification élargie** : audit de toutes les connexions `MouseEnter`/`MouseLeave`/`InputBegan` de NEXUM (aucune n'écrit `Size`/`Position`/`AnchorPoint`/`UIScale` en dehors de la garde de restauration) ; absence totale d'`UIScale`, `SizeConstraint` et `TweenSize` dans le fichier ; bibliothèque de réglages distante (`Settings.lua`) vérifiée (survol = couleurs uniquement, `UIScale` lié à la taille de la fenêtre, pas au survol).
- Version 3.10.1 / `NEXUM_3_10_1_SURVEILLANCE_V28`. Banc `tools/test-hover.sh` étendu à 53 vérifications (helpers, absence d'écritures dimensionnelles, garde géométrique, clés uniques, neutralisation OpenEmote, versions) ; bancs Emotes/MM2-Aimbot/Fling alignés sur V28.

## 2026-12-15 — Construction 3.10.0 (Survol unifie : surbrillance douce, aucun changement de taille)

- **Hover centralise** (`applyHoverVisual`, `addHoverGlow`, `Menu.SetButtonBaseColor` dans `UI.MainMenu`) : un seul systeme de surbrillance pour tous les elements interactifs du menu. Aucune ecriture de `Size`, `Position`, `AnchorPoint` ou echelle dans le survol : seuls la couleur de fond (eclaircissement subtil via `brighten`) et la transparence du contour varient.
- **Transition douce** : `TweenService` (0.12 s, Quad/Out) a l'entree et a la sortie, annulation du tween precedent, nettoyage a la destruction. Repli instantane si `TweenService` est absent.
- **Tous les elements couverts** : boutons classiques (`createButton`), toggles (`createToggleButton`), sections/categories de la barre laterale (`navButton`, desormais incluse dans le helper), onglets Scan serveur, boutons de la Liste des joueurs (carte joueur, apercu POV, actions TP/Follow/Stalk/Fling), bouton de fermeture, champs de saisie, curseurs (piste + poignee).
- **Etats preserves** : la couleur de base reste portee par `BaseColor` (selectionne = `DEEP_VIOLET` + contour `ELECTRIC_VIOLET` + barre active, distinct du simple survol) ; les elements desactives (`Disabled`/`Active=false`) ne reagissent pas ; les modules mettent a jour leur bouton via `Menu.SetButtonBaseColor` pour ne plus ecraser la surbrillance en cours.
- **Anciens calculs de survol eparpilles supprimes** : cas special TP retire, ternaires `IsHovered and brighten(...)` dans les presets, onglets, detection cheat, boutons inline, synchronisations Follow/Stalk, disponibilite Fling, choix Aimbot et toggles remplaces par le helper.
- Version 3.10.0 / `NEXUM_3_10_0_SURVEILLANCE_V27`. Nouveau banc : `tools/test-hover.sh` ; bancs Emotes/MM2-Aimbot/Fling mis a jour.

## 2026-12-15 — Construction 3.9.0 (Fling reconstruit : percussion noclip a vitesse max jusqu'au vide, retour a l'origine)

- **Bouton KILL/Fling (🔪) conserve a l'identique** dans la Liste des joueurs : meme apparence, même position, même clic, même bascule visuelle ON/OFF via `PlayerList:SetFlingState` (`FLING_ON`/`FLING_OFF`) et le même `onFling -> Fling.Toggle`.
- **Mecanique Fling entierement reconstruite** (`Modules.Fling`) : a l'activation, sauvegarde unique de la position d'origine ; chaque frame le corps local est repositionne directement par CFrame sur la position predite de la cible (latence + 1 frame, plafonnee) — les murs et obstacles ne sont jamais traverses physiquement et ne bloquent donc jamais le trajet, d'ou qu'on declenche ; bypass collision local (groupe aligne sur la cible + `CanCollide=true`, attributs historiques `PC_FlingSavedGroup`/`PC_FlingSavedCanCollide` conserves) ; impulsion lineaire et angulaire poussees au maximum exploitable (`FLING_MAX_SPEED = 1e6`, `FLING_MAX_SPIN = 1e6`) sur des poses de contact alternees. La sequence repete sans plafond tant que le bouton reste actif.
- **Fin de sequence** : envol de la cible confirme (vitesse >= seuil de projection, ou gain net si elle etait deja rapide, ou chute sous son altitude de depart) ou disparition de son personnage apres contact -> arret automatique, bouton repasse OFF et retour immediat a la position d'origine exacte. Desactivation manuelle du bouton -> arret immediat + retour a l'origine. Restauration des collisions et du `Humanoid` (PlatformStand/AutoRotate/GettingUp) dans tous les cas.
- **Anciens mecanismes supprimes** : modes Sniper / Continu / Discret, selecteur CONTINU/DISCRET et caption de la carte Systemes, `SetMode`/`GetMode`, invisibilite repliquee, `FallenPartsDestroyHeight = 0/0`, prediction/poses oldPos<->cible, frappes espacees et etats internes devenus inutiles. Aucun traitement residuel en arriere-plan.
- Version 3.9.0 / `NEXUM_3_9_0_SURVEILLANCE_V26`. Bancs : `tools/test-fling3.sh` reecrit (comportement reconstruit + bouton conserve + modes absents), `tools/test-emotes.sh` et `tools/test-mm2autoaim.sh` mis a jour.

## 2026-12-14 — Construction 3.8.4 (Aimbot conditionnel partie+gun ; section Emotes supprimee, raccourcis originaux restaures)

- **Aimbot entierement automatique** (`syncAimbotToMM2State`, appele a chaque scan de roles MM2 et au retour lobby) : ON uniquement si en partie (`inRound`) ET gun sheriff du joueur local ; OFF sinon (lobby/`UNKNOWN`, en partie sans gun, gun perdu) — reapplique a chaque scan, aucune activation residuelle, aucune dependance manuelle. Retour lobby : `stopRoundWatcher` synchronise OFF immediatement. Zone visee forcee sur `UpperTorso` a chaque activation (`SetTargetPart("UpperTorso", true)`). Remplace l'activation one-shot 3.8.2.
- **Section Emotes supprimee** : builder `buildEmotesSection`, registration sidebar, elements.* et bind intercepteur `:` retires (633 lignes) ; retour a 6 sections. Le moteur `EmotesSystem` isole et ses raccourcis clavier originaux (1-8 / pave numerique via `bindWheelHotkeys`, garde wheel visible + focus textbox) sont integrement conserves — la touche `:` redevient le raccourci natif Roblox. Aucun conflit F1-F8.
- Version 3.8.4 / `NEXUM_3_8_4_SURVEILLANCE_V25`. Bancs : `tools/test-emotes.sh`, `tools/test-mm2autoaim.sh` mis a jour.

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
