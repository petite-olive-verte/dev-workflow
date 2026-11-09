#!/usr/bin/env bash
# Petits outils de test, sans dépendance (bash, jq, git).
set -uo pipefail
# Une session Claude Code exporte CLAUDE_PROJECT_DIR : sans ce unset, un test « sans config »
# lirait la config du projet de la session.
unset CLAUDE_PROJECT_DIR

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FAILS=0
CURRENT=""
# Un seul dossier temporaire par fichier de test, créé ici (pas dans un sous-shell) et supprimé à la sortie.
TEST_TMP=$(mktemp -d)
trap 'rm -rf "$TEST_TMP"' EXIT

it() { CURRENT="$1"; }
fail() { echo "  ✗ ${CURRENT} : $1"; FAILS=$((FAILS + 1)); }
pass() { echo "  ✓ ${CURRENT}"; }
skip() { echo "  ⚠ ${CURRENT} : sauté ($1)"; }

assert_eq() { [ "$1" = "$2" ] && pass || fail "attendu « $2 », obtenu « $1 »"; }
assert_contains() { case "$1" in *"$2"*) pass ;; *) fail "« $2 » absent de : $1" ;; esac; }
assert_not_contains() { case "$1" in *"$2"*) fail "« $2 » présent dans : $1" ;; *) pass ;; esac; }
assert_empty() { [ -z "$1" ] && pass || fail "sortie attendue vide, obtenu : $1"; }

tmpdir() { mktemp -d "$TEST_TMP/d.XXXXXX"; }

# Une config complète aux valeurs neutres : rien de tout cela n'existe dans le plugin.
FULL_CONFIG='{
  "name": "Projet Test",
  "developer": "Camille",
  "language": "anglais",
  "defaultBranch": "trunk",
  "epicBranchPrefix": "lot/",
  "project": { "owner": "owner-test", "number": 9 },
  "columns": { "inProgress": "En cours", "inReview": "En revue", "inEpic": "Dans le lot", "done": "Fini" }
}'

# Un dépôt git jetable. make_repo <config : full | none | un JSON | « cassée »> [branche]
make_repo() {
  local dir; dir=$(tmpdir)
  git -C "$dir" init -q -b "${2:-trunk}"
  git -C "$dir" -c user.email=t@t -c user.name=t commit -q --allow-empty -m init
  case "$1" in
    none) ;;
    full) mkdir -p "$dir/.claude"; echo "$FULL_CONFIG" >"$dir/.claude/dev-workflow.json" ;;
    cassée) mkdir -p "$dir/.claude"; echo '{ "developer": ' >"$dir/.claude/dev-workflow.json" ;;
    *) mkdir -p "$dir/.claude"; echo "$1" >"$dir/.claude/dev-workflow.json" ;;
  esac
  echo "$dir"
}

# Un faux `gh` sur le PATH : il rend les fichiers JSON désignés par les variables GH_*.
stub_gh() {
  local bin; bin=$(tmpdir)
  cat >"$bin/gh" <<'SH'
#!/usr/bin/env bash
case "$1 $2" in
  "repo view")  echo "owner-test/repo-test" ;;
  "pr view")    cat "$GH_PR_JSON" ;;
  "issue view") cat "$GH_ISSUE_JSON" ;;
  "issue list") printf '%s\n' $GH_ISSUE_NUMBERS ;;
  "api graphql") cat "$GH_GRAPHQL_JSON" ;;
  *) echo "gh factice : commande inattendue « $* »" >&2; exit 9 ;;
esac
SH
  chmod +x "$bin/gh"
  echo "$bin"
}

finish() {
  if [ "$FAILS" -eq 0 ]; then echo "OK"; exit 0; fi
  echo "$FAILS échec(s)"; exit 1
}
