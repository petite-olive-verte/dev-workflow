#!/usr/bin/env bash
# Les critères mécaniques du tri simple / complexe, sur les changements du repo. Lecture seule.
#   issue-scope.sh [<base>]   compare l'arbre de travail (indexé ou non, fichiers nouveaux compris) à <base> (HEAD par défaut)
#   issue-scope.sh --shared [<base>]   seulement les critères 2 à 4 : le déclencheur de /dev-workflow:blast-radius
# Critères vérifiés : 1. une seule app ; 2. pas de contrat d'API ; 3. pas de migration ; 4. ni droits ni code partagé.
# Les critères 5 (écran ou parcours hors maquette) et 6 (comportement en une phrase) restent à juger.
# Sort en 0 si les quatre tiennent, en 1 si l'un tombe ou reste incertain, en 2 sans .claude/dev-workflow.json.
set -uo pipefail
source "$(dirname "$0")/config.sh" || { echo "✗ config.sh introuvable : plugin incomplet"; exit 2; }
dw_require_config

shared_only=0
if [ "${1:-}" = "--shared" ]; then shared_only=1; shift; fi
base="${1:-HEAD}"
cfg=$(dw_config_file)
label_simple=$(dw_get .triage.labels.simple); label_simple=${label_simple:-simple}
label_complex=$(dw_get .triage.labels.complex); label_complex=${label_complex:-complexe}

files=$( { git diff --name-only "$base" 2>/dev/null; git ls-files --others --exclude-standard; } | sort -u)
if [ -z "$files" ]; then echo "aucun fichier modifié par rapport à $base : rien à classer"; exit 0; fi

# matches <fichier> <motifs…> : vrai si le fichier commence par l'un des motifs (glob accepté, ** compris)
matches() { local f=$1 p; shift; for p in "$@"; do [ -n "$p" ] || continue; [[ "$f" == $p* ]] && return 0; done; return 1; }
paths_of() { jq -r --arg k "$1" '.triage.paths[$k] // [] | .[]' "$cfg"; }

fail=0
ko() { echo "✗ $1"; fail=1; }
ok() { echo "✓ $1"; }

# 1. une seule app (pas en --shared)
if [ "$shared_only" -eq 1 ]; then
  :
elif [ "$(jq -r '.apps // {} | length' "$cfg")" -eq 0 ]; then
  ko "une seule app : incertain (pas de clé « apps » dans la config)"
else
  apps=$(while IFS= read -r f; do
           jq -r --arg f "$f" '.apps | to_entries[] | select(.value as $p | $f | startswith($p)) | .key' "$cfg"
         done <<<"$files" | sort -u | paste -sd, - | sed 's/,/, /g')
  if [ "$(tr ',' '\n' <<<"$apps" | grep -c .)" -le 1 ]; then ok "une seule app : ${apps:-aucune}"
  else ko "une seule app : $apps"; fi
fi

# 2 à 4. les chemins sensibles
check() { # check <clé> <libellé>
  local hits=() pats=() f p
  while IFS= read -r p; do pats+=("$p"); done < <(paths_of "$1")   # pas de mapfile : bash 3.2 sur macOS
  while IFS= read -r f; do matches "$f" "${pats[@]+"${pats[@]}"}" && hits+=("$f"); done <<<"$files"
  if [ ${#hits[@]} -gt 0 ]; then ko "$2 : $(printf '%s, ' "${hits[@]}" | sed 's/, $//')"; else ok "$2 : rien"; fi
}
check contract "contrat d'API"
check migrations "migration"
check rights "droits"
check shared "code partagé"

if [ "$shared_only" -eq 1 ]; then
  if [ "$fail" -eq 0 ]; then echo "→ diff hors partagé : skip: blast-radius"; else echo "→ /dev-workflow:blast-radius avant code-review"; fi
  exit "$fail"
fi
echo "à juger : 5. aucun écran ni parcours hors maquette ; 6. le comportement tient en une phrase vérifiable"
if [ "$fail" -eq 0 ]; then echo "→ ${label_simple} (si 5 et 6 tiennent)"; else echo "→ ${label_complex}"; fi
exit "$fail"
