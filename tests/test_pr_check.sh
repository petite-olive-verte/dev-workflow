#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
SCRIPT="$ROOT/skills/open-pr/scripts/pr-check.sh"
BIN=$(stub_gh)
FIX=$(tmpdir)

pr_json() { # pr_json <titre> <corps> <base> <colonne de la PR ou vide>
  jq -n --arg t "$1" --arg b "$2" --arg base "$3" --arg col "$4" '{
    title:$t, body:$b, baseRefName:$base, closingIssuesReferences:[], labels:[],
    projectItems: (if $col == "" then [] else [{status:{name:$col}}] end)}' >"$FIX/pr.json"
}
issue_json() { # issue_json <colonne> <numéro de PR liée>
  jq -n --arg col "$1" --argjson p "$2" '{
    projectItems:[{status:{name:$col}}], closedByPullRequestsReferences:[{number:$p}], comments:[]}' >"$FIX/issue.json"
}
run() { (cd "$1" && PATH="$BIN:$PATH" GH_PR_JSON="$FIX/pr.json" GH_ISSUE_JSON="$FIX/issue.json" bash "$SCRIPT" 42); }

repo=$(make_repo full)

it "une PR liée, sur le board, dans la colonne de son issue : sortie 0"
pr_json "FEAT · Truc (#7)" "Closes #7" "lot/temps-reel" "En revue"; issue_json "En revue" 42
run "$repo" >/dev/null; assert_eq "$?" "0"

it "une PR sans « Closes #N » : sortie 1"
pr_json "FEAT · Truc (#7)" "rien" "lot/temps-reel" "En revue"
run "$repo" >/dev/null; assert_eq "$?" "1"

it "une PR hors board : le message donne la commande avec le Project de la config"
pr_json "FEAT · Truc (#7)" "Closes #7" "lot/temps-reel" ""
assert_contains "$(run "$repo")" "gh project item-add 9 --owner owner-test"

it "vers une branche hors préfixe d'epic, closingIssuesReferences vide est une erreur"
pr_json "FEAT · Truc (#7)" "Closes #7" "trunk" "En revue"; issue_json "En revue" 42
assert_contains "$(run "$repo")" "closingIssuesReferences vide vers trunk"

it "un préfixe d'epic vide retombe sur le défaut : une PR vers trunk reste contrôlée"
assert_contains "$(run "$(make_repo '{"epicBranchPrefix":""}')")" "closingIssuesReferences vide vers trunk"

it "sans config : message clair et sortie 2"
out=$(run "$(make_repo none)" 2>&1); code=$?
assert_contains "$out" "dev-workflow.json"
assert_eq "$code" "2"

finish
