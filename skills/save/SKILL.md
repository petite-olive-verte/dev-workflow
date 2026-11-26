---
name: save
description: Enregistrer la session pour la reprendre plus tard dans une session neuve. Écrit une fiche de reprise et la mémoire, arrête ce que la session a lancé, sans rien commiter.
disable-model-invocation: true
---

# Enregistrer la session

Le développeur arrête ici et reprendra dans une session neuve, qui n'aura ni ce transcript ni le scratchpad. Ce skill produit une **fiche de reprise** : le seul document dont cette session aura besoin pour repartir sans rien redemander.

Rien ne se commite, ne se pousse ni ne se merge ici : le travail non commité reste dans son worktree, et une copie part dans la sauvegarde.

## 1. Nommer la reprise

Le nom est le **slug** du travail en cours : `<N>-<slug>` pour une issue, le slug de l'epic pour une epic (`paiement-en-ligne`), sinon trois ou quatre mots en kebab-case.

Le dossier de sauvegarde est `.claude/sauvegardes/<slug>/` à la racine du **checkout principal** (`dirname "$(git rev-parse --path-format=absolute --git-common-dir)"`), le même depuis tous les worktrees. Vérifier qu'il est ignoré : `git check-ignore -q .claude/sauvegardes/<slug>/REPRISE.md`. Sinon, ou hors d'un dépôt git, prendre `~/.claude/sauvegardes/<slug>/`.

Si `REPRISE.md` existe déjà dans ce dossier, le lire en entier : on le met à jour, on ne repart pas de zéro.

Fini quand le chemin de la fiche est fixé et que son ancienne version, s'il y en a une, est lue.

## 2. Arrêter ce que la session a lancé

Les tâches de fond de la session, ses serveurs (Metro, Vite, une API e2e démarrée pour un test), ses `Monitor` et ses boucles planifiées. Seulement ce que **cette session** a démarré : une pile, un simulateur ou un processus d'une autre session reste debout, et la fiche le nomme.

Fini quand chaque processus démarré par la session est arrêté ou noté dans la fiche, avec la raison pour laquelle il tourne encore.

## 3. Relever l'état réel

L'état se lit dans les commandes, pas dans la mémoire de la conversation. Pour chaque dépôt et chaque worktree touchés par la session :

- chemin, branche, `HEAD`, `git status --short`, commits non poussés (`git log @{u}..`) ;
- les PR ouvertes de ces branches (`gh pr list --head <branche>`), et les PR mergées pendant la session ;
- les tags poussés pendant la session ;
- pour chaque issue en cours, sa colonne sur le board si le repo en a un.

**Le travail non commité** part dans la sauvegarde, sans toucher à l'index ni au stash : `git diff HEAD > <dossier>/<branche>.patch`, plus une copie des fichiers non suivis (`git ls-files --others --exclude-standard`) sous `<dossier>/non-suivis/`. Jamais de secret dans la sauvegarde : un `.env` ou une clé se nomme dans la fiche, il ne se copie pas.

Le **transcript** de la session est le `.jsonl` le plus récent de `~/.claude/projects/<dossier de lancement encodé>/` : son chemin va dans la fiche, pour les détails qu'elle ne porte pas.

Fini quand chaque worktree touché a sa ligne d'état tirée d'une commande lancée dans cette étape, et que chaque diff non commité a sa copie.

## 4. Écrire la fiche

`REPRISE.md`, en français, pour un agent qui n'a jamais vu la session :

```markdown
# Reprise : <titre>

Mise à jour le <AAAA-MM-JJ>. Transcript : <chemin du .jsonl>.

## Objectif
<ce que le développeur veut obtenir, l'échéance, les issues et l'epic>

## Décisions prises
- <AAAA-MM-JJ> : <décision>, <par qui>, <pourquoi en une ligne>

## État
| Dépôt / worktree | Branche | HEAD | Non commité | PR |
|---|---|---|---|---|

## Fait et prouvé
- <résultat> : <commande qui le prouve, sortie, code de sortie>

## En attente
- Développeur : <ce qu'il doit faire hors du dépôt, avec les liens>
- Agent : <ce qui attend un accord, et lequel>

## Prochaine étape
<la première action de la session suivante, avec sa commande exacte>

## Pièges
- <ce qui a coûté du temps, et comment l'éviter>
```

Chaque ligne d'« État » et de « Fait et prouvé » vient de l'étape 3 ou d'une preuve citée pendant la session. Un accord donné pendant la session ne vaut pas pour la suivante : « En attente » nomme ce qui demandera un nouvel accord (commit, push, merge).

Fini quand un agent qui n'a que cette fiche peut faire la prochaine étape sans rien redemander : chaque attente a un responsable, chaque état sa source.

## 5. Mettre la mémoire à jour

Dans la mémoire persistante de la session, si elle existe : le fichier `project` du travail en cours, créé ou mis à jour, renvoie à la fiche par son chemin absolu, et sa ligne dans `MEMORY.md` dit où on en est en une phrase. Les corrections et les préférences données par le développeur pendant la session, qui valent au-delà de ce travail, deviennent des mémoires `feedback` si elles n'en ont pas déjà une.

Fini quand `MEMORY.md` mène à la fiche en une ligne.

## 6. Rendre la main

Un message court au développeur :

- le chemin absolu de la fiche et du dossier de sauvegarde ;
- l'état en trois lignes au plus, ce qui l'attend lui, et la prochaine étape ;
- la phrase à taper pour reprendre : `reprends <slug> : lis <chemin de REPRISE.md>`.
