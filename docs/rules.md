# Règles de fonctionnement

Comment Saga décide de ce qu'il montre. La vision est dans `vision.md`, le format des fichiers dans `data.md`.

## Vocabulaire

| Notion | Livres (`medium: books`) | Série télé (`medium: tv`) |
|---|---|---|
| Unité de progression | le tome (`rr`, `gs`…) | la saison (`s1`, `s2`…) |
| Unité fine (à venir) | le chapitre (`gs:12`) | l'épisode (`s3:9`) |
| Ce qui change les noms et les termes | l'édition lue (originale ou traduite) | la version regardée (originale ou doublée) |
| Verbe dans l'interface | lire | regarder |

Dans le code et les données, une saison est rangée dans `books` : seul le vocabulaire de l'interface change.

## Règles communes

1. **Aucun spoiler, jamais.** Un personnage pas encore introduit n'apparait nulle part, pas même dans la recherche.
2. **Un nouveau visiteur commence au début de la première unité** (tome 1, saison 1).
3. **Chaque information est datée** par un `since` : elle est visible à partir du début de cette unité.
4. **Ce qui arrive dans une unité n'est daté qu'à partir de l'unité suivante** : mort, trahison, vraie identité, lien de parenté révélé.
5. **Un nom qui trahit une révélation** est daté comme la révélation (Sevro « au Barca », Ramsay « Bolton »).
6. **Quand plusieurs valeurs sont visibles**, l'app affiche la plus récente ; les anciens noms restent affichés comme anciens noms.
7. **Trois niveaux de divulgâcheurs**, réglés pour chaque série :
   - « Rien » : ce qu'on sait au début de l'unité choisie ;
   - « Tome fini » / « Saison finie » : ajoute ce que l'unité choisie révèle ;
   - « Tout » : la série entière, avec un bandeau d'avertissement.
8. **Descriptions dans nos propres mots**, en français et en anglais. Aucun texte repris d'un livre, d'un wiki ou d'un guide officiel.

## Règles propres à la série télé

1. **Les noms sont ceux de la série**, pas ceux des livres (Yara et non Asha, Hodor et non Walder). Source : le Game of Thrones Wiki (Fandom).
2. **Les noms de la version doublée** remplacent ceux de la version originale quand ils diffèrent (Grey Worm / Ver Gris).
3. **Seules les apparitions à l'écran comptent.** Un personnage seulement mentionné n'est pas introduit.

## À décider : l'épisode

Avec la saison seule, un spectateur au début de la saison 3 ne voit rien de ce que la saison 3 révèle, même s'il en est à l'avant-dernier épisode. L'épisode réglerait ce problème.

Proposition, conforme à `vision.md` :

- une position s'écrit `s3:9` (saison 3, épisode 9) ; `s3` seul reste synonyme de « début de la saison 3 » : les données existantes restent valides ;
- le spectateur choisit sa saison puis, s'il le veut, son épisode ;
- **la position `s3:9` veut dire « au début de l'épisode 9 »** : on a vu les épisodes 1 à 8, pas encore le 9 (décidé). C'est la même logique que `s3`, « au début de la saison 3 » ;
- la règle 4 s'applique donc à l'épisode : ce qui arrive dans `s3:9` est daté `s3:10`. Une révélation dans le dernier épisode d'une saison est datée du début de la saison suivante (`s4`).

Questions ouvertes :

- **Le nombre d'épisodes de chaque saison** doit-il être déclaré dans `series.yaml` (10, 10, 10, 10, 10, 10, 7, 6 pour Game of Thrones), pour construire le menu des épisodes ?
- **L'épisode est-il facultatif dans les données ?** Une fiche datée seulement par saison resterait valide, mais moins précise.
- **Le chapitre pour les livres** : le même mécanisme servirait (`gs:12`). Le fait-on en même temps, ou plus tard ?
