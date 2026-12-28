# Saga iOS : plan d’apprentissage en IA agentique

Dec 19, 2026 · @Eric Chandonnet

## Le pitch

Saga aide les lecteurs de grandes sagas à se retrouver parmi les personnages, sans jamais révéler ce qui vient après leur position dans l’histoire. Le projet sert de terrain d’apprentissage pour un profil en IA agentique, autour d’un fil conducteur : **un agent puissant, relié à un serveur qui ne lui transmet jamais un fait futur**.

La promesse porte sur le serveur, pas sur le modèle : un modèle comme Claude connait probablement déjà ces histoires et peut répondre de mémoire.

**Le message pour un recruteur :** « J’ai construit un agent IA relié à des données réelles, avec des garde-fous vérifiables et des tests automatisés, et je l’ai intégré nativement dans une application iOS. »

## Architecture

Le filtre Python est le cœur du système : il applique le garde-fou anti-divulgachage aux données, pour le serveur MCP comme pour le fichier livré avec l’app. Aucune des trois façons de l’utiliser ne coute de jetons d’IA au développeur.

1. **Les fiches dans l’app iOS, sans IA** : consultation des personnages filtrés selon la position du lecteur. C’est le cœur du produit, du filtrage de données classique.
2. **L’assistant dans l’app, avec Foundation Models** : le modèle d’Apple tourne sur l’iPhone de l’usager (gratuit, privé). Ses outils Swift (protocole `Tool`) lisent les fiches gardées sur l’appareil. Exige un appareil compatible avec Apple Intelligence.
3. **Le serveur MCP dans Claude** : les abonnés à Claude ajoutent le connecteur eux-mêmes et posent leurs questions dans Claude. Leur abonnement paie le travail du modèle.

Un relais vers l’API de Claude n’est pas offert au public, faute de modèle d’affaires pour couvrir les jetons. Il pourrait servir uniquement aux démos, avec une limite très basse.

Pour être utilisable dans l’application Claude, le serveur doit être accessible sur Internet en HTTPS. L’app n’en a pas besoin.

## Décisions (23 décembre 2026)

- **On repart des données.** Le serveur est un projet neuf : il lit directement les YAML de `data/` et les valide avec Pydantic. Le site de `web/` n’est plus une référence, et le filtre Python devient la version de référence des règles de `rules.md`.
- **L’usager indique sa position** (tome et chapitre, ou dernier épisode vu). Dans l’app, c’est le code Swift qui l’applique : le modèle d’Apple ne la fournit pas. L’app pourra aussi aider l’usager à trouver où il est rendu. Dans Claude, l’usager la donne dans la conversation et Claude la transmet à l’outil.
- **La position est obligatoire**, et chaque réponse la rappelle, pour que l’usager remarque une erreur.
- **Un personnage pas encore introduit et un nom inventé reçoivent la même réponse** : « Aucun personnage de ce nom à cette position. »

## Décisions (26 décembre 2026)

**L’app fonctionne hors ligne, avec un fichier de versions.**

- Le filtre reste en Python. Pour chaque personnage, il produit une nouvelle version de la fiche seulement quand elle change. L’app applique une seule règle : prendre la dernière version atteinte par le lecteur.
- Avec Red Rising : 347 versions pour 99 fiches, au lieu de 31 263 fiches pour une copie complète par position. Un test vérifie que la règle redonne la bonne fiche à chacune des 419 positions.
- Le format : chaque version est complète, les champs vides sont omis, un groupe porte sa sorte et une relation porte l’`id` du personnage lié. Pas de `is_new` : un personnage est nouveau quand le lecteur est exactement au `from` de sa première version. Le genre (`gender`) sert à accorder « époux » ou « épouse » dans l’app.
- **Multilingue** : un fichier par combinaison de langue (descriptions) et d’édition lue (noms, vocabulaire), tous de même structure : `red-rising.fr-en.json` est en français, avec les noms de l’édition anglaise. Chaque version porte `search_names`, les noms connus dans toutes les éditions. Les menus et les libellés des codes (`spouse`, `school-house`) sont traduits dans l’app, avec un String Catalog. L’app commence avec `fr-en` seulement.
- Le fichier est livré avec l’app. Internet sert seulement à recevoir les fiches corrigées, publiées comme un simple fichier sur l’hébergement du site.
- La position du lecteur reste sur l’iPhone. L’app ne dépend pas du serveur MCP.
- L’iPhone contient donc des faits futurs : le choix de la version doit être bien testé.

