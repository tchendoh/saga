# Saga

Compagnon sans divulgâcheur pour les grandes sagas : le lecteur indique où il en est, et Saga ne montre que ce qui a été révélé jusque-là.

## Projet actif

Le projet actif est le **serveur MCP en Python** (`mcp-server/`), puis l'**app iOS** (`ios/`, plus tard). Le plan et l'ordre de travail sont dans `docs/plan-agentique.md`.

`web/` est l'**ancien site** (React, TypeScript, Zod), mis de côté le 28 décembre 2026. saga.chummey.com ne montre plus que la page d'attente de `placeholder-site/` :

- Ne pas s'en servir comme référence d'architecture ou de code pour le serveur MCP ou l'app.
- Ne pas le modifier, sauf demande explicite.
- Il ne lit pas le format actuel de `data/` (`chapters/` a remplacé `appearances/` pour Red Rising) : `npm run data`, `npm run dev` et la page `/edit` échouent tant qu'il n'est pas adapté.

## Dossiers

- `data/` : les fiches en YAML, communes à tous les projets. C'est la source de vérité.
- `docs/` : la documentation (voir plus bas).
- `sources/` et `local/` : textes de tiers et fichiers de travail, hors du dépôt. Ne jamais les commiter ni en publier le texte.

## Documentation

- `docs/plan-agentique.md` : architecture et étapes du projet actif.
- `docs/rules.md` : ce que Saga montre ou cache selon la position. À lire avant de toucher au filtre.
- `docs/data.md` : format des YAML et règles d'écriture des fiches. À lire avant de modifier `data/`.
- `docs/sources.md` : licences et attributions.
- `docs/vision.md` : principes du produit. Les parties sur l'interface et la pile technique décrivent l'ancien site.
- `docs/backlog.md` : idées, travaux et décisions en attente. Y noter ce qui est remis à plus tard.

## Commandes du serveur MCP

Dans `mcp-server/` : `uv run pytest` lance les tests, `uv add <paquet>` ajoute une dépendance. `uv run python export_app.py` produit les fichiers de l'app iOS (`export/v1/<saga>.<langue>-<édition>.json`, quatre par saga), à relancer après une modification de `data/`. L'app reçoit la version `fr-en` de Red Rising et de Game of Thrones, mais n'ouvre encore que Red Rising. `uv run python edit_summaries.py` ouvre l'éditeur local des résumés de chapitres (http://localhost:8765) ; dans VS Code, Cmd+Shift+B puis « summaries ».

Parcours des données dans `mcp-server/app/` : `loading.py` lit et valide les YAML (`group_sheets.py` pour les fiches de groupe), `positions.py` donne l'ordre de lecture, `visibility.py` contient les règles, `search.py` trouve un personnage parmi les noms connus du lecteur, `character_view.py` construit la fiche filtrée. `versions.py` en tire les fichiers de l'app. Rien ne sort du serveur sans passer par `character_view.py`.

## App iOS

Projet Xcode dans `ios/saga/`. `Models/SagaContent.swift` lit le fichier de versions et choisit la fiche selon la position ; `Models/CharacterSheet.swift` décrit une fiche. `Models/CharacterSearch.swift` cherche parmi les noms connus, et `Models/SoundMatch.swift` rapproche par le son un nom mal écrit (à régler avec `Views/NameTestView.swift`, versions Debug seulement). `Models/SpokenQuestion.swift` tire le nom d'une question comme « C'est qui, Sevro ? ». Dans `Views/`, `CharacterListView.swift` est l'écran d'accueil, `CharacterSheetView.swift` montre une fiche, `GroupView.swift` montre un groupe et sa sorte (membres comptés par `Models/KnownGroup.swift`) et `SheetLabels.swift` accorde les libellés. `CharacterCard.swift` est la carte d'un personnage dans une liste, `CharacterName.swift` son nom en Alegreya, `Tag.swift` l'étiquette commune (caste, mort, narration), et `StyleLabView.swift` sert à essayer des styles (versions Debug seulement). `Models/ReadingPosition.swift` avance et recule dans la saga, `Models/Bookmarks.swift` retient le chapitre où on laisse chaque tome, `BottomBar.swift` est la barre du bas de chaque écran (loupe et résultats, ile, micro), `BookMenu.swift` est le bouton du tome en haut, `PositionIsland.swift` est l'ile qui montre le chapitre et s'ouvre en carte (`ChapterDial.swift`, une règle à glisser) pour en changer, `PositionPickerView.swift` demande au premier lancement où le lecteur est rendu, et `ContentView.swift` retient sa position, une par saga.

- Le fichier contient toute la saga : ses fiches brutes restent `private`, et le reste de l'app passe par `characters(at:)` et `character(id:at:)`.
- Ne jamais afficher un `id`.
- Rien de propre à une saga dans le code Swift : les sortes de groupes, leurs libellés et les couleurs des castes viennent du fichier.
- Les fichiers de `Data/` sont copiés par `export_app.py` : ne pas les modifier à la main.

## Règles du serveur MCP

- Python lit directement les YAML de `data/` et les valide avec Pydantic. Il ne dépend pas de `web/`.
- Le filtre est du code ordinaire, testé sans IA : le serveur ne transmet jamais un fait qui dépasse la position reçue.
- La position est obligatoire dans chaque outil, et chaque réponse la rappelle.
- Un personnage pas encore introduit et un nom inventé reçoivent la même réponse.
- Les noms d'outils et de paramètres sont en anglais (`get_character`) ; les docstrings et les messages destinés au modèle sont en français.

## Attention

- Le dépôt GitHub est public : les résumés de `sources/` ne servent que de référence dans l'éditeur local. Ne jamais en copier le texte dans `data/`, ni les servir ailleurs.
- Un push sur `main` publie seulement `placeholder-site/`. L'ancien site n'est plus une contrainte pour le format des données, et on ne lance plus `npm run data`.
