# Règles de fonctionnement

Comment Saga décide de ce qu'il montre. La vision est dans `vision.md`, le format des fichiers dans `data.md`.

## Vocabulaire

| Notion | Livres (`medium: books`) | Série télé (`medium: tv`) |
|---|---|---|
| Unité de progression | le tome (`rr`, `gs`…) | la saison (`s01`, `s02`…) |
| Unité fine | le chapitre (à venir, `gs:12`) | l'épisode (`s03e09`) |
| Ce qui change les noms et les termes | l'édition lue (originale ou traduite) | la version regardée (originale ou doublée) |
| Verbe dans l'interface | lire | regarder |

Dans le code et les données, une saison est rangée dans `books` : seul le vocabulaire de l'interface change.

## Règles communes

1. **Aucun spoiler, jamais.** Un personnage pas encore introduit n'apparait nulle part, pas même dans la recherche.
2. **Un nouveau visiteur commence au début de la première unité** (tome 1, saison 1).
3. **Chaque information est datée** par un `since` : elle est visible à partir du début de cette unité.
4. **Ce qui arrive dans une unité n'est daté qu'à partir de l'unité suivante** : mort, trahison, vraie identité, lien de parenté révélé.
5. **Un nom qui trahit une révélation** est daté comme la révélation (Sevro « au Barca », Ramsay « Bolton »).
6. **Un lien peut prendre fin** (appartenance à un groupe, titre, relation) : `until` donne l'unité où il se termine. Avant, il est affiché comme actuel ; après, sous « Anciennement ». Une relation peut aussi se révéler fausse (`disproved`, comme Ned, « père » de Jon) : elle reste alors affichée, rayée. `until: unknown` signale une fin pas encore datée : le lien reste masqué, pour ne rien divulguer.
7. **Quand plusieurs valeurs sont visibles**, l'app affiche la plus récente ; les anciens noms restent affichés comme anciens noms.
8. **Trois niveaux de divulgâcheurs**, réglés pour chaque série :
   - « Rien » : ce qu'on sait au début de l'unité choisie ;
   - « Tome fini » / « Saison finie » : ajoute ce que l'unité choisie révèle ;
   - « Tout » : la série entière, avec un bandeau d'avertissement.
9. **Descriptions dans nos propres mots**, en français et en anglais. Aucun texte repris d'un livre, d'un wiki ou d'un guide officiel.

## Règles propres à la série télé

1. **Les noms sont ceux de la série**, pas ceux des livres (Yara et non Asha, Hodor et non Walder). Source : le Game of Thrones Wiki (Fandom).
2. **Les noms de la version doublée** remplacent ceux de la version originale quand ils diffèrent (Grey Worm / Ver Gris).
3. **Un personnage entre dans Saga à l'épisode où il compte pour la première fois**, vu à l'écran ou évoqué de façon importante (Lyanna Stark, Rhaegar). Les figurants nommés (un garde, une servante, un chevalier dans la foule) ne sont pas listés. Repère pratique : le personnage est nommé dans le résumé Wikipédia d'un épisode ; les cas limites se tranchent à la main. Il entre alors au **premier épisode où il est vu** à l'écran, même si Wikipédia ne le nomme que plus tard (Bronn est vu en s01e04, nommé dans le résumé de s01e06 : il entre en s01e04). Un personnage seulement évoqué entre à l'épisode où il est évoqué.

## Série télé : l'épisode

Avec la saison seule, un spectateur au milieu de la saison 3 ne verrait rien de ce que la saison 3 révèle. L'épisode règle ce problème.

Décidé :

- **Code télé usuel** : une saison s'écrit `s03`, un épisode `s03e09` dans les données (minuscules, comme tous les identifiants). L'interface l'affiche `S03E09`, le même format que tvQ (`String(format: "S%02dE%02d", …)` dans `Episode.swift`).
- **Chaque saison déclare son nombre d'épisodes** dans `series.yaml` (`episodes: 10`), pour construire le menu des épisodes.
- **Les données disent quand ça arrive** : une mort dans l'épisode 9 de la saison 3 est étiquetée `s03e09`. On ne calcule pas « l'épisode suivant » : c'est l'interface qui décide quoi montrer.
- **Un nouveau spectateur part de S01E01 vu** : la liste n'est jamais vide.
- **Le spectateur indique le dernier épisode vu** (« J'ai vu jusqu'à S03E08 »). L'app montre tout ce qui arrive dans les épisodes vus, et rien de la suite.

Attention : pour les séries télé, cette convention remplace les règles communes 3 et 4 (« visible à partir du début de l'unité », « daté de l'unité suivante »).

**Deux conventions, une par type de série** (décidé). Les livres gardent « visible à partir de » ; la télé utilise « arrive dans ». Un tome est long et se lit sur des semaines : le lecteur doit voir ses personnages dès le début, d'où le décalage des révélations au tome suivant. Un épisode est court : on note où ça arrive et on montre ce qui a été vu. À terme, les livres auront la même structure que la télé, tome + chapitre (décidé, plus tard) : le chapitre jouera le rôle de l'épisode, et Red Rising passera à la convention « arrive dans ». Il n'y aura alors qu'une seule règle.

Questions ouvertes :

- **Une étiquette sans épisode** (`s03`) voudrait dire « arrive quelque part pendant la saison 3 », donc visible seulement une fois la saison 3 entièrement vue. Les 116 fiches actuelles sont datées par saison seulement : il faudra leur ajouter l'épisode d'introduction (le wiki Fandom indique « First seen »).
- **Le format du chapitre** : quel code pour « tome + chapitre », l'équivalent de `s03e09` ?
