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
- **Procédure de test locale**, exécutable pas à pas : prérequis, commande de fixtures de l'epic (local et dev), comptes de seed sans mot de passe, un parcours par fonctionnalité, un cas de refus, le non vérifié à la main.
- **Résultats relus**, jamais cités de mémoire : run complet de chaque app, mutation, CI de la PR d'epic.

## 3. Les commentaires dans l'issue de l'epic

- **« Fin d'epic »** : le récap et la procédure, mis à jour au fil des correctifs. La PR d'epic reprend le même contenu et renvoie vers l'issue.
- **« Recette »** : un titre par parcours (avec les numéros d'issues), une case `- [ ]` par constat numérotée (A1, A2…), ce qui doit être vrai après « Attendu » ; la branche, les adresses, les comptes, les données de départ, les refus, le non vérifié. Mise à jour dans le même commentaire quand une issue s'ajoute.

## 4. Le merge

Pas de merge sans accord explicite du développeur, et tant que ses cases ne sont pas cochées ou ses écarts traités. Ouvrir la PR d'epic avec le skill `open-pr`.
