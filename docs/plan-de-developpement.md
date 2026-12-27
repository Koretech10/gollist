# Gollist — Plan de développement

Ce plan découpe la feuille de route du cahier des charges en lots, puis chaque lot en PR. Il suit l’ordre du cahier des charges : d’abord un **prototype de synchronisation** sur Android (lots 0 à 3), puis la **V1** (lots 4 à 8, jusqu’au jalon V1), complétée par les fonctions souhaitables (lot 9).

Règles de découpage :

- Une PR = un objectif vérifiable, relisible en une séance (de l’ordre de 300 lignes hors fichiers générés). Elle peut contenir plusieurs commits, chacun conforme à CLAUDE.md.
- Chaque PR indique **comment la tester** : commande, test automatisé ou manipulation dans l’application.
- Rien d’anticipé : une PR n’ajoute que ce qui fonctionne à son issue. Chaque cible du `Makefile` et chaque vérification des hooks (pre-commit, pre-push) arrive dans la PR qui la rend utilisable, avec sa ligne dans CLAUDE.md §3.
- Une dépendance est validée dans la PR qui l’introduit (CLAUDE.md §4.3) : la PR la justifie, et la relecture vaut validation. Les dépendances indiquées par lot sont des prévisions.
- L’aide intégrée est rédigée au lot 8, pour tout ce qui existe alors. Avant le lot 8, les PR ne la mettent pas à jour ; ensuite, toute PR qui change un comportement visible la met à jour (CLAUDE.md §4.1).
- Les manipulations « sur deux appareils » se font sur des émulateurs, des téléphones en débogage USB, ou un de chaque.
- La colonne **Avancement** dit où en est chaque PR : `À faire` ou `✅ Faite`. Une PR passe sa propre ligne à `✅ Faite` dans son dernier commit, en même temps qu’elle met à jour sa description si elle a changé en cours de route : la ligne devient vraie sur `main` à la fusion.

---

## Lot 0 — Poste de développement et socle

Objectif : depuis un poste **vierge**, un développeur sait ce qui lui manque, l’installe en suivant des instructions précises, puis `make up`, `make server-check`, `make client-check` et le lancement de l’application sur un émulateur ou un téléphone fonctionnent.

Hypothèses : Linux de la famille Debian/Ubuntu (dont Zorin OS) pour les instructions détaillées ; sur une autre distribution, le diagnostic fonctionne et renvoie vers la documentation officielle de chaque outil. Seuls un shell `bash` et `git` (pour cloner le dépôt) sont supposés présents. PHP, Composer et PostgreSQL ne s’installent **pas** sur le poste : ils tournent dans les conteneurs.

Outils vérifiés, avec leur version minimale :

