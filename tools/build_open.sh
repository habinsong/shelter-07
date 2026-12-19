#!/bin/sh
# 새 이름으로 빌드하고 경로를 출력한다(Studio가 열린 파일을 덮어쓰는 문제 방지).
cd "$(dirname "$0")/.." || exit 1
n=$(date +%H%M%S)
rojo build -o "build/dev_$n.rbxl" >/dev/null && echo "$PWD/build/dev_$n.rbxl"
