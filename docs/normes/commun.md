# Gollist — Normes communes

Normes qui valent pour le serveur et pour le client. `CLAUDE.md` les charge à chaque session. Les normes propres à chaque côté sont dans `server.md` et `client.md`, chargées quand on travaille dans `server/` ou dans `client/`.

---

## 1. Généralités

### 1.1 Langues

| Élément | Langue |
|---|---|
| Code : classes, méthodes, variables, fichiers, schéma de base, routes d’API | anglais |
| Commentaires, messages de commit, descriptions de migration et de test, messages d’exception | français |
| Textes affichés (interface, aide, notifications), routes visibles dans la barre d’adresse de la PWA | français |

L’interface est en français uniquement : pas de fichiers de traduction, libellés en dur.

### 1.2 Vocabulaire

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
| genre d’opération : création, modification, suppression | `OperationKind` : `create`, `update`, `delete` |
| horodatage hybride | `hlc` (objet-valeur `Hlc`, créé par `HlcFactory`) |
| numéro de séquence | `serverSequence` |
| pierre tombale | `deletedAt` et `deletedHlc` ; `OrphanTombstone` pour une entité inconnue (« tombstone » dans les commentaires anglais du code tiers) |
| rattrapage | `catchUp` |
| resynchronisation complète, instantané | `fullResync`, `snapshot` |
| écrasement | `overwrite` |
| interprétation d’une ligne | `parse` |
| fusion d’articles | `merge` |
| annulation | `undo` |

### 1.3 Noms descriptifs

Le nom d’une variable, d’une propriété, d’un paramètre ou d’une méthode dit précisément ce qu’il contient ou ce qu’il fait. Un nom générique (`data`, `value`, `item`, `result`, `type`…) est complété par ce qu’il désigne (`operationValue`, `pendingOperations`, `parsedLine`), même s’il n’existe encore qu’un seul usage. Exception : `value` et `field` quand ils désignent exactement les champs homonymes d’une `Operation`.

### 1.4 Typographie française

Dans les textes affichés et l’aide : apostrophe typographique `’`, guillemets `« … »` avec espaces insécables à l’intérieur, points de suspension `…`, espace insécable avant `: ; ? !`. Ne s’applique pas au code, aux commentaires ni aux messages de commit.

Le format de sortie des quantités (`1,7 kg`) est défini par le cahier des charges et ne relève pas de cette règle.

### 1.5 Formatage

- PHP, YAML, JSON et les autres fichiers : 4 espaces, comme ce qu’écrivent Composer et les recettes Symfony. Dart : 2 espaces (imposé par `dart format`). Markdown : 2 espaces. `Makefile` : tabulations.
- Fin de ligne LF, saut de ligne final, encodage UTF-8 (voir `.editorconfig`).
- `make editorconfig-check` vérifie ces règles sur tout le dépôt, à chaque commit. Une liste YAML dont un élément tient sur plusieurs lignes s’écrit `-   clé: valeur`, pour que la suite de l’élément reste sur un multiple de 4 espaces. Un fichier dont un outil impose le format est exclu dans `.editorconfig-checker.json` plutôt que reformaté.

### 1.6 Commentaires

Rares, en français, pour expliquer le **pourquoi** (règle métier, contrainte, cas limite), jamais le quoi. Un commentaire qui renvoie à une règle du cahier des charges cite sa référence (`// F13 : une action multi-éléments s’annule en une fois.`). Pas de `@author`.

### 1.7 Dépendances et confidentialité

- En ajouter le moins possible ; côté serveur, préférer les composants Symfony (`symfony/uid`, `symfony/clock`, `symfony/mercure`…).
- Toute dépendance qui contacte un service extérieur est exclue : analytics, rapports de plantage, notifications push, polices ou ressources chargées depuis un CDN.
- Ne jamais journaliser un mot de passe, un jeton ou un lien d’invitation.

### 1.8 Lisible par un développeur PHP

Le relecteur est développeur PHP. Le code, surtout côté Dart, doit se comprendre sans connaître les idiomes avancés du langage : à choisir entre une écriture concise et une écriture explicite, prendre l’explicite. Les règles concrètes côté Dart sont dans `client.md` §2.

---

## 2. Synchronisation : règles communes aux deux côtés

