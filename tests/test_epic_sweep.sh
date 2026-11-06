#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
SCRIPT="$ROOT/skills/epic-end/scripts/epic-sweep.sh"
BIN=$(stub_gh)
FIX=$(tmpdir)

graphql() { # graphql <colonne> <état de l'issue> <PR mergée:true|false> <état de la PR> <base de la PR>
  jq -n --arg col "$1" --arg st "$2" --argjson m "$3" --arg ps "$4" --arg base "$5" '{data:{repository:{i7:{
    number:7, title:"x", state:$st,
    projectItems:{nodes:[{status:{name:$col}}]},
    timelineItems:{nodes:[{source:{number:42, state:$ps, merged:$m, baseRefName:$base}}]}}}}}' >"$FIX/gql.json"
}
run() { (cd "$1" && PATH="$BIN:$PATH" GH_ISSUE_NUMBERS="7" GH_GRAPHQL_JSON="$FIX/gql.json" bash "$SCRIPT" temps-reel); }

repo=$(make_repo full)

it "une PR mergée dans l'epic et la carte dans la colonne « epic » de la config : sortie 0"
graphql "Dans le lot" OPEN true MERGED lot/temps-reel
run "$repo" >/dev/null; assert_eq "$?" "0"

it "une PR mergée dans l'epic mais la carte « En revue » : sortie 1, colonne attendue nommée"
graphql "En revue" OPEN true MERGED lot/temps-reel
out=$(run "$repo"); code=$?
assert_eq "$code" "1"
assert_contains "$out" "doit être « Dans le lot »"

it "une PR ouverte vers l'epic hors « En revue » : sortie 1"
graphql "En cours" OPEN false OPEN lot/temps-reel
assert_contains "$(run "$repo")" "doit être « En revue »"

it "une issue fermée hors « Fini » : le message nomme la branche par défaut de la config"
graphql "Dans le lot" CLOSED true MERGED lot/temps-reel
assert_contains "$(run "$repo")" "un « Fini » exige la PR sur trunk"

it "une PR vers une branche hors préfixe d'epic n'est pas comptée"
graphql "En cours" OPEN true MERGED trunk
run "$repo" >/dev/null; assert_eq "$?" "0"

it "sans config : message clair et sortie 2"
out=$(run "$(make_repo none)" 2>&1); code=$?
assert_contains "$out" "dev-workflow.json"
assert_eq "$code" "2"

finish
