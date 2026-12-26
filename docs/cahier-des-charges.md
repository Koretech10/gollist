# Gollist — Cahier des charges

Dec 18, 2026 · @Aurélien OUDART

## Contexte et objectifs

Gollist remplace OneNote pour gérer les listes de courses du foyer, avec une synchronisation quasi instantanée et sans conflit entre téléphones.

Aujourd’hui, les listes sont tenues dans OneNote. Quand deux personnes font les courses ensemble ou modifient la liste hors ligne, la synchronisation produit des conflits et des doublons de pages qu’il faut résoudre à la main.

Objectifs mesurables de la V1 :

- Un article coché sur un téléphone apparaît coché sur l’autre en moins de 2 secondes quand les deux sont connectés.
- La liste reste entièrement consultable et modifiable sans réseau, sur Android comme sur ordinateur, y compris au fond d’un supermarché.
- Aucune intervention manuelle n’est jamais demandée pour résoudre un conflit de synchronisation.
- Une seule base de code produit l’application Android et la PWA desktop.

À terme, Gollist pourra accueillir un répertoire de recettes et un menu de la semaine. Ces modules feront l’objet d’un cahier des charges séparé.

## Périmètre

La V1 couvre uniquement la liste de courses : listes, catégories, articles, modèles de liste, cochage partagé et usage hors ligne sur Android et sur ordinateur.

Exclus de la V1 :

- Répertoire de recettes et menu de la semaine, traités dans un cahier des charges séparé.
- Application iOS. La PWA vise les ordinateurs ; son usage sur téléphone n’est ni prévu ni testé.
- Autocomplétion de la saisie.
- Duplication de listes : les modèles couvrent le besoin de listes récurrentes.
- Gestion de plusieurs magasins : un autre magasin fait l’objet d’une liste à part.
- Traduction : l’interface est en français uniquement.
- Paiement et comparaison de prix.

## Utilisateurs et modèle d’accès

Une instance auto-hébergée sert un seul foyer : tous ses utilisateurs voient et modifient toutes les listes.

- **Administrateur** : installe l’instance, crée et désactive les comptes, gère les paramètres globaux. Il est aussi un utilisateur normal.
- **Utilisateur** : accès complet en lecture et écriture à toutes les listes, catégories, articles et modèles de l’instance.

Règles d’authentification :

- Pas d’inscription libre : les comptes sont créés par l’administrateur, ou via un lien d’invitation à usage unique.
- Connexion par identifiant et mot de passe ; la session reste ouverte sur Android et dans la PWA pour permettre l’usage hors ligne prolongé.
- Chaque modification enregistre son auteur, pour afficher « coché par Marie » et pour l’historique.
- Désactiver un compte le révoque immédiatement côté serveur : ses jetons sont invalidés, l’API refuse ses requêtes et ses abonnements Mercure sont coupés. Côté client, l’application tente d’effacer ses données locales au contact suivant avec le serveur ; ce n’est pas une garantie, car un appareil qui ne se reconnecte jamais conserve ses données.

## Exigences fonctionnelles V1

La V1 couvre les listes, leurs catégories, leurs articles et les modèles de liste ; une liste s’édite directement, comme un document dans un éditeur de texte.

| Réf. | Fonction | Priorité |
| --- | --- | --- |
| F01 | Créer, renommer, archiver et supprimer une liste | Indispensable |
| F02 | Créer une liste vide ou à partir d’un modèle | Indispensable |
| F03 | Créer, renommer, supprimer et réordonner les catégories d’une liste | Indispensable |
| F04 | Saisir et modifier les articles directement dans la liste : une ligne de texte libre par article, quantité comprise | Indispensable |
| F05 | Cocher et décocher un article ; il reste à sa place et s’affiche dans un style distinct | Indispensable |
| F06 | Déplacer un article dans sa catégorie ou vers une autre catégorie | Souhaitable |
| F07 | Créer et modifier des modèles de liste : catégories ordonnées et articles récurrents facultatifs | Indispensable |
| F08 | Prévenir un utilisateur quand une modification concurrente écrase la sienne | Indispensable |
| F09 | Retirer d’un geste tous les articles cochés d’une liste | Souhaitable |
| F10 | Indicateur de synchronisation visible (synchronisé, en attente, hors ligne) | Important |
| F11 | Signaler en direct qu’un autre utilisateur consulte la même liste | Souhaitable |
| F12 | Historique des modifications d’une liste (qui, quoi, quand) | Souhaitable |
| F13 | Annuler la dernière action (suppression, cochage, réécriture d’une ligne interprétée) | Important |
| F14 | Interpréter la ligne saisie pour normaliser et cumuler les quantités (ex. « 700g + 1kg carottes » devient « 1,7 kg carottes ») | Important |
| F15 | Proposer de fusionner deux articles qui désignent le même produit, en cumulant leurs quantités | Souhaitable |
| F16 | Aide intégrée expliquant le fonctionnement de l’application, consultable hors ligne | Important |
| F17 | Créer un modèle à partir d’une liste en un clic | Souhaitable |

