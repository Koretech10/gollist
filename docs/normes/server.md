# Gollist — Normes du serveur (PHP / Symfony)

Chargées par `server/CLAUDE.md` quand on travaille dans `server/`. Elles complètent les normes communes (`commun.md`).

Ces règles sont volontairement nombreuses pendant la construction. Une fois la V1 terminée, les relire et **retirer celles qui n’ont servi à rien** (jamais appliquées, ou redondantes avec PHPStan et PHP-CS-Fixer).

---

## 1. Socle

- PHP 8.5, la version de l’image (exigée par `composer.json`).
- Chaque fichier commence par `declare(strict_types=1);`.
- Style : ruleset `@Symfony` + règles de `server/config/checkers/php-cs-fixer.php` (imports triés, `?Type` compact, pas de `else` inutile…).
- PHPStan **niveau max** + `strict-rules` + `phpstan-doctrine` + `phpstan-symfony` + `deprecation-rules`. Toute nouvelle erreur est corrigée, pas ignorée ni ajoutée à une baseline.
- **Comparaisons Yoda** : `null === $value`, `false === $isChecked`.
- Fonctions natives préfixées d’un antislash : `\sprintf()`, `\array_map()`, `\str_starts_with()`.
- Chaînes composées par `\sprintf()`, jamais par concaténation avec `.` : `\sprintf('%s-%s', $prefix, $deviceId)`, pas `$prefix.'-'.$deviceId`.
- Virgule finale sur toutes les listes multi-lignes (arguments, paramètres, tableaux).
- Promotion de propriétés dans les constructeurs, sauf dans les entités (§4) ; `readonly` dès que possible (classe `readonly` pour les handlers, services, DTO, commandes et queries). Exception : un validateur de contrainte hérite de `ConstraintValidator`, dont la propriété `$context` est modifiable ; seules ses dépendances injectées sont `readonly`.
- Pas de classe `final` : réservé aux bibliothèques, pas au code applicatif.
- Constantes typées : `public const int MAX_COUNTER = 9999;` (`Hlc`).
- `match` plutôt que `switch`.
- Pas de *property hooks* (`public int $foo { get => …; }`) : une valeur calculée s’obtient par une méthode (`getFoo()`).
- Tableaux typés en PHPDoc (`list<Operation>`, `array<string, mixed>`, `array{…}`). Un *array shape* réutilisé (valeur d’une opération…) est déclaré **une seule fois** en `@phpstan-type`, puis importé avec `@phpstan-import-type`.
- Cast PHPDoc avant un retour non typé par Doctrine :
  ```php
  /** @var ?Item */
  return $this->createQueryBuilder('item')->…->getOneOrNullResult();
  ```

## 2. Organisation par domaine

Le métier vit dans `src/Domain/<Domaine>/` (PascalCase, singulier). Les classes liées au framework restent dans les dossiers Symfony à la racine de `src/`.

Domaines : `Core` (transversal et technique : santé du serveur, horloge, ULID…), `Sync` (opérations, HLC, résolution des conflits, écrasements, notifications, rattrapage, purge), `ShoppingList` (listes, catégories, articles), `Template` (modèles), `User` (comptes, invitations, jetons).

