#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
HOOK="$ROOT/hooks/welcome.sh"

context() { # context <repo>
  echo '{}' | CLAUDE_PROJECT_DIR="$1" bash "$HOOK" | jq -r '.hookSpecificOutput.additionalContext'
}

repo=$(make_repo full lot/temps-reel)
out=$(echo '{}' | CLAUDE_PROJECT_DIR="$repo" bash "$HOOK")
ctx=$(context "$repo")

it "l'accueil est un contexte SessionStart"
assert_eq "$(jq -r '.hookSpecificOutput.hookEventName' <<<"$out")" "SessionStart"
it "il nomme le projet de la config"
assert_contains "$ctx" "Workflow Projet Test."
it "il parle au développeur de la config, dans sa langue"
assert_contains "$ctx" "Parler à Camille en anglais."
it "sur une branche au préfixe d'epic de la config, il rappelle le balayage des cartes"
assert_contains "$ctx" "Branche d'epic : lot/temps-reel"
assert_contains "$ctx" "epic-sweep"
it "il renvoie aux skills du plugin"
assert_contains "$ctx" "/dev-workflow:open-pr"

it "sur la branche par défaut de la config, il interdit le travail direct"
assert_contains "$(context "$(make_repo full trunk)")" "pas de travail direct"

it "sans nom ni langue, la phrase reste française"
ctx=$(context "$(make_repo '{}')")
assert_contains "$ctx" "Parler au développeur dans la langue du repo."

it "sans config, aucun accueil"
assert_empty "$(echo '{}' | CLAUDE_PROJECT_DIR="$(make_repo none)" bash "$HOOK")"

finish
