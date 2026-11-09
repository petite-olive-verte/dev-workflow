# Lecture de .claude/dev-workflow.json, la config du repo qui adopte le workflow.
# À sourcer, pas à exécuter : `source "<racine du plugin>/scripts/config.sh"`.
#
#   dw_root             la racine du repo courant (toplevel git du répertoire courant)
#   dw_config_file      le chemin de la config ; échoue (code 1) si elle n'existe pas
#   dw_get <chemin jq>  une valeur de la config, sinon le défaut ci-dessous ; null et "" comptent comme absents
#   dw_require_config   pour un script : « ✗ » et sortie 2 sans config (1 reste réservé aux contrôles en échec)
#   dw_developer, dw_to_developer, dw_of_developer, dw_in_language   les tournures françaises, avec ou sans nom

# Les défauts, en un seul endroit (le README les reprend dans son tableau).
DW_DEFAULTS='{
  "name": "de développement",
  "developer": "",
  "language": "",
  "defaultBranch": "main",
  "epicBranchPrefix": "epic/",
  "columns": { "inProgress": "In progress", "inReview": "In review", "inEpic": "In epic", "done": "Done" }
}'

dw_root() {
  git rev-parse --show-toplevel 2>/dev/null || pwd
}

dw_config_file() {
  local f; f="$(dw_root)/.claude/dev-workflow.json"
  [ -f "$f" ] || return 1
  echo "$f"
}

dw_get() {
  local f cfg='{}'
  if f=$(dw_config_file); then
    jq -e . "$f" >/dev/null 2>&1 && cfg=$(cat "$f")
  fi
  jq -rn --argjson c "$cfg" --argjson d "$DW_DEFAULTS" \
    "((\$c | $1) | select(. != null and . != \"\")) // (\$d | $1) // \"\""
}

dw_require_config() {
  dw_config_file >/dev/null && return 0
  echo "✗ Pas de .claude/dev-workflow.json dans $(dw_root) : ce repo n'a pas adopté le workflow (lancer /dev-workflow:setup-dev-workflow)." >&2
  exit 2
}

dw_developer() { local d; d=$(dw_get .developer); echo "${d:-le développeur}"; }
dw_to_developer() { local d; d=$(dw_get .developer); [ -n "$d" ] && echo "à $d" || echo "au développeur"; }
dw_of_developer() {
  local d; d=$(dw_get .developer)
  case "$d" in
    "") echo "du développeur" ;;
    [AEIOUYHaeiouyhÉÈÊÀÂÎÔéèêàâîô]*) echo "d'$d" ;;
    *) echo "de $d" ;;
  esac
}
dw_in_language() { local l; l=$(dw_get .language); [ -n "$l" ] && echo "en $l" || echo "dans la langue du repo"; }