| Dossier du domaine | Contenu |
|---|---|
| `Entity/` | Entités Doctrine |
| `Enum/` | Enums PHP *backed* |
| `Command/` + `CommandHandler/` | Écritures (bus `command.bus`) |
| `Query/` + `QueryHandler/` | Lectures dont le résultat n’est pas une entité (bus `query.bus`, §6) |
| `ApiResource/` | Ressources API Platform qui ne sont pas des entités (`Health`, `Snapshot`) |
| `DTO/` | Objets d’entrée de l’API (`input` d’une opération) |
| `ApiProvider/` | *Providers* API Platform : lectures (`HealthProvider`) |
| `ApiProcessor/` | *Processors* API Platform : écritures, qui dispatchent une commande |
| `Exception/` | Exceptions du domaine |
| `Interface/` | Interfaces que d’autres domaines implémentent (`SyncedEntityInterface` et `SyncedEntityWriterInterface` dans `Sync`, implémentées par les entités et les services de `ShoppingList`) |
| `Service/` | Services qui lisent ou écrivent en base, appelés par un handler (`OperationApplier` dans `Sync`, `ItemWriter` dans `ShoppingList`) |
| `Util/` | Utilitaires purs : horloge dans `Core`, règles de résolution du moteur de synchronisation (`EntityResolver`, `FieldResolver`) dans `Sync` |
| `Factory/` | Fabriques sans mémoire d’objets-valeurs (`HlcFactory` dans `Sync`) : un état qui doit durer va en base |
| `ValueObject/` | Objets-valeurs : immuables, sans identité, valides dès leur construction et égaux à valeurs égales (`Hlc`) |

Le moteur de synchronisation garde ses règles de résolution dans des **services purs** (valeurs + HLC en entrée, décision en sortie), sans dépendance à Doctrine : ce sont eux qu’exécutent les scénarios partagés.

En dehors du domaine :

| Emplacement | Contenu |
|---|---|
| `src/Repository/<Domaine>/` | Repositories Doctrine |
| `src/Security/` | Authentification, `UserChecker`, voters éventuels |
| `src/EventListener/<Domaine>/` | Écouteurs du noyau HTTP qui valent pour plusieurs routes (`ProtocolVersionListener` refuse une application trop ancienne) |
| `src/Validator/<Domaine>/` | Contraintes de validation maison et leurs validateurs, quand une contrainte a besoin d’un service (`HlcNotTooFarAhead` lit l’horloge, `AuthoredByCurrentUser` le compte connecté) ; contraintes composées (`Compound`) réutilisées par plusieurs champs (`SyncedText`, `SyncedPosition`) ; une règle propre à une classe, sans service, reste un `#[Callback]` de cette classe |
| `src/Messenger/` | Outils de Messenger communs aux domaines (`QueryBusTrait`, §6) |
| `src/Doctrine/Type/` | Types de colonne Doctrine pour les objets-valeurs (`HlcType`), déclarés dans `config/packages/doctrine.yaml` |
| `src/Console/Command/<Domaine>/` | Commandes console |
| `src/Migrations/` | Migrations Doctrine (§11) |

Contrairement au client (`client.md` §3), le domaine ne déclare pas d’interface pour ses repositories : les tests PHP utilisent la base de test plutôt que des implémentations factices, et les services purs du moteur de synchronisation ne lisent pas la base.

## 3. Nommage

| Élément | Convention | Exemple |
|---|---|---|
| Commande | `<Verbe><Objet>Command` | `RecordOperationBatchCommand` |
| Handler | `<NomDeLaCommande>Handler` | `RecordOperationBatchCommandHandler` |
| Query | `Get<Objet>[For<Contexte>]Query` | `GetOperationsSinceSequenceQuery` |
| DTO d’entrée | `<Objet>Input` | `OperationBatchInput` |
| Ressource qui n’est pas une entité | nom de l’objet exposé | `Snapshot`, `Health` |
| Provider / processor | `<Ressource>Provider` / `<Verbe><Ressource>Processor` | `SnapshotProvider`, `PushOperationBatchProcessor` |
| Exception | `<Problème>Exception` + constructeurs nommés | `UnknownSyncFieldException::forEntityTypeAndField()` |
| Méthode de repository renvoyant un QB | suffixe `QueryBuilder` | `findActiveListsQueryBuilder()` |
| Alias DQL | nom complet de l’entité en snake_case | `shopping_list`, `template_item` |

## 4. Entités

