# CLAUDE.md — Gollist

Ce fichier est lu au début de chaque session. Il fixe les règles de travail et les normes de codage du dépôt.

- Le **cahier des charges** (`docs/cahier-des-charges.md`) décrit *quoi* construire ; ce fichier décrit *comment*. En cas de contradiction, **le cahier des charges fait foi** : signaler la contradiction et corriger ce fichier.
- Avant d’implémenter une fonction, relire la section du cahier des charges qui la décrit (références F01 à F17).
- L’ordre de développement, découpé en lots et en PR, est dans `docs/plan-de-developpement.md`.
- Les points listés au §10 (« Décisions ouvertes ») ne sont **pas** tranchés : poser la question avant d’en choisir un.
- La structure du §2 et les configurations citées (`Makefile`, hook, `server/config/checkers/`, `.editorconfig`…) décrivent la **cible** : un élément n’existe qu’une fois ajouté par la PR du plan qui l’introduit.

---

## 1. Le projet en bref

Gollist est une application de listes de courses auto-hébergée pour un foyer, qui remplace OneNote.

- **Client** (`client/`) : une seule base de code Flutter pour l’application Android (native, sans WebView) et la PWA desktop. Base locale SQLite via drift sur les deux.
- **Serveur** (`server/`) : Symfony + API Platform + Doctrine + PostgreSQL, hub Mercure pour le temps réel, déployé par Docker Compose.
- **Synchronisation** : local-first, par opérations unitaires sur des champs, résolution « le plus récent gagne » par horodatage hybride (HLC).

Invariants à ne jamais enfreindre, quel que soit le code touché :

1. **Local d’abord** : une action de l’utilisateur met à jour la base locale et l’interface immédiatement. Aucun appel réseau n’est attendu dans le chemin d’une action.
2. **Le serveur fait foi** : il ordonne les opérations (numéro de séquence), résout les conflits et détecte les écrasements. Le client affiche une prédiction, que le serveur peut corriger.
3. **Une opération est idempotente** : son `id` (ULID généré par l’appareil) est unique en base ; une opération déjà connue est confirmée sans être réappliquée.
4. **Une modification ne crée jamais d’entité** : une entité supprimée ne réapparaît jamais.
5. **L’interprétation des lignes (F14) s’exécute uniquement sur l’appareil de l’auteur**. Le serveur n’interprète rien ; une opération reçue d’un autre appareil n’est jamais réinterprétée.
6. **Aucun conflit ne demande d’arbitrage** : pas de boîte de dialogue, pas de choix imposé à l’utilisateur.
7. **Aucun service tiers, aucune télémétrie** : aucune requête ne sort de l’instance, ni depuis le serveur, ni depuis l’application (polices, CDN, rapports de plantage, statistiques compris).

---

## 2. Structure du dépôt

```
/
├── CLAUDE.md
├── Makefile                     # commandes de développement courantes (`make help`)
├── .editorconfig                # formatage des fichiers (voir §5.5)
├── .githooks/pre-commit         # vérifications avant commit (voir §3)
├── scripts/
│   └── doctor.sh                # diagnostic du poste de développement (`make doctor`)
├── ops/                         # exploitation : tout ce qui construit ou fait tourner les conteneurs
│   ├── compose.yaml             # Docker Compose : FrankenPHP (service `php` : PHP, Caddy, Mercure), PostgreSQL
│   ├── compose.override.yaml    # surcharge de développement (ajoutée par le Makefile)
│   └── php/                     # image FrankenPHP : Dockerfile, Caddyfile, configuration PHP, point d’entrée
├── docs/
│   ├── arborescence-client.md
│   ├── cahier-des-charges.md
│   ├── installation-poste-dev.md
│   └── plan-de-developpement.md
├── server/                      # Symfony (voir §7)
│   ├── config/checkers/         # configurations de PHP-CS-Fixer, PHPStan et PHPUnit (voir plus bas)
│   ├── tests/                   # PHPUnit, en miroir de src/ (voir §9.4)
│   ├── .env                     # toutes les variables, avec leurs valeurs par défaut (commité)
│   └── .env.local               # valeurs de l’instance : l’unique fichier à remplir (ignoré par Git)
├── client/                      # Flutter, Android + PWA (voir §8 et docs/arborescence-client.md)
│   ├── lib/                     # code de l’application (voir §8.3)
│   ├── test/                    # tests, en miroir de lib/ (voir §9.2)
│   └── assets/help/             # aide intégrée, en Markdown, en français
└── shared/
    └── sync-scenarios/          # cas JSON exécutés par les tests PHP ET Dart (voir §9.3)
```

Tout fichier d’exploitation (Dockerfile, fichiers compose, configuration de FrankenPHP, de Caddy ou de PHP, point d’entrée des conteneurs, déploiement) vit dans `ops/`. `server/` et `client/` ne contiennent que le code des applications et leur configuration. Les fichiers compose étant dans `ops/`, `docker compose` se lance par le `Makefile`, qui lui passe ces fichiers.

Les configurations des outils de vérification (*checkers*, *linters* et tests) vivent dans `server/config/checkers/` : `php-cs-fixer.php`, `phpstan.neon`, `phpunit.xml`, sans suffixe `.dist`. Leurs chemins sont relatifs à ce dossier, leurs caches vont dans `var/cache/`, ignoré par Git, et le `Makefile` leur passe ce fichier de configuration. Font exception les fichiers qu’un outil ne cherche qu’à un endroit précis : `.editorconfig` à la racine du dépôt, que les éditeurs cherchent en remontant les dossiers.

---

## 3. Commandes et vérifications avant commit

