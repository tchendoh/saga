# Saga : vision du projet

Compagnon sans spoiler pour les grandes sagas, en livres ou en série télé. Le lecteur indique où il en est (tome et chapitre), le spectateur, le dernier épisode vu, et le site n'affiche que ce qui a été révélé jusque-là. Séries : **Red Rising** de Pierce Brown et **Game of Thrones**, la série de HBO.

Site public : [saga.chummey.com](https://saga.chummey.com).

## Principes

- **Aucun spoiler, jamais.** Un personnage pas encore introduit n'apparait nulle part, y compris dans la recherche.
- **Un nouveau visiteur commence au début du tome 1, ou au premier épisode**, jamais à la fin de la série.
- **Mobile d'abord.** L'usage principal : on lit ou on regarde un épisode, on tombe sur un nom oublié, on sort son téléphone.
- **Reconnaitre, sans tout raconter.** Une fiche doit faire dire « ah oui, c'est lui » à l'endroit où on en est : un repère concret (une scène, un geste, un surnom) vaut mieux qu'un trait vague. Les faits s'ajoutent au fil de l'histoire, mais seuls les plus marquants sont retenus : en fin de série, un personnage principal a plusieurs gros faits, pas le récit de tout ce qu'il a fait.
- **Site public.** Toutes les descriptions sont rédigées dans nos propres mots, sans reprendre les Dramatis Personae ni les textes des éditions publiées.

## Modèle de données : des faits datés

Une seule fiche par personnage. Chaque information (nom, surnom, couleur, fait, mort) porte un marqueur `since` indiquant à partir de quelle position elle est connue du lecteur.

```yaml
id: darrow
color: { value: red, since: rr }
facts:
  - since: rr
    value:
      fr: Mineur helldiver à Lykos.
      en: Helldiver miner in Lykos.
```

- Position : le **tome** (`rr`, `gs`, `ms`…), précisé par le **chapitre** (voir plus bas), ou, pour une série télé, l'**épisode** (voir « Séries télé »). Un fait marqué `gs` est visible dès qu'on commence Golden Son.
- **Règle d'écriture** : la description présente le personnage tel qu'on le découvre, sans rien annoncer de ce qui lui arrive ensuite. Une révélation (mort, trahison, vraie identité) est datée là où elle arrive et n'est montrée qu'après : au chapitre suivant, ou une fois l'épisode vu. Exemple : la mort d'Eo, datée à son chapitre de Red Rising, n'apparait qu'à partir du chapitre suivant.
- **Chapitres** (décidé et implémenté le 29 novembre 2026 : le lecteur choisit son tome, puis son chapitre) : une position peut préciser la section du tome après un deux-points.
  - `gs:c12` pour le chapitre 12, `gs:p` pour le prologue, `gs:e` pour l'épilogue.
  - Chaque tome déclare dans `series.yaml` son nombre de chapitres (`chapters: 65`), et s'il a un prologue ou un épilogue (`prologue: true`, `epilogue: true`). Les sections d'ouverture à titre propre (« The Sovereign », « The Fall of Mercury ») sont listées dans `opening`, avec un code à elles (`da:sovereign`).
  - Ordre dans un tome : sections d'ouverture, prologue, chapitres 1 à N, épilogue. Une position qui n'existe pas (`ms:c70`) est refusée au build.
  - `gs` seul garde son sens : visible dès le début du tome, avant toute section. Les données existantes restent justes et sont redatées au chapitre au fil du travail, sans être effacées.
  - Un chapitre indique où l'information arrive dans le livre ; l'app la cache pendant ce chapitre et la montre à partir du suivant. Exception : un personnage est visible pendant le chapitre où il apparait, avec ce qu'on apprend en le rencontrant, mais jamais sa mort.
- Données saisies en YAML, validées au build avec Zod.
- Règles de validation propres au projet, par exemple : aucun fait révélé avant l'introduction du personnage, chaque texte présent dans toutes les langues.
- Les fichiers de données sont indépendants du site, pour pouvoir servir plus tard à une app native (Swift, `Codable`).
- **Présences** : un fichier par tome ou par saison liste les personnages nommés dans chaque chapitre, présents ou seulement mentionnés, ou ceux qui comptent dans chaque épisode, vus ou évoqués (pas les figurants). L'introduction d'un personnage s'en déduit : on peut le chercher dès qu'on l'a rencontré, jamais avant.

## Séries télé

Première série télé : Game of Thrones (ajoutée en novembre 2026).

- Chaque **saison** joue le rôle d'un tome et déclare son nombre d'épisodes. Une position est un **code d'épisode** : `s03e09`. Une saison seule (`s03`) vaut son dernier épisode.
- Le spectateur indique le **dernier épisode vu** ; une information datée `s03e09` est montrée une fois cet épisode vu.
- Les mêmes règles anti-spoiler s'appliquent : un personnage est noté sous l'identité que le spectateur perçoit, et un personnage montré sans être nommé a besoin d'un nom ou d'un alias visible dès cette présence.
- Les résumés d'épisodes et les wikis servent à trouver et à dater les faits, jamais à être copiés : ils restent hors du dépôt.

## Groupes

Les personnages appartiennent à des groupes datés comme le reste : familles (les **maisons** de Game of Thrones et de Red Rising), maisons d'école (l'Institut), camps, factions, institutions et peuples. Chaque série peut renommer ces lignes (« Maison » plutôt que « Famille »). Les familles ont leur propre fiche (devise, région, siège), et la liste des personnages peut se regrouper par camp ou par maison. Le détail est dans `data.md`.