### Édition façon éditeur de texte

Une liste s’affiche comme un document : une ligne par article, des titres de catégorie entre les blocs. Il n’y a ni formulaire, ni sélection de catégorie, ni bouton « Enregistrer » : chaque modification est enregistrée localement, puis synchronisée quand la ligne est validée ou après une courte pause de saisie. Un article n’est créé et synchronisé qu’une fois son libellé non vide.

| Geste | Effet |
| --- | --- |
| Toucher ou cliquer une ligne | Le libellé devient éditable sur place |
| Entrée en fin de ligne | Crée un article juste en dessous, dans la même catégorie, avec le curseur dessus |
| Entrée sur un titre de catégorie | Crée un article en tête de cette catégorie |
| Retour arrière sur une ligne vide | Supprime la ligne et place le curseur à la fin de la ligne précédente |
| Quitter une ligne restée vide | La ligne est supprimée automatiquement |
| Flèches haut et bas (desktop) | Passe d’une ligne à l’autre |
| Glisser la poignée d’une ligne | Déplace l’article, y compris vers une autre catégorie |
| Toucher la case à gauche de la ligne | Coche ou décoche l’article |

Une ligne « Nouvelle catégorie » en bas de la liste permet d’en ajouter une ; son titre s’édite comme une ligne d’article.

### Interprétation de la ligne saisie

Un article tient sur une seule ligne de texte libre, quantité comprise. Pour être interprétée, une ligne doit suivre la syntaxe ci-dessous ; une ligne qui ne la suit pas est conservée telle qu’elle a été tapée.

Syntaxe, où les crochets `[ ]` marquent une partie facultative et les points de suspension une répétition possible :

```
[quantité [+ quantité ...]] désignation
quantité = nombre [unité]
```

- `nombre` : entier ou décimal, avec virgule ou point (`2`, `1,5`, `0.5`). Plusieurs quantités de même famille s’additionnent avec `+` avant la désignation : `700 g + 1 kg carottes`.
- `unité` : une unité reconnue (g, kg, mL, cL, L) ou un contenant nommé (boîte, pack, bouteille…). Elle est facultative pour les articles comptés à l’unité (`6 oeufs`). L’espace entre le nombre et l’unité est facultatif (`700g`).
- `désignation` : tout le texte qui suit, précisions comprises (`1 L lait demi-écrémé`). Le terme « désignation » évite la confusion avec le champ `label`, qui contient la ligne entière.
- Une ligne sans quantité (`pain`) est valide et n’est pas interprétée.

Pluriels et accents :

- Les unités et contenants sont reconnus sans tenir compte de la casse, des accents ni du nombre : `boîte`, `boîtes`, `boite` et `BOITES` désignent le même contenant.
- En sortie, le contenant est écrit avec son orthographe de référence, accentuée, au singulier jusqu’à 1 et au pluriel à partir de 2 : `1 boîte + 1 boite thon` devient `2 boîtes thon`. Les symboles g, kg, mL, cL et L restent invariables.
- Seuls les contenants reconnus par la grammaire changent de nombre (boîte, boîtes) ; la désignation libre n’est jamais modifiée, et son accord comme ses accents restent ceux de la saisie (`6 + 6 oeuf` devient `12 oeuf`).