Les commandes récurrentes sont regroupées dans un `Makefile` racine (`make help` les liste) : toujours passer par lui plutôt que de retaper les commandes. Un hook pre-commit (`.githooks/pre-commit`) lance les vérifications du côté touché par le commit, y compris pour les commits manuels.

Une commande n’est ajoutée au `Makefile`, au hook et à ce paragraphe que dans la PR où elle fonctionne (voir `docs/plan-de-developpement.md`, lot 0).

| Commande | Rôle |
|---|---|
| `make help` | Liste les commandes disponibles (commande par défaut de `make`). |
| `make doctor` | Vérifie le poste de développement : outils, versions et réglages, avec pour chaque manque la commande à lancer ou la section de `docs/installation-poste-dev.md` à suivre. Lançable sans `make` : `bash scripts/doctor.sh`. |
| `make up` | Installe les dépendances PHP si `composer.json` ou `composer.lock` a changé (Composer tourne dans un conteneur jetable, avec l’utilisateur du poste), puis construit et démarre les conteneurs (`php`, `database`) et attend qu’ils soient prêts. Le serveur répond sur `https://localhost`. Le conteneur `php` n’installe jamais rien lui-même. |
| `make down` | Arrête les conteneurs. Les données de la base sont conservées. |
| `make hooks` | Active le hook pre-commit du dépôt (`git config core.hooksPath .githooks`). À lancer une fois après le clonage. |
| `make server-check` | Vérifie le serveur, dans un conteneur jetable : style (PHP-CS-Fixer), analyse statique (PHPStan niveau max), tests (PHPUnit, sur la base de test créée au besoin). Lancé par le hook quand un commit touche `server/`. |
| `make server-fix` | Corrige le style du serveur (PHP-CS-Fixer). |
| `make client-check` | Vérifie le client, avec le Flutter du poste : format (`dart format`), analyse statique (`flutter analyze --fatal-infos`), tests (`flutter test`). Lancé par le hook quand un commit touche `client/`. |
| `make client-fix` | Corrige le format du client (`dart format`). |

---

## 4. Méthode de travail

Le code est généré à 99 % par l’IA et relu par un humain : chaque commit doit pouvoir être relu, compris et annulé isolément.

### 4.1 Périmètre d’un changement

- Un commit = **un seul changement logique**. Deux corrections indépendantes font deux commits.
- Rien d’anticipé : une commande, une configuration ou un fichier n’est ajouté que dans la PR où il sert et fonctionne.
- Commiter tôt et souvent, par petits pas qui passent chacun les vérifications, plutôt qu’un gros commit en fin de travail.
- Changement de comportement d’un côté, refactorisation ou reformatage de l’autre : **jamais dans le même commit**.
- Aucune modification « au passage » du code voisin. Un problème repéré hors du périmètre est **signalé**, pas corrigé.
- Le code compile, l’analyse statique passe et les tests réussissent **à chaque commit**, pas seulement en fin de série.
- Les fichiers générés (`*.g.dart`, etc.) sont commités dans le même commit que la source qui les produit.
- Toute modification de l’interprétation des lignes ou de la fusion d’articles arrive **avec les cas de test qui la couvrent**, dans le même commit. Un commit qui fait baisser la couverture de la grammaire ou de la normalisation est refusé.
- Toute modification d’un comportement visible par l’utilisateur **met à jour l’aide intégrée** (`client/assets/help/`) dans le même commit. Cette règle s’applique à partir du lot 8 du plan, qui crée l’aide ; avant, l’aide n’existe pas et n’est pas mise à jour.
- Le dernier commit d’une PR passe sa ligne du plan (`docs/plan-de-developpement.md`) à `✅ Faite` dans la colonne Avancement, et met à jour la description de la PR dans le plan si elle a changé en cours de route.
- Une correction de bug commence par le cas de test qui le reproduit.

### 4.2 Messages de commit

Convention **Conventional Commits** : type en anglais, description en français.

```
<type>(<portée>): <description>

<corps facultatif>

<pied facultatif>
```

- **Ligne de sujet** : au présent de l’indicatif, troisième personne du singulier (« ajoute », pas « ajouter » ni « ajouté »), en minuscules, sans point final ni ponctuation superflue. Viser **50 caractères**, type et portée compris ; 72 au maximum.
- **Ligne vide** entre le sujet et le corps, et entre le corps et le pied.
- **Corps** : explique **ce qui change et pourquoi**, et cite la référence du cahier des charges quand il y en a une. Il ne s’omet que si le sujet suffit (coquille, reformatage). Lignes coupées à **72 caractères**.
- **Pied** : références éventuelles (`Refs: F08`).

```
feat(sync): détecte les écrasements concurrents

Le serveur compare previousHlc à l'horodatage de la valeur qu'il
détient : s'ils diffèrent et que l'auteur n'est pas le même, les deux
modifications sont concurrentes et l'auteur perdant doit être notifié.

Refs: F08
```

- Types : `feat` (fonction pour l’utilisateur), `fix` (correction pour l’utilisateur), `refactor` (code de production sans changement de comportement), `perf`, `test` (tests seuls), `docs`, `style` (formatage seul), `build` (configuration de build, outillage, dépendances), `ci`, `chore` (maintenance courante : `.gitignore`, Makefile…). Une correction du build est un `build`, pas un `fix`.
- Portées usuelles : `sync`, `parsing`, `merge`, `editor`, `undo`, `lists`, `templates`, `auth`, `help`, `pwa`, `android`, `api`, `db`, `docker`. En ajouter une seulement si aucune ne convient.

### 4.3 Ce qui demande validation avant d’agir

