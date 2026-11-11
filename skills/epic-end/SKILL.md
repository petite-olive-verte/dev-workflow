---
name: epic-end
description: Finir une epic : balayer les cartes, présenter le récap et la procédure de test, rédiger la recette en commentaire de l'issue de l'epic, ouvrir la PR epic vers la branche par défaut. À utiliser avant de présenter ou d'ouvrir la PR d'epic, et à la reprise d'une epic.
---

# Fin d'epic

La recette est toujours faite par le développeur. Les tests de l'agent ne la remplacent pas, et l'agent ne coche aucune case à sa place. Seule exception, l'agent testeur D3 : il coche les cases qu'il a réellement jouées, chacune avec sa preuve et la marque « (agent) » ; le développeur finit les autres et relit les coches de l'agent.

## 0. Balayer les cartes

`"${CLAUDE_SKILL_DIR}/scripts/epic-sweep.sh" <slug>` (le slug du label `epic:<slug>`), lancé depuis le repo. Une requête pour toutes les issues, jamais `gh project item-list`. Le script sort en 1 si une carte contredit sa PR. On corrige, puis on relance jusqu'à 0. Même balayage à la reprise d'une epic.

## 1. Mutation de l'epic

Une fois, avant la PR d'epic, pour chaque app touchée, sur le diff de la feature branch contre la branche par défaut. Les tests qui tuent un survivant se commitent sur la feature branch.

## 2. Récap, procédure de test, résultats

- **Récap** : pour chaque issue, sa PR mergée (numéro, ce qui change) ou « non livrée » et pourquoi ; ce qui est reporté (issue créée) ; les écarts à la maquette, à l'issue, aux ADR.
- **Critère de fin** : celui de chaque issue, cité avec la preuve qui le tient. S'il n'est pas atteint, on le dit au développeur, qui choisit : retirer le `Closes` de la PR d'epic, ou ouvrir d'abord l'issue de suite. Une PR d'epic ne ferme pas en silence une issue dont le critère tombe.
- **Gestes faits à la main** : chaque changement fait à la main pendant l'epic, sur une machine ou dans un réglage du dépôt (variable, ruleset, secret), avec l'étape commitée qui le refait. Ce qui ne vit que dans un scratchpad est « non livré ».
- **Procédure de test locale**, exécutable pas à pas : prérequis, commande de fixtures de l'epic (local et dev), comptes de seed sans mot de passe, un parcours par fonctionnalité, un cas de refus, le non vérifié à la main.
- **Résultats relus**, jamais cités de mémoire : run complet de chaque app, mutation, CI de la PR d'epic.

## 3. Les commentaires dans l'issue de l'epic

- **« Fin d'epic »** : le récap et la procédure, mis à jour au fil des correctifs. La PR d'epic reprend le même contenu et renvoie vers l'issue.
- **« Recette »** : un titre par parcours (avec les numéros d'issues), une case `- [ ]` par constat numérotée (A1, A2…), ce qui doit être vrai après « Attendu » ; la branche, les adresses, les comptes, les données de départ, les refus, le non vérifié. Mise à jour dans le même commentaire quand une issue s'ajoute. Une case qui change un état valable pour tout le dépôt (variable, ruleset, secret) dit son effet sur les autres branches une fois l'epic mergée, et préfère un essai limité (une branche, un label).

## 4. Apprendre de l'epic : reflect, puis correct

Après le récap, avant la PR d'epic. Les erreurs de l'epic deviennent des mécanismes, pas des phrases de plus dans `CLAUDE.md`. Les deux skills sont ceux de pstack ; ils ne se lancent qu'à la main (`disable-model-invocation`), et ils modifient des skills ou du code : c'est le développeur qui les lance. **On s'arrête** et on lui donne, l'une après l'autre, les deux lignes à taper :

1. `/pstack:reflect` suivi de : « Backlog : en issues GitHub, dans le dépôt du plugin dev-workflow pour ce qui touche le workflow, dans ce repo pour ce qui lui est propre ; jamais dans un autre tracker. Aucune modification de skill sans mon accord. »
2. `/pstack:correct` suivi de : « Rapport seul : classe les erreurs répétées avec leurs preuves et le niveau d'encodage proposé ; n'applique rien, ne commite rien. » (S'il tente un commit, la confirmation du plugin le montre : la réponse est non.)

Le rapport de `correct` se traite comme une issue de diagnostic : le développeur choisit les classes à encoder, son choix est écrit dans l'issue de l'epic, et chaque classe retenue devient une issue (dépôt du plugin si le mécanisme est générique, ce repo sinon), encodée ensuite par le cycle normal. La règle en prose qu'un mécanisme remplace sort de `CLAUDE.md` dans l'issue du mécanisme, pas avant.

Le commentaire « Fin d'epic » dit ce que les deux skills ont produit (numéros d'issues), ou `skip: reflect/correct — <raison>`.

## 5. Le merge

Pas de merge sans accord explicite du développeur, et tant que ses cases ne sont pas cochées ou ses écarts traités. Ouvrir la PR d'epic avec le skill `open-pr`.
