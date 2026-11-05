#!/usr/bin/env bash
# PostToolUse(Write|Edit) : Prettier sur le fichier édité, avec le Prettier de l'app qui le porte.
# Non bloquant. L'API (PHP) tourne dans Docker : son formatage passe par `composer check`, pas ici.
set -uo pipefail

f=$(jq -r '.tool_input.file_path // ""' 2>/dev/null || true)
[ -n "$f" ] && [ -f "$f" ] || exit 0

root="${CLAUDE_PROJECT_DIR:-.}"
case "$f" in
  "$root"/web/*)    app="$root/web" ;;
  "$root"/mobile/*) app="$root/mobile" ;;
  *) exit 0 ;;
esac

case "$f" in
  *.ts|*.tsx|*.js|*.jsx|*.json|*.css|*.md) ;;
  *) exit 0 ;;
esac

# Les types générés et le contrat OpenAPI ne se reformatent pas à la main.
case "$f" in
  */node_modules/*|*/generated/*|*openapi*.json) exit 0 ;;
esac

prettier="$app/node_modules/.bin/prettier"
[ -x "$prettier" ] || exit 0
(cd "$app" && "$prettier" --write "$f" >/dev/null 2>&1) || true
exit 0
