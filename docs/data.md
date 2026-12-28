# Données : format et règles d'écriture

Référence pour rédiger ou modifier les fichiers de `data/`. La vision d'ensemble est dans `vision.md` ; ce document décrit le format réel, validé par `web/src/model/schema.ts` (Zod) et `web/src/model/validate.ts`.

## Organisation

```
data/
  red-rising/
    series.yaml          # tomes, couleurs, groupes (liste courte), termes
    characters/
      darrow.yaml        # une fiche par personnage
  game-of-thrones-tv/
    series.yaml          # saisons, groupes (liste courte : factions, institutions)
    groups/
      stark.yaml         # une fiche par groupe qui a des choses à dire (familles)
    characters/
```

- Le nom du fichier n'a pas d'importance, mais on le fait correspondre à l'`id`.
- L'`id` est en minuscules, chiffres et tirets (`pax-telemanus`). Deux personnages qui portent le même nom ont deux `id` distincts (`pax` pour le fils de Darrow, `pax-telemanus` pour l'élève de l'Institut).
- **Une fois l'app publiée, on ne renomme plus un `id`** : c'est lui qui permet à l'app de reconnaitre un personnage (favoris, liens). Un nom révélé plus tard s'ajoute dans `names`, sans toucher à l'`id`. S'il faut vraiment renommer un `id`, on ajoutera à cette seule fiche une ligne qui rappelle l'ancien (champ à créer au premier cas).
- L'`id` n'est jamais montré au lecteur ni transmis par le serveur MCP : il peut trahir un nom à venir.
- Les données sont validées au chargement : une erreur affiche la liste de tous les problèmes trouvés.

## Qui représente quoi

Saga ne connait que quatre sortes de choses. Le même modèle sert à toutes les séries.

| Notion | Ce que c'est | Où | Exemples |
|---|---|---|---|
| **Personnage** | une personne de l'histoire | `characters/<id>.yaml` | Darrow, Jon Snow |
| **Groupe** | un ensemble de personnes auquel on appartient | liste `groups` de `series.yaml`, ou fiche `groups/<id>.yaml` | Stark, Night's Watch, Sons of Ares |
| **Appartenance** | le lien daté entre un personnage et un groupe | `memberships` dans la fiche du personnage | Jon dans la Night's Watch, de `s01e03` à… |
| **Relation** | le lien daté entre deux personnages | `relations` dans la fiche du personnage | Eo, épouse de Darrow |

Deux autres notions restent à part, pour des raisons pratiques :

- **Couleur** (`colors`) : la caste de Red Rising. C'est en principe un groupe de sorte `caste`, mais elle sert aussi à teinter la fiche et à repérer la particule du nom (« au », « of ») ; elle garde donc son propre champ. `finish` lui donne une matière dans l'app : `polished` (un métal poli, qui projette des rayons sur la page), `satin` (un métal satiné, qui l'éclaire d'une lueur diffuse) ou `glass` (un verre noir, avec des éclats et une ombre qui déborde sur la page). Sans lui, elle est mate.
- **Titre** (`titles`) : un rang ou un titre tel qu'écrit dans l'œuvre (« Lancer », « Lord of Winterfell »). Une fonction exercée au sein d'une institution (Small Council) est une appartenance, pas un titre.
  La recherche trouve un personnage par ses titres visibles, actuels ou anciens, comme par ses surnoms. Un poste qui porte un nom propre peut être les deux : les chevaliers olympiens de Red Rising appartiennent au groupe `olympic-knights` (`how: office`) et portent leur titre (« Storm Knight »).

### Les sortes de groupes (`groupKinds`)

Chaque saga déclare **ses propres sortes** dans son `series.yaml`, dans l'ordre où la fiche les montre. L'app et le serveur MCP n'en connaissent aucune d'avance.

```yaml
groupKinds:
  - id: family
    label: { fr: Maison, en: House }
    plural: { fr: Maisons, en: Houses }   # le titre de la page qui liste ces groupes
    description:                          # facultatif : ce que c'est
      fr: Une Maison est une famille…
      en: A House is a family…
  - id: school-house
    label: { fr: Maison, en: House }
    plural: { fr: Maisons, en: Houses }
    context: { fr: À l'Institut, en: At the Institute }   # facultatif : le cadre de ces appartenances
    until: rr:c44                                         # facultatif : dernière position où elles sont actuelles
```

