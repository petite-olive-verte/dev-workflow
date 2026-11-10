#!/usr/bin/env bash
# SessionStart : rappelle l'essentiel du workflow, court. Le détail vit dans CLAUDE.md et les skills.
# Sans .claude/dev-workflow.json dans le repo, rien : le repo n'a pas adopté le workflow.
set -uo pipefail
source "$(dirname "$0")/../scripts/config.sh" || exit 0

cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
dw_config_file >/dev/null || exit 0

name=$(dw_get .name)
dev=$(dw_developer)
to_dev=$(dw_to_developer)
in_lang=$(dw_in_language)
default_branch=$(dw_get .defaultBranch)
epic_prefix=$(dw_get .epicBranchPrefix)

branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "?")
case "$branch" in
  "$epic_prefix"*) where="Branche d'epic : ${branch}. Reprise d'une epic → balayer ses cartes (skill /dev-workflow:epic-end, script epic-sweep.sh)." ;;
  # main reste protégée même quand la branche par défaut est une autre (develop) : c'est la production.
  "$default_branch"|main) where="Branche ${branch} : pas de travail direct, partir de la branche de l'epic ou de ${default_branch}." ;;
  *) where="Branche ${branch}." ;;
esac

msg="Workflow ${name}. ${where}
Règles qui ne se négocient pas :
1. Parler ${to_dev} ${in_lang}. Aucun commit, push, PR ni merge sans son accord (une confirmation s'affiche).
2. Une issue = une session implement : TDD, code-review, puis le diff ${to_dev} (la mutation se joue une fois par epic, et par issue hors epic).
3. Preuves avant affirmations : écrire « lié », « vert », « poussé » ou « déplacé » seulement après avoir relu la commande qui le montre, et citer son résultat.
4. Ouvrir une PR → skill /dev-workflow:open-pr. Finir une epic → skill /dev-workflow:epic-end.
5. Spec floue : s'arrêter et poser la question, une décision à la fois."

printf '%s' "$msg" | jq -Rs '{hookSpecificOutput:{hookEventName:"SessionStart",additionalContext:.}}'
exit 0
