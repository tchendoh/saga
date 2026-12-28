# Règles de fonctionnement

Comment Saga décide de ce qu'il montre. La vision est dans `vision.md`, le format des fichiers dans `data.md`.

## Vocabulaire

| Notion | Livres (`medium: books`) | Série télé (`medium: tv`) |
|---|---|---|
| Unité de progression | le tome (`rr`, `gs`…) | la saison (`s01`, `s02`…) |
| Unité fine | le chapitre (`gs:c12`) | l'épisode (`s03e09`) |
| Ce qui change les noms et les termes | l'édition lue (originale ou traduite) | la version regardée (originale ou doublée) |
| Verbe dans l'interface | lire | regarder |

Dans le code et les données, une saison est rangée dans `books` : seul le vocabulaire de l'interface change.

## Règles communes

1. **Aucun spoiler, jamais.** Un personnage pas encore introduit n'apparait nulle part, pas même dans la recherche.
2. **Un nouveau visiteur commence au début** : première section du tome 1, ou premier épisode vu.
3. **Chaque information est datée** par un `since`, qui indique où elle arrive dans l'histoire : un chapitre (`gs:c12`) ou un épisode (`s03e09`).
4. **Une révélation n'est montrée qu'après** (mort, trahison, vraie identité, lien de parenté) : au chapitre suivant, ou une fois l'épisode vu. Voir « Quand une information devient visible ».
5. **Un nom qui trahit une révélation** est daté comme la révélation (Sevro « au Barca », Ramsay « Bolton »).
6. **Un lien peut prendre fin** (appartenance à un groupe, titre, relation) : `until` donne l'unité où il se termine. Avant, il est affiché comme actuel ; après, sous « Anciennement ». Une relation peut aussi se révéler fausse (`disproved`, comme Ned, « père » de Jon) : elle reste alors affichée, rayée. `until: unknown` signale une fin pas encore datée : le lien reste masqué, pour ne rien divulguer.
7. **Quand plusieurs valeurs sont visibles**, l'app affiche la plus récente ; les anciens noms restent affichés comme anciens noms.
8. **Trois niveaux de divulgâcheurs**, réglés pour chaque série :
   - « Rien » : ce qu'on sait à la position choisie (chapitre en cours ou dernier épisode vu) ;
   - « Tome fini » / « Saison finie » : ajoute ce que révèle le reste du tome ou de la saison ;
   - « Tout » : la série entière, avec un bandeau d'avertissement.
9. **Descriptions dans nos propres mots**, en français et en anglais. Aucun texte repris d'un livre, d'un wiki ou d'un guide officiel.

## Quand une information devient visible

| `since` | Visible |
|---|---|
| un tome seul (`gs`) | dès le début du tome, avant toute section |
| un chapitre (`gs:c12`) | à partir du chapitre suivant |
| un épisode (`s03e09`) | une fois cet épisode vu |
| une saison seule (`s03`) | une fois son dernier épisode vu |

Pour les livres, deux exceptions :

- **L'apparition** : un personnage est visible pendant le chapitre où il apparait. Pour les informations datées de ce même chapitre, c'est le type qui décide (24 décembre 2026) :

  | Type | Pendant le chapitre d'apparition |
  |---|---|
  | nom, surnom, couleur, titre, appartenance | montré tout de suite |
  | relation, fait, mort | au chapitre suivant |

  Un type absent de ce tableau attend le chapitre suivant. L'ancien site, lui, montre encore tout sauf la mort.
- **Le narrateur** : ce rôle est visible dès le chapitre où il est daté, puisque le titre du chapitre l'annonce.
- **Le choix de la position** montre le numéro, le titre et le narrateur de chaque chapitre, même plus loin que le lecteur (décidé par Eric le 28 décembre 2026). C'est la seule exception : ailleurs, le titre d'un chapitre à venir reste caché.

Une date dit toujours où l'information arrive vraiment, jamais un chapitre plus tard pour la cacher : c'est le filtre qui la cache. Reste une exception à corriger (voir le backlog) : un tome seul est visible dès son début : une révélation dont on ne connait pas le chapitre est donc datée du tome **suivant**.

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

Un épisode est court : on montre ce qui a été vu. Un chapitre, lui, est choisi pendant qu'on le lit : ce qui y arrive reste donc caché jusqu'au suivant.
