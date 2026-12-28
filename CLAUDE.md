# CLAUDE.md — Gollist

Ce fichier est lu au début de chaque session. Il fixe les règles de travail du dépôt et renvoie aux normes de codage (§5).

- Le **cahier des charges** (`docs/cahier-des-charges.md`) décrit *quoi* construire ; ce fichier décrit *comment*. En cas de contradiction, **le cahier des charges fait foi** : signaler la contradiction et corriger ce fichier.
- Avant d’implémenter une fonction, relire la section du cahier des charges qui la décrit (références F01 à F17).
- L’ordre de développement, découpé en lots et en PR, est dans `docs/plan-de-developpement.md`.
- Les points listés au §6 (« Décisions ouvertes ») ne sont **pas** tranchés : poser la question avant d’en choisir un.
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
├── .editorconfig                # formatage des fichiers (voir docs/normes/commun.md §1.5)
├── .editorconfig-checker.json   # fichiers exclus de `make editorconfig-check`
├── .githooks/                   # vérifications avant commit (pre-commit) et avant push (pre-push), voir §3
├── .claude/skills/              # skills de Claude Code propres au dépôt (`check-docs-consistency`, `regroup-commits`, voir §4)
├── scripts/
│   └── doctor.sh                # diagnostic du poste de développement (`make doctor`)
├── ops/                         # exploitation : tout ce qui construit ou fait tourner les conteneurs
│   ├── compose.yaml             # Docker Compose : FrankenPHP (service `php` : PHP, Caddy, Mercure), PostgreSQL
│   ├── compose.override.yaml    # surcharge de développement (ajoutée par le Makefile)
│   └── php/                     # image FrankenPHP : Dockerfile, Caddyfile, configuration PHP, point d’entrée
├── docs/
│   ├── normes/                  # normes de codage : commun.md, server.md, client.md (voir §5)
│   ├── arborescence-client.md
│   ├── cahier-des-charges.md
│   ├── installation-poste-dev.md
│   └── plan-de-developpement.md
├── server/                      # Symfony (voir docs/normes/server.md)
│   ├── CLAUDE.md                # charge docs/normes/server.md quand on travaille dans server/
│   ├── config/checkers/         # configurations de PHP-CS-Fixer, PHPStan et PHPUnit (voir plus bas)
│   ├── tests/                   # PHPUnit, en miroir de src/ (voir docs/normes/server.md §13)
│   ├── .env                     # toutes les variables, avec leurs valeurs par défaut (commité)
│   └── .env.local               # valeurs de l’instance : l’unique fichier à remplir (ignoré par Git)
├── client/                      # Flutter, Android + PWA (voir docs/normes/client.md et docs/arborescence-client.md)
│   ├── CLAUDE.md                # charge docs/normes/client.md quand on travaille dans client/
│   ├── lib/                     # code de l’application (voir docs/normes/client.md §3)
│   ├── test/                    # tests, en miroir de lib/ (voir docs/normes/client.md §9)
│   └── assets/help/             # aide intégrée, en Markdown, en français
└── shared/
    └── scenarios/
        └── sync/                # cas JSON exécutés par les tests PHP ET Dart (voir docs/normes/commun.md §3.2)