- Ajouter une dépendance (Composer ou pub). Elle peut être proposée au sein d’une PR, dont la description la justifie : la relecture de la PR vaut validation.
- Modifier le format des opérations, de l’API ou des messages Mercure (le « protocole »).
- Modifier une règle de résolution des conflits ou de notification d’écrasement.
- Modifier le schéma d’une entité synchronisée (serveur ou base locale).
- Désactiver une règle d’analyse statique, ajouter un `@phpstan-ignore` ou un `// ignore:`.
- Trancher une des « Décisions ouvertes » (§10).

### 4.4 Git

- Aucun commit direct sur la branche principale `main` : une branche par fonction ou correction, relue par un humain.
- Le travail d’une PR commence **toujours** par la création de sa propre branche, partie de `main` à jour, avant le premier commit. Elle est nommée `<type>/<description-courte>` en kebab-case, avec les types du §4.2 (`docs/licence-readme`, `feat/sync-hlc`). Une branche ne sert qu’à une seule PR : on ne poursuit jamais une nouvelle PR sur la branche d’une précédente.
- Avant de créer cette branche, nettoyer le dépôt local : `git fetch --prune github`, mise à jour de `main` en avance rapide, puis suppression des branches locales dont la PR est fusionnée sur GitHub (`gh pr list --state merged`). La fusion se juge par l’état de la PR, pas par `git branch --merged`, qui ignore les PR fusionnées par *rebase* ou *squash*. Une branche n’est supprimée que si son dernier commit est celui de la PR fusionnée ; sinon, elle contient du travail non publié : la signaler, sans la supprimer. Les branches distantes sont supprimées par GitHub à la fusion de leur PR (réglage « Automatically delete head branches ») ; `--prune` en retire ensuite la trace locale. La branche de sauvegarde d’un regroupement (voir ci-dessous) est supprimée au même moment, une fois sa PR fusionnée.
- **Regroupement avant le premier push** : avant de demander l’accord pour pousser une branche, relire ses commits non poussés. S’ils contiennent des allers-retours (un commit qui en défait ou en corrige un autre de la même branche, un fichier déplacé deux fois, une règle réécrite), proposer un regroupement : la liste des commits cibles, chacun avec son message et les commits qu’il reprend, dans un ordre où chacun fonctionne seul (règles générales avant le code qui les applique). Le regroupement n’est appliqué qu’après l’accord de l’utilisateur :
  - créer d’abord une branche de sauvegarde, `backup/<nom-de-la-branche>`, sur l’état actuel ;
  - reconstruire les commits à partir de `main`, sans `rebase -i` ;
  - vérifier que l’état final est identique à la sauvegarde (`git diff` vide), et que chaque commit reconstruit passe les vérifications et fonctionne seul ;
  - ne jamais regrouper un commit déjà poussé (voir plus bas).
- **Jamais de `git push` automatique** : avant chaque push, demander explicitement l’accord de l’utilisateur, en nommant la branche et le dépôt distant, et attendre sa réponse. Un accord vaut pour un seul push ; un accord donné pour commiter, ou une demande de PR, n’autorise pas un push.
- Ne jamais réécrire un historique déjà poussé.
- Ne jamais contourner le hook pre-commit (`--no-verify`).

---

## 5. Généralités

### 5.1 Langues

| Élément | Langue |
|---|---|
| Code : classes, méthodes, variables, fichiers, schéma de base, routes d’API | anglais |
| Commentaires, messages de commit, descriptions de migration et de test, messages d’exception | français |
| Textes affichés (interface, aide, notifications), routes visibles dans la barre d’adresse de la PWA | français |

L’interface est en français uniquement : pas de fichiers de traduction, libellés en dur.

### 5.2 Vocabulaire

Un concept porte le même nom en Dart, en PHP et dans le protocole. Utiliser ces termes, ne pas en inventer d’autres.

| Cahier des charges | Code |
|---|---|
| liste (de courses) | `ShoppingList` (`list` est réservé en PHP) |
| catégorie / « Sans catégorie » | `Category` / `isDefault` |
| article | `Item` |
| libellé (la ligne entière) | `label` |
| désignation (le texte après les quantités) | `designation` |
| quantité, unité, contenant | `quantity`, `unit`, `container` |
| cocher | `check` (`isChecked`, `checkedBy`, `checkedAt`) |
| modèle de liste | `ListTemplate`, `TemplateCategory`, `TemplateItem` |
| opération, file d’opérations | `Operation`, `OperationQueue` |
| horodatage hybride | `hlc` (classe `HybridLogicalClock`) |
| numéro de séquence | `serverSequence` |
| pierre tombale | `deletedAt` (« tombstone » dans les commentaires anglais du code tiers) |
| rattrapage | `catchUp` |
| resynchronisation complète, instantané | `fullResync`, `snapshot` |
| écrasement | `overwrite` |
| interprétation d’une ligne | `parse` (dossier `parsing`) |
| fusion d’articles | `merge` |
| annulation | `undo` |

### 5.3 Noms descriptifs

Le nom d’une variable, d’une propriété, d’un paramètre ou d’une méthode dit précisément ce qu’il contient ou ce qu’il fait. Un nom générique (`data`, `value`, `item`, `result`, `type`…) est complété par ce qu’il désigne (`operationValue`, `pendingOperations`, `parsedLine`), même s’il n’existe encore qu’un seul usage. Exception : `value` et `field` quand ils désignent exactement les champs homonymes d’une `Operation`.

### 5.4 Typographie française

Dans les textes affichés et l’aide : apostrophe typographique `’`, guillemets `« … »` avec espaces insécables à l’intérieur, points de suspension `…`, espace insécable avant `: ; ? !`. Ne s’applique pas au code, aux commentaires ni aux messages de commit.

Le format de sortie des quantités (`1,7 kg`) est défini par le cahier des charges et ne relève pas de cette règle.

