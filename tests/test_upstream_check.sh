#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
HOOK="$ROOT/hooks/upstream-check.sh"

# Un faux cache de plugins : fake_plugin <id> <version> <sha> <skill>...
CACHE=$(tmpdir)
fake_plugin() {
  local id=$1 version=$2 sha=$3; shift 3
  local dir="$CACHE/cache/${id#*@}/${id%@*}/$version"
  rm -rf "$dir"; mkdir -p "$dir/skills/engineering"
  for s in "$@"; do mkdir -p "$dir/skills/engineering/$s"; echo "---" >"$dir/skills/engineering/$s/SKILL.md"; done
  local reg="$CACHE/installed_plugins.json"
  [ -f "$reg" ] || echo '{"version":2,"plugins":{}}' >"$reg"
  jq --arg id "$id" --arg p "$dir" --arg v "$version" --arg s "$sha" \
    '.plugins[$id] = [{scope:"user", installPath:$p, version:$v, gitCommitSha:$s}]' "$reg" >"$reg.tmp" && mv "$reg.tmp" "$reg"
}
UPSTREAM=$(tmpdir)/upstream.json
echo '{"mattpocock-skills@mattpocock":["tdd","code-review"],"pstack@cursor-plugins":["blast-radius"]}' >"$UPSTREAM"
DATA=$(tmpdir)

run() { # run <repo>
  echo '{}' | CLAUDE_PROJECT_DIR="$1" DW_INSTALLED_PLUGINS="$CACHE/installed_plugins.json" \
    DW_UPSTREAM="$UPSTREAM" CLAUDE_PLUGIN_DATA="$DATA" bash "$HOOK"
}
context() { jq -r '.hookSpecificOutput.additionalContext // empty' <<<"$1"; }
shown() { jq -r '.systemMessage // empty' <<<"$1"; }

repo=$(make_repo full)
fake_plugin mattpocock-skills@mattpocock 1.2.0 aaaaaaa tdd code-review resolving-merge-conflicts
fake_plugin pstack@cursor-plugins 0.15.36 bbbbbbb blast-radius reflect

it "premier lancement, tout présent : rien à dire, ni sur stdout ni sur stderr, et l'état est relevé"
assert_empty "$(run "$repo" 2>&1)"
[ -f "$DATA/upstream-state.json" ] && pass || fail "état non écrit dans CLAUDE_PLUGIN_DATA"

it "second lancement sans changement : rien à dire, ni sur stdout ni sur stderr"
assert_empty "$(run "$repo" 2>&1)"

it "une nouvelle version : une ligne qui la dit, avec les skills ajoutés et retirés"
fake_plugin mattpocock-skills@mattpocock 1.3.2 ccccccc tdd code-review implement
out=$(run "$repo"); ctx=$(context "$out")
assert_contains "$ctx" "mattpocock-skills@mattpocock : 1.2.0 → 1.3.2"
assert_contains "$ctx" "ajouté : implement"
assert_contains "$ctx" "retiré : resolving-merge-conflicts"
it "le changement n'est dit qu'une fois"
assert_empty "$(run "$repo")"

it "un skill appelé par le cycle disparaît : le message le nomme, en tête, et l'utilisateur le voit"
fake_plugin mattpocock-skills@mattpocock 1.4.0 ddddddd tdd review implement
out=$(run "$repo")
assert_contains "$(shown "$out")" "✗ mattpocock-skills@mattpocock : code-review introuvable"
first=$(context "$out" | head -1)
assert_contains "$first" "code-review introuvable"

it "un amont désinstallé : le message le nomme"
jq 'del(.plugins["pstack@cursor-plugins"])' "$CACHE/installed_plugins.json" >"$CACHE/r.tmp" && mv "$CACHE/r.tmp" "$CACHE/installed_plugins.json"
assert_contains "$(shown "$(run "$repo")")" "✗ pstack@cursor-plugins : non installé"

it "appelé par un chemin relatif, le hook trouve encore la liste du plugin"
rel_data=$(tmpdir)
(cd "$ROOT" && echo '{}' | CLAUDE_PROJECT_DIR="$repo" DW_INSTALLED_PLUGINS="$CACHE/installed_plugins.json" \
  CLAUDE_PLUGIN_DATA="$rel_data" bash hooks/upstream-check.sh >/dev/null)
[ -f "$rel_data/upstream-state.json" ] && pass || fail "upstream.json introuvable depuis un chemin relatif"

it "sans config, le hook se tait"
assert_empty "$(run "$(make_repo none)")"

it "la liste des skills amont du plugin nomme ceux qu'appelle le cycle"
list="$ROOT/upstream.json"
assert_contains "$(jq -r '.["mattpocock-skills@mattpocock"] | join(",")' "$list")" "code-review"
assert_contains "$(jq -r '.["pstack@cursor-plugins"] | join(",")' "$list")" "blast-radius"

it "chaque skill pstack que nomme le plugin est dans la liste contrôlée au démarrage"
named=$(grep -rhoE 'pstack(:|@cursor-plugins )[a-z0-9-]+' "$ROOT/skills" "$ROOT/hooks" "$ROOT/templates" "$ROOT/README.md" \
  | sed -E 's/^pstack(:|@cursor-plugins )//' | sort -u)
listed=$(jq -r '.["pstack@cursor-plugins"][]' "$list" | sort -u)
missing=$(comm -23 <(echo "$named") <(echo "$listed") | paste -sd, -)
if [ -z "$named" ]; then fail "aucun skill pstack trouvé dans le plugin : le motif du test ne lit plus les citations"
elif [ -n "$missing" ]; then fail "à ajouter à upstream.json : $missing"
else pass; fi

it "contre les vrais amonts installés sur cette machine, aucun skill appelé ne manque"
real="${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json"
if [ -f "$real" ]; then
  out=$(echo '{}' | CLAUDE_PROJECT_DIR="$repo" DW_INSTALLED_PLUGINS="$real" CLAUDE_PLUGIN_DATA="$(tmpdir)" bash "$HOOK")
  assert_not_contains "$(shown "$out")" "✗"
else
  skip "pas de plugins installés sur cette machine"
fi

finish
