#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
RESOLVE="$ROOT/scripts/upstream-skill.sh"
SCOPE="$ROOT/scripts/issue-scope.sh"
WRAPPER="$ROOT/skills/blast-radius/SKILL.md"

CACHE=$(tmpdir)
mkdir -p "$CACHE/pstack/0.1.0/skills/blast-radius"; echo "---" >"$CACHE/pstack/0.1.0/skills/blast-radius/SKILL.md"
jq -n --arg p "$CACHE/pstack/0.1.0" '{version:2, plugins:{"pstack@cursor-plugins":[{scope:"user", installPath:$p, version:"0.1.0"}]}}' >"$CACHE/installed.json"
resolve() { DW_INSTALLED_PLUGINS="$CACHE/installed.json" bash "$RESOLVE" "$@"; }

it "le chemin du SKILL.md installé est donné, sortie 0"
out=$(resolve pstack@cursor-plugins blast-radius); code=$?
assert_eq "$code" "0"
assert_eq "$out" "$CACHE/pstack/0.1.0/skills/blast-radius/SKILL.md"

it "un skill absent de l'amont : sortie 1, le message le nomme"
out=$(resolve pstack@cursor-plugins arena 2>&1); code=$?
assert_eq "$code" "1"
assert_contains "$out" "arena introuvable dans pstack@cursor-plugins"

it "un amont non installé : sortie 1, le message le nomme"
out=$(resolve autre@ailleurs blast-radius 2>&1); code=$?
assert_eq "$code" "1"
assert_contains "$out" "autre@ailleurs non installé"

it "un installPath qui ne mène plus nulle part compte comme non installé"
jq '.plugins["pstack@cursor-plugins"][0].installPath = "/nulle/part"' "$CACHE/installed.json" >"$CACHE/gone.json"
out=$(DW_INSTALLED_PLUGINS="$CACHE/gone.json" bash "$RESOLVE" pstack@cursor-plugins blast-radius 2>&1)
assert_contains "$out" "pstack@cursor-plugins non installé"

it "sur cette machine, le blast-radius de pstack se trouve"
real="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json"
if [ -f "$real" ] && jq -e '.plugins["pstack@cursor-plugins"]' "$real" >/dev/null 2>&1; then
  p=$(DW_INSTALLED_PLUGINS="$real" bash "$RESOLVE" pstack@cursor-plugins blast-radius)
  [ -f "$p" ] && pass || fail "chemin rendu inexistant : $p"
else
  skip "pstack non installé sur cette machine"
fi

# Le déclencheur : issue-scope.sh --shared ne regarde que contrat, migrations, droits et code partagé.
CONFIG='{"apps":{"api":"api/","web":"web/"},"triage":{"paths":{"contract":["api/openapi/"],"migrations":[],"rights":[],"shared":["web/src/shared/"]}}}'
changed_repo() {
  local dir; dir=$(make_repo "$CONFIG"); shift 0
  for f in "$@"; do mkdir -p "$dir/$(dirname "$f")"; echo a >"$dir/$f"; done
  echo "$dir"
}
it "--shared : deux apps sans chemin sensible ne déclenchent rien, sortie 0"
(cd "$(changed_repo web/src/a.ts api/src/b.php)" && bash "$SCOPE" --shared >/dev/null); assert_eq "$?" "0"
it "--shared : du code partagé déclenche, sortie 1"
(cd "$(changed_repo web/src/shared/date.ts)" && bash "$SCOPE" --shared >/dev/null); assert_eq "$?" "1"
it "--shared : le contrat déclenche, sortie 1"
(cd "$(changed_repo api/openapi/openapi.json)" && bash "$SCOPE" --shared >/dev/null); assert_eq "$?" "1"

it "l'enveloppe peut être lancée par le modèle (pas de disable-model-invocation)"
assert_not_contains "$(sed -n '/^---$/,/^---$/p' "$WRAPPER")" "disable-model-invocation"
it "l'enveloppe lit l'amont par le script, et écarte l'arena"
body=$(cat "$WRAPPER")
assert_contains "$body" 'scripts/upstream-skill.sh" pstack@cursor-plugins blast-radius'
assert_contains "$body" "arena"

finish
