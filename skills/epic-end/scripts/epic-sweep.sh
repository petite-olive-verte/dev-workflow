#!/usr/bin/env bash
# Balaie les cartes d'une epic : pour chaque issue, sa colonne et ses PR. Lecture seule.
#   epic-sweep.sh <slug>      (le slug du label `epic:<slug>`)
# Une requête GraphQL aliasée pour toutes les issues ; jamais `gh project item-list`.
# Une PR compte pour une issue si elle la ferme : « (#N) » dans son titre ou « Closes #N » dans son corps.
# Une simple mention ne compte pas (GitHub ne relie pas une PR vers une branche d'epic à son issue).
# Sort en 1 si une carte est incohérente avec l'état de sa PR. Sort en 2 sans .claude/dev-workflow.json.
# Se lance depuis le repo : la config et `gh` lisent tous deux le répertoire courant.
set -uo pipefail
source "$(dirname "$0")/../../../scripts/config.sh" || { echo "✗ config.sh introuvable : plugin incomplet"; exit 2; }
dw_require_config

slug="${1:?usage: epic-sweep.sh <slug>}"
epic_prefix=$(dw_get .epicBranchPrefix)
default_branch=$(dw_get .defaultBranch)
columns=$(jq -n --arg p "$(dw_get .columns.inProgress)" --arg r "$(dw_get .columns.inReview)" \
  --arg e "$(dw_get .columns.inEpic)" --arg d "$(dw_get .columns.done)" \
  '{inProgress:$p, inReview:$r, inEpic:$e, done:$d}')
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner) || { echo "gh repo view a échoué"; exit 1; }

nums=$(gh issue list --repo "$repo" --label "epic:$slug" --state all --limit 100 --json number --jq '.[].number') || exit 1
[ -n "$nums" ] || { echo "Aucune issue pour le label epic:$slug"; exit 1; }

q="query{ repository(owner:\"${repo%/*}\",name:\"${repo#*/}\"){"
for n in $nums; do
  q+=" i$n:issue(number:$n){ number title state projectItems(first:3){nodes{status:fieldValueByName(name:\"Status\"){... on ProjectV2ItemFieldSingleSelectValue{name}}}} timelineItems(first:30,itemTypes:[CROSS_REFERENCED_EVENT]){nodes{... on CrossReferencedEvent{source{... on PullRequest{number state merged baseRefName title body}}}}} }"
done
q+=" } }"

res=$(gh api graphql -f query="$q") || { echo "Requête GraphQL en échec"; exit 1; }

fail=0
echo "Epic « $slug »"
while IFS=$'\t' read -r num state col prs warn; do
  printf '#%-5s %-7s %-12s %s\n' "$num" "$state" "${col:-hors board}" "${prs:-aucune PR}"
  [ -n "$warn" ] && { echo "       ✗ $warn"; fail=1; }
done < <(jq -r --arg prefix "$epic_prefix" --arg base "$default_branch" --argjson c "$columns" '
  def closes($n): ((.title // "") | test("\\(#\($n)\\)"))
    or ((.body // "") | test("(?i)(close[sd]?|fix(e[sd])?|resolve[sd]?)[: ]+#\($n)([^0-9]|$)"));
  .data.repository | to_entries[] | .value as $i |
  ([$i.timelineItems.nodes[].source | select(.number != null and (.baseRefName | startswith($prefix)) and closes($i.number))] | unique_by(.number)) as $prs |
  ($i.projectItems.nodes[0].status.name // "") as $col |
  (if ($prs | map(select(.merged)) | length) > 0 and ($col == $c.inProgress or $col == $c.inReview or $col == "")
     then "PR mergée dans l'"'"'epic mais carte « \($col) » : doit être « \($c.inEpic) »"
   elif ($prs | map(select(.state == "OPEN")) | length) > 0 and $col != $c.inReview
     then "PR ouverte vers l'"'"'epic mais carte « \($col) » : doit être « \($c.inReview) »"
   elif $i.state == "CLOSED" and $col != $c.done
     then "issue fermée mais carte « \($col) » : un « \($c.done) » exige la PR sur \($base)"
   else "" end) as $warn |
  [$i.number, $i.state, $col, ($prs | map("PR #\(.number) \(if .merged then "mergée" else (.state | ascii_downcase) end)") | join(", ")), $warn] | @tsv
' <<<"$res" | sort -t$'\t' -k1,1n)

[ "$fail" -eq 0 ] && echo "✓ cartes cohérentes avec leurs PR" || echo "✗ cartes à corriger avant la PR d'epic"
exit "$fail"
