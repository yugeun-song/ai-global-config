#!/usr/bin/env bash
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
TARGET_HOME="$HOME"
ALL_TOOLS=0
DRY_RUN=0
TOOLS=()

usage() {
  cat <<'EOF'
Usage: setup-approval.sh [options]

Apply the default approval review (auto mode) settings for Codex CLI,
Claude Code and Antigravity CLI (agy). Existing models, reasoning settings,
sandboxes and other rules are preserved.

  --tool NAME       Target tool: codex, claude or agy
                    (repeatable; default: auto-detect installed tools).
  --all             Configure all three tools even if not yet detected.
  --home DIR        Target home directory (default: $HOME).
  --dry-run         Show planned changes without writing files.
  -h, --help        Show this help.

Notes:
  - Run this script in your own terminal when a tool blocks agents from editing
    its own settings (for example Antigravity CLI settings.json).
EOF
}

need_value() {
  if [[ $# -lt 2 || -z "$2" ]]; then
    echo "Missing value for $1" >&2
    usage >&2
    exit 2
  fi
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --tool)
      need_value "$@"
      case "$2" in
        codex|claude|agy) TOOLS+=("$2") ;;
        *)
          echo "Unknown tool: $2 (expected codex, claude or agy)" >&2
          exit 2
          ;;
      esac
      shift 2
      ;;
    --all)
      ALL_TOOLS=1
      shift
      ;;
    --home)
      need_value "$@"
      TARGET_HOME="$2"
      shift 2
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 2
      ;;
  esac
done

PY=""
for candidate in python3 /usr/libexec/platform-python python; do
  path=$(command -v "$candidate" 2>/dev/null) || continue
  if [[ "$(uname -s)" == Darwin && "$path" == /usr/bin/python3 ]] && ! xcode-select -p >/dev/null 2>&1; then
    continue
  fi
  if "$path" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 6) else 1)' >/dev/null 2>&1; then
    PY="$path"
    break
  fi
done
if [[ -z "$PY" ]]; then
  echo "Python 3.6 or later is needed as python3, /usr/libexec/platform-python or python." >&2
  exit 1
fi

CODEX_DIR="${CODEX_HOME:-$TARGET_HOME/.codex}"
if [[ "$TARGET_HOME" != "$HOME" ]]; then
  CODEX_DIR="$TARGET_HOME/.codex"
fi

if [[ "$ALL_TOOLS" -eq 1 ]]; then
  TOOLS=(codex claude agy)
elif [[ "${#TOOLS[@]}" -eq 0 ]]; then
  if [[ -d "$CODEX_DIR" ]] || command -v codex >/dev/null 2>&1; then
    TOOLS+=(codex)
  fi
  if [[ -d "$TARGET_HOME/.claude" ]] || command -v claude >/dev/null 2>&1; then
    TOOLS+=(claude)
  fi
  if [[ -d "$TARGET_HOME/.gemini/config" || -d "$TARGET_HOME/.gemini/antigravity-cli" ]] || command -v agy >/dev/null 2>&1; then
    TOOLS+=(agy)
  fi
fi

if [[ "${#TOOLS[@]}" -eq 0 ]]; then
  echo "No supported AI tools detected under $TARGET_HOME. Pass --tool NAME or --all." >&2
  exit 1
fi

"$PY" - "$TARGET_HOME" "$CODEX_DIR" "$DRY_RUN" "$here" "${TOOLS[@]}" <<'PY'
import json
import os
import re
import shutil
import stat
import subprocess
import sys
import tempfile
import time

try:
    import tomllib
except ImportError:
    tomllib = None

target_home = os.path.abspath(sys.argv[1])
codex_dir = os.path.abspath(sys.argv[2])
dry_run = sys.argv[3] == "1"
script_dir = os.path.abspath(sys.argv[4])
tools = list(dict.fromkeys(sys.argv[5:]))

JSONC_TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*.*?\*/|,(?=\s*[}\]])', re.S)
STAMP = time.strftime("%Y%m%d%H%M%S")


def load_jsonc(path):
    with open(path, encoding="utf-8-sig") as f:
        text = f.read()
    cleaned = JSONC_TOKEN.sub(lambda m: m.group() if m.group().startswith('"') else "", text)
    return json.loads(cleaned)


def backup_file(path):
    if dry_run or not os.path.exists(path):
        return None
    backup = f"{path}.bak.{STAMP}"
    shutil.copy2(path, backup)
    return backup