**Les mises à jour des fiches passent par un fichier publié chez Funio.**

- **ETag** : l’app l’envoie dans `If-None-Match` ; le serveur répond 304 si rien n’a changé. Elle enregistre le nouvel ETag seulement après avoir lu et sauvegardé le fichier sans erreur.
- **Numéro de publication**, dans le fichier : il augmente à chaque publication et indique lequel est le plus récent, le fichier livré avec l’app ou celui téléchargé.
- **Numéro de format**, dans l’adresse (`/v1/red-rising.fr-en.json`) : les anciennes apps gardent le format qu’elles savent lire.
- L’app vérifie à l’ouverture, au plus une fois par jour. Sans réseau, elle garde le fichier qu’elle a.
- À tester chez Funio : que le serveur répond bien 304, même avec la compression.

**Le serveur MCP sera hébergé chez Funio** (hébergement mutualisé, cPanel), et non sur le Mac mini.

- Vérifié dans cPanel : applications Python offertes, version 3.14.11, par Passenger (WSGI).
- À tester : un adaptateur entre WSGI et le serveur MCP (ASGI), d’abord sur le Mac, puis chez Funio. Si l’essai échoue, l’hébergement est à revoir.

## Décisions (28 décembre 2026)

**L’app gère plusieurs sagas, en deux modes seulement** : les livres (tome et chapitre) et les séries télé (saison et épisode). Une nouvelle saga entre dans l’un des deux ; ses sortes de groupes, elles, lui sont propres.

- Red Rising et Game of Thrones sont livrés avec l’app. On passe de l’une à l’autre par le bouton du haut (« GOT | S1 »), qui offre aussi les tomes ou les saisons.
- Un lecteur peut suivre deux sagas en parallèle : l’app retient sa position dans chaque saga, et l’endroit où il a laissé chaque tome.
- Une saga jamais ouverte commence à son début, sans rien demander.
- Un chapitre se choisit pendant qu’on le lit, un épisode une fois vu : la règle de `rules.md` est appliquée par le filtre Python.

## Ce que le projet permet d’apprendre

1. **Les données comme garde-fou** : chaque fait est daté selon le livre qui le révèle (YAML validé par Pydantic). Ce que le serveur transmet ne dépend pas de la bonne volonté du modèle.
2. **Un serveur MCP Saga** (Python) : des outils comme `get_character(name, position)` ou `get_relations(name, position)`, qui filtrent tout ce qui dépasse la position du lecteur. N’importe quel agent compatible peut s’y brancher sans recevoir de faits futurs.
3. **L’évaluation** : un jeu de tests qui vérifie que l’agent choisit le bon outil et répond correctement, même devant des questions piégées (« Est-ce que Eo survit? »). Les fuites se mesurent séparément :
   - **celles du serveur** : zéro, vérifiable à coup sûr par des tests ordinaires, sans IA ;
   - **celles du modèle**, qui répondrait de mémoire : un taux, à réduire par les consignes.
4. **L’intégration native iOS** : des personnages exposés en `AppEntity` et des App Intents pour Siri, Spotlight, les Raccourcis et Apple Intelligence, testés avec App Intents Testing.
5. **L’automatisation** : des workflows GitHub Actions (YAML) qui lancent les tests du serveur et de l’app à chaque push.
6. **Le bilinguisme** : interface en français, noms tirés de l’édition lue, évaluation de la qualité des réponses en français. Un atout direct pour les employeurs québécois.

## Formations suggérées (gratuites)