| Saisie | Résultat |
| --- | --- |
| `700g + 1kg carottes` | `1,7 kg carottes` |
| `1L + 50cl lait` | `1,5 L lait` |
| `6 + 6 oeufs` | `12 oeufs` |
| `2 boîtes + 1 boite thon` | `3 boîtes thon` |
| `2 boîtes + 500 g thon` | Inchangé : unités incompatibles |
| `carottes 500 g` | Inchangé : la syntaxe n’est pas respectée |
| `pain` | Inchangé : pas de quantité |

Règles :

- L’interprétation est rejouée à chaque validation d’une ligne, à la création comme à la modification d’un article existant. Exemple : `1,7 kg carottes` modifié en `1,7 kg + 300 g carottes` devient `2 kg carottes`. Elle s’applique au texte tel qu’il se trouve après la modification ; une ligne déjà normalisée et non modifiée reste identique, et rien n’est enregistré si l’interprétation ne change pas le texte.
- La détection de doublon pour la fusion (F15) est rejouée dans les mêmes conditions.
- Les conversions se font uniquement à l’intérieur d’une même famille : masses, volumes, ou même contenant.
- Format de sortie français : virgule décimale, espace avant l’unité, passage au kilo ou au litre à partir de 1 000 g ou 1 000 mL.
- Interprétation déterministe par une grammaire, sans IA ni service externe : elle fonctionne hors ligne et donne toujours le même résultat pour la même saisie.
- Exécutée uniquement sur l’appareil de l’auteur de la saisie ou de la modification. Une modification reçue d’un autre appareil n’est jamais réinterprétée ; le serveur n’interprète rien.
- Réversible : l’annulation de la dernière action (F13) restitue le texte tapé.

Tests : l’interprétation est couverte par des tests unitaires exhaustifs, écrits avec le code et non après. Chaque unité, chaque conversion, chaque format de saisie et chaque cas laissé inchangé a ses propres cas de test ; toute correction de bug ajoute d’abord le cas qui le reproduit. L’objectif est une couverture de 100 % des branches de la grammaire d’interprétation et de la normalisation des désignations.

### Fusion de deux articles

La liste propose de fusionner deux articles quand ils désignent le même produit ; elle ne fusionne jamais sans accord, y compris pour des doublons identiques créés hors ligne.

- **Détection** : à la validation d’une ligne, l’application cherche dans la même liste un article non coché dont la désignation, c’est-à-dire le texte qui suit les quantités, est identique une fois normalisée (casse, accents, espaces, pluriel simple en s ou x). Exemple : `500 g carottes` et `1 kg carottes`.
- **Proposition** : un bandeau discret sous la ligne propose « Fusionner avec 1 kg carottes ? ». Il ne bloque pas la saisie ; l’ignorer ou le refuser garde les deux articles.
- **Résultat** : les quantités sont cumulées selon les règles d’interprétation (`1,5 kg carottes`). Si les unités sont incompatibles, les deux quantités sont juxtaposées (`2 boîtes + 500 g thon`) et la ligne reste modifiable. L’article fusionné garde la catégorie et la position de l’article déjà présent.
- **Synchronisation** : une fusion se traduit par la modification du libellé de l’article conservé et la suppression de l’autre. Les règles de résolution et de notification s’appliquent normalement.
- **Réversible** : l’annulation de la dernière action (F13) rétablit les deux articles.
- **Tests** : la normalisation des désignations est couverte à 100 % des branches comme la grammaire ; la détection et le cumul font l’objet d’un jeu de tests de non-régression.

### Annulation

- L’annulation (F13) porte sur la dernière action locale de l’utilisateur courant, sur l’appareil où il se trouve. Elle n’annule jamais l’action d’un autre utilisateur ni celle faite sur un autre appareil.
- Une action pas encore envoyée est simplement retirée de la file d’opérations.
- Une action déjà synchronisée est annulée par une nouvelle opération qui rétablit l’état précédent, synchronisée comme les autres.
- Une action portant sur plusieurs éléments (fusion, retrait des articles cochés) s’annule en une seule fois.
- Si la cible n’existe plus, parce qu’elle a été supprimée par quelqu’un d’autre, l’annulation est impossible : un message l’indique et rien n’est modifié.

### Articles cochés

Un article coché reste à sa place dans sa catégorie : il n’est ni masqué ni déplacé. Il se reconnaît d’un coup d’œil à sa case cochée, son libellé barré et atténué, et aux initiales de la personne qui l’a coché. Le texte reste assez contrasté pour être relu.