| Outil | Rôle | Point de contrôle |
|---|---|---|
| `make`, `curl`, `unzip`, `xz-utils` | Commandes du dépôt, téléchargements, archive Flutter | Présence |
| Docker Engine et plugin Compose | Serveur PHP, PostgreSQL, Mercure | Compose ≥ 2.24 (`env_file` facultatif) ; `docker` utilisable sans `sudo` (groupe `docker`) |
| Android Studio | SDK Android, émulateur, JDK embarqué | Présence |
| SDK Android | Compilation et déploiement Android | `ANDROID_HOME`, `platform-tools` (`adb`), `cmdline-tools`, `build-tools`, une plateforme Android, licences acceptées |
| Flutter (canal stable) | Client Android et PWA | Version fixée par le dépôt ; `flutter` dans le `PATH` |
| Google Chrome ou Chromium | PWA en développement (`flutter run -d chrome`) | Présence ou `CHROME_EXECUTABLE` |
| KVM | Émulateur Android accéléré | `/dev/kvm` accessible (groupe `kvm`) |
| Règles udev Android | Téléphone en débogage USB | Téléphone visible par `adb devices` sans `sudo` |

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 0.1 | ✅ Faite | `installation-poste-dev.md` : parcours d’installation dans l’ordre, depuis un poste vierge, une section par outil du tableau ci-dessus (commandes pour Debian/Ubuntu, liens officiels pour les autres systèmes), puis création d’un émulateur Android 10+ et activation du débogage USB sur un téléphone. | Suivre la doc sur un poste ou une machine virtuelle vierge. |
| 0.2 | ✅ Faite | `scripts/doctor.sh`, et `Makefile` avec ses deux premières cibles, `help` et `doctor` : détecte chaque outil, sa version et son réglage (groupes, `PATH`, licences), affiche ✓ ou ✗, et pour chaque ✗ la commande à lancer ou la section de `installation-poste-dev.md` à suivre. N’installe rien et n’utilise jamais `sudo`. Lançable sans `make`, puisque `make` peut lui-même manquer. Code de sortie non nul s’il manque un outil indispensable. Termine par `flutter doctor` quand Flutter est présent. | Sur le poste actuel : le diagnostic correspond à la réalité. Avec un `PATH` qui exclut Flutter et Docker : les deux sont signalés absents, avec leurs instructions. |
| 0.3 | ✅ Faite | Exploitation dans `ops/` : `ops/compose.yaml`, conteneur `php` FrankenPHP (modèle Docker officiel de Symfony, image de développement dans `ops/php/`) et PostgreSQL, qui lisent `server/.env` puis `server/.env.local` par `env_file`. Squelette Symfony dans `server/`, `server/.env` complet avec valeurs par défaut sans secret, `server/.env.local` ignoré par Git. Connexion Doctrine (DBAL) par les variables `POSTGRES_*`. API Platform : ressource `Health` du domaine `Core`, route `GET /api/health` qui vérifie l’accès à la base, erreurs en `application/problem+json`, documentation Swagger UI en dev seulement. Profiler Symfony en dev. Le conteneur n’installe rien : cibles `make up` (installe les dépendances PHP en amont, dans un conteneur jetable, quand `composer.json` ou `composer.lock` change, puis démarre) et `make down`. Règles de `CLAUDE.md` pour API Platform, `ops/` et le fuseau horaire UTC. | Sans `.env.local`, `make up` puis `curl -k https://localhost/api/health` renvoie `{"status":"ok"}` ; un mot de passe changé dans `.env.local` est pris en compte par PostgreSQL et Symfony. Base arrêtée : `/api/health` répond 503. `https://localhost/api/docs` affiche la documentation en dev, sans aucune requête hors de l’instance, et répond 404 en production. |
| 0.4 | ✅ Faite | Outillage qualité serveur : PHPStan niveau max et extensions, PHP-CS-Fixer, PHPUnit, leurs configurations dans `server/config/checkers/`, `.editorconfig` à la racine (YAML et JSON à 4 espaces, comme les écrivent Composer et Symfony). Squelette rendu conforme au style et à PHPStan ; PHP 8.5 exigé, version de l’image. Un premier test fonctionnel sur `/api/health`, sur la base de test. Cibles `make server-check` et `make server-fix`, qui tournent dans un conteneur jetable ; hook pre-commit (`.githooks/pre-commit`, `make hooks`) qui lance `make server-check` quand un commit touche `server/`. | `make server-check` passe ; un style volontairement cassé dans `server/` fait échouer le commit ; un commit qui ne touche pas `server/` ne lance aucune vérification. |
| 0.5 | ✅ Faite | Squelette Flutter dans `client/` (Android et web), identifiant d’application `fr.koretech.gollist`, version minimale de Flutter fixée (contrainte `flutter` du `pubspec.yaml`), dont la vérification est ajoutée à `make doctor`, `analysis_options.yaml` strict, `minSdk` 29, thèmes clair et sombre qui suivent l’appareil, écran d’accueil « Gollist » et ses tests de widgets, décrits en français (règle ajoutée aux normes de test, aujourd’hui `docs/normes/commun.md` §3.1). Cibles `make client-check` et `make client-fix`, avec le Flutter du poste ; le hook lance `make client-check` quand un commit touche `client/`. `docs/arborescence-client.md` présente `client/` avec ses équivalents Symfony ; le guide d’installation répartit le dépôt entre Android Studio (racine) et PhpStorm (`server/`), dont les `.idea/` sont ignorés, comme `android/.kotlin/`. | `make client-check` passe ; `flutter run` affiche l’écran sur l’émulateur et sur le téléphone. |
| 0.6 | ✅ Faite | Riverpod et drift : base locale vide (`schemaVersion` 1), sans classes « manager » de drift (choix reporté au lot 3), injectée par un provider dans un `ProviderScope`. Schéma de chaque version gardé dans `client/drift_schemas/` et test de migration vide. Cible `make client-gen` (génération drift, schémas et outils des tests de migration). `docs/arborescence-client.md` présente Riverpod et la base locale, et se limite aux dossiers et fichiers principaux (`android/`, `web/` et `ui/` résumés, fichiers ignorés décrits hors de l’arbre). | `make client-check` ; l’application démarre toujours. |
| 0.7 | ✅ Faite | Vérification du format de tous les fichiers : cible `make editorconfig-check` (editorconfig-checker dans un conteneur jetable), lancée par le hook à chaque commit, avant les vérifications du côté touché. Fichiers dont un outil impose le format exclus dans `.editorconfig-checker.json` (`LICENSE`, `pubspec.lock`, `.metadata`, coquilles `android/` et `web/`, `drift_schemas/`). Dépôt rendu conforme : YAML du client à 4 espaces, listes YAML sur plusieurs lignes en `-   clé:`, Dockerfile et point d’entrée sans tabulation, Caddyfile à tabulations (`caddy fmt`). Règles ajoutées à `docs/normes/commun.md` §1.5. | `make editorconfig-check` passe ; un YAML indenté à 2 espaces fait échouer le commit. |