## Langues : interface et édition

Deux réglages distincts :

- **Langue de l'interface** : menus, boutons et descriptions des personnages.
- **Édition lue** : noms, surnoms, titres des tomes, vocabulaire de l'univers et numérotation des chapitres.

Exemple : un francophone qui lit en anglais voit « **Sevro au Barca**, surnommé *Goblin*. Membre de la maison Mars, il devient l'un des Howlers. »

- Descriptions stockées par **langue** ; noms, termes et titres stockés par **édition**.
- Les descriptions font référence aux termes avec un marqueur (`{term:howlers}`), remplacé selon l'édition choisie.
- La recherche fouille toutes les éditions à la fois.
- Par défaut, l'édition suit la langue de l'interface.

## Réglages personnels

Enregistrés dans le navigateur (`localStorage`), séparément pour chaque série. Aucun compte, aucune donnée personnelle stockée sur un serveur.

- Langue de l'interface et édition lue.
- Position de lecture.
- Thème (clair, sombre ou selon le système).
- **Niveau de spoiler** :
  - **Rien** (par défaut) : seulement ce qui est connu au début du tome choisi.
  - **J'ai fini ce tome** : ajoute ce que le tome actuel révèle ; pour une série télé, le reste de la saison. Variante envisagée : révélations floutées, qu'on touche pour les dévoiler une à une.
  - **Tout** : toute la série (équivaut à une position après le dernier tome). Signalé en permanence à l'écran par un bandeau ; un lien partagé ne l'active jamais à l'insu de celui qui l'ouvre.

Le code d'accès aux réglages est isolé dans un module `settings`, pour pouvoir le brancher plus tard sur un service avec comptes (par exemple Supabase) si la synchronisation entre appareils devient nécessaire. La position peut aussi être placée dans l'URL (`?at=gs`) pour la partager ou la mettre en favori.

## Position plus fine (plus tard)

Beaucoup de lecteurs écoutent les livres en audio et ne voient pas les numéros de chapitres. Si on découpe plus finement, piste envisagée : choisir la **partie** du tome (annoncée par le narrateur), puis un **jalon d'histoire** à l'intérieur (« Darrow vient d'arriver à l'Institut »), rédigé sans révéler la suite. Chaque jalon correspondrait en interne à une position. Un sélecteur par chapitre pourrait rester en option pour les lecteurs papier.

## Interface

- Champ de recherche toujours visible en haut, qui ignore les accents ; tolérance aux fautes de frappe prévue.
- Position de lecture dans l'en-tête (« Golden Son », chapitre ou épisode), modifiable d'un pouce.
- Liste de fiches complètes. Des fiches courtes qu'on touche pour déplier ont été essayées puis retirées (novembre 2026) : une version plus courte reste à concevoir.
- Cibles tactiles d'au moins 44 points.
- Mode sombre, selon le réglage du téléphone par défaut.
- PWA installable sur l'écran d'accueil et utilisable hors ligne (prévu).

## Stack technique

> Cette section décrit l'ancien site (`web/`). Pour le serveur MCP et l'app iOS, voir `plan-agentique.md`.

| Besoin | Choix |
|---|---|
| Base | Vite, React, TypeScript 7 |
| Lint | Oxlint (`--type-aware`) |
| Données | YAML, converti en JSON au build |
| Validation | Zod |
| Recherche | Fonction maison : accents et majuscules ignorés (tolérance aux fautes prévue) |
| Interface multilingue | Fichiers de chaînes par langue (i18next si ça grossit) |
| Hors ligne | vite-plugin-pwa (prévu) |
| Tests | Vitest |
| Hébergement | Site statique sur un serveur, déployé par GitHub Actions (validation, lint, tests, build, puis copie SCP) |

Pas de serveur ni de base de données : les données sont petites, changent rarement et sont versionnées dans git.
