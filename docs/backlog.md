# Backlog

## Serveur MCP et app iOS

Les étapes sont dans `plan-agentique.md`. Ici : les idées, les petits travaux et les décisions en attente.

À décider :

- **Tests qui font travailler Claude** : à la main ou à chaque push ? Ils consomment des jetons, contrairement aux tests du filtre. À trancher avant l'étape 4.
- **Ancien site** : mis de côté le 28 décembre 2026, il ne lit plus le format actuel de `data/`, et la page `/edit` ne fonctionne plus. Reste à décider quand retirer `web/`, et comment réécrire les brouillons sans `/edit`. Le déploiement remplace la page d'accueil, mais n'efface pas du serveur les autres fichiers de l'ancien site (`rm: false`).

- **Révélation dans un type montré tout de suite** : un nom, un titre ou une appartenance qui serait une révélation au chapitre même où le personnage apparait demanderait un marqueur dans la fiche, par exemple `reveal: true`. À concevoir au premier cas réel, en restant compatible avec l'ancien site.
- **Dates au tome seul** : une révélation dont le chapitre est inconnu est datée du tome suivant, ce qui contredit le principe de `rules.md` (une date dit où l'information arrive vraiment). Trouver les vrais chapitres, ou une autre façon de noter « quelque part dans ce tome ».

À faire :

- **Tâche VS Code** pour lancer les tests de `mcp-server/`, sans changer Cmd+Shift+B, et plus tard une tâche pour démarrer le serveur.
- **« Nouveau personnage »** (libellé choisi le 24 décembre 2026) : la fiche filtrée le signale déjà (`is_new`) ; reste à l'écrire dans la réponse de l'outil MCP et dans l'app.
- **Textes anglais** : 86 des 166 descriptions de Red Rising n'existent qu'en français (les brouillons à réécrire). Les fichiers en anglais montrent le français à ces endroits. À finir avant d'offrir l'anglais dans l'app.
- **Genre des personnages** : 91 des 99 fiches de Red Rising n'ont pas de `gender`. L'app doit prévoir un libellé neutre (« Conjoint(e) ») ou les fiches doivent être complétées.
- **Nom complet encore ambigu** : après Iron Gold, « Pax » trouve toujours plusieurs personnages, dont Pax au Telemanus ; choisir « Pax » redonne donc la même liste. Même chose pour « Ares ». Ne pas régler ça en montrant les id : ils peuvent trahir un nom à venir.
- **Fautes dans un nom** : proposer des noms proches (« Vouliez-vous dire Sevro ? »), pris seulement parmi ceux que le lecteur connait. À voir après la leçon 6 du cours MCP.
- **Séries télé** : `export_app.py` produit les fichiers de Game of Thrones depuis le 28 décembre 2026. L'app sait lire ses épisodes et passer d'une saga à l'autre. Les photos (`portrait`) et ce que disent les fiches de groupe (devise, siège, région) ne sont pas encore dans le fichier de l'app. Aucun fait n'est écrit, et les présences manquent pour les saisons 2 à 8.
- **Photos de Game of Thrones** : 47 photos notées « usage privé » sont dans le dépôt public (`web/public/portraits/`). Décider quoi en faire ; les supprimer ne les efface pas de l'historique de git.
- **README** : présenter le serveur MCP quand un premier outil fonctionnera ; le texte actuel décrit l'ancien site.
- **Avertissement des README** : ajouter HBO et George R. R. Martin.

## App iOS : la suite

- **Couleur des maisons** : les cartes de Game of Thrones ont toutes une bande grise, faute de castes. Neuf maisons ont déjà un `hex` dans `groups/` ; il n'est pas encore dans le fichier de l'app. Maquette d'abord.
- **Pages de groupe** : elles ont encore l'ancien style. Maquette d'abord.
- **Micro** : à essayer sur une fiche et une page de groupe avec une vraie voix ; la dictée ne fonctionne pas dans le simulateur.
- **Titres de chapitres** : à vérifier dans les livres. Aucun n'est écrit après le chapitre 57 de *Dark Age*, et ceux de l'édition française manquent.
- **À vérifier à l'écran** : la largeur de la carte du chapitre sur un petit iPhone, les titres très longs et le mode sombre.

## Idées pour l'app

Reprises de l'ancien site, à reconsidérer au moment de concevoir l'app.

- **Écran de test des noms, la suite** : l'écran existe (coccinelle en haut de la liste, versions Debug seulement) avec un champ écrit. Y ajouter le micro, une fois l'écoute essayée, pour régler `SoundMatch` avec la vraie voix d'Eric.
- **Variantes entendues** (idée du 26 décembre 2026) : noter dans les fiches YAML ce qu'iOS entend pour un nom (« Sevran »), sans jamais l'afficher. Chaque variante suit la date de son nom. Partir des erreurs relevées dans l'écran de test.
- **Commandes parlées, la suite** : « Prochain chapitre » et « Je suis rendu au chapitre 34 », puis le modèle d'Apple pour comprendre des phrases plus libres. L'IA choisit la commande, elle n'écrit jamais la réponse : elle pourrait connaitre la suite de l'histoire.
- **Une description par groupe** (« Sons of Ares »), datée, puisque ce qu'on en sait change au fil des tomes. Les sortes de groupes ont déjà la leur, approuvée par Eric le 26 décembre 2026.
- **Pastilles des castes** : métal pour Gold, Silver et Copper, mates pour les autres (26 décembre 2026). Eric les trouve encore un peu « cheap » : à raffiner. Pistes : un reflet qui passe une fois à l'ouverture de la fiche, ou qui suit l'inclinaison de l'iPhone. Écarté : la lueur, et une bordure en dégradé, qui donne un air bombé. Gray, Obsidian et Unknown ont presque la même couleur : mieux les distinguer. Montrer des essais avant de coder.
- **Noms de groupes selon l'édition** : dans les textes de `fr-en`, il reste « Fils d'Arès », « République », « Société », « Main rouge », « maison X », etc. Les remplacer par des marqueurs `{term:...}`, comme les castes (27 décembre 2026).
- **Aider l'usager à trouver sa position**, surtout en livre audio, où les chapitres ne sont pas visibles : parties et jalons d'histoire, voir `vision.md`.
- **Bouton « Demander à mon IA »** (retenu le 26 décembre 2026) : prépare une question avec le personnage et la position du lecteur, à envoyer dans son app d'IA préférée, branchée au serveur MCP. C'est la façon d'utiliser son propre forfait : Anthropic interdit aux apps tierces de se servir de l'abonnement Claude de leurs usagers. Utile aussi sur les iPhone sans Apple Intelligence. Demande que le serveur soit en ligne (étape 5).
  - À vérifier : ChatGPT (forfaits acceptés, accès mobile) et Gemini.
  - La question ne doit contenir que ce que le lecteur connait à sa position.
- **Questions à la voix** : reconnaitre un nom prononcé (« Sevro ») parmi les orthographes possibles : personnages, lieux, couleurs, groupes. La liste des candidats se limite à ce que le lecteur connait, sinon une correction pourrait divulgâcher.
- **Filtrer la liste selon le tome en cours** : montrer seulement les personnages mentionnés dans le présent livre (jusqu'au chapitre du lecteur), sinon la liste devient très longue au fil des tomes. Les autres resteraient accessibles, par exemple par la recherche ou un réglage. Les fichiers de présences (`data/red-rising/appearances/`) notent déjà tout personnage nommé à chaque chapitre. Pour Game of Thrones, il faudrait l'équivalent par épisode.
- **Section « Autrefois »** dans la fiche (retenue le 26 décembre 2026) : les anciennes appartenances avec leur contexte (« À l'Institut : Maison Mars »), et peut-être les anciens titres et relations.
- **Résumés de chapitres** : l'éditeur local existe (`mcp-server/edit_summaries.py`).
  - Décidé le 26 décembre 2026 : Eric écrit un seul texte, en français avec les noms de l'édition anglaise, sans code ni marqueur. Claude en tire deux versions, qu'Eric relit : français avec les noms français, et anglais. La traduction se fait pendant la préparation des données, jamais dans l'app. Format dans `data.md`.
  - Écrire deux ou trois chapitres de *Red Rising*, puis essayer les deux autres versions sur ces textes.
  - Dresser la liste des termes de l'édition française (Howlers, Helldiver…), confirmée par Eric, avant de produire les versions `fr-fr`.
  - Ensuite, ajouter les résumés au fichier de l'app et au serveur MCP, visibles seulement quand le chapitre est terminé.
  - Ébauches d'évènements : chapitres 1 à 3 de *Red Rising* faits, à juger par Eric avant de continuer, sans dépasser sa position de lecture.
  - À décider : ce que montre le fichier `en-fr` (app en anglais, édition française), qui n'a pas de version prévue, et si les descriptions et les morts suivent la même méthode.
- **Retrouver son chapitre** : pour ceux qui écoutent un livre audio sans voir les chapitres. Le lecteur dit ce qui vient d'arriver, Saga propose le chapitre à partir des `events` des résumés.
  - Ne jamais afficher l'évènement trouvé, seulement le numéro du chapitre : la recherche porte sur des chapitres peut-être pas encore lus.
  - Chercher d'abord près de la dernière position connue ; en cas de doute, demander un autre détail.
  - **Pourcentage de l'histoire** (idée du 26 décembre 2026) : le lecteur donne la partie, la piste et le temps écoulé, Saga en tire un pourcentage, donc quelques chapitres probables, et la description choisit parmi eux.
    - Une table par version audio : le même chapitre ne tombe pas au même pourcentage dans le livre audio et dans GraphicAudio, qui n'abrège pas toutes les scènes également.
    - Livre audio ordinaire (tome 1 : 16 h 12) : la durée de chaque chapitre est connue, la table se calcule. Source : Audnexus (`api.audnex.us/books/B00I2VWW5U/chapters`), service communautaire non officiel, dont les conditions sont à vérifier avant de publier quoi que ce soit.
    - GraphicAudio (tome 1 : deux parties, 15 h 50) : 13 pistes, la plupart d'environ 75 minutes, sans lien avec les chapitres du roman, même celles nommées « Chapter 1 » à « Chapter 7 » dans la deuxième partie. Partir de la table du livre audio, puis la corriger avec des endroits dont on connait le chapitre.
    - À tester : l'écart, en chapitres, sur quelques endroits connus de GraphicAudio.
  - À décider : la recherche hors ligne, y compris sur un iPhone sans Apple Intelligence, et les évènements en anglais pour ceux qui cherchent dans cette langue.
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
- **Présences par chapitre** : le champ `characters` de chaque chapitre (`data/red-rising/chapters/gs.yaml`), que le build inverse pour chaque fiche. Pré-rempli à partir des résumés de chapitres, puis vérifié.
  - Les fichiers notent tout personnage nommé, présent ou non (décidé le 29 novembre 2026). « Vu pour la dernière fois » demanderait de distinguer les présents des simples mentions (Eo, morte au chapitre 6, est nommée jusqu'au chapitre 44) : à décider si on le construit.
  - Les six tomes sont pré-remplis (`chapters/rr.yaml` à `lb.yaml`). À partir d’Iron Gold, « Pax » désigne le fils de Darrow. Attention : « the Pax » est aussi un vaisseau, que le pré-remplissage a pu confondre avec Pax au Telemanus.
  - Recherche : les personnages présents au chapitre en cours passent en tête, puis ceux vus récemment.
  - Une présence au chapitre 42 est visible dès le chapitre 42. Rien d'après la position du lecteur n'est utilisé, ni pour l'affichage ni pour le classement, et le nombre total d'apparitions n'est jamais montré, pour ne pas laisser deviner une mort.
  - Un personnage déguisé ou à l'identité cachée est noté sous l'identité que le lecteur perçoit, sinon sa présence révèlerait le secret.
  - `introduced` est déduit de la première présence.
- **Apparence des personnages** : description sommaire (« petit », « grande et belle ») tirée des wikis, pas des résumés, et datée par tome avec `since` (cicatrices, changements de couleur).
- **Revoir les notions de groupe** (camp, allégeance, fonction, serment envers une maison) une fois plus de groupes saisis : la ligne « Camp » et le regroupement « Par camp » sont une première version.
- **Vérifier les termes de l'édition française** (titres, couleurs, allégeances, particules), marqués `TODO` dans `series.yaml`, ainsi que « of » / « O' » dans l'édition anglaise.
