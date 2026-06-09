#!/usr/bin/env bash
set -euo pipefail

CONFIG="${SKILL_SYNC_CONFIG:-$HOME/.cursor/skill-sync.config.json}"
NAME=""
FROM=""
REMOTE=""
PUSH=false
BRANCH="main"

usage() {
  echo "Usage: sync-skill.sh --name NAME --from PATH [--remote URL] [--push] [--branch main]"
  exit 1
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --name) NAME="$2"; shift 2 ;;
    --from) FROM="$2"; shift 2 ;;
    --remote) REMOTE="$2"; shift 2 ;;
    --push) PUSH=true; shift ;;
    --branch) BRANCH="$2"; shift 2 ;;
    -h|--help) usage ;;
    *) echo "Unknown: $1"; usage ;;
  esac
done

[[ -n "$NAME" && -n "$FROM" ]] || usage
[[ -f "$FROM/SKILL.md" ]] || { echo "Missing SKILL.md in $FROM"; exit 1; }
[[ -f "$CONFIG" ]] || { echo "Missing config: $CONFIG"; exit 1; }

HUB=$(python3 -c "import json; print(json.load(open('$CONFIG'))['hubPath'])")
SYMLINK=$(python3 -c "import json; print(json.load(open('$CONFIG')).get('symlinkToCursor', True))")
CURSOR_SKILLS=$(python3 -c "import json; print(json.load(open('$CONFIG')).get('cursorSkillsPath', '$HOME/.cursor/skills'))")
DEFAULT_REMOTE=$(python3 -c "import json; print(json.load(open('$CONFIG')).get('defaultRemote', '') or '')")
DEFAULT_BRANCH=$(python3 -c "import json; print(json.load(open('$CONFIG')).get('defaultBranch', 'main') or 'main')")
PREFIX=$(python3 -c "import json; print(json.load(open('$CONFIG')).get('commitPrefix', 'skill:') or 'skill:')")

[[ -z "$REMOTE" ]] && REMOTE="$DEFAULT_REMOTE"
[[ "$BRANCH" == "main" && "$DEFAULT_BRANCH" != "main" ]] && BRANCH="$DEFAULT_BRANCH"

DEST="$HUB/$NAME"
mkdir -p "$HUB"

rsync -a --delete \
  --exclude '.DS_Store' \
  --exclude 'node_modules' \
  --exclude '.git' \
  "$FROM/" "$DEST/"

if [[ ! -d "$HUB/.git" ]]; then
  git -C "$HUB" init -b "$BRANCH"
  if [[ -n "$REMOTE" ]]; then
    git -C "$HUB" remote add origin "$REMOTE" 2>/dev/null || git -C "$HUB" remote set-url origin "$REMOTE"
  fi
fi

git -C "$HUB" add "$NAME"
git -C "$HUB" commit -m "${PREFIX} update ${NAME}

来源: ${FROM}" || echo "Nothing to commit"

if [[ "$SYMLINK" == "True" || "$SYMLINK" == "true" ]]; then
  mkdir -p "$CURSOR_SKILLS"
  ln -sfn "$DEST" "$CURSOR_SKILLS/$NAME"
fi

if $PUSH; then
  [[ -n "$REMOTE" ]] || { echo "No remote; set defaultRemote or pass --remote"; exit 1; }
  git -C "$HUB" push -u origin "$BRANCH"
fi

echo "OK: $NAME -> $DEST"
if [[ "$SYMLINK" == "True" || "$SYMLINK" == "true" ]]; then
  echo "Symlink: $CURSOR_SKILLS/$NAME"
fi