### Modèles de liste

- Un modèle définit des catégories dans un ordre choisi et, facultativement, des articles récurrents dans chacune (ex. « Lait », « Pain »).
- Créer une liste depuis un modèle copie ses catégories et ses articles ; la liste devient ensuite indépendante du modèle.
- Un modèle s’édite avec le même éditeur qu’une liste, sans cases à cocher. L’interprétation des lignes (F14) et la proposition de fusion (F15) s’y appliquent comme dans une liste.
- Une liste peut être transformée en modèle en un clic (F17) : le nouveau modèle reprend ses catégories dans le même ordre et tous ses articles, cochés ou non, sans leur état coché. Il porte le nom de la liste, modifiable ensuite, et la liste d’origine reste inchangée. Une liste ne peut pas être dupliquée directement : pour la réutiliser, on en fait un modèle.

### Aide utilisateur

L’application explique son propre fonctionnement, sans documentation externe, en trois niveaux.

- **Aide intégrée** : une page accessible depuis le menu, consultable hors ligne car embarquée dans l’application. Elle couvre l’édition d’une liste, la syntaxe `[quantité] désignation` avec ses exemples, les articles cochés, les modèles, la fusion d’articles, l’indicateur de synchronisation et les notifications d’écrasement.
- **Découverte au premier lancement** : quelques écrans courts présentent l’édition et la syntaxe des lignes. Ils peuvent être passés et revus depuis l’aide.
- **Aide contextuelle discrète** : une ligne vide affiche un exemple de saisie en texte indicatif (« ex. 500 g carottes »), et un lien « ? » sur le bandeau de fusion ou sur une notification mène à la rubrique concernée. Aucune bulle ne s’ouvre sans action de l’utilisateur.

Le contenu de l’aide est rédigé en français, en Markdown, dans le dépôt de code.

### Précisions

- Les catégories sont propres à chaque liste, ce qui permet un ordre différent par liste, par exemple pour un autre magasin.
- Une liste a toujours au moins une catégorie. Une liste sans autre catégorie contient la catégorie par défaut « Sans catégorie ». Dès qu’elle contient au moins une autre catégorie, « Sans catégorie » n’y apparaît que si elle contient au moins un article. Supprimer une catégorie qui contient des articles les déplace dans « Sans catégorie », qui apparaît alors ; supprimer la dernière catégorie fait réapparaître « Sans catégorie ». Les mêmes règles s’appliquent aux modèles.
- Les mêmes fonctions sont disponibles dans la PWA et sur Android ; seule la disposition de l’écran change.

## Hors ligne et synchronisation

L’application Android et la PWA desktop sont « local-first » : chaque action est écrite d’abord dans une base locale, puis envoyée au serveur sous forme d’opération unitaire, ce qui supprime la quasi-totalité des conflits.

### Principe

1. L’utilisateur agit (ex. coche « Lait »). L’interface se met à jour immédiatement depuis la base locale, sans attendre le réseau.
2. L’action est enregistrée comme une opération : `{entityType: Item, entityId, field: isChecked, value: true, author, hlc, previousHlc}`, puis placée dans une file d’envoi.
3. Si l’appareil est connecté, la file est envoyée au serveur aussitôt. Sinon, elle attend le retour du réseau.
4. Le serveur applique l’opération, lui attribue un numéro de séquence et la diffuse aux autres appareils connectés via Mercure (Server-Sent Events).
5. À la reconnexion, l’appareil envoie sa file, puis récupère toutes les opérations reçues par le serveur depuis son dernier numéro de séquence connu.

Réconciliation avec le serveur : l’état local est l’état confirmé par le serveur, auquel s’ajoutent les opérations locales encore en attente. Quand une opération arrive du serveur, par Mercure ou par rattrapage, l’appareil l’applique à sa base locale, puis rejoue par-dessus ses opérations en attente. Si l’état confirmé contredit une valeur affichée de façon optimiste (la modification locale a perdu un conflit), la base locale prend la valeur du serveur et l’écrasement est enregistré pour la notification de son auteur.

### Pourquoi les conflits disparaissent