### 5.5 Formatage

- PHP, YAML, JSON et les autres fichiers : 4 espaces, comme ce qu’écrivent Composer et les recettes Symfony. Dart : 2 espaces (imposé par `dart format`). Markdown : 2 espaces. `Makefile` : tabulations.
- Fin de ligne LF, saut de ligne final, encodage UTF-8 (voir `.editorconfig`).

### 5.6 Commentaires

Rares, en français, pour expliquer le **pourquoi** (règle métier, contrainte, cas limite), jamais le quoi. Un commentaire qui renvoie à une règle du cahier des charges cite sa référence (`// F13 : une action multi-éléments s’annule en une fois.`). Pas de `@author`.

### 5.7 Dépendances et confidentialité

- En ajouter le moins possible ; côté serveur, préférer les composants Symfony (`symfony/uid`, `symfony/clock`, `symfony/mercure`…).
- Toute dépendance qui contacte un service extérieur est exclue : analytics, rapports de plantage, notifications push, polices ou ressources chargées depuis un CDN.
- Ne jamais journaliser un mot de passe, un jeton ou un lien d’invitation.

### 5.8 Lisible par un développeur PHP

Le relecteur est développeur PHP. Le code, surtout côté Dart, doit se comprendre sans connaître les idiomes avancés du langage : à choisir entre une écriture concise et une écriture explicite, prendre l’explicite. Les règles concrètes côté Dart sont au §8.2.

---

## 6. Synchronisation : règles communes aux deux côtés

- **Identifiants** : ULID générés sur l’appareil pour toutes les entités synchronisées et les opérations. Le serveur valide leur format, ne les régénère jamais.
- **Horloge injectée** : aucun code de synchronisation n’appelle directement `DateTime.now()` ni `new \DateTimeImmutable()`. L’horloge (et le générateur d’ULID) sont injectés, pour que les tests soient déterministes (`ClockInterface` de `symfony/clock` côté PHP, abstraction équivalente côté Dart).
- **Fuseau horaire** : toutes les dates sont en **UTC** sur le serveur (PHP `date.timezone = UTC`, PostgreSQL), dans la base locale et dans le protocole. Seule l’interface les convertit dans le fuseau de l’appareil (Europe/Paris en pratique), au moment de l’affichage. L’heure locale française est ambiguë au changement d’heure (une heure répétée en octobre, une heure absente en mars) : stockée ou comparée, elle fausserait l’ordre des dates.
- **HLC** : chaîne de taille fixe `horodatage-compteur-appareil` (13 chiffres, 4 chiffres, identifiant d’appareil), comparée par ordre alphabétique. Une seule implémentation par langage, couverte par les scénarios partagés.
- **Champs synchronisables en liste blanche** : chaque entité déclare explicitement les champs qu’une opération peut modifier. Une opération sur un champ ou un type d’entité inconnu est rejetée, jamais appliquée par réflexion.
- **Auteur** : côté serveur, l’auteur d’une opération est l’utilisateur authentifié. Un lot dont une opération annonce un autre auteur est rejeté.
- **Atomicité côté client** : l’écriture dans la base locale et l’ajout de l’opération à la file se font dans **la même transaction**. La file d’opérations ne doit jamais être perdue, y compris lors d’une migration de schéma local.
- **Suppression** : toujours par pierre tombale (`deletedAt`) sur les entités synchronisées. Seule la purge à 90 jours supprime physiquement.
- **Format du protocole** : les valeurs échangées reprennent les noms du cahier des charges (`entityType: "Item"`, `field: "isChecked"`). Les valeurs sérialisées sont déclarées explicitement des deux côtés, jamais déduites d’un nom de classe ou d’enum.
- **Règles de résolution dupliquées** (Dart pour l’affichage, PHP qui fait foi) : elles ne divergent jamais. Toute modification passe d’abord par `shared/sync-scenarios/`, puis par les deux implémentations, dans le même commit.

---

## 7. Serveur : PHP / Symfony

Ces règles sont volontairement nombreuses pendant la construction. Une fois la V1 terminée, les relire et **retirer celles qui n’ont servi à rien** (jamais appliquées, ou redondantes avec PHPStan et PHP-CS-Fixer).

### 7.1 Socle

- PHP 8.5, la version de l’image (exigée par `composer.json`).
- Chaque fichier commence par `declare(strict_types=1);`.
- Style : ruleset `@Symfony` + règles de `server/config/checkers/php-cs-fixer.php` (imports triés, `?Type` compact, pas de `else` inutile…).
- PHPStan **niveau max** + `strict-rules` + `phpstan-doctrine` + `phpstan-symfony` + `deprecation-rules`. Toute nouvelle erreur est corrigée, pas ignorée ni ajoutée à une baseline.
- **Comparaisons Yoda** : `null === $value`, `false === $isChecked`.
- Fonctions natives préfixées d’un antislash : `\sprintf()`, `\array_map()`, `\str_starts_with()`.
- Virgule finale sur toutes les listes multi-lignes (arguments, paramètres, tableaux).
- Promotion de propriétés dans les constructeurs ; `readonly` dès que possible (classe `readonly` pour les handlers, services, DTO, commandes et queries).
- Pas de classe `final` : réservé aux bibliothèques, pas au code applicatif.
- Constantes typées : `public const string ROLE_ADMIN = 'ROLE_ADMIN';`.
- `match` plutôt que `switch`.
- Tableaux typés en PHPDoc (`list<Operation>`, `array<string, mixed>`, `array{…}`). Un *array shape* réutilisé (lot d’opérations, instantané…) est déclaré **une seule fois** en `@phpstan-type`, puis importé avec `@phpstan-import-type`.
- Cast PHPDoc avant un retour non typé par Doctrine :
  ```php
  /** @var ?Item */
  return $this->createQueryBuilder('item')->…->getOneOrNullResult();
  ```

