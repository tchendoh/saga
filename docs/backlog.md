# Backlog

## Serveur MCP et app iOS

Les étapes sont dans `plan-agentique.md`. Ici : les idées, les petits travaux et les décisions en attente.

À décider :

- **Identifiant des fiches dans l'app** : la fiche filtrée n'en contient pas, car un id peut trahir un nom à venir. L'app en aura besoin pour ses listes et ses `AppEntity`. Trouver un identifiant stable qui ne révèle rien, avant de produire le fichier de versions.
- **Tests qui font travailler Claude** : à la main ou à chaque push ? Ils consomment des jetons, contrairement aux tests du filtre. À trancher avant l'étape 4.
- **Avenir de l'ancien site** : tant qu'il est en ligne, le format des YAML doit rester compatible avec lui.

- **Révélation dans un type montré tout de suite** : un nom, un titre ou une appartenance qui serait une révélation au chapitre même où le personnage apparait demanderait un marqueur dans la fiche, par exemple `reveal: true`. À concevoir au premier cas réel, en restant compatible avec l'ancien site.
- **Dates au tome seul** : une révélation dont le chapitre est inconnu est datée du tome suivant, ce qui contredit le principe de `rules.md` (une date dit où l'information arrive vraiment). Trouver les vrais chapitres, ou une autre façon de noter « quelque part dans ce tome ».

À faire :

- **Tâche VS Code** pour lancer les tests de `mcp-server/`, sans changer Cmd+Shift+B, et plus tard une tâche pour démarrer le serveur.
- **« Nouveau personnage »** (libellé choisi le 24 décembre 2026) : la fiche filtrée le signale déjà (`is_new`) ; reste à l'écrire dans la réponse de l'outil MCP et dans l'app.
- **Sorte de groupe dans la fiche** (maison, famille, faction) : la transmettre à Claude, qui la devine pour l'instant.
- **Fichier de versions pour l'app iOS** : un script Python qui produit, avec les fonctions de `app/`, le JSON des versions de chaque fiche (voir les décisions du 26 décembre 2026 dans `plan-agentique.md`). Remplace l'API FastAPI prévue. À faire avant l'app.
- **Nom complet encore ambigu** : après Iron Gold, « Pax » trouve toujours plusieurs personnages, dont Pax au Telemanus ; choisir « Pax » redonne donc la même liste. Même chose pour « Ares ». Ne pas régler ça en montrant les id : ils peuvent trahir un nom à venir.
- **Fautes dans un nom** : proposer des noms proches (« Vouliez-vous dire Sevro ? »), pris seulement parmi ceux que le lecteur connait. À voir après la leçon 6 du cours MCP.
- **Séries télé** : `loading.py` les refuse pour l'instant. Il faudra les positions par épisode, la règle « visible une fois l'épisode vu » et les fiches de groupe.
- **README** : présenter le serveur MCP quand un premier outil fonctionnera ; le texte actuel décrit l'ancien site.
- **Avertissement des README** : ajouter HBO et George R. R. Martin.

## Idées pour l'app

Reprises de l'ancien site, à reconsidérer au moment de concevoir l'app.

- **Aider l'usager à trouver sa position**, surtout en livre audio, où les chapitres ne sont pas visibles : parties et jalons d'histoire, voir `vision.md`.
- **Retenir la position du lecteur** pour ne pas la lui redemander. Dans l'app, elle serait gardée sur l'appareil et mise à jour par le lecteur ; le serveur ne la conserve pas.
- **Bouton « Demander à mon IA »** (retenu le 26 décembre 2026) : prépare une question avec le personnage et la position du lecteur, à envoyer dans son app d'IA préférée, branchée au serveur MCP. C'est la façon d'utiliser son propre forfait : Anthropic interdit aux apps tierces de se servir de l'abonnement Claude de leurs usagers. Utile aussi sur les iPhone sans Apple Intelligence. Demande que le serveur soit en ligne (étape 5).
  - À vérifier : ChatGPT (forfaits acceptés, accès mobile) et Gemini.
  - La question ne doit contenir que ce que le lecteur connait à sa position.
- **Questions à la voix** : reconnaitre un nom prononcé (« Sevro ») parmi les orthographes possibles : personnages, lieux, couleurs, groupes. La liste des candidats se limite à ce que le lecteur connait, sinon une correction pourrait divulgâcher.
- **Filtrer la liste selon le tome en cours** : montrer seulement les personnages mentionnés dans le présent livre (jusqu'au chapitre du lecteur), sinon la liste devient très longue au fil des tomes. Les autres resteraient accessibles, par exemple par la recherche ou un réglage. Les fichiers de présences (`data/red-rising/appearances/`) notent déjà tout personnage nommé à chaque chapitre. Pour Game of Thrones, il faudrait l'équivalent par épisode.
- **Lexique** : lieux, groupes (familles, factions, institutions), grades et couleurs.
  - Allégeances : afficher leurs membres connus à la position du lecteur, à partir des fiches.
  - Données à ajouter dans `series.yaml` : un `introduced` par allégeance (la République solaire et le Dominion de la Bordure n'existent pas au tome 1, leur nom ne doit pas apparaitre avant) et des faits datés avec `since`, comme pour les personnages.
- **Photos qui changent avec la saison** : `portrait` deviendrait une liste datée (`since`), comme les noms, pour qu'une photo de saison avancée ne révèle pas l'apparence future d'un personnage (blessure, tenue, âge). La photo affichée serait la plus récente visible.
- **Mode clair** : prévoir une variante lisible pour les couleurs White et Silver.

## Données Red Rising

- **Réécrire les brouillons** (`draft: true # à réécrire`) dans nos propres mots, en français et en anglais, avant d'ouvrir le serveur au public.
- **Extraire les relations** des anciennes descriptions (« fils de », « épouse de »…) et des liens de clientèle conservés en commentaires.
- **Personnages secondaires du tome 1** à ajouter (famille de Darrow à Lykos, élèves de l'Institut…).
- **Exploiter les résumés de chapitres** (chapter-summaries.com, extraits dans `sources/chapter-summaries/red-rising/chapters.json`, hors du dépôt, par `web/scripts/extract-chapter-summaries.ts`). Résumés générés par un modèle de langue : tout est à confirmer dans les livres, et rien n'est copié tel quel. Fait (29 novembre 2026), daté au chapitre dans les six tomes : premières apparitions (présences), morts, narrateurs, surnoms et vrais noms, allégeances et titres. Groupes ajoutés : chevaliers olympiens, maisons de l'Institut, Main rouge, Vox Populi, Syndicat. Les choix à revoir sont notés dans `local/review-names.md` (fichier de travail, hors du dépôt). Reste :
  1. Autres groupes : Hurleurs, Valkyries, Garde prétorienne, Wardens, Boneriders, Gorgones, clans de Lykos (Lambda, Gamma).
  2. Lieux : aucun modèle pour l'instant ; un lieu n'existe que comme siège ou région d'une fiche de groupe. À concevoir avec l'onglet Lexique.
  3. Personnages manquants : Weed, Harnassus, Gorgo, les élèves de l'Institut (Lea, Tamara, Milia…).
  4. Faits marquants pour se rappeler d'un personnage.
- **Présences par chapitre** : un fichier par tome, organisé par chapitre (`data/red-rising/appearances/gs.yaml` : `c1: [darrow, sevro]`), que le build inverse pour chaque fiche. Pré-rempli à partir des résumés de chapitres, puis vérifié.
  - Les fichiers notent tout personnage nommé, présent ou non (décidé le 29 novembre 2026). « Vu pour la dernière fois » demanderait de distinguer les présents des simples mentions (Eo, morte au chapitre 6, est nommée jusqu'au chapitre 44) : à décider si on le construit.
  - Les six tomes sont pré-remplis (`appearances/rr.yaml` à `lb.yaml`). À partir d’Iron Gold, « Pax » désigne le fils de Darrow. Attention : « the Pax » est aussi un vaisseau, que le pré-remplissage a pu confondre avec Pax au Telemanus.
  - Recherche : les personnages présents au chapitre en cours passent en tête, puis ceux vus récemment.
  - Une présence au chapitre 42 est visible dès le chapitre 42. Rien d'après la position du lecteur n'est utilisé, ni pour l'affichage ni pour le classement, et le nombre total d'apparitions n'est jamais montré, pour ne pas laisser deviner une mort.
  - Un personnage déguisé ou à l'identité cachée est noté sous l'identité que le lecteur perçoit, sinon sa présence révèlerait le secret.
  - `introduced` est déduit de la première présence.
- **Apparence des personnages** : description sommaire (« petit », « grande et belle ») tirée des wikis, pas des résumés, et datée par tome avec `since` (cicatrices, changements de couleur).
- **Revoir les notions de groupe** (camp, allégeance, fonction, serment envers une maison) une fois plus de groupes saisis : la ligne « Camp » et le regroupement « Par camp » sont une première version.
- **Vérifier les termes de l'édition française** (titres, couleurs, allégeances, particules), marqués `TODO` dans `series.yaml`, ainsi que « of » / « O' » dans l'édition anglaise.