def atomic_write(path, content_bytes, mode=0o600):
    if os.path.exists(path):
        mode = stat.S_IMODE(os.stat(path).st_mode)
    parent = os.path.dirname(os.path.abspath(path))
    os.makedirs(parent, exist_ok=True)
    fd, tmp = tempfile.mkstemp(dir=parent, prefix=".agc-tmp.")
    try:
        with os.fdopen(fd, "wb") as f:
            f.write(content_bytes)
        os.chmod(tmp, mode)
        os.replace(tmp, path)
    except Exception:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


def write_json_file(path, data, default_mode=0o600):
    encoded = (json.dumps(data, indent=2, ensure_ascii=False) + "\n").encode("utf-8")
    json.loads(encoded.decode("utf-8"))
    if dry_run:
        print(f"  config: would update {path}")
        return
    bak = backup_file(path)
    if bak:
        print(f"  backup: {bak}")
    atomic_write(path, encoded, mode=default_mode)
    print(f"  config: updated {path}")


def update_codex_toml(path):
    if os.path.exists(path):
        with open(path, "r", encoding="utf-8") as f:
            text = f.read()
    else:
        text = ""

    parsed = tomllib.loads(text) if (tomllib and text.strip()) else None
    has_policy = parsed is not None and "approval_policy" in parsed
    if parsed is not None and parsed.get("approvals_reviewer") == "auto_review" and has_policy:
        print(f"  approval: already set in {path}")
        return False

    lines = text.splitlines(keepends=True)
    first_table = len(lines)
    for i, line in enumerate(lines):
        if line.lstrip().startswith("["):
            first_table = i
            break

    top = lines[:first_table]
    rest = lines[first_table:]
    reviewer_re = re.compile(r"^\s*approvals_reviewer\s*=")
    policy_re = re.compile(r"^\s*approval_policy\s*=")

    new_top = []
    found_reviewer = False
    found_policy = False
    for line in top:
        if reviewer_re.match(line):
            new_top.append('approvals_reviewer = "auto_review"\n')
            found_reviewer = True
        else:
            if policy_re.match(line):
                found_policy = True
            new_top.append(line)

    insert = []
    if not found_policy and not has_policy:
        insert.append('approval_policy = "on-request"\n')
    if not found_reviewer:
        insert.append('approvals_reviewer = "auto_review"\n')

    if insert:
        insert_idx = len(new_top)
        while insert_idx > 0 and new_top[insert_idx - 1].strip() == "":
            insert_idx -= 1
        new_top = new_top[:insert_idx] + insert + new_top[insert_idx:]

    new_text = "".join(new_top + rest)
    if new_text == text:
        print(f"  approval: already set in {path}")
        return False

    if tomllib is not None:
        after = tomllib.loads(new_text)
        if after.get("approvals_reviewer") != "auto_review":
            sys.exit(f"Failed to verify approvals_reviewer in {path}")
        if "approval_policy" not in after:
            sys.exit(f"Failed to verify approval_policy in {path}")
        if parsed is not None:
            for k, v in parsed.items():
                if k not in ("approvals_reviewer", "approval_policy") and after.get(k) != v:
                    sys.exit(f"Unexpected change to key {k} in {path}")

    if dry_run:
        print(f"  approval: would set approvals_reviewer = \"auto_review\" in {path}")
        return True
    bak = backup_file(path)
    if bak:
        print(f"  backup: {bak}")
    atomic_write(path, new_text.encode("utf-8"), mode=0o600)
    print(f"  approval: updated {path} (approvals_reviewer = \"auto_review\")")
    return True


def setup_codex():
    print("[codex]")
    update_codex_toml(os.path.join(codex_dir, "config.toml"))


def setup_claude():
    print("[claude]")
    settings_path = os.path.join(target_home, ".claude", "settings.json")
    cfg = load_jsonc(settings_path) if os.path.exists(settings_path) else {}
    perms = cfg.get("permissions")
    if not isinstance(perms, dict):
        perms = {}
        cfg["permissions"] = perms
    if perms.get("defaultMode") == "auto":
        print(f"  approval: already set in {settings_path}")
        return
    perms["defaultMode"] = "auto"
    print(f"  approval: set permissions.defaultMode = \"auto\" in {settings_path}")
    write_json_file(settings_path, cfg, default_mode=0o600)


def setup_agy():
    print("[agy]", flush=True)
    agy_script = os.path.join(script_dir, "agy-permissions.sh")
    cmd = ["bash", agy_script, "--dst", os.path.join(target_home, ".gemini", "antigravity-cli", "settings.json")]
    if dry_run:
        cmd.append("--dry-run")
    subprocess.run(cmd, check=True)


dispatch = {
    "codex": setup_codex,
    "claude": setup_claude,
    "agy": setup_agy,
}
for tool in tools:
    dispatch[tool]()
PY