### 7.2 Organisation par domaine

Le métier vit dans `src/Domain/<Domaine>/` (PascalCase, singulier). Les classes liées au framework restent dans les dossiers Symfony à la racine de `src/`.

Domaines : `Core` (transversal et technique : santé du serveur…), `Sync` (opérations, HLC, résolution des conflits, écrasements, notifications, rattrapage, purge), `ShoppingList` (listes, catégories, articles), `Template` (modèles), `User` (comptes, invitations, jetons).

| Dossier du domaine | Contenu |
|---|---|
| `Entity/` | Entités Doctrine |
| `Enum/` | Enums PHP adossés `string` |
| `Command/` + `CommandHandler/` | Écritures (bus `command.bus`) |
| `Query/` + `QueryHandler/` | Lectures complexes (bus `query.bus`), si besoin |
| `ApiResource/` | Ressources API Platform qui ne sont pas des entités (`Health`, `Snapshot`) |
| `DTO/` | Objets d’entrée de l’API (`input` d’une opération) |
| `ApiProvider/` | *Providers* API Platform : lectures (`HealthProvider`) |
| `ApiProcessor/` | *Processors* API Platform : écritures, qui dispatchent une commande |
| `Exception/` | Exceptions du domaine |
| `Resolver/`, `Clock/`… | Services purs du moteur de synchronisation (`Sync` uniquement) |

Le moteur de synchronisation garde ses règles de résolution dans des **services purs** (valeurs + HLC en entrée, décision en sortie), sans dépendance à Doctrine : ce sont eux qu’exécutent les scénarios partagés.

En dehors du domaine :

| Emplacement | Contenu |
|---|---|
| `src/Repository/<Domaine>/` | Repositories Doctrine |
| `src/Security/` | Authentification, `UserChecker`, voters éventuels |
| `src/Console/Command/<Domaine>/` | Commandes console |

### 7.3 Nommage

| Élément | Convention | Exemple |
|---|---|---|
| Commande | `<Verbe><Objet>Command` | `ApplyOperationBatchCommand` |
| Handler | `<NomDeLaCommande>Handler` | `ApplyOperationBatchCommandHandler` |
| Query | `Get<Objet>[For<Contexte>]Query` | `GetOperationsSinceSequenceQuery` |
| DTO d’entrée | `<Objet>Input` | `OperationBatchInput` |
| Ressource qui n’est pas une entité | nom de l’objet exposé | `Snapshot`, `Health` |
| Provider / processor | `<Ressource>Provider` / `<Verbe><Ressource>Processor` | `SnapshotProvider`, `PushOperationBatchProcessor` |
| Exception | `<Problème>Exception` + constructeurs nommés | `UnknownSyncFieldException::forEntityTypeAndField()` |
| Méthode de repository renvoyant un QB | suffixe `QueryBuilder` | `findActiveListsQueryBuilder()` |
| Alias DQL | nom complet de l’entité en snake_case | `shopping_list`, `template_item` |

### 7.4 Entités

- Mapping par **attributs importés individuellement** (`use Doctrine\ORM\Mapping\Column;` → `#[Column]`), sans préfixe `ORM\`.
- Table nommée explicitement en snake_case (`shopping_list`, `template_category`). `user` est réservé dans PostgreSQL : la table s’appelle `app_user`.
- Identifiant **ULID** fourni par le client, stocké en `string(26)` :
  ```php
  #[Id]
  #[Column(length: 26)]
  #[GeneratedValue(strategy: 'NONE')]
  private string $id;
  ```
- Propriétés `private`, champs obligatoires passés au **constructeur** ; setters `void`.
- Booléens : getter `isXxx()`.
- Enums mappés avec `#[Column(enumType: Xxx::class)]`.
- Méthodes métier dérivées autorisées dans l’entité (`isDeleted()`).
- Collections typées pour PHPStan : `/** @var Collection<int, Item> */` sur la propriété, `@return Collection<int, Item>` sur le getter.
- JSON : `type: 'json'`.
- Les lectures métier excluent les pierres tombales ; seuls le rattrapage, l’instantané et l’historique les voient.

### 7.5 Enums

- Toujours *backed* `string`, cas en `UPPER_SNAKE_CASE`, valeurs en `lower_snake_case`, sauf quand la valeur fait partie du protocole (§6) : elle reprend alors exactement la valeur du protocole.
- Libellé éventuel porté par l’enum (`label(): string`, en français) via `match`.

### 7.6 Commandes et handlers (Messenger)

- Les écritures passent **toujours** par une commande dispatchée sur `command.bus` : un *processor* d’API Platform ne persiste jamais directement, et le *processor* Doctrine par défaut n’est jamais utilisé.
- Tout est **synchrone** : pas de transport asynchrone ni de worker (cible : 1 vCPU, 1 Go de RAM).
- Une commande est une `readonly class` à propriétés promues, construite par le *processor* à partir du DTO d’entrée validé. L’auteur y est passé explicitement depuis l’utilisateur authentifié.
- Contraintes de validation (`#[NotBlank]`, `#[Ulid]`…) **sur le DTO d’entrée**, déclaré par l’option `input` de l’opération : API Platform le désérialise et le valide avant d’appeler le *processor*.
- Handler : `#[AsMessageHandler]` (**obligatoire** : sans lui le handler n’est pas enregistré, et rien ne le signale avant l’exécution), classe `readonly`, une seule méthode `__invoke()` typée. Aucune déclaration de service en YAML.
- La publication Mercure se fait après l’enregistrement en base, jamais avant : un client ne doit pas recevoir une opération que le serveur n’a pas encore confirmée.

