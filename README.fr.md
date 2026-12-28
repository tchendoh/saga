# Saga

*[English version](README.md)*

Un compagnon de lecture ou de binge-watching sans spoiler pour les grandes sagas, en livres ou en série télé. Vous indiquez où vous en êtes dans l'histoire, et le site n'affiche que ce qui a été révélé jusque-là. Séries : **Red Rising** de Pierce Brown et **Game of Thrones**, la série de HBO.

Le site ([saga.chummey.com](https://saga.chummey.com)) est en restructuration et montre une page d'attente.

## Fonctionnement

Chaque information sur un personnage (nom, surnom, couleur, maison, allégeance, titre, fait, mort) indique à partir de quel tome, ou de quel chapitre, le lecteur la connait :

```yaml
names:
  - value: Sevro
    since: rr        # Red Rising
  - value: Sevro au Barca
    since: gs        # Golden Son : le nom de famille révèlerait son père
aliases:
  - value: Ares
    since: ms:c7     # Morning Star, chapitre 7 : il porte le casque d'Arès
```

- Un personnage pas encore apparu n'existe nulle part dans l'app, pas même dans la recherche.
- Ce qui arrive dans un chapitre (une mort, une trahison, une vraie identité) n'apparait qu'à partir du chapitre **suivant** ; ce qui est daté d'un tome entier, à partir du début de ce tome.
- Un nouveau visiteur commence toujours au début du tome 1.

Deux réglages sont distincts : la **langue de l'interface** (menus et descriptions) et l'**édition lue** (noms des personnages, titres des tomes et vocabulaire de l'univers). Un francophone qui lit l'édition anglaise voit les noms anglais avec des descriptions en français.

## Parcours des données

```
data/**/*.yaml  →  npm run data  →  web/src/generated/data.json  →  site
                   (schéma Zod + règles anti-spoiler)
```

Les données sont rédigées à la main en YAML, une fiche par personnage. Le script de build les valide avec un schéma Zod et des règles anti-spoiler propres au projet, puis écrit du JSON. Le navigateur n'analyse jamais de YAML, et des données invalides ne peuvent pas être déployées. Le JSON est indépendant du site, pour pouvoir servir plus tard à une app native.

## Développement

Nécessite **Node 26** (le script de build exécute le TypeScript directement dans Node).

```bash
cd web
npm install
npm run dev        # valide les données, puis lance Vite
```

| Commande | Rôle |
| --- | --- |
| `npm run data` | Valide `data/` et écrit `web/src/generated/data.json` |
| `npx vitest run` | Lance les tests, dont la validation des vraies données |
| `npm run lint` | Analyse le code avec oxlint (avec les types) |
| `npm run build` | Génère les données, vérifie les types et construit `web/dist/` |

Le site de `web/` est mis de côté et ne lit pas le format actuel des données. Un push sur `main` publie seulement `placeholder-site/` par GitHub Actions.

## Documentation

- [docs/vision.md](docs/vision.md) : objectifs et principes
- [docs/data.md](docs/data.md) : format des données et règles anti-spoiler, pour rédiger les fiches
- [docs/backlog.md](docs/backlog.md) : la suite

## Avertissement

Saga est un projet de fan non officiel, sans lien avec Pierce Brown ni ses éditeurs. Toutes les descriptions sont rédigées dans nos propres mots.