```

Tout fichier d’exploitation (Dockerfile, fichiers compose, configuration de FrankenPHP, de Caddy ou de PHP, point d’entrée des conteneurs, déploiement) vit dans `ops/`. `server/` et `client/` ne contiennent que le code des applications et leur configuration. Les fichiers compose étant dans `ops/`, `docker compose` se lance par le `Makefile`, qui lui passe ces fichiers.

Les configurations des outils de vérification (*checkers*, *linters* et tests) vivent dans `server/config/checkers/` : `php-cs-fixer.php`, `phpstan.neon`, `phpunit.xml`, sans suffixe `.dist`. Leurs chemins sont relatifs à ce dossier, leurs caches vont dans `var/cache/`, ignoré par Git, et le `Makefile` leur passe ce fichier de configuration. Font exception les fichiers qu’un outil ne cherche qu’à un endroit précis : `.editorconfig` à la racine du dépôt, que les éditeurs cherchent en remontant les dossiers, et `.editorconfig-checker.json`, à côté de lui, qui vaut pour tout le dépôt.

---

## 3. Commandes et vérifications avant commit

Les commandes récurrentes sont regroupées dans un `Makefile` racine (`make help` les liste) : toujours passer par lui plutôt que de retaper les commandes. Deux hooks (`.githooks/`) vérifient le travail, y compris les commits et les push manuels :

- **pre-commit**, à chaque commit : les linters seulement, rapides. Le format de tous les fichiers, puis le style et l’analyse statique du côté touché par le commit (`make server-lint`, `make client-lint`).
- **pre-push**, avant chaque push : `make check`, tout le dépôt, tests et scénarios partagés compris.

Une commande n’est ajoutée au `Makefile`, aux hooks et à ce paragraphe que dans la PR où elle fonctionne (voir `docs/plan-de-developpement.md`, lot 0).

| Commande | Rôle |
|---|---|
| `make help` | Liste les commandes disponibles (commande par défaut de `make`). |
| `make doctor` | Vérifie le poste de développement : outils, versions et réglages, avec pour chaque manque la commande à lancer ou la section de `docs/installation-poste-dev.md` à suivre. Lançable sans `make` : `bash scripts/doctor.sh`. |
| `make up` | Installe les dépendances PHP si `composer.json` ou `composer.lock` a changé (Composer tourne dans un conteneur jetable, avec l’utilisateur du poste), puis construit et démarre les conteneurs (`php`, `database`), attend qu’ils soient prêts et applique les migrations à la base. Le serveur répond sur `https://localhost`. Le conteneur `php` n’installe jamais rien lui-même. |
| `make down` | Arrête les conteneurs. Les données de la base sont conservées. |
| `make editorconfig-check` | Vérifie que tous les fichiers du dépôt respectent `.editorconfig` (indentation, fins de ligne, encodage, saut de ligne final, espaces en fin de ligne), avec editorconfig-checker dans un conteneur jetable. Les fichiers dont un outil impose le format (`pubspec.lock`, `LICENSE`, coquilles `android/` et `web/`…) sont exclus dans `.editorconfig-checker.json`. Lancé par le hook pre-commit à chaque commit. |
| `make check` | Vérifie tout le dépôt : `make editorconfig-check`, `make server-check` puis `make client-check`. Les scénarios partagés (`shared/scenarios/`) sont joués des deux côtés. Lancé par le hook pre-push avant chaque push. |
| `make hooks` | Active les hooks pre-commit et pre-push du dépôt (`git config core.hooksPath .githooks`). À lancer une fois après le clonage. |
| `make server-lint` | Vérifie le serveur sans les tests, dans un conteneur jetable et sans la base : style (PHP-CS-Fixer), analyse statique (PHPStan niveau max). Lancé par le hook pre-commit quand un commit touche `server/`. |
| `make server-check` | Vérifie le serveur, dans un conteneur jetable : `make server-lint`, puis tests (PHPUnit, sur la base de test créée et migrée au besoin). |
| `make server-fix` | Corrige le style du serveur (PHP-CS-Fixer). |
| `make client-lint` | Vérifie le client sans les tests, avec le Flutter du poste : format (`dart format`), analyse statique (`flutter analyze --fatal-infos`). Lancé par le hook pre-commit quand un commit touche `client/`. |
| `make client-check` | Vérifie le client : `make client-lint`, puis tests (`flutter test`). |
| `make client-fix` | Corrige le format du client (`dart format`). |
| `make client-gen` | Génère le code drift du client (`*.g.dart`), les outils des étapes de migration (`gollist_database.steps.dart`), le schéma de chaque version de la base locale (`client/drift_schemas/`) et les outils des tests de migration. Refuse un schéma modifié sans nouvelle `schemaVersion`. À lancer après toute modification d’une table ou de la base ; les fichiers produits sont commités avec leur source. |
| `make client-run` | Lance le client en debug sur l’appareil Android branché ou émulé, serveur démarré (`make up`). L’application y joint l’instance de développement par `https://localhost` (`adb reverse`) et fait confiance à l’autorité de certification locale de Caddy. |

---

## 4. Méthode de travail

Le code est généré à 99 % par l’IA et relu par un humain : chaque commit doit pouvoir être relu, compris et annulé isolément.

### 4.1 Périmètre d’un changement