Dépendances prévues : Symfony (squelette, API Platform, profiler en dev, `symfony/uid`, `symfony/clock`, Doctrine, `symfony/mercure-bundle`), PHPStan et ses extensions, PHP-CS-Fixer, PHPUnit ; `flutter_riverpod`, `drift`, `drift_flutter`, `build_runner`, `drift_dev`.

---

## Lot 1 — Cœur de la synchronisation, sans réseau ni interface

Objectif : les règles de résolution existent en PHP et en Dart, et les scénarios partagés prouvent qu’elles donnent le même résultat. Tout est en code pur, testé sans base ni réseau.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 1.1 | ✅ Faite | Dart : horloge injectable, générateur d’ULID, `Hlc` et `HlcFactory` (génération, réception d’une horloge distante, format fixe, comparaison), interface `LastHlcRepository` du dernier HLC de l’appareil. | Tests unitaires : ordre alphabétique = ordre chronologique, horloge locale en retard, compteur. |
| 1.2 | ✅ Faite | PHP : mêmes `Hlc` et `HlcFactory` sur `ClockInterface` (`symfony/clock`), avec l’exception `InvalidHlcException`. Côté client, `Hlc` lève la même exception, et les normes du client reprennent la règle des exceptions du serveur. | Tests unitaires PHP, repris de ceux du client : format, ordre alphabétique = ordre chronologique, horloge locale en retard, compteur. |
| 1.3 | ✅ Faite | Format des scénarios partagés (`shared/scenarios/`), rangés par domaine puis par famille et décrit dans leur `README.md`, avec la famille `sync/hlc/` (échange de HLC entre appareils : création et réception). Lecteurs PHPUnit et Dart (`SharedScenarioReader`, objet-valeur `JsonScenario`) dans `tests/Helper/` et `test/helpers/` ; tests `HlcExchangeScenarioTest` dans `tests/Shared/Scenario/` et `test/shared/scenario/`, hors du miroir (règles ajoutées aux normes). `shared/` est monté dans le conteneur `php`. Cible `make check` ; le hook vérifie les deux côtés quand un commit touche `shared/`. | `make check` : les mêmes fichiers JSON passent des deux côtés. |
| 1.4 | ✅ Faite | Résolveur par champ `FieldResolver` (PHP et Dart), rangé dans `Util/` : modifications d’articles différents, de champs différents, du même champ (« le plus récent gagne », un HLC égal ne change rien). Famille de scénarios `sync/resolution/`, lue avec `getNullableScalar()`. Normes : les utilitaires purs (résolution, grammaire, fusion) vont dans `Util/` (`util/` côté client), et les enums ont une valeur scalaire des deux côtés. | Scénarios partagés des trois premières lignes du tableau « Règles de résolution automatique ». |
| 1.5 | ✅ Faite | Détection des écrasements (`previousHlc`), côté serveur seulement (`CLAUDE.md` §7) : `OverwriteDetector` compare deux `FieldWrite` (valeur, HLC, auteur), rangé dans `Util/`. Les scénarios `sync/resolution/` portent l’auteur, `previousHlc` et les notifications attendues ; corriger une valeur reçue, se modifier soi-même depuis deux appareils ou cocher deux fois le même article ne notifie pas. | Scénarios d’écrasement : état final des deux côtés, notifications vérifiées par PHPUnit. |
| 1.6 | ✅ Faite | Suppressions : genre d’opération explicite (`kind` : `create`, `update`, `delete`, `CLAUDE.md` §7). `EntityResolver` (PHP et Dart), avant le `FieldResolver` : « la suppression gagne », une modification d’une entité supprimée est refusée, une modification ne crée jamais d’entité, une suppression d’une entité inconnue pose une pierre tombale qui refuse sa création. Côté serveur, l’`OverwriteDetector` notifie les écritures qu’une suppression concurrente écrase (`previousHlc` de la suppression : plus récent HLC de l’entité connu de son auteur). Doublons créés hors ligne conservés. Les scénarios `sync/resolution/` décrivent l’état par entité, avec sa suppression. | Scénarios de suppression et de doublons, des deux côtés. |
| 1.7 | ✅ Faite | Dart : indexation fractionnaire `PositionGenerator`, rangée dans `util/` (génération d’une clé entre deux clés, en tête, en fin ; un ajout en tête ou en fin n’avance que d’un caractère ; redistribution d’éléments à égalité, créés hors ligne, pour insérer entre eux), exception `InvalidPositionException`, tri identique à `COLLATE "C"`. | Tests unitaires, dont 1 000 insertions successives au même endroit et une insertion entre éléments à égalité. |

