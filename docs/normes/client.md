# Gollist — Normes du client (Dart / Flutter)

Chargées par `client/CLAUDE.md` quand on travaille dans `client/`. Elles complètent les normes communes (`commun.md`).

---

## 1. Socle

- `analysis_options.yaml` : `package:flutter_lints/flutter.yaml`, plus le mode strict du langage :
  ```yaml
  analyzer:
    language:
      strict-casts: true
      strict-inference: true
      strict-raw-types: true
  ```
- `flutter analyze --fatal-infos` : zéro avertissement, zéro information.
- Formatage par `dart format` sans option, qui gère aussi les virgules finales.
- Imports par paquet (`package:gollist/…`), pas d’imports relatifs.
- `final` par défaut pour les variables locales ; `const` partout où c’est possible.
- Pas de `dynamic` en dehors du décodage JSON, converti aussitôt en modèle typé.
- Pas d’opérateur `!` sans un commentaire qui justifie l’invariant.
- Modèles immuables (`copyWith`) ; `sealed class` + `switch` exhaustif pour les familles de types (opérations, résultats). Pas de `default` sur un `switch` exhaustif, pour que le compilateur signale un nouveau cas.
- Paramètres nommés dès qu’il y a plus de deux paramètres ou un booléen.

## 2. Lisibilité pour un développeur PHP

Application de `commun.md` §1.8 au Dart :

- Types déclarés sur toutes les signatures publiques et les propriétés ; l’inférence (`final`) seulement pour une variable locale dont le type se lit à droite du `=`.
- `async` / `await` plutôt que `.then()`. Les `Stream` se limitent aux requêtes observées de drift et à l’abonnement Mercure.
- Une boucle `for` ou un `if` plutôt qu’une chaîne de plus de deux `map` / `where` / `fold`, ou qu’un ternaire imbriqué. Les `if` et `for` dans les listes de widgets restent permis (usage normal de Flutter).
- Pas de cascade `..` hors des constructions d’objets simples ; pas de méthode d’extension, de surcharge d’opérateur (sauf `==` et `hashCode`), de mixin (sauf ceux imposés par Flutter) ni de `late` sans nécessité justifiée (les colonnes d’une table drift en sont une, §5).
- Un constructeur nommé est une aide à la création d’un objet, comme un constructeur statique nommé en PHP : depuis un autre format (`Operation.fromJson()`, `Hlc.fromString()`) ou pour un cas précis (`InvalidHlcException.forCounter()`, §3). Une classe de `factory/` (§3) est autre chose : un service qui crée des objets-valeurs.
- Pas de getter calculé (`int get foo`) : une valeur calculée s’obtient par une méthode (`int getFoo()`). Seuls les getters imposés par le SDK ou une bibliothèque en sont exemptés (`hashCode`, `migration` de drift), et s’écrivent avec un corps complet `{ return …; }`, pas avec `=>`. Exception : `schemaVersion`, `tableName` et `primaryKey`, que le générateur de drift ne lit qu’avec `=>`.
- Pas de génération de code hors drift sans validation (pas de `freezed`, `json_serializable`…) : `copyWith`, `fromJson` et `toJson` s’écrivent à la main.

## 3. Organisation de `lib/`

Même découpage que le serveur (`server.md` §2), quand il a un sens côté client. `docs/arborescence-client.md` présente le reste de `client/` et ses équivalents Symfony :

```
lib/
├── main.dart                 # point d’entrée : lance GollistApp
├── gollist_app.dart          # racine de l’application : thèmes, écran de connexion ou d’accueil
├── domain/
│   ├── core/
│   │   ├── repository/       # TransactionRunner : transaction de la base locale, sans dépendre de drift
│   │   └── util/             # Dart pur : horloge, générateur d’ULID
│   ├── sync/                 # opérations, HLC, file d’opérations, rattrapage, réconciliation
│   │   ├── entity/           # tables drift (équivalent des entités Doctrine)
│   │   ├── enum/
│   │   ├── command/          # actions de l’utilisateur : classes immuables
│   │   ├── command_handler/  # écrivent l’état local et l’opération (§5)
│   │   ├── exception/
│   │   ├── factory/          # Dart pur : fabriques d’objets-valeurs (HlcFactory) ; un générateur de chaînes est un utilitaire
│   │   ├── repository/       # interfaces des repositories, implémentées dans lib/repository/
│   │   ├── service/          # services qui lisent ou écrivent en base par les interfaces des repositories (LocalWriter), et interfaces du transport (OperationTransport, OperationSubscriber), implémentées dans lib/api/
│   │   ├── value_object/     # Dart pur : objets-valeurs (Hlc, Operation)
│   │   └── util/             # Dart pur : utilitaires, dont les règles de résolution (EntityResolver, FieldResolver, scénarios partagés) et la génération des positions (PositionGenerator)
│   ├── shopping_list/        # listes, catégories, articles ; mêmes sous-dossiers, dont :
│   │   └── util/             # Dart pur : grammaire F14, normalisation des désignations, détection et cumul des doublons F15
│   ├── template/
│   └── user/                 # connexion et session ; service/Authenticator est une interface, implémentée dans lib/api/
├── repository/<domaine>/     # requêtes drift (équivalent des repositories Doctrine), et stockage sécurisé de la session
├── database/                 # base drift : déclaration, migrations du schéma local
│   └── converter/            # types de colonne (équivalent de src/Doctrine/Type/) : HlcConverter
├── api/                      # transport : client HTTP, abonnement Mercure ; appels rangés par domaine (api/user/, api/sync/)
└── ui/<domaine>/             # écrans et widgets (rôle des contrôleurs) ; plus core/ (thème, écrans transversaux), help/ et onboarding/
```

