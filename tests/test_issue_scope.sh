#!/usr/bin/env bash
source "$(dirname "$0")/lib.sh"
SCRIPT="$ROOT/scripts/issue-scope.sh"

SCOPE_CONFIG='{
  "developer": "Camille",
  "apps": { "api": "api/", "web": "web/", "mobile": "mobile/" },
  "triage": {
    "labels": { "simple": "facile", "complex": "difficile" },
    "paths": {
      "contract": ["api/openapi/"],
      "migrations": ["api/migrations/"],
      "rights": ["api/src/**/Security/Voter/"],
      "shared": ["web/src/shared/", "mobile/src/shared/"]
    }
  }
}'

# Un repo neuf, un commit de base, puis les fichiers donnés modifiés sans commit.
scoped_repo() { # scoped_repo <config> <fichier>...
  local dir; dir=$(make_repo "$1"); shift
  for f in "$@"; do mkdir -p "$dir/$(dirname "$f")"; echo a >"$dir/$f"; done
  git -C "$dir" add -A >/dev/null; git -C "$dir" -c user.email=t@t -c user.name=t commit -q -m base
  for f in "$@"; do echo b >>"$dir/$f"; done
  echo "$dir"
}
run() { (cd "$1" && bash "$SCRIPT"); }

it "un diff dans une seule app, hors chemins sensibles : simple, sortie 0, avec le label de la config"
repo=$(scoped_repo "$SCOPE_CONFIG" web/src/tasks/list.ts)
out=$(run "$repo"); code=$?
assert_eq "$code" "0"
assert_contains "$out" "→ facile"
assert_contains "$out" "à juger"

it "deux apps : critère 1 tombé, sortie 1"
out=$(run "$(scoped_repo "$SCOPE_CONFIG" web/src/a.ts api/src/b.php)"); code=$?
assert_eq "$code" "1"
assert_contains "$out" "✗ une seule app : api, web"
assert_contains "$out" "→ difficile"

it "le contrat d'API touché : critère 2 nommé avec le fichier"
assert_contains "$(run "$(scoped_repo "$SCOPE_CONFIG" api/openapi/openapi.json)")" "✗ contrat d'API : api/openapi/openapi.json"

it "une migration : critère 3"
assert_contains "$(run "$(scoped_repo "$SCOPE_CONFIG" api/migrations/Version1.php)")" "✗ migration : api/migrations/Version1.php"

it "un voter sous un chemin à ** : critère 4 (droits)"
assert_contains "$(run "$(scoped_repo "$SCOPE_CONFIG" api/src/Platform/Security/Voter/TaskVoter.php)")" "✗ droits : api/src/Platform/Security/Voter/TaskVoter.php"

it "du code partagé : critère 4 (partagé)"
assert_contains "$(run "$(scoped_repo "$SCOPE_CONFIG" web/src/shared/date.ts)")" "✗ code partagé : web/src/shared/date.ts"

it "un fichier nouveau, pas encore suivi, compte aussi"
repo=$(scoped_repo "$SCOPE_CONFIG" web/src/a.ts); mkdir -p "$repo/api/migrations"; echo x >"$repo/api/migrations/V2.php"
assert_contains "$(run "$repo")" "✗ migration : api/migrations/V2.php"

it "sans apps dans la config : critère 1 incertain, donc complexe"
out=$(run "$(scoped_repo '{"triage":{"paths":{}}}' web/src/a.ts)"); code=$?
assert_eq "$code" "1"
assert_contains "$out" "incertain"

it "aucun changement : rien à classer, sortie 0"
repo=$(scoped_repo "$SCOPE_CONFIG" web/src/a.ts); git -C "$repo" checkout -q -- .
assert_contains "$(run "$repo")" "aucun fichier modifié"

it "sans config : message clair et sortie 2"
out=$(run "$(make_repo none)" 2>&1); code=$?
assert_contains "$out" "dev-workflow.json"
assert_eq "$code" "2"

finish
