# Gollist — Arborescence du client Flutter

Ce document présente le dossier `client/` à un développeur Symfony : à quoi servent ses dossiers et fichiers principaux, et leur équivalent côté serveur quand il en a un. Les normes de codage du client sont dans `docs/normes/client.md`, et l’organisation cible de `lib/` à son §3.

## Vue d’ensemble

```
client/
├── pubspec.yaml              # dépendances et réglages du projet  ≈ composer.json
├── pubspec.lock              # versions exactes installées         ≈ composer.lock
├── analysis_options.yaml     # règles de l’analyse statique        ≈ phpstan.neon
├── build.yaml                # réglages de build_runner, la génération de code (aujourd’hui drift seul)
├── drift_schemas/            # schéma de chaque version de la base locale (make client-gen)
├── .metadata                 # version de Flutter qui a créé le projet (géré par Flutter)
│
├── lib/                      # le code de l’application            ≈ src/
│   ├── main.dart             # point d’entrée                      ≈ public/index.php
│   ├── gollist_app.dart      # racine de l’application             ≈ Kernel.php
│   ├── api/                  # appels à l’API du serveur, par domaine
│   ├── database/             # base locale drift, ses convertisseurs de colonnes et son provider Riverpod
│   ├── domain/               # métier, par domaine (aujourd’hui core/, shopping_list/, sync/ et user/) ≈ src/Domain/
│   ├── repository/           # requêtes sur la base locale, par domaine ≈ src/Repository/
│   └── ui/                   # écrans et widgets, par domaine      ≈ contrôleurs et templates Twig
│
├── test/                     # tests, en miroir de lib/            ≈ tests/
│   ├── helpers/              # utilitaires des tests               ≈ tests/Helper/
│   └── shared/scenario/      # scénarios partagés, hors miroir     ≈ tests/Shared/Scenario/
│
├── android/                  # coquille de l’application Android (voir plus bas)
└── web/                      # coquille de la PWA                   ≈ public/ (voir plus bas)
```

## Le code de l’application est dans `lib/`

Flutter dessine lui-même chaque pixel de l’écran, avec le même code Dart sur Android et dans le navigateur. Dans `lib/`, tout est un *widget* : un écran, un titre, un texte, ou l’application entière.

`main.dart` lance `GollistApp` dans un `ProviderScope`. Ce widget choisit le thème, clair ou sombre selon le réglage de l’appareil, puis affiche `LogInScreen` tant qu’aucune session n’est ouverte, `ShoppingListScreen` ensuite.