- Pas de bus côté client : l’écran appelle directement le handler injecté, qui expose une seule méthode `call()`.
- Un provider Riverpod vit dans son propre fichier, suffixé `_provider.dart` : à côté de l’implémentation qu’il construit (`repository/`, `api/`, `database/`), ou dans `ui/<domaine>/` pour un handler, un service du domaine et un état que l’interface observe. `domain/` n’en contient aucun : il ne connaît pas les implémentations.
- Nommage des commandes, handlers et exceptions identique à `server.md` §3 (`CheckItemCommand`, `CheckItemCommandHandler`, `UnknownSyncFieldException`) ; noms de fichiers en `snake_case`.
- Exceptions, comme `server.md` §10 : toute erreur métier levée par le domaine est une exception **du domaine**, jamais `FormatException`, `ArgumentError` ou `StateError` génériques. Elle vit dans `domain/<domaine>/exception/`, implémente `Exception` et n’a **que des constructeurs nommés** (`InvalidHlcException.forCounter()`), sans constructeur par défaut : un `throw InvalidHlcException('…')` ne compile pas. Message en français, avec la valeur utile. Une `Error` (`StateError`…) reste réservée à un bug de programmation ou à un cas impossible, qu’on ne rattrape jamais.
- Les dossiers `util/`, `factory/` et `value_object/` n’importent **ni Flutter ni drift** : ils ne manipulent que des valeurs. Le reste de `sync/` ne dépend de drift et du réseau qu’à travers des interfaces, pour être testé avec des implémentations factices.
- Les services du domaine (utilitaires, fabriques, handlers, résolveurs…) n’ont **pas de mémoire** : ils ne gardent rien d’un appel à l’autre. Un état qui doit durer, comme le dernier HLC de l’appareil, est lu et enregistré en base par un repository, dont le domaine ne connaît que l’interface.
- Tous les tests se lancent avec `flutter test`, y compris ceux du Dart pur.

## 4. Nommage

- Fichiers en `snake_case.dart`. Comme en PHP, un fichier = une classe (ou une enum), nommée comme le fichier : aucune classe secondaire, même privée (`_Foo`), y compris dans les tests. Un fichier de test ne contient que `main()` et ses fonctions.
- Types en `PascalCase`, membres, constantes et cas d’enum en `lowerCamelCase` (convention Dart, pas de `UPPER_SNAKE_CASE`).
- Les valeurs envoyées au serveur sont déclarées explicitement (`commun.md` §2) : ne jamais sérialiser avec `.name` ou `runtimeType`.
- Enums toujours à valeur scalaire (`String`, `int`, `double` ou `bool`), comme les enums *backed* du serveur (`server.md` §5) : chaque cas porte sa valeur dans un champ `final <Type> value`. La valeur n’a pas de format imposé : elle dépend de ce qu’elle représente (une valeur du protocole, `commun.md` §2, reprend exactement celle du protocole). Une enum qui existe aussi côté serveur a le même type et les mêmes valeurs des deux côtés : `String` ou `int`, puisque PHP n’accepte que ces deux types. Une valeur relue (protocole, base locale) se convertit par une méthode statique `fromValue()`, équivalent de `from()` en PHP, écrite quand elle sert.
  ```dart
  enum FieldResolution {
    apply('apply'),
    keepCurrent('keep_current');

    const FieldResolution(this.value);

    final String value;
  }
  ```

## 5. Base locale (drift)

- Les tables reprennent les entités du serveur et leurs champs de synchronisation (une colonne `<champ>Hlc` par champ synchronisé, `deletedAt` et `deletedHlc`, voir `CLAUDE.md` §7).
- Une table est une classe suffixée `Table` (`ItemTable`), sa classe de ligne porte le nom de l’entité (`@DataClassName('Item')`) et la table SQL celui du serveur (`tableName`, `item`). Les colonnes s’écrivent `late final TextColumn label = text()();`, une des deux formes que lit le générateur de drift.
- Pas de clé étrangère : une liste ou une catégorie supprimée peut n’être connue que par sa pierre tombale, sans ligne, alors que ses articles sont conservés (`CLAUDE.md` §7).
- Une colonne d’objet-valeur ou d’enum passe par un convertisseur de `database/converter/`. Ne jamais utiliser `textEnum()`, qui stocke le nom Dart du cas (§4).
- Les repositories écrivent leurs requêtes avec le query builder de drift (`select`, `update`…), proche de celui de Doctrine ; les classes « manager » ne sont pas générées. L’implémentation drift d’une interface du domaine est préfixée `Drift` (`DriftLastHlcRepository`).
- Les dates sont stockées en texte ISO 8601 (`store_date_time_values_as_text` dans `build.yaml`), pour être relues en UTC et à la milliseconde.
- L’interface lit la base par des requêtes observées (`watch`) et ne garde pas de copie parallèle de l’état.
- Les handlers de commande n’écrivent jamais directement dans les tables synchronisées : ils passent tous par un même service de `domain/sync/`, `LocalWriter`, qui écrit l’état local et ajoute l’opération à la file **dans la même transaction**.
- Toute modification du schéma local incrémente `schemaVersion` et ajoute une étape de migration testée. Une migration ne perd jamais la file d’opérations.