- Mapping par **attributs importés individuellement** (`use Doctrine\ORM\Mapping\Column;` → `#[Column]`), sans préfixe `ORM\`.
- Table nommée par Doctrine d’après l’entité, en snake_case (`ShoppingList` → `shopping_list`) : pas de `#[Table]`. Un autre nom n’est donné que sur décision de l’utilisateur, jamais d’office (`User` → `app_user`, `user` étant réservé dans PostgreSQL).
- Identifiant **ULID** stocké en `string(26)` : fourni par le client pour les entités synchronisées, généré par le serveur pour les autres (`User`) :
  ```php
  #[Id]
  #[Column(length: 26)]
  #[GeneratedValue(strategy: 'NONE')]
  private string $id;
  ```
- Propriétés `private`, déclarées **hors du constructeur** avec leurs attributs de mapping, jamais promues ; champs obligatoires passés au **constructeur**, qui les affecte ; setters `void`.
- Booléens : getter `isXxx()`.
- Enums mappés avec `#[Column(enumType: Xxx::class)]`.
- Index et contraintes d’unicité déclarés par les noms des propriétés (`fields`), jamais par ceux des colonnes (`columns`) : `#[UniqueConstraint(fields: ['shoppingList', 'name'])]`. Doctrine en déduit les colonnes, associations comprises.
- Méthodes métier dérivées autorisées dans l’entité (`isDeleted()`).
- Collections typées pour PHPStan : `/** @var Collection<int, Item> */` sur la propriété, `@return Collection<int, Item>` sur le getter.
- Un type de colonne explicite se nomme par une constante, jamais par une chaîne : celles de `Doctrine\DBAL\Types\Types` (`type: Types::JSON`), ou la constante `NAME` d’un type maison (`type: HlcType::NAME`).
- Écouteurs Doctrine (`#[AsDoctrineListener]`, `#[AsEntityListener]`, *lifecycle callbacks*) à éviter : ils ajoutent de l’outillage pour peu de chose, et leur code s’exécute en arrière-plan, sans qu’on le voie à l’endroit qu’il modifie. Préférer un appel explicite, dans une commande ou son handler, ou une méthode de l’entité.
- Un écouteur Doctrine qui reste indispensable est signalé par un commentaire dans chaque entité qu’il touche, sur la propriété ou l’attribut concerné, en le nommant : ce qu’il ajoute ne se lit pas dans l’entité.
- Les lectures métier excluent les pierres tombales ; seuls le rattrapage, l’instantané et l’historique les voient.

## 5. Enums

- Toujours *backed*, par une valeur scalaire : `string` ou `int`, les seuls types que PHP accepte. Cas en `UPPER_SNAKE_CASE`. La valeur n’a pas de format imposé : elle dépend de ce qu’elle représente (une valeur du protocole, `commun.md` §2, reprend exactement celle du protocole ; un rôle, le format `ROLE_*` qu’exige Symfony).
- Libellé éventuel porté par l’enum (`label(): string`, en français) via `match`.

## 6. Commandes, queries et handlers (Messenger)