---

## Lot 2 — Serveur de synchronisation

Objectif : deux clients peuvent, avec `curl`, s’authentifier, envoyer des opérations, rattraper celles des autres et les recevoir en direct par Mercure.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 2.1 | ✅ Faite | Entité `User` (table `app_user`), migration, commande `app:user:create` (création de l’administrateur, les autres comptes se créant depuis l’application au lot 6), `CreateUserCommand` validée par ses contraintes (middleware `validation`) ; ORM Doctrine, migrations appliquées par `make up` et `make server-check`, bus `command.bus` et isolation des tests par transaction annulée. Valeurs d’enum sans format imposé (rôles `ROLE_*`). | Test de la commande ; `bin/console app:user:create` dans le conteneur crée un compte. |
| 2.2 | ✅ Faite | Connexion par identifiant et mot de passe (`POST /api/login`, authentificateur `json_login` du pare-feu) : jeton opaque aléatoire, haché en base (table `access_token`), expiré après 30 jours sans usage ; authentificateur `Bearer` ; déconnexion par l’option `logout` du pare-feu (`POST /api/logout`) ; `UserChecker` qui refuse un compte désactivé à chaque requête ; refus du pare-feu en `problem+json`. Normes : tables nommées par Doctrine, commandes et queries selon CQRS. | Tests fonctionnels : connexion, mauvais mot de passe, jeton révoqué, compte inactif. Recette `curl` dans la PR. |
| 2.3 | ✅ Faite | Entités `ShoppingList`, `Category`, `Item`, marquées par `SyncedEntityInterface`, avec une colonne `_hlc` par champ synchronisé (type de colonne Doctrine `hlc`), une pierre tombale (`deleted_at`, `deleted_hlc`), positions en chaînes `COLLATE "C"`. La pierre tombale d’une entité inconnue va dans une table à part, `orphan_tombstone` (`CLAUDE.md` §7). Migrations relues ; un test vérifie que la base migrée suit le mapping. | Migration appliquée sur une base vide ; tests du mapping. |
| 2.4 | ✅ Faite | Entité `Operation` et `POST /api/operations`, qui enregistre le lot dans le journal sans rien appliquer et renvoie un accusé par opération avec son numéro de séquence. Lot entier refusé (422) si une opération est mal formée : ULID, genre, liste blanche des champs déclarée par chaque entité (`SyncedEntityCatalog`), `field`, `value` et `previousHlc` cohérents avec le genre, auteur imposé, HLC produit par l’appareil de l’opération. Idempotence (unicité de l’`id`) ; numéros de séquence attribués sous un verrou PostgreSQL de transaction, pour que le rattrapage n’en saute aucun. Un `hlc` en avance de plus de 5 minutes sur l’horloge du serveur est rejeté : une horloge déréglée ferait sinon gagner ses modifications contre toutes les autres, et `receive()` porterait tous les appareils jusqu’à la borne du format (`HlcOverflowException`). Bus `query.bus` et `QueryBusTrait` ; bus par défaut `message.bus`, jamais utilisé. | Tests fonctionnels : renvoyer deux fois le même lot ne produit qu’un effet ; champ inconnu rejeté ; auteur usurpé rejeté ; `hlc` en avance de plus de 5 minutes rejeté, de 5 minutes accepté. |
| 2.5 | ✅ Faite | Opérations du journal appliquées par `OperationApplier`, dans l’ordre du lot : créations, modifications et suppressions, par les résolveurs du lot 1 (`EntityResolver`, puis `FieldResolver`), avec un service d’écriture par type d’entité (`SyncedEntityWriterInterface`). Contenu de `value` vérifié par des contraintes que déclare chaque entité : type de chaque champ, entité complète d’une création. Entité `Notification` créée pour l’auteur perdant. Un lot dont un HLC est déjà celui d’une autre opération est refusé (422). Un lot qui range un article dans une catégorie d’une autre liste est refusé, à sa création comme à son déplacement (F06) ; un article rangé dans une catégorie supprimée y reste rattaché (`CLAUDE.md` §7). | Scénarios partagés rejoués de bout en bout via l’API ; tests de la commande : contenu des entités créées, références inconnues, catégorie d’une autre liste refusée. |
| 2.6 | ✅ Faite | Rattrapage `GET /api/operations?since=`, par pages de 1 000 opérations ; code 410 de resynchronisation complète au-delà du journal conservé ; `GET /api/snapshot`, avec les entités supprimées réduites à leur identifiant et au HLC de leur suppression (`CLAUDE.md` §7). | Tests fonctionnels : rattrapage partiel et par pages, appareil trop ancien, instantané avec ses pierres tombales. |
| 2.7 | ✅ Faite | Mercure (`CLAUDE.md` §7) : hub intégré à FrankenPHP ; publication privée après enregistrement, un message par lot ; jeton d’abonnement de 10 minutes émis par `GET /api/subscription-token` ; notifications publiées pour leur destinataire, et relues par `GET /api/notifications`. | Deux terminaux : un `curl` abonné au hub reçoit l’opération envoyée par l’autre en moins d’une seconde. |

