# Gollist

Gollist est une application de listes de courses auto-hébergée, pensée pour un foyer. Elle fonctionne sans réseau et se synchronise en temps réel entre les téléphones et les ordinateurs, sans jamais demander de résoudre un conflit.

> **État du projet :** en cours de construction, rien n’est encore utilisable. Le développement suit le [plan de développement](docs/plan-de-developpement.md), lot par lot.

## Pourquoi

Gollist remplace une liste de courses partagée dans OneNote. Quand deux personnes font les courses ensemble ou modifient la liste hors ligne, OneNote produit des conflits et des pages en double qu’il faut démêler à la main. Gollist vise l’inverse :

- un article coché sur un téléphone apparaît coché sur l’autre en moins de 2 secondes ;
- la liste reste consultable et modifiable sans réseau, y compris au fond d’un supermarché ;
- aucun conflit de synchronisation ne demande d’intervention ;
- toutes les données restent sur votre serveur : aucun service tiers, aucune télémétrie.

## Fonctions prévues pour la V1

- Plusieurs listes, organisées en catégories, à créer vides ou à partir d’un modèle.
- Édition directe, comme dans un éditeur de texte : une ligne par article, quantité comprise.
- Interprétation des quantités : « 700g + 1kg carottes » devient « 1,7 kg carottes ».
- Articles cochés qui restent à leur place, partagés en direct entre les membres du foyer.
- Annulation de la dernière action, indicateur de synchronisation, et avertissement quand une modification concurrente écrase la vôtre.
- Aide intégrée, consultable hors ligne.

Le détail des fonctions (F01 à F17) est dans le [cahier des charges](docs/cahier-des-charges.md).

## Plateformes

- **Android 10 et versions ultérieures** : application native, distribuée sous forme d’APK téléchargeable depuis votre instance.
- **Ordinateur** : application web installable (PWA), servie par votre instance, utilisable hors ligne dans les navigateurs récents.

L’interface est en français uniquement. iOS n’est pas prévu.

## Architecture

- **Client** (`client/`) : Flutter, une seule base de code pour Android et la PWA, avec une base SQLite locale (drift).
- **Serveur** (`server/`) : Symfony, API Platform, Doctrine et PostgreSQL, hub Mercure pour le temps réel, le tout déployé par Docker Compose sur un petit serveur personnel (1 vCPU, 1 Go de RAM).
- **Synchronisation** : chaque appareil modifie d’abord sa base locale, puis envoie des opérations unitaires que le serveur ordonne et redistribue. Les conflits se résolvent automatiquement : la modification la plus récente gagne.

## Développement

Le code est écrit en grande partie par une IA et relu par un humain. Les règles de travail sont dans [`CLAUDE.md`](CLAUDE.md), les normes de codage dans [`docs/normes/`](docs/normes/). L’installation du poste de développement est décrite dans [`docs/installation-poste-dev.md`](docs/installation-poste-dev.md). L’arborescence du client Flutter est présentée, avec ses équivalents Symfony, dans [`docs/arborescence-client.md`](docs/arborescence-client.md). Une fois le poste prêt, `make up` démarre le serveur sur `https://localhost`, et `make help` liste les autres commandes.

Le projet n’accepte pas de contributions extérieures pour le moment.

## Licence

Gollist est un logiciel libre, distribué sous la licence [GNU Affero General Public License v3.0](LICENSE). Si vous mettez à disposition d’autres personnes une version modifiée, en l’hébergeant comme en la distribuant, vous devez aussi leur en fournir le code source.