- Après `until`, l'appartenance passe dans les anciennes (`former_groups`), pour tous les personnages à la fois. Une fiche peut préciser sa propre fin avec le `until` de l'appartenance.
- La `description` n'a pas de date : elle reste générale, vraie et sans divulgâcheur dès le début de la saga. Elle dit ce qu'est une Maison, jamais ce qui arrive à l'une d'elles.
- Le `kind` de chaque groupe doit être déclaré dans cette liste, sinon les données sont refusées.
- L'ancien site n'accepte que les sept `id` ci-dessous, mais une nouvelle saga n'a pas à s'y limiter.

| `kind` | Ce que c'est | Ligne de la fiche | Exemples |
|---|---|---|---|
| `family` | une famille, une maison noble | Famille | Stark, Lannister, Weasley, Augustus |
| `school-house` | une maison d'école, où l'on est réparti | Maison | Gryffondor ; Mars, à l'Institut |
| `side` | un camp, une puissance en guerre | Camp | la Société, la République solaire (Red Rising) |
| `faction` | un ordre, un mouvement, une religion | Allégeance | Night's Watch, Ordre du Phénix, Sons of Ares |
| `institution` | une institution où l'on exerce une fonction | Fonction | Small Council, Kingsguard, Ministère |
| `caste` | un rang social | Caste | (réservé ; voir Couleur ci-dessus) |
| `people` | un peuple, une culture, une origine | Peuple | Dothraki, Northmen, Free Folk ; les Moldus |

Pour l'ancien site seulement, une série peut renommer une ligne avec `groupLabels` dans `series.yaml`, dans les deux langues de l'interface. Game of Thrones et Red Rising appellent leurs familles des maisons :

```yaml
groupLabels:
  family: { fr: Maison, en: House }
```

La fiche affiche alors « Maison : Lannister », et le menu « Par maison ».

### La manière d'appartenir (`how`, facultatif)