---

## Lot 3 — Client local-first et prototype Android

Objectif : le **jalon prototype** du cahier des charges. Une liste, l’éditeur, le cochage, deux appareils Android et le serveur ; tous les scénarios hors ligne passent sans perte, et chaque écrasement produit la bonne notification.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 3.1 | ✅ Faite | Tables drift `ShoppingList`, `Category`, `Item` (colonnes `Hlc` par champ), file d’opérations, et table de l’état de l’appareil : son identifiant (ULID créé au premier lancement, CLAUDE.md §7) et son dernier HLC, lu et enregistré par l’implémentation drift de `LastHlcRepository` ; migration testée. Repositories écrits avec le query builder de drift, sans classes « manager » ; aucune clé étrangère ; dates en texte ISO 8601, relues en UTC (`docs/normes/client.md` §5). | Tests de schéma, de migration et des repositories. |
| 3.2 | ✅ Faite | Service d’écriture locale `LocalWriter` (état + opération dans la même transaction) : il crée le HLC de l’opération par `HlcFactory.next()` et enregistre le nouveau dernier HLC dans la même transaction ; commandes et handlers créer, modifier le libellé, cocher, supprimer un article. Un libellé que le serveur refuserait n’entre pas dans la file. La position d’un article créé est donnée par l’appelant : son calcul entre deux lignes voisines vient avec l’éditeur (3.8). | Tests avec une base drift en mémoire : une écriture interrompue ne laisse ni état sans opération, ni l’inverse. |
| 3.3 | ✅ Faite | Écran de connexion (adresse de l’instance, identifiant, mot de passe), stockage sécurisé du jeton, session conservée. En build de debug, l’application fait confiance à l’autorité de certification locale de Caddy, pour joindre l’instance de dev en HTTPS : `make client-run` la lui donne et relie l’appareil au serveur du poste (`adb reverse`). La connexion renvoie aussi l’`id` et le nom de l’utilisateur. | Connexion à l’instance locale, à l’adresse `localhost`, depuis un émulateur ou un téléphone USB (Caddy n’a pas de certificat pour `10.0.2.2`) ; redémarrage de l’application sans reconnexion. |
| 3.4 | ✅ Faite | Envoi de la file par lots de 200 : à l’ouverture de l’application, à chaque opération, au retour au premier plan, et toutes les 15 secondes tant que l’instance ne répond pas ; reprise après coupure. Transport injecté. Une session refusée arrête l’envoi et affiche un bandeau de reconnexion (`CLAUDE.md` §7). | Tests avec un transport factice : 1 000 opérations en attente envoyées sans perte ni doublon. Sur un appareil : session révoquée, le bandeau s’affiche et la file part après la reconnexion. |
| 3.5 | ✅ Faite | Réception : rattrapage du journal à l’ouverture de l’application, après chaque envoi et au retour au premier plan, avec reprise après coupure. Les opérations reçues s’appliquent à la base locale avec les règles du serveur (résolveur Dart du lot 1) : comme elles ne dépendent que des HLC, les opérations en attente restent affichées par-dessus sans être rejouées, et une valeur optimiste qui perd prend celle du serveur, qui détecte et notifie l’écrasement (2.5). Le dernier HLC de l’appareil avance par `HlcFactory.receive()`, dans la transaction qui applique les opérations. Une application plus ancienne que le serveur ne synchronise plus (426) et demande sa mise à jour ; se connecter à une autre instance efface les données locales (`CLAUDE.md` §7). | Tests multi-appareils simulés (appareils et serveur factices, ordre d’arrivée contrôlé), sans `sleep`. Sur un appareil : serveur plus récent que l’application, puis connexion à une autre instance. |
| 3.6 | ✅ Faite | Abonnement Mercure en flux SSE avec le jeton d’abonnement, tant que l’application est au premier plan. Un lot publié s’applique dès sa réception, sans requête de plus ; rattrapage après chaque abonnement et à chaque trou dans les numéros de séquence. Après une coupure, y compris à l’expiration du jeton (10 minutes), nouvel abonnement au bout d’une seconde, puis toutes les 15 secondes tant que l’instance ne répond pas. Une connexion muette pendant 60 secondes est tenue pour morte : le hub donne un signal de vie toutes les 40 secondes. Les notifications d’écrasement reçues sont ignorées jusqu’à la 3.11. | Tests avec un hub factice. Sur un téléphone, un émulateur et dans un navigateur : une opération envoyée par l’un arrive sur les autres ; arrière-plan, redémarrage du serveur et expiration du jeton sans perte. |
| 3.7 | ✅ Faite | Écran de la liste : catégories et articles depuis des requêtes observées, cochage avec style distinct et initiales (F05). Les initiales demandent le nom des autres comptes : `GET /api/users` donne l’`id` et le nom de chacun, gardés dans une table locale. L’affichage de « Sans catégorie » suit déjà ses règles : absente si elle est vide et que la liste a une autre catégorie, elle reçoit les articles d’une catégorie supprimée. En attendant l’écran des listes (5.1), l’application affiche la première liste non archivée, ou un bouton qui crée « Courses ». | Deux appareils : cocher sur l’un apparaît sur l’autre en moins de 2 s. |
| 3.8 | À faire | Édition façon éditeur de texte, partie 1 : modifier une ligne sur place, Entrée crée un article dessous, Entrée sur un titre crée un article en tête (F04). | Tests de widgets des gestes ; saisie sur un appareil. |
| 3.9 | À faire | Édition, partie 2 : retour arrière sur une ligne vide, ligne quittée vide supprimée, envoi après validation ou courte pause. | Tests de widgets ; aucune ligne vide n’est synchronisée. |
| 3.10 | À faire | Indicateur de synchronisation (synchronisé, en attente, hors ligne) (F10). | Mode avion : l’indicateur passe « hors ligne », puis « en attente » après une modification, puis « synchronisé » au retour du réseau. |
| 3.11 | À faire | Notifications d’écrasement dans l’application, conservées jusqu’à lecture (F08) : reçues par Mercure et relues par `GET /api/notifications` ; côté serveur, marquage comme lue. | Deux appareils hors ligne modifient le même article ; au retour du réseau, le perdant voit la notification. |
| 3.12 | À faire | Resynchronisation complète côté client : instantané, rejeu des opérations en attente, abandon signalé des modifications qui visent une entité supprimée ; une suppression en attente pose sa pierre tombale (`CLAUDE.md` §7). | Test simulé d’un appareil absent plus de 90 jours. |
| 3.13 | À faire | `docs/recette/prototype.md` : protocole de recette manuelle sur deux appareils (chaque ligne du tableau de résolution, coupures pendant l’envoi). | Dérouler la recette : c’est le critère de passage du jalon prototype. |