- Un commit = **un seul changement logique**. Deux corrections indépendantes font deux commits.
- Rien d’anticipé : une commande, une configuration ou un fichier n’est ajouté que dans la PR où il sert et fonctionne.
- Commiter tôt et souvent, par petits pas qui passent chacun les vérifications, plutôt qu’un gros commit en fin de travail.
- Changement de comportement d’un côté, refactorisation ou reformatage de l’autre : **jamais dans le même commit**.
- Aucune modification « au passage » du code voisin. Un problème repéré hors du périmètre est **signalé**, pas corrigé.
- Le code compile, l’analyse statique passe et les tests réussissent **à chaque commit**, pas seulement en fin de série. Le hook pre-commit ne vérifie que le format et l’analyse statique ; les tests se jouent avec `make check` quand un commit en dépend, et le hook pre-push les joue sur toute la branche.
- Les fichiers générés (`*.g.dart`, etc.) sont commités dans le même commit que la source qui les produit.
- Toute modification de l’interprétation des lignes ou de la fusion d’articles arrive **avec les cas de test qui la couvrent**, dans le même commit. Un commit qui fait baisser la couverture de la grammaire ou de la normalisation est refusé.
- Toute modification d’un comportement visible par l’utilisateur **met à jour l’aide intégrée** (`client/assets/help/`) dans le même commit. Cette règle s’applique à partir du lot 8 du plan, qui crée l’aide ; avant, l’aide n’existe pas et n’est pas mise à jour.
- Le dernier commit d’une PR passe sa ligne du plan (`docs/plan-de-developpement.md`) à `✅ Faite` dans la colonne Avancement, et met à jour la description de la PR dans le plan si elle a changé en cours de route.
- Une PR qui modifie une règle, une norme ou l’organisation du dépôt vérifie, avant le push, que la documentation reste cohérente, avec le skill `check-docs-consistency` (`.claude/skills/check-docs-consistency/SKILL.md`).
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
- Trancher une des « Décisions ouvertes » (§6).

### 4.4 Git

- Aucun commit direct sur la branche principale `main` : une branche par fonction ou correction, relue par un humain.
- Le travail d’une PR commence **toujours** par la création de sa propre branche, partie de `main` à jour, avant le premier commit. Elle est nommée `<type>/<description-courte>` en kebab-case, avec les types du §4.2 (`docs/licence-readme`, `feat/sync-hlc`). Une branche ne sert qu’à une seule PR : on ne poursuit jamais une nouvelle PR sur la branche d’une précédente.
- Avant de créer cette branche, nettoyer le dépôt local : `git fetch --prune github`, mise à jour de `main` en avance rapide, puis suppression des branches locales dont la PR est fusionnée sur GitHub (`gh pr list --state merged`). La fusion se juge par l’état de la PR, pas par `git branch --merged`, qui ignore les PR fusionnées par *rebase* ou *squash*. Une branche n’est supprimée que si son dernier commit est celui de la PR fusionnée ; sinon, elle contient du travail non publié : la signaler, sans la supprimer. Les branches distantes sont supprimées par GitHub à la fusion de leur PR (réglage « Automatically delete head branches ») ; `--prune` en retire ensuite la trace locale. La branche de sauvegarde d’un regroupement (voir ci-dessous) est supprimée au même moment, une fois sa PR fusionnée.
- **Regroupement avant le premier push** : avant de demander l’accord pour pousser une branche, relire ses commits non poussés. S’ils contiennent des allers-retours (un commit qui en défait ou en corrige un autre de la même branche, un fichier déplacé deux fois, une règle réécrite), proposer un regroupement, puis ne l’appliquer qu’après l’accord de l’utilisateur, avec le skill `regroup-commits` (`.claude/skills/regroup-commits/SKILL.md`). Un commit déjà poussé n’est jamais regroupé.
- **Jamais de `git push` automatique** : avant chaque push, demander explicitement l’accord de l’utilisateur, en nommant la branche et le dépôt distant, et attendre sa réponse. Un accord vaut pour un seul push ; un accord donné pour commiter, ou une demande de PR, n’autorise pas un push.
- Ne jamais réécrire un historique déjà poussé.
- Ne jamais contourner les hooks pre-commit et pre-push (`--no-verify`).

---

## 5. Normes de codage

Les normes de codage sont dans `docs/normes/`, un fichier par côté :

| Fichier | Contenu | Chargé |
|---|---|---|
| `docs/normes/commun.md` | Langues, vocabulaire, formatage, commentaires, dépendances, règles de synchronisation, principes de test et scénarios partagés | À chaque session, par l’import ci-dessous |
| `docs/normes/server.md` | PHP / Symfony : socle, organisation par domaine, entités, API, sécurité, exceptions, tests PHP | Quand on travaille dans `server/`, par `server/CLAUDE.md` |
| `docs/normes/client.md` | Dart / Flutter : socle, lisibilité, organisation de `lib/`, base locale, grammaire, interface, tests Dart | Quand on travaille dans `client/`, par `client/CLAUDE.md` |

