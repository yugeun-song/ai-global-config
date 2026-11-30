#!/usr/bin/env bash
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
TARGET_HOME="$HOME"
GUARD_ONLY=0
APPROVAL_ONLY=0
ALL_TOOLS=0
DRY_RUN=0
TOOLS=()

usage() {
  cat <<'EOF'
Usage: setup-guards.sh [options]

Install or update the ai-global-config guard and apply the default approval
review (auto mode) settings for Codex CLI, Claude Code, Antigravity CLI (agy),
Gemini CLI and OpenCode. Existing models, reasoning settings, sandboxes and
other rules are preserved.

  --tool NAME       Target tool: codex, claude, agy, gemini or opencode
                    (repeatable; default: auto-detect installed tools).
  --all             Configure all five tools even if not yet detected.
  --guard-only      Install or update only the guard and hook/permission rules.
  --approval-only   Apply only the default approval review / auto mode settings.
  --home DIR        Target home directory (default: $HOME).
  --dry-run         Show planned changes without writing files.
  -h, --help        Show this help.

Notes:
  - Run this script in your own terminal when a tool blocks agents from editing
    its own settings (for example Antigravity CLI settings.json).
  - After updating Codex's hook, open /hooks in Codex and trust the new hook.
  - For root-protected OpenCode system policies, run:
      sudo bash guards/opencode-system-policy.sh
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
        codex|claude|agy|gemini|opencode) TOOLS+=("$2") ;;
        *)
          echo "Unknown tool: $2 (expected codex, claude, agy, gemini or opencode)" >&2
          exit 2
          ;;
      esac
      shift 2
      ;;
    --all)
      ALL_TOOLS=1
      shift
      ;;
    --guard-only)
      GUARD_ONLY=1
      shift
      ;;
    --approval-only)
      APPROVAL_ONLY=1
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

if [[ "$GUARD_ONLY" -eq 1 && "$APPROVAL_ONLY" -eq 1 ]]; then
  echo "Cannot combine --guard-only and --approval-only." >&2
  exit 2
fi

PY=""
PY_CMD=""
for candidate in python3 /usr/libexec/platform-python python; do
  path=$(command -v "$candidate" 2>/dev/null) || continue
  if [[ "$(uname -s)" == Darwin && "$path" == /usr/bin/python3 ]] && ! xcode-select -p >/dev/null 2>&1; then
    continue
  fi
  if "$path" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 6) else 1)' >/dev/null 2>&1; then
    PY="$path"
    if [[ "$candidate" == /* ]]; then
      PY_CMD="$candidate"
    elif [[ "$path" == *"/.pyenv/"* || "$path" == *"/.asdf/"* || "$path" == *"/.local/share/mise/"* || "$path" == *"/venv/"* || "$path" == *"/.venv/"* ]]; then
      PY_CMD="/usr/bin/python3"
      [[ -x "$PY_CMD" ]] || PY_CMD="$path"
    else
      PY_CMD="$candidate"
    fi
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
  TOOLS=(codex claude agy gemini opencode)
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
  if [[ -f "$TARGET_HOME/.gemini/settings.json" || -d "$TARGET_HOME/.gemini/hooks" ]] || command -v gemini >/dev/null 2>&1; then
    TOOLS+=(gemini)
  fi
  if [[ -d "$TARGET_HOME/.config/opencode" ]] || command -v opencode >/dev/null 2>&1; then
    TOOLS+=(opencode)
  fi
fi

if [[ "${#TOOLS[@]}" -eq 0 ]]; then
  echo "No supported AI tools detected under $TARGET_HOME. Pass --tool NAME or --all." >&2
  exit 1
fi

"$PY" - "$here" "$TARGET_HOME" "$CODEX_DIR" "$PY_CMD" "$GUARD_ONLY" "$APPROVAL_ONLY" "$DRY_RUN" "${TOOLS[@]}" <<'PY'
import hashlib
import json
import os
import re
import shutil
import stat
import sys
import tempfile
import time

try:
    import tomllib
except ImportError:
    tomllib = None

here = sys.argv[1]
target_home = os.path.abspath(sys.argv[2])
codex_dir = os.path.abspath(sys.argv[3])
py_cmd = sys.argv[4]
guard_only = sys.argv[5] == "1"
approval_only = sys.argv[6] == "1"
dry_run = sys.argv[7] == "1"
tools = list(dict.fromkeys(sys.argv[8:]))

guard_src = os.path.join(here, "guard.py")
with open(guard_src, "rb") as f:
    guard_bytes = f.read()
guard_sha = hashlib.sha256(guard_bytes).hexdigest()

JSONC_TOKEN = re.compile(r'"(?:\\.|[^"\\])*"|//[^\n]*|/\*.*?\*/|,(?=\s*[}\]])', re.S)
STAMP = time.strftime("%Y%m%d%H%M%S")
POSIX_HOME = target_home.replace("\\", "/")
POSIX_CODEX = codex_dir.replace("\\", "/")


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


