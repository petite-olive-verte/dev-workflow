#!/usr/bin/env bash
# SessionStart : rappelle l'essentiel du workflow, court. Le détail vit dans CLAUDE.md et les skills du projet.
set -uo pipefail
cd "${CLAUDE_PROJECT_DIR:-.}" || exit 0

branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "?")
case "$branch" in
  epic/*) where="Branche d'epic : ${branch}. Reprise d'une epic → balayer ses cartes (skill epic-end, script epic-sweep.sh)." ;;
  develop|main) where="Branche ${branch} : pas de travail direct, partir de la branche de l'epic ou de develop." ;;
  *) where="Branche ${branch}." ;;
esac

msg="Workflow de développement. ${where}
Règles qui ne se négocient pas :
1. Parler au développeur dans la langue du repo. Aucun commit, push, PR ni merge sans son accord (une confirmation s'affiche).
2. Une issue = une session implement : TDD, mutation, code-review, puis le diff au développeur.
3. Preuves avant affirmations : écrire « lié », « vert », « poussé » ou « déplacé » seulement après avoir relu la commande qui le montre, et citer son résultat.
4. Ouvrir une PR → skill open-pr. Finir une epic → skill epic-end.
5. Spec floue : s'arrêter et poser la question, une décision à la fois."

printf '%s' "$msg" | jq -Rs '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:.}}'
exit 0
