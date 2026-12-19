---
name: check-docs-consistency
description: Vérifie que la documentation du dépôt (CLAUDE.md, normes, arborescence, plan, README des scénarios, skills) est cohérente avec elle-même et avec le code. À utiliser quand l’utilisateur demande si les docs sont cohérents, et avant de pousser une branche qui modifie une règle, une norme ou l’organisation du dépôt.
---

# Vérifier la cohérence de la documentation

Le but est de trouver les écarts, pas de les corriger : la vérification se termine par un bilan, et rien n’est modifié sans l’accord de l’utilisateur.

## 1. Délimiter

Documents vérifiés :

- `CLAUDE.md`, `server/CLAUDE.md`, `client/CLAUDE.md` ;
- `docs/normes/commun.md`, `server.md`, `client.md` ;
- `docs/arborescence-client.md`, `docs/plan-de-developpement.md`, `docs/installation-poste-dev.md` ;
- `shared/scenarios/README.md` ;
- `.claude/skills/*/SKILL.md` ;
- `docs/equivalences-dart-php.md` : un aide-mémoire pour l’utilisateur, que ni `CLAUDE.md` ni les normes ne citent. Il ne doit pas contredire les normes.

`docs/cahier-des-charges.md` fait foi (`CLAUDE.md`, en tête) : un document qui le contredit est en écart, jamais l’inverse.

Point de départ, du plus précis au plus large :

- les changements de la branche : `git diff --stat main...HEAD`, puis le diff des documents et du code touchés ;
- les derniers changements de `main` : `git log --oneline -20 main` ;
- sur demande, tout le dépôt.

## 2. Suivre chaque règle changée

Pour chaque règle, nom ou dossier qui a changé :

- noter l’ancien et le nouveau terme (nom de dossier, de classe, de type, de commande, valeur) ;
- chercher l’ancien terme dans tous les documents : `grep -rnE "<ancien terme>" CLAUDE.md server/CLAUDE.md client/CLAUDE.md docs shared/scenarios/README.md .claude/skills` ;
- relire chaque passage qui traite du même sujet : il doit dire la même chose, avec le même vocabulaire (`commun.md` §1.2).

Une règle se répète souvent : la même règle peut figurer dans `server.md` et `client.md` (règles en miroir), dans `CLAUDE.md` et un skill, dans les normes et `arborescence-client.md`, ou dans une ligne du plan.

## 3. Confronter les documents au dépôt

- **Chemins cités** : chaque fichier ou dossier cité entre accents graves existe, sauf s’il est présenté comme une cible ou comme à venir (l’arborescence de `CLAUDE.md` §2 décrit la cible, `client.md` §3 l’organisation prévue de `lib/`).
- **Arborescences** : celles de `CLAUDE.md` §2 et `docs/arborescence-client.md` montrent les dossiers principaux qui existent (`ls`, `find -maxdepth`).
- **Commandes** : chaque cible `make` citée existe dans le `Makefile` (`make help`), et ce qu’en disent `CLAUDE.md` §3 et les autres documents correspond à ce qu’elle fait, hooks compris (`.githooks/`).
- **Exemples** : les noms de classes, de méthodes et de fichiers donnés en exemple correspondent au code actuel.
- **Plan** : une ligne `✅ Faite` décrit ce qui est réellement livré ; une ligne `À faire` ne décrit rien qui existe déjà.
- **Renvois** : un renvoi `§N` ou `fichier.md §N` pointe vers la section qui traite bien du sujet (`grep -n "^## " <fichier>`).
- **Règles en miroir** : une règle commune au serveur et au client dit la même chose des deux côtés, aux différences de langage près.

## 4. Rendre compte

- Commencer par ce qui est cohérent, en une liste courte des points vérifiés.
- Puis chaque écart : le fichier et la ligne en lien, ce qu’il dit, ce qui le contredit (document, code ou commit d’origine) et la correction proposée.
- Distinguer un écart d’une simple imprécision (mot ambigu, exemple incomplet).
- Proposer où corriger : sur la branche de la PR si l’écart naît de son travail, sinon dans une PR à part, partie de `main`.