def copy_guard(dst):
    if os.path.exists(dst):
        with open(dst, "rb") as f:
            if hashlib.sha256(f.read()).hexdigest() == guard_sha:
                print(f"  guard: up to date ({dst})")
                return False
    if dry_run:
        print(f"  guard: would copy {guard_src} -> {dst}")
        return True
    atomic_write(dst, guard_bytes, mode=0o644)
    with open(dst, "rb") as f:
        actual = hashlib.sha256(f.read()).hexdigest()
    if actual != guard_sha:
        sys.exit(f"SHA-256 mismatch after copying guard to {dst}")
    print(f"  guard: updated ({dst}, sha256={actual[:12]}...)")
    return True


def render_fragment(name, replace_codex=False):
    with open(os.path.join(here, name), encoding="utf-8") as f:
        text = f.read()
    text = text.replace("<python3>", py_cmd).replace("<home>", POSIX_HOME)
    if replace_codex:
        text = text.replace(f"{POSIX_HOME}/.codex", POSIX_CODEX)
    return json.loads(text)


def entry_mentions_guard(item):
    return "ai-global-config-guard.py" in json.dumps(item)


def merge_hook_list(cfg, event_name, desired_entries):
    hooks = cfg.get("hooks")
    if not isinstance(hooks, dict):
        hooks = {}
        cfg["hooks"] = hooks
    entries = hooks.get(event_name)
    if not isinstance(entries, list):
        entries = []
    filtered = [item for item in entries if not entry_mentions_guard(item)]
    new_entries = filtered + desired_entries
    changed = new_entries != entries
    hooks[event_name] = new_entries
    return changed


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
    has_reviewer = parsed is not None and "approvals_reviewer" in parsed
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
    guard_updated = False
    if not approval_only:
        guard_dst = os.path.join(codex_dir, "hooks", "ai-global-config-guard.py")
        guard_updated = copy_guard(guard_dst)
        hooks_path = os.path.join(codex_dir, "hooks.json")
        frag = render_fragment("codex-hooks.json", replace_codex=True)
        cfg = load_jsonc(hooks_path) if os.path.exists(hooks_path) else {}
        if merge_hook_list(cfg, "PreToolUse", frag["hooks"]["PreToolUse"]):
            write_json_file(hooks_path, cfg, default_mode=0o644)
            guard_updated = True
        else:
            print(f"  config: up to date ({hooks_path})")
    if not guard_only:
        update_codex_toml(os.path.join(codex_dir, "config.toml"))
    if guard_updated:
        print("  note: open /hooks in Codex and trust the updated hook.")


def setup_claude():
    print("[claude]")
    settings_path = os.path.join(target_home, ".claude", "settings.json")
    cfg = load_jsonc(settings_path) if os.path.exists(settings_path) else {}
    changed = False
    if not approval_only:
        guard_dst = os.path.join(target_home, ".claude", "hooks", "ai-global-config-guard.py")
        copy_guard(guard_dst)
        frag = render_fragment("claude-settings.json")
        if merge_hook_list(cfg, "PreToolUse", frag["hooks"]["PreToolUse"]):
            changed = True
    if not guard_only:
        perms = cfg.get("permissions")
        if not isinstance(perms, dict):
            perms = {}
            cfg["permissions"] = perms
        if perms.get("defaultMode") != "auto":
            perms["defaultMode"] = "auto"
            changed = True
            print(f"  approval: set permissions.defaultMode = \"auto\" in {settings_path}")
        else:
            print(f"  approval: already set in {settings_path}")
    if changed:
        write_json_file(settings_path, cfg, default_mode=0o600)
    elif not approval_only:
        print(f"  config: up to date ({settings_path})")