| `how` | Sens | Exemple |
|---|---|---|
| `birth` | né dans le groupe | Arya, Stark |
| `marriage` | entré par mariage | Catelyn, Stark ; Cersei, Baratheon |
| `adoption` | adopté, élevé comme membre | |
| `sworn` | a juré allégeance ; s'affiche toujours comme **Allégeance**, même envers une famille | Bronn, Lannister |
| `sorted` | réparti (maison d'école) | Harry, Gryffondor |
| `office` | nommé à une fonction | Varys, Small Council |

### Écrire une appartenance

```yaml
memberships:
  - group: stark          # id d'un groupe de la série
    how: birth
    since: s01e01
  - group: night-s-watch
    since: s01e03
  - group: small-council
    how: office
    since: s01e03
    until: s04e10         # le lien prend fin : il passe sous « Anciennement »
  - group: faceless-men
    since: s05e02
    until: unknown        # fin pas encore datée : le lien reste masqué
```

- Pour chaque ligne de la fiche (Famille, Allégeance…), l'app affiche l'appartenance **la plus récente qui n'est pas terminée**. À dates égales, la dernière écrite l'emporte : on écrit donc le nom de mariage après le nom de naissance.
- La famille est toujours affichée, même si le nom la contient (« Arya Stark ») ; dans le titre de la fiche, le nom de famille mène aussi à la page de la famille.
- Les appartenances terminées et les titres terminés sont regroupés sous **Anciennement**.

### Écrire une relation

Une relation est datée comme une appartenance. On note ce que le lecteur ou le spectateur croit à ce moment-là. Elle peut ensuite prendre fin (`until`) ou se révéler fausse (`disproved`), jamais les deux :

```yaml
relations:
  - value: { type: parent, target: eddard-stark }
    since: s01e01
    disproved: s06e10     # faux : on découvre sa vraie mère
```

- **`until`** : le lien a existé puis pris fin. Il passe sous **Anciennement**, avec son type, par exemple un mariage dissous : « Tyrion Lannister (époux) ».
- **`disproved`** : le lien n'a jamais existé. Il reste à sa place, **rayé** (« Père : ~~Eddard Stark~~ »), et les lecteurs d'écran entendent « (démenti) ».
- `until: unknown` garde la relation masquée, comme pour une appartenance.
- Les faits n'ont pas de fin : on les écrit pour qu'ils restent vrais (« élevé comme le bâtard de Ned Stark » plutôt que « fils bâtard de Ned Stark »).

### Une fiche de groupe

Un groupe qui a des choses à dire reçoit sa fiche `groups/<id>.yaml`. Elle reprend `id`, `name`, `kind` et `hex`, et peut ajouter : `introduced`, `region`, `words` (devise), `sigil` (blason, dans nos mots), `seats` (sièges, qui peuvent prendre fin avec `until`), `overlords` (groupes suzerains) et `facts`. Mêmes règles de datation que les personnages. Python ne lit pas encore `sigil`, `overlords` ni `facts`, qu'aucune fiche n'utilise : il les refuse.

```yaml
id: stark
name: Stark
kind: family
hex: "#949ea8"
words:
  - value: { en: Winter Is Coming, fr: L'hiver vient }
    since: s01e01
seats:
  - value: Winterfell
    since: s01e01
```

## Chapitres : `chapters/`

Un fichier par tome, `data/<série>/chapters/<tome>.yaml`, réunit tout ce qui décrit un chapitre. Un seul endroit par chapitre : on n'a rien à garder synchronisé.

```yaml
# data/red-rising/chapters/gs.yaml
c21:
  title:
    en: Stains
  narrator: Darrow
  characters: [darrow, sevro] # les ids des personnages nommés (voir « Présences »)
  summary: # rempli avec l'éditeur (voir « Résumés »)
    fr-en: …
```

- Tout est facultatif. Un titre inconnu dans l'édition lue est omis : l'app ne montre jamais le titre de l'autre édition.
- Les titres et les narrateurs viennent de chapter-summaries.com et restent à vérifier dans les livres. Ceux de Dark Age s'arrêtent au chapitre 57 et ceux de Light Bringer manquent : Eric n'y est pas rendu.
- Le chargement refuse un chapitre écrit deux fois, un chapitre qui n'existe pas, un personnage inconnu et un personnage inscrit deux fois.
- Le fichier est relu et comparé avant d'être remplacé par l'éditeur : s'il manque quelque chose, rien n'est enregistré.

## Résumés de chapitres : `summary`

Le champ `summary` d'un chapitre, rempli avec l'éditeur local : `uv run python edit_summaries.py` dans `mcp-server/`.

```yaml
c1:
  summary:
    fr-en: Darrow se fait passer pour un Gold.
    events: # une courte phrase par évènement
      - Darrow désobéit à son oncle Narol.
    fr-fr: Darrow se fait passer pour un Or.
    en-en: Darrow passes himself off as a Gold.
    done: true # Eric a fini ce chapitre
    outdated: [en-en] # seulement s'il y a lieu
```

| Version | Texte | Noms | Écrite par |
|---|---|---|---|
| `fr-en` | français | édition anglaise | Eric : c'est l'original |
| `fr-fr` | français | édition française | Claude, à partir de l'original, puis relue par Eric |
| `en-en` | anglais | édition anglaise | Claude, à partir de l'original, puis relue par Eric |

- L'original s'écrit sans code ni marqueur : les noms anglais dans le texte français servent de repères.
- Les termes de l'édition française ne se devinent pas : ils viennent d'une liste confirmée par Eric.
- `events` sert à retrouver un chapitre à partir de ce qui vient d'arriver, et n'est jamais affiché. En français, avec les noms de l'édition anglaise.
- Les ébauches d'évènements rédigées par Claude attendent dans `local/summary-drafts.json`, hors du dépôt. Elles partent des faits, sans traduire les phrases des notes de référence, et n'entrent dans `data/` qu'une fois relues par Eric.
- `done` marque un chapitre terminé : c'est ce qui le rend prêt à traduire.
- `outdated` nomme les versions tirées d'un original qui a changé depuis. L'éditeur le tient à jour : modifier une version, ou cliquer sur « Encore bonne », la retire de la liste. Un changement fait à la main dans le YAML n'est pas détecté.

- Un résumé sera montré une fois le chapitre terminé.
- « Copier la demande pour Claude », dans l'éditeur, copie une demande de traduction pour tous les chapitres terminés dont une version manque ou est périmée, à coller dans Claude Code.
- L'éditeur réécrit le fichier du tome : les commentaires du haut sont gardés, un commentaire placé entre deux chapitres serait perdu.
- Les notes de référence affichées dans l'éditeur viennent de `sources/` et n'entrent jamais dans `data/` (voir `sources.md`).

## Page d'édition

Avec `npm run dev` (lancé dans `web/`), la page <http://localhost:5173/edit> présente une file de textes à écrire dans nos propres mots : brouillons à réécrire, morts dont l'épisode est connu, descriptions manquantes (les personnages les plus présents d'abord), devises sans français. Chaque élément montre les indices tirés des commentaires de la fiche.

- « Enregistrer » écrit le texte dans la fiche YAML, après la même validation qu'au build : une erreur est affichée et rien n'est écrit.
- La page et son API (`web/scripts/editor.ts`) n'existent qu'en développement ; le site publié ne les contient pas.
- Relisez les fiches modifiées avec git avant de commiter.

## Les tomes et le marqueur `since`

Chaque saga donne son `title` et son abréviation (`short`, deux ou trois lettres : `RR`, `GOT`). Les deux forment, avec celle du tome, le bouton de l'app : « GOT | S1 ».

Les tomes sont déclarés dans `series.yaml`, dans l'ordre de lecture, avec un identifiant court (`rr`, `gs`, `ms`, `ig`, `da`, `lb`) : lettres minuscules et chiffres, en commençant par une lettre. Pour une série télé, chaque saison joue le rôle d’un tome (`s01`, `s02`…) et déclare son nombre d’épisodes (`episodes: 10`). Les `since` et `introduced` d’une série télé désignent l’épisode où l’information apparait (`s03e09`) ; une saison seule (`s03`) vaut son dernier épisode, mais Python la refuse encore : écrire l'épisode (`s03e10`). Voir `rules.md`.

Presque chaque information d'une fiche est **datée** : elle porte un `since` qui indique à partir de quel tome le lecteur la connait.

```yaml
names:
  - value: Sevro
    since: rr
  - value: Sevro au Barca
    since: gs
```

- Une information marquée `gs` est visible dès qu'on commence Golden Son.
- Quand plusieurs valeurs sont visibles, l'app affiche **la plus récente** (dernier nom, dernière couleur, dernière maison). Les noms précédents restent affichés comme anciens noms.
- `introduced` est le tome où le personnage apparait. Avant, il n'existe nulle part dans l'app, pas même dans la recherche.

### Préciser le chapitre

Une position peut préciser la section du tome après un deux-points :

```yaml
since: gs        # dès le début de Golden Son, avant toute section
since: gs:p      # prologue
since: gs:c12    # chapitre 12
since: gs:e      # épilogue
since: da:sovereign  # section d'ouverture à titre propre
```

Chaque tome déclare ses sections dans `series.yaml` :

```yaml
books:
  - id: da
    title: Dark Age
    short: DA              # deux ou trois lettres, pour le bouton de l'app (« S2 » pour une saison)
    opening: [sovereign]   # sections d'ouverture, dans l'ordre (codes réservés : p, e, c<n>)
    prologue: true
    chapters: 92
    epilogue: false
```

- Ordre dans un tome : début du tome (`da`), sections d'ouverture, prologue, chapitres 1 à N, épilogue.
- Une position que le tome ne déclare pas (`ms:c70`, `lb:p`) est refusée au build.
- `gs` seul reste valable partout : les données sans chapitre n'ont pas à changer, on les précise au fil du travail.
- Dans l'app, le lecteur choisit son tome, puis son chapitre ; un tome commence à sa première section (ouverture, prologue ou chapitre 1). Un ancien réglage qui ne donnait que le tome devient sa première section.

## Présences par chapitre ou par épisode

Pour un livre, le champ `characters` de chaque chapitre liste les personnages nommés (voir « Chapitres ») :

```yaml
# data/red-rising/chapters/rr.yaml
c1:
  characters: [darrow, eo, kieran, leanna, narol]
```

Pour une série télé, un fichier par saison dans `appearances/`, dont les clés sont les codes d'épisode (les mêmes que dans `since` et `introduced`) :

```yaml
# data/game-of-thrones-tv/appearances/s01.yaml
s01e01: [arya-stark, bran-stark, eddard-stark]
s01e02: [arya-stark, joffrey-baratheon]
```

- Les clés sont les sections déclarées dans `series.yaml` (`p`, `c1`…, `e`, sections d'ouverture), ou les épisodes de la saison (`s01e01` à `s01e10` pour `episodes: 10`). Les identifiants sont ceux des fiches.
- **`introduced` est déduit de la première présence** quand la fiche ne le donne pas. S'il est écrit, aucune présence ne peut le précéder ; on le retire alors pour le laisser déduire.
- Un personnage est noté sous l'identité que le lecteur ou le spectateur perçoit : déguisé, il est noté sous son déguisement, sinon sa présence révèlerait le secret. Un personnage montré sans être nommé (connu plus tard sous son vrai nom) a besoin d'un nom ou d'un alias visible dès cette présence, comme pour un personnage d'abord connu par un alias.
- **Livres : on note tout personnage nommé dans le chapitre**, présent ou non : s'il est mentionné pour la première fois au chapitre 12, c'est là que le lecteur le découvre et veut pouvoir le chercher. Le fichier ne dit donc pas qui est physiquement là.
- **Télé : on note les personnages qui comptent dans l'épisode**, vus à l'écran ou évoqués de façon importante, pas les figurants nommés. Repère : ils sont nommés dans le résumé Wikipédia d'un épisode ; ils entrent au premier épisode où ils sont vus, sinon à celui où ils sont évoqués (voir `rules.md`).

## Règles anti-spoiler

- **Un chapitre indique où l'information arrive dans le livre**, tel qu'on le vérifie en le lisant : Ragnar meurt au chapitre 30 de Morning Star, sa mort porte `ms:c30`. L'app la cache pendant le chapitre 30 et la montre à partir du chapitre 31.
- **Exception : l'apparition.** Un personnage introduit au chapitre 42 (`introduced: gs:c42`) est visible pendant ce chapitre, pour qu'on le trouve en le cherchant. Son nom, ses surnoms, sa couleur, ses titres et ses appartenances datés du même chapitre sont montrés tout de suite ; ses relations, ses faits et sa mort attendent le chapitre suivant (voir `rules.md`).
- **Exception : le narrateur.** Le rôle `narrator` est visible dès le chapitre où il est daté, puisque le titre du chapitre l'annonce (voir « Narrateurs »).
- **Ce qui arrive dans un tome n'est marqué qu'à partir du tome suivant** : mort, trahison, vraie identité, lien de parenté révélé. La mort de Julian (tome 1) porte `since: gs`. Quand on connait le chapitre, on note le chapitre où elle arrive (`rr:c40`) : il n'est montré qu'à partir du chapitre suivant.
- **Un nom ou une maison qui trahit une révélation** est daté comme la révélation. Exemple : Sevro s'appelle « Sevro » en `rr` ; « au Barca » révèlerait son père.
- **Un personnage connu d'abord sous un surnom** a ce surnom dans `aliases`, et ses noms à partir du moment où ils sont révélés. Tant qu'aucun nom n'est visible, la fiche affiche « Nom inconnu » au-dessus des surnoms, et les listes et les liens le désignent par son premier surnom. Le fichier doit quand même contenir au moins un nom. Un ancien nom par lequel commence le nom actuel (`Virginia`, puis `Virginia au Augustus`) n'est pas affiché comme ancien nom.

Vérifications automatiques (`validate.ts`) :

- rien n'est révélé avant `introduced` ;
- au moins un nom est visible dès `introduced`, et une couleur aussi si la série en déclare (Red Rising) ;
- couleurs, groupes et termes existent dans la série (`series.yaml` ou `groups/`) ;
- une relation n'est pas révélée avant que son personnage cible soit introduit ;
- une mort est révélée après le tome d'introduction.

Ces règles ne détectent pas un spoiler écrit dans le texte d'une description : la relecture reste nécessaire.

## Deux réglages de langue

L'app distingue :

- **la langue de l'interface** (`fr`, `en`) : menus et **descriptions** ;
- **l'édition lue** (`en`, `fr`) : **noms, surnoms, titres et vocabulaire de l'univers**.

Un francophone qui lit l'édition anglaise voit donc des descriptions en français avec les termes anglais.

### Textes de l'édition (noms, termes)

Une chaîne simple si elle est identique dans toutes les éditions, sinon une valeur par édition :

```yaml
names:
  - value: Darrow au Andromedus          # identique partout
    since: gs
  - value: { en: The Jackal, fr: le Chacal }
    since: rr
```

### Descriptions (faits et mort)

Toujours en `fr` **et** en `en`, rédigées naturellement dans chaque langue (pas de traduction mot à mot) :

```yaml
facts:
  - since: rr
    value:
      fr: Le poète de la Maison Mars.
      en: The poet of House Mars.
```

## Marqueurs de termes : `{term:id}`

Un terme de l'univers qui change selon l'édition ne s'écrit pas en dur dans une description. On le déclare une fois dans `series.yaml` :

```yaml
terms:
  - { id: howlers, name: { en: Howlers, fr: Hurleurs } }
  - { id: institute, name: { en: the Institute, fr: l'Institut } }
```

puis on l'insère avec un marqueur dans les deux langues de la description :

```yaml
facts:
  - since: gs
    value:
      fr: Chef des {term:howlers}.
      en: Leader of the {term:howlers}.
```

- Le marqueur est remplacé par le terme de **l'édition lue**, quelle que soit la langue de l'interface.
- Fonctionne dans les faits (`facts`) et la mort (`death`).
- Un marqueur qui pointe vers un terme absent de `series.yaml` est une erreur de validation.
- Les articles et accords restent dans la phrase : le terme est un groupe nominal. Si un article change selon l'édition, on peut l'inclure dans le terme (`l'Institut`), mais il faut alors l'écrire partout de la même façon.
- Code : `termIds` et `resolveTerms` dans `web/src/model/text.ts`.

- **Une caste s'écrit toujours avec un marqueur** (`{term:red}`), pour dire « Red » ou « Rouge » comme la pastille. Les formes accordées sont des termes à part : `gray-f` (Grise), `gold-s` (Ors), `red-adj` (rouge). Dans le YAML, un texte qui commence par un marqueur se met entre guillemets.

Les termes français non vérifiés dans les livres sont signalés par un `TODO` dans `series.yaml`.

## Brouillons

Un fait marqué `draft: true # à réécrire` est un texte importé, à reformuler dans nos mots avant de faire connaitre le site.

- Un brouillon peut n'exister qu'en une langue.
- Les brouillons sont des instantanés par tome : seul le plus récent visible est affiché, alors que les faits réécrits s'additionnent.

## Anciennes fiches (`legacy`)

Une fiche de personnage marquée `legacy: true` vient de l'ancienne base et n'a pas été revue. Le marqueur ne s'applique qu'aux personnages : les fiches de groupe ne le portent pas. En décembre 2026, toutes les fiches de personnages de Game of Thrones ont été vidées et marquées ainsi : il ne leur reste que l'identifiant, le premier nom avec son introduction, et la photo.

- **Avant toute modification**, une ancienne fiche est refaite à neuf : on garde l'identifiant et la photo (`portrait`), on réécrit tout le reste selon les règles actuelles (introduction, noms, appartenances, relations, faits), et on retire `legacy`.
- Le nom et l'introduction d'une ancienne fiche sont à vérifier : ils viennent de l'ancienne base.

## Narrateurs

Le rôle `narrator` est daté comme le reste :

```yaml
roles:
  - value: narrator
    since: ig
```

Les narrateurs remontent en haut de la liste, juste après le protagoniste.

On date le rôle au premier chapitre que le personnage raconte (`ig:c6`). Exception à la règle des chapitres : le titre du chapitre annonce son narrateur, le rôle est donc visible dès ce chapitre, pas seulement à partir du suivant.

## Écrire une bonne description

Le lecteur cherche un nom qu'il a oublié : la description doit lui permettre de **reconnaitre** le personnage, pas seulement de le résumer.

- **Un repère concret** plutôt qu'un trait vague : une scène de première rencontre, un détail physique, une habitude, un surnom, son lien avec Darrow ou son groupe.
- **La première scène n'est pas un spoiler** : le lecteur qui cherche ce nom l'a déjà rencontré. Ce qui suit cette scène en est un.
- **Éviter les débuts interchangeables** (« Élève de l'Institut, … ») : dire ce qui le distingue des autres élèves.
- **Une ou deux phrases**, lisibles d'un coup d'œil sur un téléphone.
- **Dans nos propres mots** : ne pas reprendre les Dramatis Personae ni les textes publiés. Les wikis et pages de fans servent à vérifier les faits, pas à copier.

Exemple :

| À éviter | Mieux |
|---|---|
| Élève de l'Institut, brutal et autoritaire. | Le colosse de la Maison Mars qui impose sa loi par la peur dès les premiers jours. |
