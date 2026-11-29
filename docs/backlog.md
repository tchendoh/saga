# Backlog

## Technique

- **Alléger Zod dans le navigateur.** Les données arrivent déjà validées en JSON (`npm run data`), mais Zod reste dans le bundle (380 Ko) parce que `settings.ts` valide les réglages lus dans `localStorage`. Options : garder tel quel, passer à `zod/mini`, ou valider les réglages à la main.
- **Déplacer `yaml` dans `devDependencies`** : il ne sert plus qu'au script de build.
- **PWA** : installable sur l'écran d'accueil de l'iPhone et utilisable hors ligne (`vite-plugin-pwa`). Les icônes sont prêtes. Nécessite le HTTPS sur saga.chummey.com.

## Données Red Rising

- **Trier les personnages du tome 1** : chaque fiche importée porte un `TODO` pour indiquer si le personnage apparait déjà dans Red Rising (passer `introduced` et les premières entrées à `rr`).
- **Réécrire les brouillons** (`draft: true # à réécrire`) dans nos propres mots, en français et en anglais, avant de faire connaitre le site.
- **Avancer la date de sept morts** importées trop tard (marquées d'un `TODO`).
- **Extraire les relations** des anciennes descriptions (« fils de », « épouse de »…) et des liens de clientèle conservés en commentaires.
- **Personnages secondaires du tome 1** à ajouter (famille de Darrow à Lykos, élèves de l'Institut…).
- **Exploiter les résumés de chapitres** (chapter-summaries.com, extraits dans `sources/chapter-summaries/red-rising/chapters.json`, hors du dépôt, par `scripts/extract-chapter-summaries.ts`). Résumés générés par un modèle de langue : tout est à confirmer dans les livres, et rien n'est copié tel quel. Dans l'ordre :
  1. Première apparition de chaque personnage (tome et chapitre), pour vérifier `introduced` et trouver les personnages manquants.
  2. Révélations et morts, avec leur tome.
  3. Narrateurs par chapitre (donnés par les titres à partir d'Iron Gold).
  4. Lieux et groupes.
  5. Surnoms et vrais noms, avec leur tome de révélation.
  6. Changements d'allégeance et de titre.
  7. Faits marquants pour se rappeler d'un personnage.
- **Présences par chapitre** : un fichier par tome, organisé par chapitre (`data/red-rising/appearances/gs.yaml` : `c1: [darrow, sevro]`), que le build inverse pour chaque fiche. Pré-rempli à partir des résumés de chapitres, puis vérifié.
  - Les fichiers notent tout personnage nommé, présent ou non (décidé le 29 novembre 2026). « Vu pour la dernière fois » demanderait de distinguer les présents des simples mentions (Eo, morte au chapitre 5, est nommée jusqu'au chapitre 44) : à décider si on le construit.
  - Les six tomes sont pré-remplis (`appearances/rr.yaml` à `lb.yaml`). À partir d’Iron Gold, « Pax » désigne le fils de Darrow. Attention : « the Pax » est aussi un vaisseau, que le pré-remplissage a pu confondre avec Pax au Telemanus.
  - Recherche : les personnages présents au chapitre en cours passent en tête, puis ceux vus récemment.
  - Une présence au chapitre 42 est visible dès le chapitre 42. Rien d'après la position du lecteur n'est utilisé, ni pour l'affichage ni pour le classement, et le nombre total d'apparitions n'est jamais montré, pour ne pas laisser deviner une mort.
  - Un personnage déguisé ou à l'identité cachée est noté sous l'identité que le lecteur perçoit, sinon sa présence révèlerait le secret.
  - `introduced` pourrait être déduit de la première présence au lieu d'être écrit à la main.
- **Apparence des personnages** : description sommaire (« petit », « grande et belle ») tirée des wikis, pas des résumés, et datée par tome avec `since` (cicatrices, changements de couleur).
- **Vérifier les termes de l'édition française** (titres, couleurs, allégeances, particules), marqués `TODO` dans `series.yaml`, ainsi que « of » / « O' » dans l'édition anglaise.

## Interface

- **Photos qui changent avec la saison** : `portrait` deviendrait une liste datée (`since`), comme les noms, pour qu'une photo de saison avancée ne révèle pas l'apparence future d'un personnage (blessure, tenue, âge). La photo affichée serait la plus récente visible.
- **Mode clair** (le site est en mode sombre seulement), avec une variante lisible pour les couleurs White et Silver.
- **Onglet Lexique** : lieux, groupes (familles, factions, institutions), grades et couleurs.
  - Allégeances : afficher leurs membres connus au tome choisi, à partir des fiches.
  - Données à ajouter dans `series.yaml` : un `introduced` par allégeance (la République solaire et le Dominion de la Bordure n'existent pas au tome 1, leur nom ne doit pas apparaitre avant) et des faits datés avec `since`, comme pour les personnages.
- **Position plus fine que le tome** : le choix du chapitre existe. Restent les parties et jalons d'histoire pour qui écoute en audio, voir `vision.md`.