Une tâche qui touche les deux côtés applique les deux fichiers. Un renvoi d’un fichier à l’autre nomme le fichier (`commun.md` §2) ; un renvoi sans nom de fichier désigne une section du même fichier.

@docs/normes/commun.md

---

## 6. Décisions ouvertes

Ne rien trancher seul : poser la question, puis mettre à jour ce fichier une fois la décision prise.

Aucune pour l’instant.

## 7. Décisions prises

- **Doublons créés hors ligne** (2026-12-18) : deux articles ajoutés hors ligne sur deux appareils sont **toujours conservés tous les deux**, même avec un libellé identique. Aucune fusion automatique : le serveur n’a donc pas besoin de normaliser les libellés, et la normalisation reste uniquement en Dart.
- **Horodatage par champ** (2026-12-18) : une colonne par champ synchronisé, nommée `<champ>_hlc` en base (`label_hlc`, `is_checked_hlc`) et `<champ>Hlc` dans le code (`labelHlc`), côté PostgreSQL comme côté drift. La liste blanche des champs synchronisables (`docs/normes/commun.md` §2) et ces colonnes vont toujours ensemble : ajouter un champ synchronisé ajoute sa colonne `_hlc`.
- **Positions** (2026-12-18) : chaînes d’indexation fractionnaire (caractères ASCII alphanumériques), pour les listes, catégories, articles et leurs équivalents de modèle. Seul le client génère les clés, par une implémentation unique dans `domain/sync/`. Le serveur les stocke et les trie sans les interpréter, dans l’ordre binaire (`COLLATE "C"` dans PostgreSQL), comme `String.compareTo()` en Dart. À position égale, l’`id` départage. Pour insérer entre des éléments à égalité, le client redonne d’abord à toute la suite, élément inséré compris, des positions distinctes dans l’ordre affiché (`generateManyBetween`).
- **Jetons de session** (2026-12-18) : jeton opaque aléatoire, stocké **haché** en base (la valeur en clair n’est connue que du client), révoqué en supprimant sa ligne. Transmis dans l’en-tête `Authorization: Bearer`, sur Android comme dans la PWA : pas de cookie, donc pas de protection CSRF à prévoir. Conséquences :
  - l’abonnement Mercure envoie lui aussi son jeton d’abonnement par en-tête. Dans la PWA, l’`EventSource` du navigateur ne le permet pas : le flux SSE doit être lu par `fetch` en streaming ;
  - le jeton est stocké sur l’appareil ; il n’est jamais placé dans une URL ni journalisé.