OneNote synchronise des pages entières : deux modifications de la même page entrent en conflit. Gollist synchronise des champs : deux personnes qui cochent deux articles différents modifient deux données distinctes, et les deux modifications s’appliquent sans se gêner. C’est le cas d’usage le plus fréquent.

### Règles de résolution automatique

| Situation | Résolution |
| --- | --- |
| Deux appareils modifient deux articles différents | Les deux modifications s’appliquent |
| Deux appareils modifient deux champs différents du même article (ex. libellé et cochage) | Les deux modifications s’appliquent |
| Deux appareils modifient le même champ du même article | La modification la plus récente gagne (horodatage hybride, résistant aux horloges mal réglées) ; l’auteur de la modification écrasée est notifié |
| Un appareil modifie un article qu’un autre a supprimé hors ligne | La suppression gagne ; la modification perdue apparaît dans l’historique et son auteur est notifié |
| Deux appareils ajoutent hors ligne le même article dans la même liste | Les deux articles sont conservés, même si leurs libellés sont identiques ; aucune fusion automatique |
| Un appareil ajoute ou déplace un article dans une catégorie qu’un autre a supprimée hors ligne | L’article est conservé et s’affiche dans « Sans catégorie » ; aucune notification |
| Réordonnancement concurrent des catégories | Ordre fractionnaire : chaque déplacement s’applique, sans permutation globale |

Aucune de ces situations n’affiche de boîte de dialogue ni ne demande d’arbitrage à l’utilisateur.

### Notifications d’écrasement

Un utilisateur est prévenu uniquement quand une modification concurrente annule une modification qu’il a faite ; toute autre modification s’affiche sans notification.

- **Concurrente** signifie faite sans avoir reçu sa modification (hors ligne, ou pendant la propagation). Corriger une quantité qu’un autre a saisie, après l’avoir vue, n’est pas un écrasement.
- **Cas notifiés** : sa valeur d’un champ remplacée par une valeur concurrente différente ; un article qu’il a modifié supprimé par une suppression concurrente. Deux personnes qui cochent le même article ne déclenchent rien.
- **Contenu** : l’article, le champ, l’ancienne et la nouvelle valeur, l’auteur. Exemple : « Ta modification “2 L lait” a été remplacée par “1 pack lait” (Marie) ».
- **Canal** : notification dans l’application, affichée à la synchronisation suivante et conservée jusqu’à lecture. Pas de notification système, ni sur Android ni dans le navigateur : les deux exigeraient un service tiers de notifications push.
- **Détection** : chaque opération transporte l’horodatage de la valeur qu’elle remplace. Si le serveur détient une valeur plus récente d’un autre auteur, il sait que les deux modifications sont concurrentes et crée la notification pour l’auteur perdant. Une suppression transporte le plus récent horodatage de l’entité connu de son auteur : chaque champ modifié plus récemment par un autre auteur notifie celui-ci. Une modification reçue après la suppression de son entité est refusée et notifiée à son auteur, sauf s’il est aussi l’auteur de la suppression.

### Exigences mesurables

- Délai de propagation entre deux appareils connectés : moins de 2 secondes en 4G, objectif inférieur à 500 ms en Wi-Fi.
- Durée hors ligne supportée : illimitée, avec une resynchronisation complète au-delà de 90 jours (voir ci-dessous) ; au moins 1 000 opérations en attente sans perte.
- Une opération est idempotente : renvoyée deux fois après une coupure, elle ne produit qu’un seul effet. Cette garantie repose sur l’unicité de Operation.id (ULID généré par l’appareil), imposée côté serveur par une contrainte d’unicité en base : une opération déjà enregistrée est reconnue et confirmée sans être réappliquée.
- La reconnexion est détectée automatiquement, sans action de l’utilisateur ; la file est envoyée au retour du réseau et à l’ouverture de l’application.

### Longue absence et resynchronisation

Le serveur conserve le journal d’opérations et les pierres tombales pendant 90 jours. L’usage hors ligne reste illimité, au prix d’une resynchronisation complète après une absence plus longue.