- **Identifiants** : ULID générés sur l’appareil pour toutes les entités synchronisées et les opérations. Le serveur valide leur format, ne les régénère jamais.
- **Horloge injectée** : aucun code de synchronisation n’appelle directement `DateTime.now()` ni `new \DateTimeImmutable()`. L’horloge (et le générateur d’ULID) sont injectés, pour que les tests soient déterministes (`ClockInterface` de `symfony/clock` côté PHP, abstraction équivalente côté Dart).
- **Fuseau horaire** : toutes les dates sont en **UTC** sur le serveur (PHP `date.timezone = UTC`, PostgreSQL), dans la base locale et dans le protocole. Seule l’interface les convertit dans le fuseau de l’appareil (Europe/Paris en pratique), au moment de l’affichage. L’heure locale française est ambiguë au changement d’heure (une heure répétée en octobre, une heure absente en mars) : stockée ou comparée, elle fausserait l’ordre des dates.
- **HLC** : chaîne de taille fixe `horodatage-compteur-appareil` (13 chiffres, 4 chiffres, identifiant d’appareil en ULID de 26 caractères, soit 45 caractères en tout), comparée par ordre alphabétique. Une seule implémentation par langage, couverte par les scénarios partagés.
- **Champs synchronisables en liste blanche** : chaque entité déclare explicitement les champs qu’une opération peut modifier. Une opération sur un champ ou un type d’entité inconnu est rejetée, jamais appliquée par réflexion.
- **Auteur** : côté serveur, l’auteur d’une opération est l’utilisateur authentifié. Un lot dont une opération annonce un autre auteur est rejeté.
- **Atomicité côté client** : l’écriture dans la base locale et l’ajout de l’opération à la file se font dans **la même transaction**. La file d’opérations ne doit jamais être perdue, y compris lors d’une migration de schéma local.
- **Suppression** : toujours par pierre tombale (`deletedAt` et `deletedHlc`) sur les entités synchronisées. Seule la purge à 90 jours supprime physiquement.
- **Format du protocole** : les valeurs échangées reprennent les noms du cahier des charges (`kind: "update"`, `entityType: "Item"`, `field: "isChecked"`). Les valeurs sérialisées sont déclarées explicitement des deux côtés, jamais déduites d’un nom de classe ou d’enum.
- **Version du protocole** : `ProtocolVersion`, en PHP et en Dart, porte le même numéro. Il augmente des deux côtés, dans le même commit, à chaque changement qu’une application plus ancienne ne saurait pas lire ou écrire : type d’entité ou champ synchronisé ajouté, format modifié. Un serveur plus récent que l’application refuse de synchroniser avec elle (`CLAUDE.md` §7).
- **Règles de résolution dupliquées** (Dart pour l’affichage, PHP qui fait foi) : elles ne divergent jamais. Toute modification passe d’abord par `shared/scenarios/sync/`, puis par les deux implémentations, dans le même commit. La détection des écrasements n’existe qu’en PHP (`CLAUDE.md` §7).

---

## 3. Tests

### 3.1 Principes communs

- On teste ce qui est **critique** : moteur de synchronisation, résolution des conflits, grammaire, normalisation, fusion, annulation, migrations du schéma local. Pas la mutabilité des entités ni les accesseurs.
- Aucun test ne dépend de l’heure réelle, du hasard ou du réseau : horloge, générateur d’ULID et transport sont injectés.
- Les scénarios hors ligne sont simulés (plusieurs appareils factices, transport factice, ordre d’arrivée contrôlé), sans `sleep`.
- Un test décrit le comportement attendu. Son nom de méthode est du code, donc en anglais (`testRejectsAnOperationOnADeletedItem`). Sa description, quand le langage en permet une, est un commentaire, donc en français : chaîne de `test()` et de `group()` en Dart, clé d’un jeu de données `#[DataProvider]` en PHP.

### 3.2 Scénarios partagés (`shared/scenarios/`)

- Un fichier JSON par scénario, rangé par domaine puis par famille (`sync/hlc/`…). Le format de chaque famille est décrit dans `shared/scenarios/README.md`. Un scénario de résolution donne l’état initial, les opérations par appareil avec leur ordre d’arrivée, l’état final attendu et les notifications d’écrasement attendues.
- Exécutés par PHPUnit **et** par `flutter test` : une même entrée doit produire le même résultat des deux côtés. Exception : les notifications d’écrasement attendues ne sont vérifiées que par PHPUnit, puisque seul le serveur les détecte. Les tests qui les jouent sont rangés à part, dans `server/tests/Shared/Scenario/` et `client/test/shared/scenario/` (`server.md` §13, `client.md` §9).
- Couvrent au minimum chaque ligne du tableau « Règles de résolution automatique » du cahier des charges, la synchronisation d’une fusion d’articles (modification du libellé conservé et suppression de l’autre, face à des modifications concurrentes) et les cas de notification. La détection et le cumul des doublons, exécutés uniquement en Dart, ont leurs propres tests côté client.