Nommage des bus injectés :

| Variable / propriété | Bus |
|---|---|
| `$commandBus` | `command.bus` |
| `$queryBus` | `query.bus` |

`$messageBus` est interdit.

### 7.7 Repositories

- Étendent `ServiceEntityRepository`.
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

### 7.8 API (API Platform)

- Toute l’API passe par **API Platform** ; aucun contrôleur Symfony.
- Une ressource se déclare de deux façons :
  - par les **attributs API Platform sur l’entité** Doctrine, quand l’API expose l’entité telle quelle ;
  - par une **classe dédiée** du dossier `ApiResource/` du domaine, servie par un *provider* de `ApiProvider/` (et un *processor* de `ApiProcessor/` pour les écritures), quand ce qu’expose l’API n’est pas une entité (instantané, lot d’opérations, santé du serveur).
- API JSON uniquement (format `json`, pas de JSON-LD), sous le préfixe `/api`, chemins en anglais et en kebab-case (`/api/operations`, `/api/snapshot`).
- Noms de route : option `name` de chaque opération, `api.<domaine_snake>.<action>` (`api.sync.push_operations`).
- *Provider* et *processor* minces : lire ou dispatcher la commande, renvoyer le résultat. Aucune règle métier.
- Utilisateur courant : `Security::getUser()` dans le *provider* ou le *processor*.
- Contrôle d’accès sur l’opération (option `security`) ; `access_control` de `security.yaml` est réservé aux règles génériques (routes publiques, `^/api`).
- Un seul format de réponse d’erreur pour toute l’API : `application/problem+json` (RFC 9457), produit par API Platform.
- La documentation (Swagger UI, OpenAPI, point d’entrée `/api`) n’est servie qu’en dev, comme catalogue des routes ; elle est désactivée en production. Scalar et ReDoc restent désactivés : Scalar charge son script depuis un CDN.

### 7.9 Sécurité

- Deux rôles seulement : `ROLE_USER` et `ROLE_ADMIN` (qui inclut `ROLE_USER`). Aucun autre rôle.
- Mots de passe : `password_hashers` en `auto` (bcrypt ou Argon2).
- Jetons de session révocables. Un compte désactivé est refusé **à chaque requête** (`UserChecker`), ses jetons sont invalidés et ses abonnements Mercure coupés.
- Liens d’invitation à usage unique ; pas d’inscription libre.
- Mercure : uniquement des mises à jour privées, accessibles avec un jeton d’abonnement émis par l’API.

### 7.10 Exceptions

- Toute erreur métier levée par le domaine est une exception **du domaine**, jamais `\LogicException`, `\InvalidArgumentException` ou `\RuntimeException` génériques.
- `src/Domain/<Domaine>/Exception/<Problème>Exception.php`, `class XException extends \Exception`.
- Nom qui décrit le problème : `<X>NotFoundException`, `Invalid<X>Exception`, `<X>CannotBe<Action>Exception`…
- Construite **uniquement** par des constructeurs nommés statiques (`forId()`, `forEntityTypeAndField()`) : jamais de `new XException('…')` à l’endroit où on la lève.
- Message en français construit par `\sprintf()` avec l’identifiant utile, pour être exploitable dans les journaux.
- `@throws` déclaré sur les méthodes qui les propagent.
- Les exceptions techniques du framework restent celles de Symfony (`AccessDeniedHttpException`, `ServiceUnavailableHttpException`…), qu’API Platform convertit au format d’erreur de l’API.

### 7.11 Migrations

- Générées par `bin/console doctrine:migrations:diff`, puis **relues** : le SQL est toujours vérifié avant commit.
- `getDescription()` renseignée en français.
- SQL en heredoc `<<<'SQL'`, formaté.
- `down()` implémentée, ou explicitement irréversible pour les migrations de données.

### 7.12 Console et journaux

- Commande console : `src/Console/Command/<Domaine>/XConsoleCommand.php`, `#[AsCommand(name: 'app:<domaine>:<action>', description: '…')]`, `SymfonyStyle`, `return Command::SUCCESS`. Elle dispatche des commandes Messenger ; la logique est dans les handlers (ex. `app:sync:purge` pour la purge à 90 jours).
- Journaux par Monolog vers la sortie d’erreur du conteneur, en français. Aucun envoi vers un service extérieur.

---

## 8. Application : Dart / Flutter

### 8.1 Socle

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

### 8.2 Lisibilité pour un développeur PHP

Application du §5.8 au Dart :

- Types déclarés sur toutes les signatures publiques et les propriétés ; l’inférence (`final`) seulement pour une variable locale dont le type se lit à droite du `=`.
- `async` / `await` plutôt que `.then()`. Les `Stream` se limitent aux requêtes observées de drift et à l’abonnement Mercure.
- Une boucle `for` ou un `if` plutôt qu’une chaîne de plus de deux `map` / `where` / `fold`, ou qu’un ternaire imbriqué. Les `if` et `for` dans les listes de widgets restent permis (usage normal de Flutter).
- Pas de cascade `..` hors des constructions d’objets simples ; pas de méthode d’extension, de surcharge d’opérateur (sauf `==` et `hashCode`), de mixin (sauf ceux imposés par Flutter) ni de `late` sans nécessité justifiée.
- Constructeurs nommés pour les fabriques (`Operation.fromJson()`), comme les constructeurs statiques nommés en PHP.
- Pas de génération de code hors drift sans validation (pas de `freezed`, `json_serializable`…) : `copyWith`, `fromJson` et `toJson` s’écrivent à la main.

### 8.3 Organisation de `lib/`