- À la reconnexion, un appareil dont le dernier numéro de séquence connu est antérieur au début du journal conservé reçoit un code de resynchronisation complète.
- Il télécharge alors un instantané de l’état actuel et remplace entièrement son état local.
- Ses opérations locales non envoyées sont ensuite rejouées sur cet état. Celles qui ne peuvent plus s’appliquer, parce qu’elles visent une entité supprimée entre-temps, sont abandonnées et signalées à l’utilisateur.
- Une modification ne crée jamais d’entité : une entité supprimée ne peut donc pas réapparaître, même après la purge de sa pierre tombale.

### PWA desktop

Sur ordinateur, Gollist est une application web progressive (PWA) : on l’ouvre depuis une URL de l’instance, sans rien installer, et elle fonctionne hors ligne exactement comme l’application Android.

- La base locale et la file d’opérations sont stockées dans le navigateur.
- Un service worker garde l’application en cache : elle s’ouvre même sans réseau.
- Taille : objectif de moins de 5 Mo compressés transférés au premier chargement, moteur Flutter et SQLite WebAssembly compris, mesuré sur le build de production à chaque version. Si SQLite WebAssembly fait dépasser ce seuil, son module est chargé en parallèle de l’affichage de l’interface, et le dépassement est documenté avec la taille mesurée et sa cause.
- Cache : les fichiers de l’application portent une empreinte de leur contenu dans leur nom et sont mis en cache durablement ; la page d’entrée et le service worker ne le sont jamais, pour qu’une nouvelle version soit détectée. Une nouvelle version se télécharge en arrière-plan et s’active au lancement suivant, jamais pendant une saisie ; l’ancien cache est alors supprimé.
- Elle peut, si on le souhaite, être installée depuis Chrome ou Edge dans une fenêtre dédiée, sans droits administrateur.
- Au premier lancement, elle demande au navigateur un stockage persistant, pour éviter qu’il efface les données locales faute de place. Si le navigateur refuse, l’application le signale.
- Si le stockage local est malgré tout effacé, l’application se resynchronise entièrement depuis le serveur. Seules les modifications pas encore envoyées sont perdues.

## Exigences non fonctionnelles

L’application doit être rapide en magasin, simple à héberger chez soi et sans fuite de données hors de l’instance.

| Domaine | Exigence |
| --- | --- |
| Plateformes | Android 10 et versions ultérieures ; navigateurs desktop récents (Chrome, Firefox, Edge, Safari) |
| Rendu Android | Application compilée en code natif, sans WebView (exclut Cordova et Capacitor) |
| Performance | Ouverture d’une liste de 200 articles en moins de 1 s ; cochage visible en moins de 100 ms |
| Ergonomie mobile | Utilisable à une main ; zones tactiles d’au moins 48 dp ; mode sombre |
| Langue | Interface en français uniquement |
| Hébergement | Déploiement par Docker Compose sur un serveur personnel ; un seul fichier de configuration |
| Ressources serveur | Fonctionne sur 1 vCPU et 1 Go de RAM pour un foyer de 2 à 6 personnes |
| Sécurité | HTTPS obligatoire (proxy inverse) ; mots de passe hachés avec Argon2 ou bcrypt ; jetons de session révocables ; flux Mercure privés, accessibles uniquement avec un jeton d’abonnement émis par l’API |
| Confidentialité | Aucun service tiers ni télémétrie ; toutes les données restent sur l’instance |
| Sauvegarde | Export complet de la base en une commande ; procédure de restauration documentée |
| Distribution | Android : APK signé téléchargeable depuis l’instance, publication sur un store non requise ; ordinateur : PWA servie par l’instance, sans installation |
| Maintenabilité | Tests automatisés sur le moteur de synchronisation, y compris des scénarios hors ligne simulés ; 100 % des branches couvertes pour la grammaire d’interprétation et la normalisation des désignations ; jeux de tests de non-régression pour la fusion d’articles et la résolution des conflits, avec des cas JSON partagés entre Dart et PHP |

## Architecture et choix techniques

Choix retenus : Flutter pour Android et la PWA desktop, SQLite en local sur les deux, et un serveur Symfony auto-hébergé sous Docker qui ordonne les opérations et les diffuse via Mercure.

*Diagram: Chaque appareil envoie des opérations, le serveur les ordonne et les diffuse (architecture · 2 clients, 1 serveur auto-hébergé)*

Les deux clients partagent le même code et le même fonctionnement : base locale, file d’opérations et synchronisation.