Dépendances prévues : client HTTP (`http`), stockage sécurisé du jeton (`flutter_secure_storage`), rien pour le retour du réseau, constaté par une nouvelle tentative périodique (3.4).

---

## Lot 4 — Saisie : interprétation des lignes et annulation

Objectif : F14 et F13, indispensables à la V1.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 4.1 | À faire | Catalogue des unités et contenants (orthographe de référence, singulier, pluriel) et lecture des quantités : nombres, virgule ou point, unités avec ou sans espace, casse, accents et pluriels ignorés. Cible `make client-coverage` (couverture des branches). | Tests tabulaires, 100 % des branches (`make client-coverage`). |
| 4.2 | À faire | Cumul dans une même famille, conversions, format français de sortie (virgule, passage au kilo ou au litre, accord du contenant), lignes laissées inchangées. Tous les exemples du cahier des charges. | Tests tabulaires, 100 % des branches. |
| 4.3 | À faire | Interprétation à la validation d’une ligne (création et modification), sur l’appareil de l’auteur uniquement ; rien n’est enregistré si le texte ne change pas. | Saisir « 700g + 1kg carottes » : la ligne devient « 1,7 kg carottes » ; un autre appareil reçoit le résultat sans le réinterpréter. |
| 4.4 | À faire | Annulation (F13), partie 1 : pile d’actions locales, `actionId`, retrait d’une action pas encore envoyée. | Tests : annuler hors ligne retire l’opération de la file. |
| 4.5 | À faire | Annulation, partie 2 : opération inverse pour une action synchronisée, action multi-éléments annulée en une fois, cible supprimée signalée. Restitution du texte tapé avant interprétation. | Tests et manipulation : supprimer puis annuler, cocher puis annuler, interpréter puis annuler. |