- Les écritures passent **toujours** par une commande dispatchée sur `command.bus` : un *processor* d’API Platform ne persiste jamais directement, et le *processor* Doctrine par défaut n’est jamais utilisé.
- Tout est **synchrone** : pas de transport asynchrone ni de worker (cible : 1 vCPU, 1 Go de RAM).
- Une commande est une `readonly class` à propriétés promues, construite par le *processor* à partir du DTO d’entrée validé (ou par une commande console, un gestionnaire du pare-feu). L’auteur y est passé explicitement depuis l’utilisateur authentifié.
- Contraintes de validation (`#[NotBlank]`, `#[Ulid]`…) **sur le DTO d’entrée**, déclaré par l’option `input` de l’opération : API Platform le désérialise et le valide avant d’appeler le *processor*.
- Une commande porte aussi ses propres contraintes, quelle que soit son origine (*processor*, console) : `#[NotBlank]` sur chaque chaîne obligatoire, contraintes de classe pour ce qui dépend de la base (`#[UniqueEntity(entityClass: …)]` pour un identifiant déjà utilisé). Le middleware `validation` de `command.bus` les vérifie avant le handler et lève `ValidationFailedException` : le handler ne refait pas ces vérifications.
- Handler : `#[AsMessageHandler]` (**obligatoire** : sans lui le handler n’est pas enregistré, et rien ne le signale avant l’exécution), sans option `bus` : c’est le bus qui dispatche le message qui le définit. Classe `readonly`, une seule méthode `__invoke()` typée. Aucune déclaration de service en YAML.
- **CQRS** : une écriture est une commande, une lecture une query, jamais les deux à la fois.
  - Une **commande** exprime l’intention de modifier l’état, nommée par un verbe à l’impératif (`CreateUserCommand`). Elle est dispatchée sur `command.bus` et traitée par un seul handler. Ce *CommandHandler* modifie l’état et ne renvoie **rien** : `__invoke()` renvoie `void`, et un échec se signale par une exception. Une valeur dont l’appelant a besoin ensuite (identifiant, jeton de session) est générée par l’appelant et passée dans la commande, comme les ULID générés par le client ; s’il lui faut d’autres données, il les relit ensuite (repository ou query).
  - Une **query** demande une donnée, nommée `Get…Query` (§3). Elle est dispatchée sur `query.bus` et traitée par un seul handler. Ce *QueryHandler* renvoie le résultat de sa lecture et ne modifie **rien** : la rejouer ne change pas l’état.
  - Une query sert dès que le résultat **n’est pas une entité** : DTO, agrégat, compteur, données assemblées ou calculées. Une entité renvoyée telle quelle se lit par son repository (`getByX()`, `findOneByX()`), sans query. Les deux ne s’opposent pas : un *QueryHandler* lit souvent par un repository, qui porte la requête Doctrine, puis met le résultat en forme.
  - Une entité lue hors d’une commande (*provider*, *QueryHandler*) n’est jamais modifiée ni persistée : toute écriture passe par une commande.
- La publication Mercure se fait après l’enregistrement en base, jamais avant : un client ne doit pas recevoir une opération que le serveur n’a pas encore confirmée. Le handler qui enregistre dispatche pour cela une commande de publication avec `DispatchAfterCurrentBusStamp` : elle ne part qu’une fois la transaction validée. Les sujets sont dans `MercureTopics`.

Un bus s’injecte par l’attribut `#[Target]` (`#[Target('command.bus')] MessageBusInterface $commandBus`). Messenger déclare lui-même cet alias pour chaque bus, nommé d’après lui (`query.bus` → `$queryBus`), sauf pour le bus par défaut. Le bus par défaut est donc `message.bus`, qui n’est jamais utilisé : `command.bus` et `query.bus` ont chacun leur alias, sans rien déclarer dans `config/services.yaml`. Une classe qui dispatche une query utilise `QueryBusTrait` (`src/Messenger/`), le `HandleTrait` de Messenger appliqué à `$queryBus` : sa méthode `query()` renvoie le résultat de l’unique handler, ou relance son exception sans l’enveloppe de Messenger. Le `HandleTrait` lui-même n’est pas utilisé, puisqu’il impose la propriété `$messageBus`.

Nommage des bus injectés :

| Variable / propriété | Bus |
|---|---|
| `$commandBus` | `command.bus` |
| `$queryBus` | `query.bus` |

`$messageBus` est interdit.

## 7. Repositories

- Étendent `ServiceEntityRepository`, ou `SyncedEntityRepository` pour une entité synchronisée (lectures de l’instantané).
- QueryBuilder chaîné, un appel par ligne, `andWhere()` (jamais `where()`), paramètres nommés, `;` seul sur la dernière ligne :
  ```php
  return $this->createQueryBuilder('operation')
      ->andWhere('operation.serverSequence > :lastKnownSequence')
      ->setParameter('lastKnownSequence', $lastKnownSequence)
      ->orderBy('operation.serverSequence', 'ASC')
      ->getQuery()
      ->getResult()
  ;
  ```
