#!/usr/bin/env bash
# 웹 빌드를 build/web 에 만든다. 고도 실행 파일은 GODOT 으로 바꿀 수 있다.
set -e
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../../Godot_v4.7.2-stable_win64.exe}"
mkdir -p build/web && touch build/.gdignore build/web/.nojekyll
"$GODOT" --headless --path . --export-release Web build/web/index.html
cp web/cover.png player/paper.png web/licenses.txt build/web/
ls -la build/web
