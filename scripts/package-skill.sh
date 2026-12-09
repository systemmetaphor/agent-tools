#!/usr/bin/env bash
# Package a skill folder as a .zip for upload to claude.ai or the Claude API.
# Usage: scripts/package-skill.sh <skill-name>   (e.g. crypto-audit)
# Output: dist/<skill-name>.zip, with the skill folder at the zip root.
set -euo pipefail

name="${1:?usage: $0 <skill-name>}"
root="$(cd "$(dirname "$0")/.." && pwd)"
skill_dir="$(find "$root/plugins" -type d -path "*/skills/$name" | head -n 1)"

if [[ -z "$skill_dir" || ! -f "$skill_dir/SKILL.md" ]]; then
  echo "Skill '$name' not found under plugins/*/skills/" >&2
  exit 1
fi

mkdir -p "$root/dist"
rm -f "$root/dist/$name.zip"
(cd "$(dirname "$skill_dir")" && zip -qr "$root/dist/$name.zip" "$name")
echo "Created dist/$name.zip"