- Alias DQL : entité racine en snake_case complet, jointures nommées comme le champ (`shopping_list`, `category`), jamais d’alias d’une lettre.
- Recherche unitaire : `findOneByX(): ?X` et `getByX(): X`, qui lève `XNotFoundException::forX()`.
- Retours de `getResult()` typés par `/** @var list<X> */` ; scalaires vérifiés (`\is_string()`…).

## 8. API (API Platform)

- Toute l’API passe par **API Platform** ; aucun contrôleur Symfony. Seules exceptions, la connexion et la déconnexion, que le pare-feu intercepte sur des routes sans contrôleur (`config/routes.yaml`) : `POST /api/login` par l’authentificateur `json_login`, `LogInSuccessHandler` ouvrant la session ; `POST /api/logout` par l’option `logout`, `LogOutListener` révoquant le jeton.
- Une ressource se déclare de deux façons :
  - par les **attributs API Platform sur l’entité** Doctrine, quand l’API expose l’entité telle quelle ;
  - par une **classe dédiée** du dossier `ApiResource/` du domaine, servie par un *provider* de `ApiProvider/` (et un *processor* de `ApiProcessor/` pour les écritures), quand ce qu’expose l’API n’est pas une entité (instantané, lot d’opérations, santé du serveur).
- API JSON uniquement (format `json`, pas de JSON-LD), sous le préfixe `/api`, chemins en anglais et en kebab-case (`/api/operations`, `/api/snapshot`).
- Noms de route : option `name` de chaque opération, `api.<domaine_snake>.<action>` (`api.sync.push_operations`).
- *Provider* et *processor* minces : lire ou dispatcher la commande, renvoyer le résultat. Aucune règle métier.
- Utilisateur courant : `Security::getUser()` dans le *provider* ou le *processor*.
- Contrôle d’accès sur l’opération (option `security`) ; `access_control` de `security.yaml` est réservé aux règles génériques (routes publiques, `^/api`).
- Un seul format de réponse d’erreur pour toute l’API : `application/problem+json` (RFC 9457), produit par API Platform. Les refus du pare-feu (connexion, session absente ou refusée, déconnexion sans session), qui répondent avant API Platform, passent par `AuthenticationProblemResponder`, qui reprend ses champs. Une exception du domaine que l’API doit signaler reçoit son code HTTP par l’option `exceptionToStatus` de l’opération (`FullResyncRequiredException` → 410).
- La documentation (Swagger UI, OpenAPI, point d’entrée `/api`) n’est servie qu’en dev, comme catalogue des routes ; elle est désactivée en production. Scalar et ReDoc restent désactivés : Scalar charge son script depuis un CDN.

## 9. Sécurité

- Deux rôles seulement : `ROLE_USER` et `ROLE_ADMIN` (qui inclut `ROLE_USER`). Aucun autre rôle.
- Mots de passe : `password_hashers` en `auto` (bcrypt ou Argon2).
- Jetons de session révocables. Un compte désactivé est refusé **à chaque requête** (`UserChecker`), ses jetons sont invalidés et ses abonnements Mercure coupés à l’expiration du jeton d’abonnement, 10 minutes au plus.
- Liens d’invitation à usage unique ; pas d’inscription libre.
- Mercure : uniquement des mises à jour privées, accessibles avec un jeton d’abonnement émis par l’API.

## 10. Exceptions

