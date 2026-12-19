---
name: regroup-commits
description: Regroupe les commits non poussés d’une branche quand ils contiennent des allers-retours (un commit qui en défait ou en corrige un autre, un fichier déplacé deux fois, une règle réécrite). À utiliser quand l’utilisateur demande de regrouper les commits, et avant de demander l’accord pour pousser une branche (CLAUDE.md §4.4).
---

# Regrouper les commits d’une branche

Rien n’est réécrit sans l’accord de l’utilisateur, et jamais un commit déjà poussé.

## 1. Relire

- Branche courante : jamais `main`.
- Commits concernés :
  - branche déjà poussée : seulement `git log --oneline @{u}..HEAD`. Les commits poussés restent tels quels, même si un commit plus récent les corrige : le signaler ;
  - branche jamais poussée : `git log --oneline main..HEAD`.
- Arbre de travail propre (`git status --porcelain` vide) ; sinon, s’arrêter et le signaler.
- Pour chaque commit, `git show --stat`, puis le diff utile. Repérer les allers-retours :
  - un commit qui défait ou corrige un commit de la branche ;
  - un fichier déplacé ou renommé deux fois ;
  - une règle des normes écrite puis réécrite ;
  - deux commits qui forment un seul changement logique.
- Aucun aller-retour : le dire, et ne rien proposer.

## 2. Proposer

Présenter la liste des commits cibles, dans leur ordre :

| # | Message cible (CLAUDE.md §4.2) | Commits repris |
|---|---|---|
| 1 | `docs: …` | `abc1234`, `def5678` |

Règles d’ordre :

- les règles générales (normes, documentation des règles) avant le code qui les applique ;
- un utilitaire avant le code qui s’en sert ;
- un fichier, un dossier ou une classe n’est cité dans la documentation qu’à partir du commit qui le crée ;
- chaque commit compile et passe les vérifications seul.

Donner le corps de chaque message réécrit quand il réunit plusieurs commits. Puis **attendre l’accord**.

## 3. Reconstruire, après accord

- Sauvegarde de l’état actuel : `git branch backup/<branche>`. Si elle existe déjà, le dire, puis la déplacer sur l’état actuel (`git branch -f backup/<branche>`) : c’est l’état à reproduire.
- Écrire chaque message dans un fichier du dossier temporaire de la session, puis commiter avec `git commit -F <fichier>`. Jamais de *heredoc* suivi de `&& \` dans la même commande : la suite du message y deviendrait une commande.
- Repartir de la base : `git reset --hard <base>`, où la base est `main`, ou `@{u}` pour une branche déjà poussée. Pas de `git rebase -i`.
- Pour chaque commit cible, reprendre l’état des fichiers voulu à ce moment :
  - fichier dans son état final : `git checkout backup/<branche> -- <chemins>` ;
  - fichier dans un état intermédiaire : `git checkout <commit-source> -- <chemin>`, depuis l’ancien commit qui a cet état ;
  - une partie seulement des changements d’un fichier : `git diff <avant> <après> -- <chemin> | git apply --index`, ou une réécriture ciblée, vérifiée par `git diff --cached` ;
  - dernier commit : `git checkout backup/<branche> -- .` puis `git add -A`, pour reprendre aussi les suppressions.
- Commiter sans `--no-verify` : le hook pre-commit vérifie le format et l’analyse statique de chaque commit. Lancer aussi `make check` sur chaque commit reconstruit qui touche `server/`, `client/` ou `shared/`, car le hook ne joue pas les tests et chaque commit doit les passer seul (CLAUDE.md §4.1). En cas d’échec, revoir le découpage plutôt que contourner une vérification.

## 4. Vérifier et rendre compte

- `git diff --quiet backup/<branche> HEAD` : l’état final doit être identique à la sauvegarde. Sinon, le dire et repartir de la sauvegarde.
- Afficher `git log --oneline <base>..HEAD`.
- Dire ce que reprend chaque commit, quelles vérifications sont passées sur chacun (hook pre-commit, `make check`), et que la sauvegarde sera supprimée une fois la PR fusionnée (CLAUDE.md §4.4).
- Ne pas pousser : un push demande son propre accord.
