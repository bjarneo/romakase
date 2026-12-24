#!/usr/bin/env bash
#
# Check the shaders in community/shaders. Each one must compile for a PC, which
# has OpenGL 3.3, and for a handheld, which has OpenGL ES 3.0.
#
# Needs glslangValidator (Arch: glslang, Debian and Ubuntu: glslang-tools).
#
# Usage: ./scripts/test-shaders.sh [shader.glsl ...]
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

files=("$@")
if ((${#files[@]} == 0)); then files=("$ROOT"/community/shaders/*/shader.glsl); fi

# The player writes the same first lines, see shader_header() in gl_api.cpp.
declare -A header=(
  [PC]=$'#version 330 core\n'
  [handheld]=$'#version 300 es\nprecision highp float;\n'
)
failed=0
for file in "${files[@]}"; do
  for target in PC handheld; do
    { printf '%s' "${header[$target]}"; cat "$file"; } >"$TMP/shader.frag"
    if glslangValidator "$TMP/shader.frag" >"$TMP/log"; then
      echo "PASS  ${file#"$ROOT/"} on a $target"
    else
      echo "FAIL  ${file#"$ROOT/"} on a $target"
      grep ERROR "$TMP/log"
      failed=1
    fi
  done
done
exit "$failed"