Le paquet s’appelle `gollist` : le code de `lib/` s’importe par `package:gollist/…`, comme l’espace de noms `App\` d’un projet Symfony.

## Injection par Riverpod

Riverpod joue le rôle du conteneur de services de Symfony. Un *provider* est une variable globale qui décrit comment construire un service, comme une définition de service : `gollistDatabaseProvider` ouvre la base locale et la ferme quand l’application s’arrête. Le `ProviderScope` de `main.dart` est le conteneur qui garde les instances ; un écran les obtient par `ref.watch(…)` ou `ref.read(…)`. Un test peut remplacer un provider par une implémentation factice (`overrideWithValue`), comme on remplace un service dans `services_test.yaml`.

## La base locale drift

`GollistDatabase` décrit la base SQLite de l’appareil, comme l’ensemble des entités Doctrine. Elle liste les tables, écrites à la main dans `domain/<domaine>/entity/` comme le mapping d’une entité ; `make client-gen` en génère le code d’accès (classes de lignes, requêtes typées). Le fichier de la base n’est ouvert qu’à la première requête.

La comparaison avec Doctrine vaut pour l’emplacement des fichiers, pas pour le fonctionnement : drift n’est pas un ORM, il ressemble plutôt à DBAL et à son QueryBuilder, avec des classes de lignes générées.

- Une ligne lue est un objet immuable, que rien ne suit : pas d’EntityManager, pas d’*identity map*.
- Chaque écriture est une requête explicite (`insert`, `update`, `delete`), regroupée au besoin dans une transaction : pas de `flush()` qui calcule les changements.
- Pas de relations chargées à la demande : les jointures s’écrivent dans la requête.
- Une requête observée (`watch`) renvoie un flux mis à jour à chaque changement de la base : c’est ainsi que l’interface se rafraîchit.

Toute modification d’une table incrémente `schemaVersion` et ajoute une étape de migration (`docs/normes/client.md` §5). `make client-gen` garde dans `drift_schemas/` le schéma de chaque version, et refuse un schéma modifié sans nouvelle version. Les étapes de migration elles-mêmes s’écrivent dans `GollistDatabase` (`from1To2`…), l’équivalent des migrations Doctrine, mais à la main : aucun outil ne calcule le diff comme `make:migration`. `gollist_database.steps.dart`, généré, leur donne le schéma figé de chaque version ; un test de migration vérifie que la base de chaque version a bien le schéma attendu.

## Les tests sont dans `test/`

`test/` reprend l’arborescence de `lib/`, mais seulement pour les fichiers de test (`*_test.dart`) : le test de `lib/domain/core/util/ulid.dart` est `test/domain/core/util/ulid_test.dart`.

`test/helpers/` contient des utilitaires utilisés uniquement par les tests, jamais par l’application, rangés comme dans le domaine :

- des implémentations factices qui rendent un test déterministe, comme `FixedClock`, une horloge qui renvoie l’heure qu’on lui donne ;
- dans `value_object/`, des objets-valeurs : `JsonScenario`, qui lit un scénario partagé, et les classes qui décrivent les cas d’un test tabulaire, comme `HlcPairCase` (un fichier par classe, `docs/normes/client.md` §4).

Ils ne contiennent que leurs propres tests : un utilitaire dont une erreur fausserait d’autres tests a son test à côté de lui (`json_scenario_test.dart` à côté de `json_scenario.dart`).

`test/shared/scenario/` fait exception au miroir : ses tests jouent les scénarios partagés de `shared/scenarios/`, les mêmes fichiers JSON que le serveur, et vérifient donc un contrat commun au Dart et au PHP plutôt qu’une classe de `lib/`.

## `android/` et `web/` sont des coquilles

Ce sont les projets natifs que `flutter create` génère pour chaque plateforme. On n’y touche que pour des réglages de plateforme (version minimale d’Android, nom affiché, langue de la page web).

### Le projet Android (`android/`)

C’est un vrai projet Android. Gradle, l’outil de build d’Android, le compile en APK, qui contient le moteur Flutter et le code de `lib/`. Il ne compte qu’une activité, `MainActivity.kt` : une fenêtre vide dans laquelle Flutter dessine.

Les fichiers à connaître :

- `app/build.gradle.kts` : identifiant `fr.koretech.gollist`, `minSdk` 29, version de l’application ;
- `app/src/main/AndroidManifest.xml` : nom affiché, permissions, écran de lancement ;
- `app/src/main/res/` : icônes et écran de démarrage, affichés avant que Flutter dessine ;
- `app/src/debug/` et `app/src/profile/` : ajouts propres aux builds de debug (accès réseau pour le rechargement à chaud) et de mesure des performances ;
- `settings.gradle.kts`, `build.gradle.kts`, `gradle.properties` et `gradle/wrapper/` : réglages de Gradle et sa version.

### La coquille de la PWA (`web/`)

`index.html` charge l’application compilée, et `manifest.json` donne le nom, les couleurs et les icônes (`icons/`, `favicon.png`) de la PWA installée. `flutter build web` y ajoute le code compilé.

## `pubspec.yaml` joue le rôle de `composer.json`

Il déclare le nom du paquet, les versions minimales de Dart et de Flutter, et les dépendances. Celles-ci viennent de [pub.dev](https://pub.dev), l’équivalent de Packagist.

| Flutter | Composer |
|---|---|
| `flutter pub get` | `composer install` |
| `flutter pub add` | `composer require` |
| `flutter pub outdated` | `composer outdated` |

La contrainte `flutter` de `pubspec.yaml` fixe la version minimale de Flutter : `make doctor` la vérifie sur le poste.

## Commandes courantes

Depuis la racine du dépôt :

| Commande | Rôle | Équivalent serveur |
|---|---|---|
| `make client-check` | Format, analyse statique, tests | `make server-check` |
| `make client-fix` | Corrige le format | `make server-fix` |
| `make client-gen` | Génère le code drift et les schémas de la base locale | — |
| `make client-run` | Lance l’application sur un émulateur ou un téléphone, reliée au serveur du poste | — |

Depuis `client/` :

| Commande | Rôle |
|---|---|
| `flutter run` | Compile et lance l’application sur un émulateur ou un téléphone, avec rechargement à chaud (`r`). Sans les réglages de `make client-run`, elle refuse le certificat du serveur du poste |
| `flutter run -d chrome` | Lance la PWA dans Chrome |
| `flutter devices` | Liste les appareils disponibles |
| `flutter test` | Lance les tests |

## Ce que Git ignore

Comme `var/` et `vendor/` côté Symfony, les éléments suivants se recréent seuls et ne sont pas versionnés (`client/.gitignore` et `client/android/.gitignore`) :

- `.dart_tool/`, `android/local.properties` et `GeneratedPluginRegistrant.java` : à chaque `flutter pub get`, que lancent aussi `flutter run`, `flutter test` et `flutter analyze` ;
- `build/`, `android/.gradle/` et `android/.kotlin/` : à chaque compilation ;
- `gradlew`, `gradlew.bat` et `gradle-wrapper.jar` : par Flutter, à la première compilation Android ;
- `gollist.iml`, `.idea/` et `android/gollist_android.iml` : par `flutter create` ou par l’IDE, et propres à chaque poste.

Tout peut être supprimé sans risque : la commande suivante le recrée. Les paquets eux-mêmes ne sont pas dans le projet, contrairement à `vendor/` : `flutter pub get` les télécharge une fois pour tout le poste, dans `~/.pub-cache/`.

## Organisation à venir de `lib/`

`domain/` contient les tables drift (`shopping_list/entity/` pour les listes, catégories et articles, `sync/entity/` pour la file d’opérations, l’état de l’appareil et les pierres tombales d’entités inconnues), les commandes d’un article et leurs handlers (`shopping_list/command/` et `command_handler/` : créer, modifier le libellé, cocher, supprimer), la création d’une liste avec « Sans catégorie », et du Dart pur : `core/util/` (horloge, générateur d’ULID), `core/repository/` (interface qui ouvre une transaction de la base locale), `sync/factory/` (fabrique des horodatages hybrides), `sync/value_object/` (horodatage hybride `Hlc`, opération, page de rattrapage, état détenu d’une entité), `sync/util/` (résolution des opérations par entité puis par champ, génération des positions par indexation fractionnaire, contrôle d’un texte saisi), `sync/enum/` (genre d’opération, état d’une entité, décisions des résolveurs, état de la synchronisation), `sync/exception/` (`InvalidHlcException` pour un HLC hors format, `HlcOverflowException` au-delà du dernier HLC représentable, `UnknownOperationKindException` pour un genre d’opération hors du protocole, `InvalidPositionException` pour une position hors format ou des voisines mal ordonnées, `UnwritableEntityException` pour une action sur une entité inconnue ou supprimée, `UnknownSyncEntityTypeException` et `UnknownSyncFieldException` hors de la liste blanche, `InvalidSyncedTextException` pour un texte que le serveur refuserait, `PushFailedException`, `CatchUpFailedException` et `SubscriptionFailedException` pour un envoi, un rattrapage ou un abonnement qui n’a pas abouti, `InvalidOperationException` pour une opération reçue hors format, `FullResyncRequiredException` quand le journal du serveur ne suffit plus) et `sync/repository/` (interfaces des repositories : identifiant, dernier HLC et dernier numéro de séquence de l’appareil, file d’opérations, entités synchronisées, pierres tombales d’entités inconnues, instance de la base). `sync/service/LocalWriter` enregistre une action de l’utilisateur : il écrit l’état local, l’opération et le dernier HLC dans une même transaction. `sync/service/OperationQueueSender` envoie la file par lots et n’en retire que les opérations confirmées. `sync/service/OperationReceiver` rattrape le journal du serveur ou applique un lot dès sa publication, et `OperationApplier` applique chaque opération reçue avec les mêmes règles que lui. Les lots publiés arrivent par l’interface `sync/service/OperationSubscriber`, implémentée dans `api/sync/` par l’abonnement au hub Mercure. `ui/sync/` (`SyncScheduler`) décide quand envoyer, puis recevoir (à l’ouverture, à chaque action, au retour au premier plan, à chaque abonnement, puis toutes les 15 secondes tant que l’instance ne répond pas, sauf en arrière-plan), garde l’appareil abonné au temps réel au premier plan (`OperationSubscriptionKeeper`) et affiche le bandeau d’une session refusée ou d’une application trop ancienne (`SessionRefusedException`, `OutdatedApplicationException`). `user/` ouvre la session : `LogInCommandHandler` convertit l’adresse tapée (`InstanceAddressParser`), demande le jeton à l’instance (interface `Authenticator`) et le garde (interface `SessionRepository`) ; si l’instance change, il efface d’abord la base locale (interface `sync/repository/LocalInstanceRepository`). `HouseholdMemberRefresher` y garde le nom des membres du foyer (`GET /api/users`), relus à chaque abonnement et quand un article est coché par un compte inconnu. `ui/shopping_list/` affiche une liste : `ShoppingListContentRepository` donne ses catégories et ses articles par des requêtes observées, que `CategorySectionArranger` range en sections, et `InitialsExtractor` tire les initiales du nom de la personne qui a coché. Les implémentations drift sont dans `repository/<domaine>/`, avec celle qui garde la session dans le stockage sécurisé de l’appareil ; les appels à l’API sont dans `api/<domaine>/`. Les prochains lots ajoutent à `domain/` d’autres commandes et handlers, d’autres exceptions et les autres règles pures de chaque domaine, comme le décrit `docs/normes/client.md` §3.