Même découpage que le serveur (§7.2), quand il a un sens côté client. `docs/arborescence-client.md` présente le reste de `client/` et ses équivalents Symfony :

```
lib/
├── main.dart                 # point d’entrée : lance GollistApp
├── gollist_app.dart          # racine de l’application : thèmes, écran d’accueil
├── domain/
│   ├── sync/                 # opérations, HLC, file d’opérations, rattrapage, réconciliation
│   │   ├── entity/           # tables drift (équivalent des entités Doctrine)
│   │   ├── enum/
│   │   ├── command/          # actions de l’utilisateur : classes immuables
│   │   ├── command_handler/  # écrivent l’état local et l’opération (§8.5)
│   │   ├── exception/
│   │   ├── clock/            # Dart pur : HLC, horloge, générateur d’ULID
│   │   └── resolver/         # Dart pur : règles de résolution (scénarios partagés)
│   ├── shopping_list/        # listes, catégories, articles ; mêmes sous-dossiers, plus :
│   │   ├── parsing/          # Dart pur : grammaire F14, normalisation des désignations
│   │   └── merge/            # Dart pur : détection et cumul des doublons F15
│   ├── template/
│   └── user/
├── repository/<domaine>/     # requêtes drift (équivalent des repositories Doctrine)
├── database/                 # base drift : déclaration, migrations du schéma local
├── api/                      # transport : client HTTP, abonnement Mercure
└── ui/<domaine>/             # écrans et widgets (rôle des contrôleurs) ; plus core/ (thème, écrans transversaux), help/ et onboarding/
```

- Pas de bus côté client : l’écran appelle directement le handler injecté, qui expose une seule méthode `call()`.
- Nommage des commandes, handlers et exceptions identique au §7.3 (`CheckItemCommand`, `CheckItemCommandHandler`, `UnknownSyncFieldException`) ; noms de fichiers en `snake_case`.
- `clock/`, `resolver/`, `parsing/` et `merge/` n’importent **ni Flutter ni drift** : ils ne manipulent que des valeurs. Le reste de `sync/` ne dépend de drift et du réseau qu’à travers des interfaces, pour être testé avec des implémentations factices.
- Tous les tests se lancent avec `flutter test`, y compris ceux du Dart pur.

### 8.4 Nommage

- Fichiers en `snake_case.dart`, une classe publique principale par fichier, nommée comme le fichier.
- Types en `PascalCase`, membres, constantes et valeurs d’enum en `lowerCamelCase` (convention Dart, pas de `UPPER_SNAKE_CASE`).
- Les valeurs envoyées au serveur sont déclarées explicitement (§6) : ne jamais sérialiser avec `.name` ou `runtimeType`.

### 8.5 Base locale (drift)

- Les tables reprennent les entités du serveur et leurs champs de synchronisation (une colonne `<champ>Hlc` par champ synchronisé, `deletedAt`, voir §11).
- L’interface lit la base par des requêtes observées (`watch`) et ne garde pas de copie parallèle de l’état.
- Les handlers de commande n’écrivent jamais directement dans les tables synchronisées : ils passent tous par un même service de `domain/sync/`, qui écrit l’état local et ajoute l’opération à la file **dans la même transaction**.
- Toute modification du schéma local incrémente `schemaVersion` et ajoute une étape de migration testée. Une migration ne perd jamais la file d’opérations.

### 8.6 Grammaire d’interprétation (F14) et fusion (F15)

- Fonctions pures et déterministes : même saisie, même résultat, sur tout appareil.
- Aucune dépendance à la locale de l’appareil ni à `intl` pour le format de sortie : virgule décimale, espace avant l’unité et passage au kilo ou au litre sont codés dans la grammaire.
- Le catalogue des unités et des contenants (orthographe de référence, singulier, pluriel) est défini à un seul endroit.
- Une saisie utilisateur ne lève **jamais** d’exception : une ligne non interprétable est renvoyée telle quelle.
- La désignation n’est jamais modifiée (accord, accents, casse restent ceux de la saisie).
- Le texte tapé est conservé pour que l’annulation (F13) le restitue.

### 8.7 Interface

- Libellés en français, en dur dans les widgets, avec la typographie du §5.4.
- Zones tactiles d’au moins 48 dp, utilisable à une main, thèmes clair et sombre.
- Aucune attente réseau dans le chemin d’une action ; aucun indicateur de chargement pour une action locale.
- Aucune bulle d’aide ne s’ouvre sans action de l’utilisateur.
- Widgets courts : extraire un widget dès qu’un `build` devient difficile à relire.

### 8.8 PWA et Android

- Aucune ressource chargée hors de l’instance : moteur de rendu servi localement (`flutter build web --no-web-resources-cdn`), polices embarquées en assets. Vérifier l’onglet réseau du navigateur après chaque changement de dépendance ou de configuration de build.
- Budget : moins de 5 Mo compressés au premier chargement, mesuré à chaque version (voir le cahier des charges pour la conduite à tenir en cas de dépassement).
- Fichiers de l’application nommés avec une empreinte de leur contenu ; la page d’entrée et le service worker ne sont jamais mis en cache. Une nouvelle version s’active au lancement suivant, jamais pendant une saisie.
- Android : `minSdk` 29 (Android 10). Les clés de signature de l’APK ne sont jamais commitées.

---

## 9. Tests

### 9.1 Principes communs