---

## Lot 5 — Listes, catégories et modèles

Objectif : F01, F02, F03 et F07.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 5.1 | À faire | Écran des listes : créer, renommer, archiver, supprimer (F01). Il remplace le choix automatique de la première liste et le bouton « Créer une liste » (3.7). | Deux appareils : chaque action se propage. |
| 5.2 | À faire | Catégories : créer (ligne « Nouvelle catégorie »), renommer, supprimer, réordonner par indexation fractionnaire (F03). | Réordonnancement concurrent sur deux appareils hors ligne : les deux déplacements s’appliquent. |
| 5.3 | À faire | Règles de « Sans catégorie » : articles d’une catégorie supprimée déplacés en une seule action annulable. Son affichage conditionnel et celui d’un article resté dans une catégorie supprimée par un autre appareil datent de la 3.7. | Tests de chaque règle du cahier des charges (section « Précisions »). |
| 5.4 | À faire | Serveur : entités `ListTemplate`, `TemplateCategory`, `TemplateItem`, migration, liste blanche des champs, ajout à l’instantané. | Tests fonctionnels et scénarios partagés sur les modèles. |
| 5.5 | À faire | Client : tables des modèles et éditeur de modèle (même éditeur sans cases, interprétation des lignes) (F07). | Créer un modèle avec catégories et articles récurrents sur un appareil, le retrouver sur l’autre. |
| 5.6 | À faire | Créer une liste vide ou depuis un modèle (F02) ; la liste devient indépendante du modèle. | Modifier le modèle après création ne change pas la liste. |

---

## Lot 6 — Comptes et invitations

Objectif : gestion des comptes par l’administrateur, sans inscription libre.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 6.1 | À faire | API et écran d’administration : liste des comptes, création d’un compte. Accès réservé à `ROLE_ADMIN`. | Tests fonctionnels des droits ; création depuis l’application. |
| 6.2 | À faire | Liens d’invitation à usage unique : génération par l’administrateur, écran de création de compte. | Un lien sert une fois, puis est refusé. |
| 6.3 | À faire | Désactivation d’un compte : jetons invalidés, requêtes refusées, abonnements Mercure coupés à l’expiration du jeton d’abonnement, 10 minutes au plus (`CLAUDE.md` §7). | Désactiver un compte connecté : son appareil est refusé à la requête suivante. |
| 6.4 | À faire | Client : effacement des données locales quand le serveur signale un compte désactivé. | Manipulation sur un appareil après désactivation. |

---

## Lot 7 — PWA desktop

Objectif : la même application dans un navigateur desktop, hors ligne comprise, servie par l’instance.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 7.1 | À faire | drift sur le web : SQLite WebAssembly et son worker servis par l’instance, demande de stockage persistant, message si le navigateur refuse. | `flutter run -d chrome` : la liste persiste après rechargement. |
| 7.2 | À faire | Abonnement Mercure par `fetch` en streaming avec en-tête (l’`EventSource` du navigateur ne le permet pas). | Chrome et un appareil Android : les opérations circulent dans les deux sens. |
| 7.3 | À faire | Disposition desktop et clavier : flèches haut et bas pour passer d’une ligne à l’autre. | Tests de widgets ; navigation au clavier dans Chrome. |
| 7.4 | À faire | Build de production sans CDN (`--no-web-resources-cdn`), polices embarquées, service worker : fichiers à empreinte, nouvelle version activée au lancement suivant. Caddy sert la PWA. | Onglet réseau : aucune requête hors de l’instance ; mode hors ligne de Chrome : l’application s’ouvre. |
| 7.5 | À faire | Mesure de la taille transférée au premier chargement (`make pwa-size`), comparée au budget de 5 Mo. | La cible affiche la taille ; un dépassement est documenté comme le prévoit le cahier des charges. |

