---
name: open-pr
description: Ouvrir la PR d'une issue après l'accord du développeur sur le diff : liaison à l'issue, carte sur le board, collection Postman, vérification par script. À utiliser dès qu'on ouvre ou présente une PR, d'issue ou d'epic.
---

# Ouvrir une PR

À lancer **après** l'accord explicite du développeur sur le diff et le résumé de la review. Avant : pas de commit, pas de push.

## Étapes

1. **Base** : la feature branch de l'epic (`epic/<slug>`) pour une issue d'epic, la branche par défaut sinon. Branche source `<type>/<N>-<slug>`.
2. **Commit, push**, puis `gh pr create` au format de `.github/pull_request_template.md`. Titre avec `(#N)`, corps avec `Closes #N`.
3. **Issue API qui ajoute ou change des routes** : la collection Postman de l'issue existe, avec connexion par rôle, appels dans l'ordre et un cas de refus. Son lien va dans « Vérification manuelle ». Sans elle, l'issue n'est pas prête.
4. **Contrat d'API changé** : les types des clients sont régénérés et adaptés dans la même PR.
5. **Board, dans la même réponse que l'ouverture** : la PR est sur le Project (`gh project item-add <N° du Project> --owner <owner> --url <PR>` si l'Action ne l'a pas fait ; owner et numéro dans `.claude/dev-workflow.json`) et sa carte prend la colonne de son issue, par la mutation `updateProjectV2ItemFieldValue` avec `project.id`, `project.statusFieldId` et `columnIds` de la même config.
6. **Vérifier** : `"${CLAUDE_SKILL_DIR}/scripts/pr-check.sh" <PR>`, lancé depuis le repo. Il contrôle `(#N)`, `Closes #N`, la carte de la PR, celle de l'issue, leur colonne commune et la PR liée.

## Règle de preuve

On écrit « liée » ou « sur le board » seulement quand `pr-check.sh` sort en 0, et on cite sa sortie. S'il échoue, on corrige (carte, commentaire « PR liée : #P » dans l'issue) et on relance.

## Au merge dans l'epic

La carte passe en « In epic » : le « Done » posé seul vers une branche d'epic est faux. On relit la colonne avec `gh issue view <N> --json projectItems` dans la même réponse. L'issue reste ouverte.

## Pas de CI vers l'epic

Une PR d'issue vers la branche de l'epic ne lance pas la CI et n'attend pas son vert : le run complet local d'avant la review fait foi. La CI se joue sur la PR d'epic vers la branche par défaut. Hors epic, les PR gardent la CI.
