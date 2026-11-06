#!/usr/bin/env bash
# PreToolUse(Bash) : les actions qui engagent le développeur passent par une confirmation, jamais en silence.
# Règle : « NE PAS commiter. Montrer le diff, attendre l'accord explicite. »
# La décision « ask » l'emporte sur les règles `allow` de settings.json.
# Sans .claude/dev-workflow.json dans le repo, le hook ne fait rien : le repo n'a pas adopté le workflow.
set -uo pipefail
source "$(dirname "$0")/../scripts/config.sh" || exit 0

input=$(cat)
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
dw_config_file >/dev/null || exit 0

cmd=$(jq -r '.tool_input.command // ""' <<<"$input" 2>/dev/null || true)
[ -n "$cmd" ] || exit 0

dev=$(dw_developer)
of_dev=$(dw_of_developer)
default_branch=$(dw_get .defaultBranch)
col_in_epic=$(dw_get .columns.inEpic)
col_done=$(dw_get .columns.done)

reason=""
case "$cmd" in
  *"git commit"*)     reason="Commit : ${dev} a-t-il validé le diff et la revue ?" ;;
  *"git push"*)       reason="Push : ${dev} a-t-il donné son accord ?" ;;
  *"gh pr create"*)   reason="Ouverture de PR : accord ${of_dev} donné ? Après l'ouverture : « Closes #N », carte sur le board, vérifiés avec pr-check.sh (skill /dev-workflow:open-pr)." ;;
  *"gh pr merge"*)    reason="Merge : accord explicite ${of_dev} ? Vers ${default_branch}, la recette de l'epic est-elle cochée ?" ;;
  *"gh pr ready"*)    reason="PR prête pour la review : accord ${of_dev} donné ?" ;;
  *"gh issue close"*) reason="Fermer une issue : sa PR est-elle sur ${default_branch} ? Sinon c'est « ${col_in_epic} », pas « ${col_done} »." ;;
esac

[ -n "$reason" ] || exit 0
jq -n --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}'
exit 0
