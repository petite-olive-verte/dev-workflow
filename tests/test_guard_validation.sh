#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
HOOK="$ROOT/hooks/guard-validation.sh"

run_hook() { # run_hook <repo> <commande>
  jq -n --arg c "$2" '{tool_name:"Bash",tool_input:{command:$c}}' | CLAUDE_PROJECT_DIR="$1" bash "$HOOK"
}
decision() { jq -r '.hookSpecificOutput.permissionDecision' <<<"$1"; }
reason() { jq -r '.hookSpecificOutput.permissionDecisionReason' <<<"$1"; }

repo=$(make_repo full)
it "un commit demande l'accord du développeur nommé dans la config"
out=$(run_hook "$repo" 'git commit -m "x"')
assert_eq "$(decision "$out")" "ask"
assert_contains "$(reason "$out")" "Camille"

it "un merge de PR demande l'accord"
assert_eq "$(decision "$(run_hook "$repo" 'gh pr merge 12 --merge')")" "ask"

it "la fermeture d'une issue nomme la branche par défaut et les colonnes de la config"
r=$(reason "$(run_hook "$repo" 'gh issue close 7')")
assert_contains "$r" "trunk"
assert_contains "$r" "« Dans le lot », pas « Fini »"

it "une commande sans enjeu passe sans rien dire"
assert_empty "$(run_hook "$repo" 'git status')"

it "sans nom de développeur, la phrase reste française"
r=$(reason "$(run_hook "$(make_repo '{}')" 'gh pr ready 3')")
assert_contains "$r" "accord du développeur"

it "devant une voyelle, « de » s'élide"
r=$(reason "$(run_hook "$(make_repo '{"developer":"Olivier"}')" 'gh pr ready 3')")
assert_contains "$r" "accord d'Olivier"

it "une config cassée garde la confirmation, avec les défauts du plugin"
out=$(run_hook "$(make_repo cassée)" 'gh pr merge 3')
assert_eq "$(decision "$out")" "ask"
assert_contains "$(reason "$out")" "Vers main, la recette"

it "sans config, le hook ne fait rien, même sur un commit"
assert_empty "$(run_hook "$(make_repo none)" 'git commit -m "x"')"

finish