- Toute erreur métier levée par le domaine est une exception **du domaine**, jamais `\LogicException`, `\InvalidArgumentException` ou `\RuntimeException` génériques.
- `src/Domain/<Domaine>/Exception/<Problème>Exception.php`, `class XException extends \Exception`.
- Nom qui décrit le problème : `<X>NotFoundException`, `Invalid<X>Exception`, `<X>CannotBe<Action>Exception`…
- Construite **uniquement** par des constructeurs nommés statiques (`forId()`, `forEntityTypeAndField()`) : jamais de `new XException('…')` à l’endroit où on la lève.
- Message en français construit par `\sprintf()` avec l’identifiant utile, pour être exploitable dans les journaux.
- `@throws` déclaré sur les méthodes qui les propagent.
- Les exceptions techniques du framework restent celles de Symfony (`AccessDeniedHttpException`, `ServiceUnavailableHttpException`…), qu’API Platform convertit au format d’erreur de l’API.

## 11. Migrations

- Générées par `bin/console doctrine:migrations:diff`, puis **relues** : le SQL est toujours vérifié avant commit.
- `getDescription()` renseignée en français.
- SQL en heredoc `<<<'SQL'`, formaté.
- `down()` implémentée, ou explicitement irréversible pour les migrations de données.

## 12. Console et journaux

- Commande console : `src/Console/Command/<Domaine>/XConsoleCommand.php`, `#[AsCommand(name: 'app:<domaine>:<action>', description: '…')]`, `SymfonyStyle`, `return Command::SUCCESS`. Elle dispatche des commandes Messenger ; la logique est dans les handlers (ex. `app:sync:purge` pour la purge à 90 jours).
- Commande *invokable* : une classe `readonly` qui n’étend pas `Command`, dont la méthode `__invoke()` reçoit ses entrées par les attributs de la console (`#[Argument]`, `#[Option]`, `#[Ask]` pour demander une valeur absente). Pas de `configure()` ni d’`execute()`. Une question qui n’est pas un argument, comme un mot de passe qui ne doit pas rester dans l’historique du shell, passe par le `QuestionHelper` : `Question` masquée (`setHidden()`, `setHiddenFallback(false)`), validée par `setConstraints()` ou `setValidator()`.
- Pas de `try`/`catch` dans une commande console : une exception levée est affichée par la console, avec un code de sortie d’échec.
- Journaux par Monolog vers la sortie d’erreur du conteneur, en français. Aucun envoi vers un service extérieur.

## 13. Tests

- PHPUnit dans `tests/`, en miroir de `src/`, pour les classes de test (`*Test.php`) seulement.
- Les utilitaires de test (lecture des scénarios partagés, implémentations factices…) vivent dans `tests/Helper/` (espace de noms `App\Tests\Helper`), hors du miroir, et ne contiennent que leurs propres tests, comme `test/helpers/` côté client (`client.md` §9). Ils s’y rangent comme dans le domaine : un objet-valeur va dans `tests/Helper/ValueObject/`. Un utilitaire dont une erreur fausserait d’autres tests, comme la lecture des scénarios partagés, a son test à côté de lui (`JsonScenarioTest.php` à côté de `JsonScenario.php`). `RecordingHub` remplace le hub Mercure dans tous les tests (`config/services.yaml`) et garde les messages publiés.
- Les tests qui jouent les scénarios partagés (`commun.md` §3.2) vérifient un contrat commun au PHP et au Dart, pas une classe : ils font exception au miroir et vivent dans `tests/Shared/Scenario/<Domaine>/` (espace de noms `App\Tests\Shared\Scenario\<Domaine>`), en miroir de `shared/scenarios/<domaine>/`.
- Méthodes en camelCase préfixées par `test` (`testRejectsAnOperationOnADeletedItem`).
- Assertions statiques : `self::assertSame()`.
- Jeux de données par `#[DataProvider]`.
- Contrairement à l’usage courant, les handlers du domaine `Sync` sont testés : ils portent le cœur du produit.
- La base de test est migrée par `make server-check`, puis chaque test s’exécute dans une transaction annulée à sa fin (`dama/doctrine-test-bundle`) : un test crée ses propres données et n’en laisse aucune.
