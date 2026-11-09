#!/usr/bin/env bash
# La fin d'epic donne au développeur reflect puis correct, en rapport seul, avant la PR d'epic.
# Les deux skills de pstack ne se lancent qu'à la main : on vérifie le texte qui les lui donne.
source "$(dirname "$0")/lib.sh"
SKILL="$ROOT/skills/epic-end/SKILL.md"

line_of() { grep -n -F -- "$1" "$SKILL" | head -1 | cut -d: -f1; }

it "la fin d'epic nomme les deux commandes à taper"
assert_contains "$(cat "$SKILL")" "/pstack:reflect"
assert_contains "$(cat "$SKILL")" "/pstack:correct"

it "correct est demandé en rapport seul, sans commit"
assert_contains "$(cat "$SKILL")" "Rapport seul"
assert_contains "$(cat "$SKILL")" "ne commite rien"

it "le backlog de reflect va en issues GitHub, pas dans un autre tracker"
assert_contains "$(cat "$SKILL")" "jamais dans un autre tracker"

it "l'ordre : récap, puis reflect, puis correct, puis le merge"
r=$(line_of "## 2. Récap"); a=$(line_of "/pstack:reflect"); b=$(line_of "/pstack:correct"); m=$(line_of "## 5. Le merge")
[ -n "$r" ] && [ -n "$a" ] && [ -n "$b" ] && [ -n "$m" ] && [ "$r" -lt "$a" ] && [ "$a" -lt "$b" ] && [ "$b" -lt "$m" ] \
  && pass || fail "ordre attendu récap < reflect < correct < merge, lignes : $r $a $b $m"

it "les deux skills amont sont dans la liste contrôlée au démarrage, s'il y en a une"
if [ -f "$ROOT/upstream.json" ]; then
  list=$(jq -r '.["pstack@cursor-plugins"] | join(",")' "$ROOT/upstream.json")
  assert_contains "$list" "reflect"; assert_contains "$list" "correct"
else
  skip "upstream.json arrive avec #7"
fi

finish
