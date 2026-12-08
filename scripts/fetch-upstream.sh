#!/usr/bin/env bash
# Кладёт веб-слой апстрима (web/, extras/) в Resources/ так, как он есть.
# Ничего в JS не правится: подмена канала живёт в Swift (Bridge.shim).
#
# Если апстрим-репозиторий приватный, задай секрет UPSTREAM_TOKEN (GitHub PAT
# с правом чтения этого репозитория). Если веб-слой уже лежит в Resources/Web,
# скрипт не упадёт, а соберёт с тем, что есть.
set -euo pipefail

REPO="fucksynth/spaceten-web-desktop"
TAG="${SPACETEN_TAG:-v0.6.2}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST="$ROOT/Resources"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

get() {
  local ref="$1" out="$2"
  local url="https://codeload.github.com/$REPO/tar.gz/$ref"
  if [ -n "${GITHUB_TOKEN:-}" ]; then
    curl -fSsL --retry 3 --retry-delay 2 \
      -H "Authorization: Bearer $GITHUB_TOKEN" \
      "$url" -o "$out"
  else
    curl -fSsL --retry 3 --retry-delay 2 "$url" -o "$out"
  fi
}

have_local() { [ -s "$DEST/Web/core.js" ] && [ -s "$DEST/Web/theme.js" ]; }

if ! get "refs/tags/$TAG" "$TMP/src.tgz" 2>/dev/null; then
  if ! get "refs/heads/main" "$TMP/src.tgz" 2>/dev/null; then
    if have_local; then
      echo "! апстрим недоступен, собираю с уже вшитым веб-слоем из Resources/Web"
      exit 0
    fi
    echo "! не смог скачать $REPO (нет тега, нет сети или приватный репозиторий без UPSTREAM_TOKEN)" >&2
    exit 1
  fi
fi

tar -xzf "$TMP/src.tgz" -C "$TMP"
SRC="$(find "$TMP" -maxdepth 1 -type d -name 'spaceten-web-desktop-*' | head -1)"
[ -n "$SRC" ] || { echo "не разобрал архив"; exit 1; }

mkdir -p "$DEST/Web" "$DEST/Extras"
cp -f "$SRC"/web/core.js "$SRC"/web/frame.js "$SRC"/web/site.js \
      "$SRC"/web/panel.js "$SRC"/web/mood.js "$SRC"/web/theme.js \
      "$DEST/Web/"
[ -f "$SRC/web/wait.html" ] && cp -f "$SRC/web/wait.html" "$DEST/Web/"
[ -f "$SRC/web/icon.txt" ] && cp -f "$SRC/web/icon.txt" "$DEST/Web/"
[ -d "$SRC/extras" ] && cp -Rf "$SRC/extras/." "$DEST/Extras/"
for f in LICENSE LICENSE.md; do
  [ -f "$SRC/$f" ] && cp -f "$SRC/$f" "$DEST/UPSTREAM-LICENSE" && break
done

echo "-> в сборке:"
ls -la "$DEST/Web" | sed 's/^/   /'
for f in core frame site panel mood theme; do
  [ -s "$DEST/Web/$f.js" ] || { echo "нет $f.js"; exit 1; }
done
echo "-> готово"