## 6. Grammaire d’interprétation (F14) et fusion (F15)

- Fonctions pures et déterministes : même saisie, même résultat, sur tout appareil.
- Aucune dépendance à la locale de l’appareil ni à `intl` pour le format de sortie : virgule décimale, espace avant l’unité et passage au kilo ou au litre sont codés dans la grammaire.
- Le catalogue des unités et des contenants (orthographe de référence, singulier, pluriel) est défini à un seul endroit.
- Une saisie utilisateur ne lève **jamais** d’exception : une ligne non interprétable est renvoyée telle quelle.
- La désignation n’est jamais modifiée (accord, accents, casse restent ceux de la saisie).
- Le texte tapé est conservé pour que l’annulation (F13) le restitue.

## 7. Interface

- Libellés en français, en dur dans les widgets, avec la typographie de `commun.md` §1.4.
- Zones tactiles d’au moins 48 dp, utilisable à une main, thèmes clair et sombre.
- Aucune attente réseau dans le chemin d’une action ; aucun indicateur de chargement pour une action locale.
- Une session refusée par le serveur (401) n’interrompt jamais l’utilisateur : un bandeau propose de se reconnecter (`CLAUDE.md` §7). De même pour une application trop ancienne (426) : un bandeau demande de la mettre à jour.
- Un bandeau qui concerne toute l’application, comme celui d’une session refusée, s’affiche en bas sur un écran étroit (`SnackBar`), en haut sur un écran large (`MaterialBanner`). Celui de la fusion d’articles (F15) reste sous sa ligne.
- Aucune bulle d’aide ne s’ouvre sans action de l’utilisateur.
- Widgets courts : extraire un widget dès qu’un `build` devient difficile à relire.

## 8. PWA et Android

- Aucune ressource chargée hors de l’instance : moteur de rendu servi localement (`flutter build web --no-web-resources-cdn`), polices embarquées en assets. Vérifier l’onglet réseau du navigateur après chaque changement de dépendance ou de configuration de build.
- Budget : moins de 5 Mo compressés au premier chargement, mesuré à chaque version (voir le cahier des charges pour la conduite à tenir en cas de dépassement).
- Fichiers de l’application nommés avec une empreinte de leur contenu ; la page d’entrée et le service worker ne sont jamais mis en cache. Une nouvelle version s’active au lancement suivant, jamais pendant une saisie.
- Le jeton de session ne va que dans le stockage sécurisé (`SecureSessionRepository`), jamais dans la base locale ni dans un message d’erreur.
- Android ne sauvegarde ni ne transfère les données de l’application (`allowBackup`, `data_extraction_rules.xml`) : restaurée ailleurs, la base donnerait à deux appareils le même identifiant.
- Android : `minSdk` 29 (Android 10). Les clés de signature de l’APK ne sont jamais commitées.

## 9. Tests

- `test/` en miroir de `lib/`, pour les fichiers de test (`*_test.dart`) seulement.
- Les tests qui jouent les scénarios partagés (`commun.md` §3.2) font exception au miroir : ils vivent dans `test/shared/scenario/<domaine>/`, en miroir de `shared/scenarios/<domaine>/`, comme `tests/Shared/Scenario/` côté serveur (`server.md` §13).
- Les utilitaires de test (implémentations factices, comme une horloge fixe ou un générateur aléatoire scripté) vivent dans `test/helpers/`, hors du miroir, et ne contiennent que leurs propres tests. Ils s’y rangent comme dans le domaine : un objet-valeur va dans `test/helpers/value_object/`. Un utilitaire dont une erreur fausserait d’autres tests, comme la lecture des scénarios partagés, a son test à côté de lui (`json_scenario_test.dart` à côté de `json_scenario.dart`). Hors de `lib/`, ils ne sont pas dans le paquet : les tests les importent par un chemin relatif, seule exception au §1.
- Grammaire et normalisation des désignations : **100 % des branches**. Chaque unité, conversion, format de saisie et cas laissé inchangé a son propre cas ; les exemples du cahier des charges sont tous des cas de test.
- Cas tabulaires (liste d’entrées et de résultats attendus) plutôt que des tests copiés-collés. La classe qui décrit un cas est un objet-valeur de test, dans son propre fichier de `test/helpers/value_object/` (`hlc_pair_case.dart`), §4.