### Client : Flutter

Flutter produit une application Android compilée en natif, sans WebView, et une PWA avec le même code et le même rendu.

- Base locale : SQLite via drift, sur Android et dans le navigateur (version WebAssembly de SQLite, stockage persistant du navigateur).
- PWA : Flutter web avec service worker ; elle fonctionne hors ligne et peut être installée depuis le navigateur sans droits administrateur.
- Temps réel : abonnement au hub Mercure en Server-Sent Events.
- Interprétation des lignes saisies : grammaire en Dart, exécutée sur l’appareil, sans équivalent côté serveur.

### Serveur : Symfony

Le serveur est écrit en PHP avec Symfony. Écrire une opération passe par une requête HTTP ; recevoir celles des autres passe par un flux Mercure, nativement pris en charge par Symfony.

| Composant | Choix | Rôle |
| --- | --- | --- |
| API | API Platform (Symfony) | Réception des lots d’opérations, authentification, rattrapage depuis un numéro de séquence |
| Temps réel | Hub Mercure (Server-Sent Events) | Diffusion des opérations et des notifications aux clients connectés |
| Moteur de synchronisation | Service maison | Ordonnancement, résolution des conflits, détection des écrasements |
| Persistance | Doctrine ORM et PostgreSQL | Données et journal d’opérations |
| Déploiement | Docker Compose | Serveur PHP, PostgreSQL, hub Mercure, proxy inverse HTTPS qui sert aussi les fichiers de la PWA et l’APK |

Point de vigilance : les règles de résolution des conflits existent en Dart (affichage immédiat sur le client) et en PHP (le serveur fait foi). Un jeu de scénarios commun, décrit en fichiers JSON d’entrées et de résultats attendus, est exécuté par les tests des deux côtés pour garantir qu’ils restent identiques.

## Modèle de données

Une instance correspond à un foyer : aucune entité « foyer » n’est nécessaire, et toutes les entités synchronisées portent les champs utiles à la synchronisation.

| Entité | Champs principaux | Rôle |
| --- | --- | --- |
| `User` | `id`, `name`, `username`, `passwordHash`, `role`, `isActive` | Compte d’accès |
| `ShoppingList` | `id`, `name`, `isArchived`, `position` | Une liste de courses |
| `Category` | `id`, `shoppingList`, `name`, `position` (fractionnaire), `isDefault` (vrai pour « Sans catégorie ») | Regroupement propre à une liste |
| `Item` | `id`, `shoppingList`, `category`, `label` (texte libre, quantité comprise), `isChecked`, `checkedBy`, `checkedAt`, `updatedBy`, `position` | Une ligne de la liste |
| `ListTemplate` | `id`, `name` | Point de départ d’une nouvelle liste |
| `TemplateCategory` | `id`, `listTemplate`, `name`, `position`, `isDefault` | Catégorie copiée à la création d’une liste |
| `TemplateItem` | `id`, `templateCategory`, `label`, `position` | Article récurrent copié à la création d’une liste |
| `Operation` | `id`, `actionId`, `deviceId`, `author`, `kind`, `entityType`, `entityId`, `field`, `value`, `hlc`, `previousHlc`, `serverSequence` | Journal de synchronisation |
| `Notification` | `id`, `recipient`, `overwrittenOperation`, `winningOperation`, `isRead` | Avertissement d’écrasement |

Conventions : entités en PascalCase et champs en camelCase, comme le veut Doctrine ; tables et colonnes en snake\_case en base. L’entité liste s’appelle `ShoppingList` car `list` est un mot réservé en PHP.

Champs communs à toutes les entités synchronisées (ShoppingList, Category, Item, ListTemplate, TemplateCategory, TemplateItem), non répétés dans le tableau ; le champ position, lui, figure dans le tableau pour chaque entité ordonnée :

- `id` : identifiant unique généré sur l’appareil (ULID), pour créer des données hors ligne sans attendre le serveur.
- `hlc` par champ : horodatage hybride de dernière modification, pour appliquer la règle « le plus récent gagne » et détecter les écrasements.
- `deletedAt` : marqueur de suppression (pierre tombale) au lieu d’une suppression physique, pour propager les suppressions aux appareils hors ligne. Les pierres tombales sont purgées après 90 jours.