def setup_agy():
    print("[agy]")
    if not approval_only:
        guard_dst = os.path.join(target_home, ".gemini", "config", "hooks", "ai-global-config-guard.py")
        copy_guard(guard_dst)
        hooks_path = os.path.join(target_home, ".gemini", "config", "hooks.json")
        frag = render_fragment("agy-hooks.json")
        cfg = load_jsonc(hooks_path) if os.path.exists(hooks_path) else {}
        if cfg.get("ai-global-config-guard") != frag["ai-global-config-guard"]:
            cfg["ai-global-config-guard"] = frag["ai-global-config-guard"]
            write_json_file(hooks_path, cfg, default_mode=0o644)
        else:
            print(f"  config: up to date ({hooks_path})")


def setup_gemini():
    print("[gemini]")
    if approval_only:
        print("  approval: no default auto-review setting for Gemini CLI")
        return
    guard_dst = os.path.join(target_home, ".gemini", "hooks", "ai-global-config-guard.py")
    copy_guard(guard_dst)
    settings_path = os.path.join(target_home, ".gemini", "settings.json")
    frag = render_fragment("gemini-settings.json")
    cfg = load_jsonc(settings_path) if os.path.exists(settings_path) else {}
    if merge_hook_list(cfg, "BeforeTool", frag["hooks"]["BeforeTool"]):
        write_json_file(settings_path, cfg, default_mode=0o600)
    else:
        print(f"  config: up to date ({settings_path})")


def setup_opencode():
    print("[opencode]")
    if approval_only:
        print("  approval: keep existing permission rules (do not enable autoaccept)")
        return
    dst = os.path.join(target_home, ".config", "opencode", "opencode.jsonc")
    frag = load_jsonc(os.path.join(here, "opencode-permissions.json"))
    cfg = load_jsonc(dst) if os.path.exists(dst) else {"$schema": "https://opencode.ai/config.json"}
    changed = False

    legacy_edit_ask = {
        ("edit", "*opencode.json*", "ask"),
        ("edit", "*.opencode/*", "ask"),
    }
    perms = cfg.get("permissions")
    if not isinstance(perms, list):
        perms = []
    filtered_perms = [
        p for p in perms
        if not (isinstance(p, dict) and (p.get("action"), p.get("resource"), p.get("effect")) in legacy_edit_ask)
    ]
    new_perms = filtered_perms + [p for p in frag.get("permissions", []) if p not in filtered_perms]
    if new_perms != perms:
        cfg["permissions"] = new_perms
        changed = True

    legacy_env_resources = {
        f"{prefix}{pat}"
        for prefix in ("", "read:", "edit:", "shell:")
        for pat in ("*.env", "*.env *", "*.env.*", "*.env-*", "*.env_*")
    }
    policies = cfg.get("policies")
    if not isinstance(policies, list):
        policies = []
    filtered_policies = [
        p for p in policies
        if not (
            isinstance(p, dict)
            and p.get("action") == "tool.use"
            and p.get("effect") == "deny"
            and p.get("resource") in legacy_env_resources
        )
    ]
    new_policies = filtered_policies + [p for p in frag.get("policies", []) if p not in filtered_policies]
    if new_policies != policies:
        cfg["policies"] = new_policies
        changed = True

    if changed:
        write_json_file(dst, cfg, default_mode=0o644)
    else:
        print(f"  config: up to date ({dst})")
    print("  note: for root-protected policies, run: sudo bash guards/opencode-system-policy.sh")


dispatch = {
    "codex": setup_codex,
    "claude": setup_claude,
    "agy": setup_agy,
    "gemini": setup_gemini,
    "opencode": setup_opencode,
}
for tool in tools:
    dispatch[tool]()
PY

if [[ "$GUARD_ONLY" -eq 0 ]]; then
  for tool in "${TOOLS[@]}"; do
    if [[ "$tool" == "agy" ]]; then
      agy_args=(--dst "$TARGET_HOME/.gemini/antigravity-cli/settings.json")
      if [[ "$DRY_RUN" -eq 1 ]]; then
        agy_args+=(--dry-run)
      fi
      bash "$here/agy-permissions.sh" "${agy_args[@]}"
    fi
  done
fi

if [[ "$DRY_RUN" -eq 0 && "$APPROVAL_ONLY" -eq 0 ]]; then
  for tool in "${TOOLS[@]}"; do
    case "$tool" in
      codex|claude|agy|gemini)
        HOME="$TARGET_HOME" CODEX_HOME="$CODEX_DIR" "$PY" "$here/test_guard.py" --hook "$tool"
        ;;
    esac
  done
fi