---

## Lot 8 — Aide, exploitation et distribution

Objectif : F16 complète et une instance installable. Jusqu’ici l’aide n’existe pas : ce lot la rédige pour toutes les fonctions livrées.

| PR | Avancement | Contenu | Comment tester |
|---|---|---|---|
| 8.1 | À faire | Page d’aide embarquée, consultable hors ligne, accessible depuis le menu ; rubriques édition d’une liste et articles cochés. | Mode avion : l’aide s’ouvre et s’affiche entièrement. |
| 8.2 | À faire | Rubriques syntaxe `[quantité] désignation` avec ses exemples, modèles, indicateur de synchronisation, notifications d’écrasement. | Relecture du contenu face au cahier des charges ; chaque exemple donné correspond au comportement réel. |
| 8.3 | À faire | Aide contextuelle : texte indicatif sur une ligne vide, liens « ? » vers la rubrique concernée. | Manipulation : aucune bulle ne s’ouvre sans action. |
| 8.4 | À faire | Découverte au premier lancement : écrans courts, passables et revus depuis l’aide. | Premier lancement après effacement des données de l’application. |
| 8.5 | À faire | Purge à 90 jours (`app:sync:purge`) des opérations et pierres tombales. La dernière opération du journal est toujours conservée (`CLAUDE.md` §7), et la purge prend le verrou du journal (`OperationJournalLock`). Deux cas à traiter : une catégorie supprimée à laquelle un article est encore rattaché, une opération que référence une notification non lue (la garder isolée est possible : le rattrapage détecte les trous du journal). | Tests avec une horloge injectée. |
| 8.6 | À faire | Sauvegarde en une commande (`make backup`) et `docs/restauration.md`. | Sauvegarder, détruire la base, restaurer. |
| 8.7 | À faire | Déploiement : compose de production où FrankenPHP occupe directement les ports 80 et 443 (pas de proxy inverse existant) avec un certificat Let’s Encrypt pour le nom de domaine de l’instance ; démarrage refusé si une clé ou un mot de passe garde sa valeur par défaut publique (`MERCURE_JWT_SECRET`, `POSTGRES_PASSWORD`) ; `docs/deploiement.md`. | Déployer sur le serveur ; l’instance répond en HTTPS avec un certificat valide ; un APK de release s’y connecte et garde sa session après un redémarrage (reporté de la 3.3, faute d’instance avec un certificat public). |
| 8.8 | À faire | APK signé (clés hors dépôt) et servi par l’instance. | Installer l’APK téléchargé depuis l’instance sur un téléphone, sans passer par le débogage USB. |
| 8.9 | À faire | Mesures non fonctionnelles : liste de 200 articles ouverte en moins de 1 s, cochage visible en moins de 100 ms, serveur limité à 1 vCPU et 1 Go. | Test de performance ; `docker compose` avec limites de ressources. |

Dépendances prévues : rendu Markdown de l’aide.

**Jalon V1** : fonctions indispensables et importantes livrées (F01 à F05, F07, F08, F10, F13, F14, F16).

---

## Lot 9 — Fonctions souhaitables

Selon le temps disponible, dans l’ordre suggéré. Chaque PR met à jour l’aide.

| PR | Avancement | Fonction | Comment tester |
|---|---|---|---|
| 9.1 | À faire | F09 — Retirer d’un geste les articles cochés (une seule action annulable). | Retirer puis annuler. |
| 9.2 | À faire | F06 — Glisser la poignée d’une ligne, y compris vers une autre catégorie. | Déplacements concurrents sur deux appareils. |
| 9.3 | À faire | F17 — Créer un modèle depuis une liste. | La liste d’origine reste inchangée. |
| 9.4 | À faire | F15, partie 1 — Normalisation des désignations et détection des doublons (100 % des branches). | Tests tabulaires. |
| 9.5 | À faire | F15, partie 2 — Bandeau de fusion, cumul, unités incompatibles juxtaposées, annulation, rubrique d’aide. | Fusion puis annulation ; refus qui garde les deux articles. |
| 9.6 | À faire | F12 — Historique d’une liste (90 derniers jours) depuis le journal d’opérations. | L’historique affiche qui, quoi, quand. |
| 9.7 | À faire | F11 — Présence : signaler qu’un autre utilisateur consulte la même liste. | Deux appareils sur la même liste. |