Format des champs de `Operation` :

- `kind` : le genre de l’opération, `create` (création), `update` (modification d’un champ) ou `delete` (suppression). Le serveur ne le déduit jamais de la forme de `field` ou de `value`.
- `field` : le champ modifié, pour une modification seulement ; vide pour une création et une suppression.
- `value` : la nouvelle valeur du champ, encodée en JSON (texte, booléen, nombre ou `null`). Une création porte l’objet complet, une suppression une valeur vide.
- `hlc` et `previousHlc` : chaînes de taille fixe `horodatage-compteur-appareil` (millisecondes sur 13 chiffres, compteur sur 4 chiffres, identifiant d’appareil), de sorte que l’ordre alphabétique soit l’ordre chronologique et que deux horodatages ne soient jamais égaux. `previousHlc` est l’horodatage de la valeur remplacée, vide pour une création. Pour une suppression, c’est le plus récent horodatage de l’entité que connaissait son auteur : un champ modifié depuis par un autre auteur l’a été sans qu’il le sache.
- `actionId` : identifiant commun aux opérations produites par une même action de l’utilisateur (fusion, retrait des articles cochés, suppression d’une catégorie), pour pouvoir l’annuler en une seule fois.

`updatedBy` et `checkedAt` permettent d’afficher l’auteur de la dernière modification et l’heure du cochage. L’historique complet (F12) s’appuie sur le journal d’opérations ; il couvre donc les 90 derniers jours.

## Méthode de développement

Le code est généré à 99 % par une IA et relu par un humain : chaque commit doit donc pouvoir être relu, compris et annulé isolément.

### Langues

- Code (classes, méthodes, variables, schéma de base) : anglais.
- Commentaires : français.
- Messages de commit : français.

### Règles de commit

- Un commit correspond à un seul changement logique.
- Les changements de comportement et les refactorisations ou reformatages vont dans des commits distincts. Aucune modification de code voisin « au passage » dans un commit fonctionnel.
- Le code compile, l’analyse statique passe et les tests réussissent à chaque commit, pas seulement en fin de série.
- Les messages suivent la convention Conventional Commits, avec les types en anglais et la description en français. Le corps explique le pourquoi du changement, pas seulement le quoi.

Exemples :

```
feat(sync): détecte l'écrasement d'un champ par une opération concurrente
fix(editor): conserve le curseur après la suppression d'une ligne vide
refactor(sync): extrait le calcul de l'horodatage hybride
```

### Revue et outillage

- Aucun code n’arrive sur la branche principale sans relecture humaine.
- Analyse statique obligatoire : PHPStan et PHP-CS-Fixer côté Symfony, `dart analyze` avec `flutter_lints` côté Flutter.
- Ces règles sont reprises dans le fichier d’instructions lu par l’agent à chaque session (`CLAUDE.md` ou `AGENTS.md` à la racine du dépôt), avec les commandes à lancer avant chaque commit.

Toute modification de l’interprétation des lignes ou de la fusion d’articles arrive dans le même commit que les cas de test qui la couvrent ; un commit qui fait baisser la couverture de la grammaire ou de la normalisation est refusé en revue.

Une fois l’aide intégrée créée, toute modification d’un comportement visible par l’utilisateur la met à jour dans le même commit. L’aide est rédigée en une fois, pour toutes les fonctions déjà livrées, à l’avant-dernière étape de la V1 (voir le plan de développement).

## Feuille de route

Le projet avance en deux étapes : un prototype qui valide la synchronisation, puis la V1 complète.

1. **Prototype de synchronisation** : une liste, l’éditeur, le cochage, deux appareils Android et le serveur Symfony. Critère de passage : tous les scénarios hors ligne de la section synchronisation passent sans perte, et chaque écrasement produit la bonne notification.
2. **V1 liste de courses** : fonctions F01 à F05, F07, F08, F10, F13, F14 et F16 (F06, F09, F11, F12, F15 et F17 selon le temps disponible), modèles de liste, PWA desktop, comptes et invitations, déploiement Docker, APK signé.

Recettes et menus ne sont pas planifiés ici ; ils feront l’objet d’un cahier des charges séparé, rédigé au fil de l’avancement de la V1.
