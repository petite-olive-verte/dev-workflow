#!/usr/bin/env bash
# Vérifie qu'une PR est bien liée à son issue et posée sur le board. Lecture seule.
#   pr-check.sh <numéro de PR>
# Sort en 1 si un contrôle échoue : « liée » ne s'écrit qu'après un 0. Sort en 2 sans .claude/dev-workflow.json.
# Se lance depuis le repo : la config et `gh` lisent tous deux le répertoire courant.
set -uo pipefail
source "$(dirname "$0")/../../../scripts/config.sh" || { echo "✗ config.sh introuvable : plugin incomplet"; exit 2; }
dw_require_config

pr="${1:?usage: pr-check.sh <numéro de PR>}"
epic_prefix=$(dw_get .epicBranchPrefix)
project_owner=$(dw_get .project.owner)
project_number=$(dw_get .project.number)
repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner) || { echo "gh repo view a échoué"; exit 1; }
fail=0
ko() { echo "✗ $1"; fail=1; }
ok() { echo "✓ $1"; }

json=$(gh pr view "$pr" --repo "$repo" --json title,body,baseRefName,closingIssuesReferences,projectItems,labels) || { echo "PR #$pr illisible"; exit 1; }

title=$(jq -r '.title' <<<"$json")
body=$(jq -r '.body' <<<"$json")
base=$(jq -r '.baseRefName' <<<"$json")
exempt=$(jq -r '[.labels[].name] | index("sans-issue") != null' <<<"$json")

# Numéro d'issue : « (#N) » dans le titre, « Closes #N » dans le corps.
issue=$(grep -oE '\(#[0-9]+\)' <<<"$title" | head -1 | tr -dc '0-9')
closes=$(grep -oiE 'closes #[0-9]+' <<<"$body" | head -1 | tr -dc '0-9')

if [ "$exempt" = "true" ]; then
  ok "label sans-issue : liaison non exigée (la PR doit dire pourquoi)"
else
  [ -n "$issue" ]  && ok "titre : (#$issue)" || ko "titre sans « (#N) »"
  [ -n "$closes" ] && ok "corps : Closes #$closes" || ko "corps sans « Closes #N »"
  if [ -n "$issue" ] && [ -n "$closes" ] && [ "$issue" != "$closes" ]; then
    ko "le titre vise #$issue, le corps #$closes"
  fi
  # Vers une branche d'epic GitHub ne remplit pas closingIssuesReferences : on vérifie le corps (ci-dessus).
  case "$base" in
    "$epic_prefix"*) ok "base $base : closingIssuesReferences vide attendu, corps vérifié" ;;
    *) n=$(jq '.closingIssuesReferences | length' <<<"$json")
       [ "$n" -gt 0 ] && ok "closingIssuesReferences : $n" || ko "closingIssuesReferences vide vers $base" ;;
  esac
fi

# La carte de la PR est sur le board.
col=$(jq -r '.projectItems[0].status.name // empty' <<<"$json")
[ -n "$col" ] && ok "carte de la PR : « $col »" || ko "PR absente du board (gh project item-add ${project_number:-<N° du Project>} --owner ${project_owner:-<owner>} --url <PR>)"

# La carte de l'issue : même colonne que la PR, et la PR liée y figure.
target="${closes:-$issue}"
if [ -n "$target" ]; then
  ij=$(gh issue view "$target" --repo "$repo" --json projectItems,closedByPullRequestsReferences,comments 2>/dev/null) || ij=""
  if [ -n "$ij" ]; then
    icol=$(jq -r '.projectItems[0].status.name // empty' <<<"$ij")
    [ -n "$icol" ] && ok "carte de l'issue #$target : « $icol »" || ko "issue #$target absente du board"
    [ -n "$col" ] && [ -n "$icol" ] && [ "$col" != "$icol" ] && ko "colonnes différentes : PR « $col », issue « $icol »"
    linked=$(jq -r --argjson p "$pr" '[.closedByPullRequestsReferences[].number] | index($p) != null' <<<"$ij")
    posted=$(jq -r --arg m "PR liée : #$pr" '[.comments[].body | select(contains($m))] | length > 0' <<<"$ij")
    if [ "$linked" = "true" ] || [ "$posted" = "true" ]; then ok "PR #$pr liée à l'issue #$target"
    else ko "PR #$pr non liée sur l'issue #$target (poster « PR liée : #$pr »)"; fi
  else
    ko "issue #$target illisible"
  fi
fi

exit "$fail"
