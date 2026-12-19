# Gollist — Arborescence du client Flutter

Ce document présente le dossier `client/` à un développeur Symfony : à quoi sert chaque fichier, et son équivalent côté serveur quand il en a un. Les normes de codage du client sont dans `docs/normes/client.md`, et l’organisation cible de `lib/` à son §3.

## Vue d’ensemble

Les éléments marqués « ignoré » sont générés sur le poste et ne sont pas versionnés.

```
client/
├── pubspec.yaml              # dépendances et réglages du projet  ≈ composer.json
├── pubspec.lock              # versions exactes installées         ≈ composer.lock
├── analysis_options.yaml     # règles de l’analyse statique        ≈ phpstan.neon
├── .metadata                 # version de Flutter qui a créé le projet (géré par Flutter)
├── CLAUDE.md                 # charge docs/normes/client.md pour l’agent qui travaille dans client/
├── .gitignore
├── .dart_tool/               # index des paquets et caches des outils · ignoré
├── build/                    # fichiers compilés, dont l’APK        ≈ var/cache/ · ignoré
├── gollist.iml, .idea/       # projet Android Studio ou IntelliJ (créés par flutter create) · ignoré
│
├── lib/                      # le code de l’application            ≈ src/
│   ├── main.dart             # point d’entrée                      ≈ public/index.php
│   ├── gollist_app.dart      # racine de l’application             ≈ Kernel.php
│   └── ui/core/
│       ├── gollist_theme.dart  # couleurs des thèmes clair et sombre
│       └── home_screen.dart    # écran d’accueil
│
├── test/                     # tests, en miroir de lib/            ≈ tests/
│   └── gollist_app_test.dart
│
├── android/                  # projet Android natif qui embarque l’application
│   ├── settings.gradle.kts, build.gradle.kts, gradle.properties
│   ├── gradle/wrapper/       # version de Gradle, l’outil de build d’Android
│   ├── gradlew, gradlew.bat, gradle/wrapper/gradle-wrapper.jar  # lanceur de Gradle, recréé par Flutter · ignoré
│   ├── local.properties      # chemins du SDK Android et de Flutter sur le poste · ignoré
│   ├── gollist_android.iml   # module Android Studio · ignoré
│   ├── .gradle/, .kotlin/    # caches de Gradle et de Kotlin · ignoré
│   └── app/
│       ├── build.gradle.kts  # identifiant fr.koretech.gollist, minSdk 29, version
│       └── src/
│           ├── main/
│           │   ├── AndroidManifest.xml       # nom affiché, permissions, écran de lancement
│           │   ├── kotlin/…/MainActivity.kt  # la seule « page » Android : elle affiche Flutter
│           │   ├── java/…/GeneratedPluginRegistrant.java  # branchement des plugins, généré · ignoré
│           │   └── res/                      # icônes et écran de démarrage, avant que Flutter s’affiche
│           ├── debug/AndroidManifest.xml     # ajouts en debug (accès réseau pour le rechargement à chaud)
│           └── profile/AndroidManifest.xml   # idem, pour le mode de mesure des performances
│
└── web/                      # coquille de la PWA                   ≈ public/
    ├── index.html            # page qui charge l’application compilée
    ├── manifest.json         # nom, couleurs et icônes de la PWA installée
    ├── favicon.png
    └── icons/                # icônes de la PWA
```

## Le code de l’application est dans `lib/`

Flutter dessine lui-même chaque pixel de l’écran, avec le même code Dart sur Android et dans le navigateur. Dans `lib/`, tout est un *widget* : un écran, un titre, un texte, ou l’application entière.

`main.dart` lance `GollistApp`. Ce widget choisit le thème, clair ou sombre selon le réglage de l’appareil, puis affiche `HomeScreen`.

Le paquet s’appelle `gollist` : le code de `lib/` s’importe par `package:gollist/…`, comme l’espace de noms `App\` d’un projet Symfony.

## `android/` et `web/` sont des coquilles

Ce sont les projets natifs que `flutter create` génère pour chaque plateforme. On n’y touche que pour des réglages de plateforme (version minimale d’Android, nom affiché, langue de la page web).

- **`android/`** est un vrai projet Android. Gradle le compile en APK, qui contient le moteur Flutter et le code de `lib/`. Il ne compte qu’une activité, `MainActivity.kt` : une fenêtre vide dans laquelle Flutter dessine.
- **`web/`** contient la page HTML et le manifeste de la PWA. `flutter build web` y ajoute le code compilé.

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

Depuis `client/` :

| Commande | Rôle |
|---|---|
| `flutter run` | Compile et lance l’application sur un émulateur ou un téléphone, avec rechargement à chaud (`r`) |
| `flutter run -d chrome` | Lance la PWA dans Chrome |
| `flutter devices` | Liste les appareils disponibles |
| `flutter test` | Lance les tests |

## Ce que Git ignore

Comme `var/` et `vendor/` côté Symfony, les éléments marqués « ignoré » se recréent seuls et ne sont pas versionnés (`client/.gitignore` et `client/android/.gitignore`) :

- `.dart_tool/`, `android/local.properties` et `GeneratedPluginRegistrant.java` : à chaque `flutter pub get`, que lancent aussi `flutter run`, `flutter test` et `flutter analyze` ;
- `build/`, `android/.gradle/` et `android/.kotlin/` : à chaque compilation ;
- `gradlew`, `gradlew.bat` et `gradle-wrapper.jar` : par Flutter, à la première compilation Android ;
- `gollist.iml`, `.idea/` et `android/gollist_android.iml` : par `flutter create` ou par l’IDE, et propres à chaque poste.

Tout peut être supprimé sans risque : la commande suivante le recrée. Les paquets eux-mêmes ne sont pas dans le projet, contrairement à `vendor/` : `flutter pub get` les télécharge une fois pour tout le poste, dans `~/.pub-cache/`.

## Organisation à venir de `lib/`

Les prochains lots ajoutent, comme le décrit `docs/normes/client.md` §3 :

| Dossier | Contenu | Équivalent serveur |
|---|---|---|
| `domain/<domaine>/` | Métier : commandes, handlers, exceptions, règles pures | `src/Domain/<Domaine>/` |
| `database/` | Base locale drift : tables, migrations du schéma local | Entités et migrations Doctrine |
| `repository/<domaine>/` | Requêtes sur la base locale | `src/Repository/<Domaine>/` |
| `api/` | Client HTTP, abonnement Mercure | — |
| `ui/<domaine>/` | Écrans et widgets | Contrôleurs et templates |