- On teste ce qui est **critique** : moteur de synchronisation, résolution des conflits, grammaire, normalisation, fusion, annulation, migrations du schéma local. Pas la mutabilité des entités ni les accesseurs.
- Aucun test ne dépend de l’heure réelle, du hasard ou du réseau : horloge, générateur d’ULID et transport sont injectés.
- Les scénarios hors ligne sont simulés (plusieurs appareils factices, transport factice, ordre d’arrivée contrôlé), sans `sleep`.
- Un test décrit le comportement attendu. Son nom de méthode est du code, donc en anglais (`testRejectsAnOperationOnADeletedItem`). Sa description, quand le langage en permet une, est un commentaire, donc en français : chaîne de `test()` et de `group()` en Dart, clé d’un jeu de données `#[DataProvider]` en PHP.

### 9.2 Côté Dart

- `test/` en miroir de `lib/`.
- Grammaire et normalisation des désignations : **100 % des branches**. Chaque unité, conversion, format de saisie et cas laissé inchangé a son propre cas ; les exemples du cahier des charges sont tous des cas de test.
- Cas tabulaires (liste d’entrées et de résultats attendus) plutôt que des tests copiés-collés.

### 9.3 Scénarios partagés (`shared/sync-scenarios/`)

- Un fichier JSON par scénario : état initial, opérations par appareil avec leur ordre d’arrivée, état final attendu, notifications d’écrasement attendues.
- Exécutés par PHPUnit **et** par `flutter test` : une même entrée doit produire le même résultat des deux côtés.
- Couvrent au minimum chaque ligne du tableau « Règles de résolution automatique » du cahier des charges, la synchronisation d’une fusion d’articles (modification du libellé conservé et suppression de l’autre, face à des modifications concurrentes) et les cas de notification. La détection et le cumul des doublons, exécutés uniquement en Dart, ont leurs propres tests côté client.

### 9.4 Côté PHP

- PHPUnit dans `tests/`, en miroir de `src/`.
- Méthodes en camelCase préfixées par `test` (`testRejectsAnOperationOnADeletedItem`).
- Assertions statiques : `self::assertSame()`.
- Jeux de données par `#[DataProvider]`.
- Contrairement à l’usage courant, les handlers du domaine `Sync` sont testés : ils portent le cœur du produit.

---

## 10. Décisions ouvertes

Ne rien trancher seul : poser la question, puis mettre à jour ce fichier une fois la décision prise.

Aucune pour l’instant.

## 11. Décisions prises

- **Doublons créés hors ligne** (2026-12-18) : deux articles ajoutés hors ligne sur deux appareils sont **toujours conservés tous les deux**, même avec un libellé identique. Aucune fusion automatique : le serveur n’a donc pas besoin de normaliser les libellés, et la normalisation reste uniquement en Dart.
- **Horodatage par champ** (2026-12-18) : une colonne par champ synchronisé, nommée `<champ>_hlc` en base (`label_hlc`, `is_checked_hlc`) et `<champ>Hlc` dans le code (`labelHlc`), côté PostgreSQL comme côté drift. La liste blanche des champs synchronisables (§6) et ces colonnes vont toujours ensemble : ajouter un champ synchronisé ajoute sa colonne `_hlc`.
- **Positions** (2026-12-18) : chaînes d’indexation fractionnaire (caractères ASCII alphanumériques), pour les listes, catégories, articles et leurs équivalents de modèle. Seul le client génère les clés, par une implémentation unique dans `domain/sync/`. Le serveur les stocke et les trie sans les interpréter, dans l’ordre binaire (`COLLATE "C"` dans PostgreSQL), comme `String.compareTo()` en Dart. À position égale, l’`id` départage.
- **Jetons de session** (2026-12-18) : jeton opaque aléatoire, stocké **haché** en base (la valeur en clair n’est connue que du client), révoqué en supprimant sa ligne. Transmis dans l’en-tête `Authorization: Bearer`, sur Android comme dans la PWA : pas de cookie, donc pas de protection CSRF à prévoir. Conséquences :
  - l’abonnement Mercure envoie lui aussi son jeton d’abonnement par en-tête. Dans la PWA, l’`EventSource` du navigateur ne le permet pas : le flux SSE doit être lu par `fetch` en streaming ;
  - le jeton est stocké sur l’appareil ; il n’est jamais placé dans une URL ni journalisé.
- **Gestion d’état Flutter** (2026-12-18) : Riverpod, **sans génération de code** (§8.2). Il sert surtout à injecter les handlers, repositories et services dans les écrans (rôle du conteneur de services de Symfony) et à exposer les requêtes drift observées.
- **Serveur web et proxy inverse** (2026-12-18) : FrankenPHP, un seul conteneur `php` qui réunit Caddy (HTTPS), PHP et le hub Mercure intégré, sur la base du modèle Docker officiel de Symfony. Caddy sert aussi les fichiers de la PWA et l’APK. Le serveur d’hébergement n’a pas de proxy inverse existant : FrankenPHP occupe directement les ports 80 et 443.
- **Configuration de l’instance** (2026-12-18) : `server/.env`, commité, déclare **toutes** les variables avec une valeur par défaut sans secret ; une variable ajoutée au code est ajoutée à ce fichier, commentée. `server/.env.local`, ignoré par Git, contient les valeurs de l’instance (domaine, mots de passe, clés Mercure) : c’est le seul fichier à remplir. Il n’y a pas de `.env` à la racine. Les conteneurs qui lisent aussi ces variables (Caddy et Mercure, PostgreSQL) les reçoivent par `env_file` dans `ops/compose.yaml` (`server/.env` puis `server/.env.local`) : les valeurs y restent donc littérales, sans référence `${…}` entre variables. Le client Flutter n’a aucun fichier `.env` et n’embarque aucun secret.
- **Aide intégrée** (2026-12-18) : rédigée au lot 8 du plan, pour toutes les fonctions livrées jusque-là (voir §4.1).
- **Appareils de test** (2026-12-18) : émulateur Android ou téléphone réel en débogage USB.
