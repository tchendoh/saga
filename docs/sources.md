# Sources et attributions

Les sources tierces sont téléchargées dans `sources/` (hors du dépôt) pour vérifier et dater les fiches. Ce document indique d'où vient chaque source, sous quelle licence, et ce qu'on a le droit d'en faire. L'écran « Crédits » de l'app doit reprendre la colonne « Attribution » de toutes les sources dont le texte est publié.

## Règle générale

- **Les faits** (qui apparait à quel chapitre, qui meurt, quel surnom) ne sont pas protégés : on peut les tirer de n'importe quelle source, à condition de les vérifier.
- **Le texte** (un résumé, une description) ne peut être publié que si sa licence le permet, et avec l'attribution qu'elle exige.
- Une source sans licence explicite est sous tous droits réservés : on n'en publie jamais le texte, même reformulé de près.

## Red Rising

| Source | Contenu | Licence | Publication du texte |
|---|---|---|---|
| [Chapter Summaries](https://chapter-summaries.com/) | Résumés par chapitre des tomes (`sources/chapter-summaries/red-rising/`), extraits par `web/scripts/extract-chapter-summaries.ts` | Aucune licence indiquée : tous droits réservés | **Interdite.** Sert seulement à repérer des faits, à confirmer dans les livres, et de référence dans l'éditeur local des résumés (`mcp-server/edit_summaries.py`). Vérifié de nouveau le 26 décembre 2026 : toujours ni licence ni conditions d'utilisation, et aucune adresse pour demander la permission. Les résumés de l'app devront être rédigés par nous. |

Selon sa page [About](https://chapter-summaries.com/about/), le site génère ses résumés avec un modèle de langue à partir des livres, avec une révision humaine seulement ciblée : tout fait qui en vient est à confirmer dans le texte.

## Game of Thrones (série télé)

| Source | Contenu | Licence | Attribution |
|---|---|---|---|
| [Wikipédia (anglais)](https://en.wikipedia.org/) | Section « Plot » des pages d'épisodes (`sources/episode-plots/`), par `local/wikipedia-episode-plots.ts` | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | « Résumés adaptés de Wikipédia, sous licence CC BY-SA 4.0 », avec un lien vers la page de chaque épisode |
| [Game of Thrones Wiki (Fandom)](https://gameofthrones.fandom.com/) | Apparitions, maisons et affiliations (`sources/episode-summaries/`), par `local/fandom-episode-summaries.ts`, `local/got-appearances.ts` et `web/scripts/fandom-groups.ts`; noms des personnages (voir `docs/rules.md`) | [CC BY-SA 3.0](https://creativecommons.org/licenses/by-sa/3.0/) | « Données tirées du Game of Thrones Wiki (Fandom), sous licence CC BY-SA 3.0 », avec un lien vers le wiki |
| [TVmaze](https://www.tvmaze.com/) | Liste des épisodes (`episodes.json`), par l'[API TVmaze](https://www.tvmaze.com/api) | [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/) | « Données d'épisodes fournies par TVmaze », avec un lien vers tvmaze.com |
| [An API of Ice and Fire](https://anapioficeandfire.com/) | Faits de départ des fiches (nom, saison d'introduction, genre, maisons), par `web/scripts/import-got.ts` | [BSD 3-Clause](https://github.com/joakimskoog/AnApiOfIceAndFire/blob/master/LICENSE.md) pour le code de l'API. Les données elles-mêmes sont déclarées propriété de George R. R. Martin, utilisées sans revendication de propriété : aucune licence ne nous est accordée sur elles | Aucune requise : on n'en tire que des faits, jamais de texte |

## Polices de l'app

| Police | Usage | Licence | Attribution |
|---|---|---|---|
| [Alegreya](https://github.com/huertatipografica/Alegreya) | Noms des personnages (`ios/saga/saga/Fonts/`) | [SIL Open Font License 1.1](https://openfontlicense.org/), dont le texte est livré avec la police | « Alegreya, © 2011 The Alegreya Project Authors, sous licence SIL OFL 1.1 » |

## Conditions CC BY-SA

Pour tout texte publié qui vient d'une source CC BY-SA, même modifié :

1. **Attribution** : nommer la source et la licence, avec un lien vers la page d'origine et vers la licence.
2. **Partage dans les mêmes conditions** : ce texte reste sous la même licence. Ça vise seulement le texte adapté, pas le code de l'app ni nos propres fiches.
3. **Indiquer les modifications** : préciser « adapté de » quand le texte a été changé.
