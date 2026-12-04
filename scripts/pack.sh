#!/usr/bin/env bash
# claude.aiへアップロードするzipをdist/に作る。引数なしなら全スキル。
set -euo pipefail
cd "$(dirname "$0")/../skills"
mkdir -p ../dist
targets=("$@"); [ ${#targets[@]} -eq 0 ] && targets=(*/)
for d in "${targets[@]}"; do
  name="${d%/}"
  [ -f "$name/SKILL.md" ] || { echo "skip: $name (SKILL.md なし)" >&2; continue; }
  rm -f "../dist/$name.zip"
  zip -qr "../dist/$name.zip" "$name"
  echo "dist/$name.zip"
done
