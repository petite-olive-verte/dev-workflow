#!/usr/bin/env bash
# SessionStart : les skills amont que le cycle appelle existent-ils encore, et qu'est-ce qui a changé ?
# - un skill de upstream.json introuvable, ou un amont désinstallé : « ✗ », en tête, montré à l'utilisateur ;
# - une nouvelle version, des skills ajoutés ou retirés depuis la session précédente : une ligne par amont, dite une fois ;
# - rien de changé : rien.
# Lecture de fichiers locaux seulement (aucun réseau). L'état vit dans ${CLAUDE_PLUGIN_DATA}, hors des dépôts.
# Sans .claude/dev-workflow.json dans le repo, le hook se tait.
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)   # avant tout cd : $0 peut être relatif
source "$here/../scripts/config.sh" || exit 0

cat >/dev/null
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
dw_config_file >/dev/null || exit 0

installed="${DW_INSTALLED_PLUGINS:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json}"
upstream="${DW_UPSTREAM:-$here/../upstream.json}"
data="${CLAUDE_PLUGIN_DATA:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/data/dev-workflow}"
state="$data/upstream-state.json"
[ -f "$upstream" ] || exit 0
[ -f "$installed" ] || installed=/dev/null

previous='{}'
[ -f "$state" ] && jq -e . "$state" >/dev/null 2>&1 && previous=$(cat "$state")

missing=()
changes=()
current='{}'
while IFS= read -r id; do
  path=$(jq -r --arg id "$id" '.plugins[$id][0].installPath // empty' "$installed" 2>/dev/null)
  if [ -z "$path" ] || [ ! -d "$path" ]; then
    missing+=("✗ ${id} : non installé (le cycle appelle ses skills)")
    continue
  fi
  version=$(jq -r --arg id "$id" '.plugins[$id][0].version // ""' "$installed")
  sha=$(jq -r --arg id "$id" '.plugins[$id][0].gitCommitSha // "" | .[0:7]' "$installed")
  skills=$(find "$path" -name SKILL.md -path '*/skills/*' -not -path '*/node_modules/*' 2>/dev/null \
    | while IFS= read -r f; do basename "$(dirname "$f")"; done | sort -u | jq -R . | jq -sc .)

  while IFS= read -r s; do
    jq -e --arg s "$s" 'index($s) != null' <<<"$skills" >/dev/null || missing+=("✗ ${id} : ${s} introuvable (appelé par le cycle)")
  done < <(jq -r --arg id "$id" '.[$id][]' "$upstream")

  before=$(jq -c --arg id "$id" '.[$id] // empty' <<<"$previous")
  if [ -n "$before" ]; then
    line=$(jq -rn --arg id "$id" --argjson b "$before" --arg v "$version" --arg sha "$sha" --argjson now "$skills" '
      ([$now[] | select(. as $x | $b.skills | index($x) | not)]) as $added |
      ([$b.skills[] | select(. as $x | $now | index($x) | not)]) as $removed |
      (if $b.version != $v then "\($b.version) → \($v)"
       elif $b.sha != $sha then "commit \($b.sha) → \($sha)" else "" end) as $what |
      if $what == "" and ($added | length) == 0 and ($removed | length) == 0 then ""
      else "\($id) : \(if $what == "" then "mêmes version et commit" else $what end)"
        + (if ($added | length) > 0 then " ; ajouté : \($added | join(", "))" else "" end)
        + (if ($removed | length) > 0 then " ; retiré : \($removed | join(", "))" else "" end)
      end')
    [ -n "$line" ] && changes+=("$line")
  fi
  current=$(jq -c --arg id "$id" --arg v "$version" --arg sha "$sha" --argjson s "$skills" \
    '.[$id] = {version:$v, sha:$sha, skills:$s}' <<<"$current")
done < <(jq -r 'keys[]' "$upstream")

mkdir -p "$data" 2>/dev/null && printf '%s\n' "$current" >"$state.tmp" 2>/dev/null && mv "$state.tmp" "$state"

[ ${#missing[@]} -eq 0 ] && [ ${#changes[@]} -eq 0 ] && exit 0

lines=()
[ ${#missing[@]} -gt 0 ] && lines+=("${missing[@]}")
[ ${#changes[@]} -gt 0 ] && lines+=("Amonts mis à jour depuis la session précédente :" "${changes[@]}")
context=$(printf '%s\n' "${lines[@]}")
shown=""
[ ${#missing[@]} -gt 0 ] && shown=$(printf '%s\n' "${missing[@]}")

jq -n --arg c "$context" --arg s "$shown" '
  {hookSpecificOutput:{hookEventName:"SessionStart", additionalContext:$c}}
  + (if $s == "" then {} else {systemMessage:$s} end)'
exit 0
