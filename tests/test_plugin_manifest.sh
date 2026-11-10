#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"

it "le plugin et sa marketplace passent claude plugin validate"
if command -v claude >/dev/null; then
  out=$(claude plugin validate "$ROOT" 2>&1); code=$?
  [ "$code" -eq 0 ] && pass || fail "validate a échoué : $out"
else
  skip "pas de CLI claude sur cette machine"
fi

it "le plugin déclare ses deux amonts comme dépendances"
deps=$(jq -r '.dependencies | join(",")' "$ROOT/.claude-plugin/plugin.json")
assert_contains "$deps" "mattpocock-skills@mattpocock"
assert_contains "$deps" "pstack@cursor-plugins"

it "la marketplace autorise ces deux marketplaces amont"
allow=$(jq -r '.allowCrossMarketplaceDependenciesOn | join(",")' "$ROOT/.claude-plugin/marketplace.json")
assert_contains "$allow" "mattpocock"
assert_contains "$allow" "cursor-plugins"

it "les hooks du plugin pointent vers des scripts qui existent"
missing=""
while IFS= read -r c; do
  path="${c//\"\$\{CLAUDE_PLUGIN_ROOT\}\"/$ROOT}"
  [ -f "$path" ] || missing+=" $path"
done < <(jq -r '.. | .command? // empty' "$ROOT/hooks/hooks.json")
assert_empty "$missing"

it "les chemins cités par les skills existent dans le plugin"
missing=""
while IFS= read -r p; do
  [ -e "$ROOT/$p" ] || missing+=" $p"
done < <(grep -ohE '\$\{CLAUDE_PLUGIN_ROOT\}/[A-Za-z0-9_./-]+' "$ROOT"/skills/*/SKILL.md | sed 's|^${CLAUDE_PLUGIN_ROOT}/||; s|[.]$||' | sort -u)
while IFS= read -r p; do
  dir="${p%%:*}"; rel="${p#*:}"
  [ -e "$(dirname "$dir")/$rel" ] || missing+=" $rel"
done < <(grep -oHE '\$\{CLAUDE_SKILL_DIR\}/[A-Za-z0-9_./-]+' "$ROOT"/skills/*/SKILL.md | sed 's|${CLAUDE_SKILL_DIR}/||')
assert_empty "$missing"

it "aucun nom propre à un repo dans les hooks, les scripts et les skills open-pr et epic-end"
hits=$(grep -rIil -e 'petite-olive-verte' -e 'abcrows' -e 'olivier' \
  "$ROOT/hooks" "$ROOT/scripts" "$ROOT/skills/open-pr" "$ROOT/skills/epic-end" "$ROOT/templates")
assert_empty "$hits"

finish