- **Réponse de la connexion** (2026-12-27) : `POST /api/login` renvoie `token` et `user` (`id`, `name`). L’appareil a besoin de cet `id` pour nommer l’auteur de ses opérations, même hors ligne ; une seule requête ouvre donc une session complète.
- **Session refusée** (2026-12-27) : quand le serveur répond 401 (jeton expiré ou révoqué), l’application arrête l’envoi et affiche un bandeau « Se reconnecter ». Les listes restent utilisables, et les modifications en attente partent après la reconnexion. Une opération n’est envoyée que sous la session de son auteur : celles d’un autre compte restent dans la file. Un compte désactivé est pour l’instant traité de la même façon ; l’effacement de ses données locales vient au lot 6 (6.4).
- **Application trop ancienne** (2026-12-27) : l’application annonce la version du protocole qu’elle parle dans l’en-tête `Gollist-Protocol-Version` (1 si l’en-tête manque). Quand celle du serveur est plus récente, toutes les routes `api.sync.*` répondent **426** avant de lire la requête : l’application arrête tout envoi et toute réception, et un bandeau demande de la mettre à jour. Les listes restent utilisables et la file attend. Un type ou un champ inconnu dans une opération reçue a le même effet. Une application plus récente que le serveur n’est pas bloquée. Ce numéro est celui du protocole, pas de l’application : une mise à jour du serveur sans effet sur les échanges ne bloque personne.
- **Changement d’instance** (2026-12-27) : la base locale appartient à une seule instance, dont elle retient l’adresse. Se connecter à une autre efface toutes les données locales, file d’opérations et identifiant de l’appareil compris, une fois la connexion acceptée. S’il reste des modifications jamais envoyées, l’application annonce combien seront perdues et demande confirmation ; sinon, elle efface sans rien demander. Une même instance jointe par une autre adresse compte comme une autre instance. Se reconnecter à la même instance, même avec un autre compte, n’efface rien.
- **Expiration des jetons de session** (2026-12-21) : un jeton expire après **30 jours sans usage**. Sa date de dernier usage n’est réécrite qu’une fois par jour au plus, pour éviter une écriture en base à chaque requête. L’usage hors ligne n’en dépend pas, mais un appareil resté hors ligne plus de 30 jours doit se reconnecter.
- **Gestion d’état Flutter** (2026-12-18) : Riverpod, **sans génération de code** (`docs/normes/client.md` §2). Il sert surtout à injecter les handlers, repositories et services dans les écrans (rôle du conteneur de services de Symfony) et à exposer les requêtes drift observées.
- **Serveur web et proxy inverse** (2026-12-18) : FrankenPHP, un seul conteneur `php` qui réunit Caddy (HTTPS), PHP et le hub Mercure intégré, sur la base du modèle Docker officiel de Symfony. Caddy sert aussi les fichiers de la PWA et l’APK. Le serveur d’hébergement n’a pas de proxy inverse existant : FrankenPHP occupe directement les ports 80 et 443.
- **Configuration de l’instance** (2026-12-18) : `server/.env`, commité, déclare **toutes** les variables avec une valeur par défaut sans secret ; une variable ajoutée au code est ajoutée à ce fichier, commentée. `server/.env.local`, ignoré par Git, contient les valeurs de l’instance (domaine, mots de passe, clés Mercure) : c’est le seul fichier à remplir. Il n’y a pas de `.env` à la racine. Les conteneurs qui lisent aussi ces variables (Caddy et Mercure, PostgreSQL) les reçoivent par `env_file` dans `ops/compose.yaml` (`server/.env` puis `server/.env.local`) : les valeurs y restent donc littérales, sans référence `${…}` entre variables. Le client Flutter n’a aucun fichier `.env` et n’embarque aucun secret.
- **Aide intégrée** (2026-12-18) : rédigée au lot 8 du plan, pour toutes les fonctions livrées jusque-là (voir §4.1).
- **Appareils de test** (2026-12-18) : émulateur Android ou téléphone réel en débogage USB.
- **Format du HLC** (2026-12-19) : l’identifiant d’appareil est un ULID, généré au premier lancement de l’application ; un HLC compte donc toujours 45 caractères (`1734567890123-0000-01JFZ…`). Si le compteur dépasse 9999 dans la même milliseconde, l’horodatage avance d’une milliseconde et le compteur repart de 0, plutôt que de lever une erreur. Seule exception : après la dernière milliseconde représentable (`9999999999999`, en 2286), le HLC suivant ne tient plus dans le format ; la fabrique lève alors `HlcOverflowException`, une exception du domaine.
- **Détection des écrasements** (2026-12-20) : uniquement côté serveur. Il compare `previousHlc` à l’horodatage de la valeur détenue, crée la `Notification` de l’auteur perdant et la publie à son destinataire. Le client ne détecte aucun écrasement : quand une valeur affichée de façon optimiste perd, il prend la valeur du serveur, et il affiche les notifications que le serveur lui envoie. Les scénarios partagés vérifient donc les notifications attendues en PHP seulement ; le client y vérifie la valeur et le HLC de chaque champ, et le HLC de chaque suppression.
- **Genre d’opération** (2026-12-20) : chaque opération porte un champ `kind` explicite, `create`, `update` ou `delete` (`OperationKind`), jamais déduit de `field` ou de `value`. `field` n’est renseigné que pour `update`.
- **Suppression concurrente** (2026-12-20) : une suppression porte en `previousHlc` le plus récent HLC de l’entité connu de son auteur. Elle gagne toujours, même contre une modification plus récente. Chaque champ dont l’écriture détenue est d’un autre auteur et plus récente que ce `previousHlc` a été écrasé : son auteur est notifié. Une modification reçue après la suppression est refusée, et notifiée à son auteur s’il n’est pas celui de la suppression. Une modification d’une entité inconnue (jamais créée, ou purgée) est refusée sans notification : aucune opération gagnante ne peut lui être opposée. Une suppression d’une entité inconnue (reçue avant sa création, ou après la purge) pose une pierre tombale, pour qu’une création reçue ensuite ne fasse pas réapparaître l’entité.
- **Stockage des écritures et des suppressions** (2026-12-21) : une entité synchronisée ne stocke que l’horodatage de chaque valeur (`<champ>_hlc`), pas son auteur. Une suppression pose `deleted_at` (heure du serveur, qui date la purge à 90 jours) et `deleted_hlc`. L’auteur d’une valeur ou d’une suppression se lit dans l’`Operation` qui porte ce HLC, unique : la `Notification` référence de toute façon les deux opérations. La pierre tombale d’une entité inconnue va dans une table à part, `orphan_tombstone` (type et `id` de l’entité, `deleted_hlc`, `deleted_at`), pour que les entités gardent leurs colonnes obligatoires ; une création vérifie aussi cette table.
- **Contenu d’une création** (2026-12-26) : la `value` d’une création porte l’entité complète, avec les noms du cahier des charges et les références par ULID : `ShoppingList` (`name`, `isArchived`, `position`), `Category` (`shoppingList`, `name`, `position`, `isDefault`), `Item` (`shoppingList`, `category`, `label`, `isChecked`, `position`). Une clé manquante, inconnue ou du mauvais type fait refuser le lot (422). `checkedBy`, `checkedAt` et `updatedBy` n’y sont pas : ils se déduisent de l’auteur et du HLC de l’opération.
- **Article dans une catégorie supprimée** (2026-12-26) : un article ajouté ou déplacé dans une catégorie supprimée entre-temps y reste rattaché, sans notification ; le client l’affiche dans « Sans catégorie ». Le serveur ne le déplace pas lui-même : il faudrait une opération sans auteur. Une création ou un déplacement qui vise une liste ou une catégorie inconnue (jamais créée, ou purgée) est refusé sans notification, comme une modification d’une entité inconnue ; un lot qui range un article dans une catégorie d’une autre liste est refusé (422).
- **Rattrapage** (2026-12-26) : `GET /api/operations?since=N` renvoie les opérations numérotées après N, au format de l’envoi plus `serverSequence`, par pages de 1 000 ; `hasMore` dit s’il en reste. Elles sont toutes renvoyées, y compris celles de l’appareil et celles restées sans effet. Un appareil à qui il manque une opération que le journal n’a plus, ou dont le numéro dépasse le dernier du serveur (sauvegarde restaurée), reçoit un **410** et se resynchronise entièrement. Une opération ancienne que la purge aurait gardée isolée n’y change rien : les numéros étant attribués sans trou, le serveur détecte ceux qui manquent. La purge garde toujours la dernière opération du journal : sans elle, la numérotation repartirait de zéro.
- **Instantané** (2026-12-26) : `GET /api/snapshot` donne `lastServerSequence`, les entités non supprimées (`shoppingLists`, `categories`, `items`), chaque champ avec son HLC, et les entités supprimées (`tombstones`), réduites à `entityType`, `entityId` et `deletedHlc`. Sans ces dernières, l’appareil accepterait une création que le serveur a refusée. Un article dont la liste ou la catégorie est supprimée y figure toujours.
- **Temps réel** (2026-12-26) : hub Mercure (protocole 1.0) sur `/.well-known/mercure`, sans abonné anonyme ni historique. Chaque lot enregistré donne un seul message `operations`, au format du rattrapage, sur le sujet `/api/operations`, commun au foyer. L’appareil qui voit un trou dans les numéros de séquence lance un rattrapage ; à chaque connexion, il s’abonne d’abord, puis rattrape. Une panne du hub ne fait pas échouer l’envoi d’un lot.
- **Jeton d’abonnement** (2026-12-26) : `GET /api/subscription-token` renvoie `token`, `expiresAt` et `topics`. Il vaut **10 minutes** et ne se révoque pas : le hub coupe la connexion à son expiration, si bien qu’un compte désactivé perd le flux en 10 minutes au plus.
- **Lecture des notifications** (2026-12-26) : une notification d’écrasement porte `id`, `overwrittenOperation` et `winningOperation`, deux opérations complètes. Elle est publiée à son destinataire (message `notifications`, sujet `/api/users/{id}/notifications`), et `GET /api/notifications` renvoie toutes celles qu’il n’a pas lues, au même format.
- **Noms des membres du foyer** (2026-12-27) : `GET /api/users` renvoie `users`, l’`id` et le `name` de chaque compte, désactivés compris, à tout utilisateur connecté ; ni l’identifiant de connexion ni le rôle n’y figurent. L’appareil les garde dans la table locale `household_member`, pour afficher hors ligne les initiales de la personne qui a coché un article. Il les relit à l’ouverture, à chaque abonnement au temps réel et quand un article est coché par un compte inconnu. Le format des opérations ne change pas : elles ne portent que l’`id` de leur auteur. La route n’est pas une route de synchronisation (`api.sync.*`).