- **[Build an MCP server](https://academy.claude.com/fr/courses/build-an-mcp-server)** (Claude Academy, 13 leçons, environ 2 h 30) : écrire et tester les outils d’un serveur MCP (MCP Inspector, Claude Code), rédiger leurs descriptions et leurs messages d’erreur, ajouter des ressources et des prompts. Le cours utilise la version 2 du SDK Python (`from mcp.server import MCPServer`), comme le fera Saga (vérifié le 24 décembre 2026). À suivre en alternance avec l’étape 2 (décidé le 25 décembre 2026) :
  1. Finir la leçon 2, puis créer une première version de l’outil `get_character`, même imparfaite.
  2. Lire les leçons 3 et 4 (MCP Inspector, ajout à Claude Code) et les appliquer à `get_character`.
  3. Lire les leçons 5 et 6 (descriptions, messages d’erreur), puis améliorer `get_character`.
  4. Garder les leçons 7 à 13 pour plus tard : ressources et prompts au besoin, hébergement et connexion à l’étape 5.
- **Model Context Protocol: Advanced Topics** (Anthropic Academy) : transports, déploiement en production. Utile à l’étape 5.
- **Python** : syntaxe, environnements virtuels, `pip`/`uv`, appris en construisant le serveur.
- **Cours sur les agents de Hugging Face** : vue d’ensemble indépendante d’un fournisseur.
- **WWDC 2026** : les sessions sur App Intents Testing et sur Siri et Apple Intelligence.

## Ordre de travail proposé

1. Ajouter un dossier `mcp-server/` à la racine du dépôt Saga, à côté de `data/` (commun à tous les projets) et de `web/` (l’ancien site).
2. Construire le serveur MCP en Python avec un ou deux outils qui lisent les données YAML existantes, puis l’utiliser soi-même avec Claude.
3. Écrire les premiers tests d’évaluation anti-divulgachage.
4. Ajouter le workflow GitHub Actions qui lance ces tests.
5. Rendre le serveur accessible sur Internet en HTTPS, chez Funio. L’app n’en dépend pas.
6. Ajouter un dossier `ios/` et porter les fiches de Saga en SwiftUI.
7. Intégrer l’assistant Foundation Models, dont les outils Swift lisent les fiches gardées sur l’appareil.
8. Ajouter les App Intents (Siri, Spotlight, Raccourcis), testés avec App Intents Testing.

## Serveur public : précautions

Le serveur est une API publique en lecture seule : les données ne sont pas privées, et la position du lecteur est envoyée avec chaque question sans être conservée.

- **Abus** : limiter le nombre de requêtes par adresse IP.
- **Droits sur les données** : respecter l’attribution exigée par la licence Creative Commons de Fandom et vérifier la provenance des résumés de chapitres et des portraits avant d’ouvrir le serveur au public.
- **Accès restreint pendant l’apprentissage** : garder le serveur sur le réseau local ou accessible seulement par Tailscale. Claude Code peut s’y brancher ainsi, mais pas les connecteurs de Claude, qui partent des serveurs d’Anthropic et exigent une adresse publique.
- **Authentification** : MCP prend en charge OAuth si l’accès doit un jour être réservé.

## Modèle d’affaires

Le projet vise d’abord le portfolio. Le serveur MCP reste gratuit et sert de canal de visibilité.

- **Dons après quelques mois d’utilisation**, par un « pot à pourboires » dans l’app : trois ou quatre achats intégrés consommables (par exemple 2 $, 5 $ et 10 $), avec StoreKit 2.
- Au Canada, un don au développeur doit passer par l’achat intégré d’Apple ; un lien externe (PayPal, Ko-fi) n’est pas permis. Vérifier les règles au moment de publier.
- Avec le Small Business Program, Apple prélève 15 % au lieu de 30 %.
- Aucun relais vers l’API de Claude pour le public, afin de n’avoir aucun cout de jetons.

## Notes techniques

- **Simulateur** : Apple Intelligence fonctionne dans le simulateur iOS si elle est activée sur le Mac (le MacBook Pro M4 la prend en charge).
- **Bogue connu** : des développeurs signalent que les Raccourcis et App Intents ne s’exécutent plus dans les simulateurs à partir d’iOS 26.4. Solutions : installer un environnement plus ancien (iOS 26.3 ou 18.x) dans Xcode sous **Settings > Components**, ou tester avec App Intents Testing.
- **iPhone 11** : prend en charge les App Intents classiques (Siri, Spotlight, Raccourcis), mais pas Apple Intelligence.
