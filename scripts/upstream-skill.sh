#!/usr/bin/env bash
# Le chemin du SKILL.md d'un skill amont installé. Lecture seule.
#   upstream-skill.sh <plugin@marketplace> <skill>
# Le cache des plugins est versionné (…/<plugin>/<version>/) : on lit installPath dans installed_plugins.json
# au lieu de deviner le chemin. Sort en 1, avec un message, si l'amont ou le skill manque.
set -uo pipefail

id="${1:?usage: upstream-skill.sh <plugin@marketplace> <skill>}"
skill="${2:?usage: upstream-skill.sh <plugin@marketplace> <skill>}"
installed="${DW_INSTALLED_PLUGINS:-${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins/installed_plugins.json}"

path=$(jq -r --arg id "$id" '.plugins[$id][0].installPath // empty' "$installed" 2>/dev/null)
if [ -z "$path" ] || [ ! -d "$path" ]; then echo "✗ ${id} non installé" >&2; exit 1; fi

found=$(find "$path" -path "*/skills/*" -name SKILL.md -not -path '*/node_modules/*' 2>/dev/null \
  | while IFS= read -r f; do [ "$(basename "$(dirname "$f")")" = "$skill" ] && echo "$f"; done | head -1)
if [ -z "$found" ]; then echo "✗ ${skill} introuvable dans ${id} (${path})" >&2; exit 1; fi
echo "$found"
