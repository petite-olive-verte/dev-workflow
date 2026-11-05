#!/usr/bin/env bash
# PreToolUse(Bash) : les actions qui engagent le développeur passent par une confirmation, jamais en silence.
# CLAUDE.md : « NE PAS commiter. Montrer le diff, attendre l'accord explicite. »
# La décision « ask » l'emporte sur les règles `allow` de settings.json.
set -uo pipefail

cmd=$(jq -r '.tool_input.command // ""' 2>/dev/null || true)
[ -n "$cmd" ] || exit 0

reason=""
case "$cmd" in
  *"git commit"*)       reason="Commit : Le développeur a-t-il validé le diff et la revue ?" ;;
  *"git push"*)         reason="Push : Le développeur a-t-il donné son accord ?" ;;
  *"gh pr create"*)     reason="Ouverture de PR : accord donné ? Après l'ouverture : lien « Closes #N », carte sur le board, vérifiés avec .claude/skills/open-pr/scripts/pr-check.sh." ;;
  *"gh pr merge"*)      reason="Merge : accord explicite du développeur ? Vers develop, la recette de l'epic est-elle cochée ?" ;;
  *"gh pr ready"*)      reason="PR prête pour la review : accord donné ?" ;;
  *"gh issue close"*)   reason="Fermer une issue : sa PR est-elle sur develop ? Sinon c'est « In epic », pas « Done »." ;;
esac

[ -n "$reason" ] || exit 0
jq -n --arg r "$reason" '{hookSpecificOutput:{hookEventName:"PreToolUse",permissionDecision:"ask",permissionDecisionReason:$r}}'
exit 0
