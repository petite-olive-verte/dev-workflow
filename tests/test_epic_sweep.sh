#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
SCRIPT="$ROOT/skills/epic-end/scripts/epic-sweep.sh"
BIN=$(stub_gh)
FIX=$(tmpdir)

# graphql <colonne> <état de l'issue> <PR mergée:true|false> <état de la PR> <base de la PR> [titre de la PR] [corps]
# Par défaut, la PR ferme l'issue #7 par son titre « (#7) ».
graphql() {
  jq -n --arg col "$1" --arg st "$2" --argjson m "$3" --arg ps "$4" --arg base "$5" \
    --arg title "${6:-FEAT · x (#7)}" --arg body "${7:-}" '{data:{repository:{i7:{
    number:7, title:"x", state:$st,
    projectItems:{nodes:[{status:{name:$col}}]},
    timelineItems:{nodes:[{source:{number:42, state:$ps, merged:$m, baseRefName:$base, title:$title, body:$body}}]}}}}}' >"$FIX/gql.json"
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

# abcrows-app, 2026-11-11 : #852 (« (#835) », « Closes #835 ») cite #834 dans son corps, et chaque PR de
# l'epic cite son issue d'epic #829. Le balayage réclamait « In epic » pour les deux.
it "une PR qui cite l'issue sans la fermer n'est pas comptée"
graphql "En cours" OPEN true MERGED lot/temps-reel "FIX · autre chose (#835)" $'Closes #835\nVoir aussi #7, et l\'epic #7.'
run "$repo" >/dev/null; assert_eq "$?" "0"

it "une PR qui ferme l'issue par « Closes #N » dans son corps est comptée"
graphql "En revue" OPEN true MERGED lot/temps-reel "FIX · sans numéro" "Closes #7"
assert_contains "$(run "$repo")" "doit être « Dans le lot »"

it "« (#70) » et « Closes #70 » ne ferment pas #7"
graphql "En cours" OPEN true MERGED lot/temps-reel "FEAT · y (#70)" "Closes #70"
run "$repo" >/dev/null; assert_eq "$?" "0"

it "sans config : message clair et sortie 2"
out=$(run "$(make_repo none)" 2>&1); code=$?
assert_contains "$out" "dev-workflow.json"
assert_eq "$code" "2"

finish
