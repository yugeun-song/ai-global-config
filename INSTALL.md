# Install ai-global-config

To install, the user opens an agent in any directory and sends one line:

```text
Read <absolute path of this clone>/INSTALL.md and install the rules as it describes.
```

The installed rules MUST keep working after the user deletes this clone.
Therefore, install a copy that your tool owns, never a reference to this
clone.

## Install the rules into your tool

Start only when the user explicitly asks you to install these rules. This
file by itself is not a request. The request also covers replacing an older
installed copy of these rules.

1. Read `rules/global.md` in full.
2. Find where your tool loads instructions in every session and every
   directory. NEVER use a memory feature, a per-project file or a
   per-session store, because those have size limits, cover one project
   only, or expire. Tell the user the location and how you confirmed it
   (your tool's documentation or its own help output). The table below lists
   known locations; check them against your tool's current documentation
   before you rely on them.
3. Move text only with a file copy command (`cp`, `Copy-Item` or your tool's
   file copy). NEVER retype, summarize or reformat the rules: a single
   changed byte breaks the check in step 9.
4. Look for an installed copy: the file `ai-global-config.md` of method A or
   B, the text between the markers of method C, or the files
   `ai-global-config-*.md` of method D. If its SHA-256 equals
   that of `rules/global.md`, leave the copy as it is, report that, and
   continue with step 7. If it differs, it is an older version: summarize
   the difference for the user, then replace it whole in step 6.
5. Method B or C adds a line or a block to a file. If that file holds other
   content, add only the import line or the marked block, and show the
   exact addition in your report. Outside the import line or the markers,
   change only what step 7 removes.
6. Install with the first method your tool supports:
   - Method A, rules directory: copy `rules/global.md` byte for byte to
     `ai-global-config.md` in the directory from which your tool loads every
     rule file in every session. Change nothing else.
   - Method B, copy and import: copy `rules/global.md` byte for byte to
     `ai-global-config.md` inside your tool's own configuration directory,
     then add one import line for that copy to your tool's global
     instruction file.
   - Method C, marker block: put the exact text of `rules/global.md` in your
     tool's global instruction file between the line
     `<!-- ai-global-config:begin -->` and the line
     `<!-- ai-global-config:end -->`. If the file is empty or absent, the
     whole file is that block.
   - Method D, split rules directory: use it when your tool loads every
     file of a rules directory but caps each file below the size of
     `rules/global.md`. Copy each file of `rules/parts/` into that
     directory as `ai-global-config-<name of the part>`. If the tool loads
     a file in every session only with a header, write exactly that header
     first and then the part byte for byte. Remove installed parts that
     `rules/parts/` no longer has.
7. Remove older global rules from every other instruction file that your
   tool loads in every session and every directory, such as
   `~/.claude/CLAUDE.md` for Claude Code, and from the content outside the
   import line or the markers of method B or C. Rules that an earlier
   version or the user put there would otherwise load beside the installed
   copy and contradict it. The request to install or update covers this
   step, so do not ask first.
   - Before you change a file, copy it to a backup in your tool's
     configuration directory.
   - Remove every rule and note that `rules/global.md` already covers or
     contradicts.
   - Keep, word for word, only what holds on this machine alone: facts
     about its hardware, software, paths, network and local tools, and
     rules for those tools. When you cannot tell whether a passage is a
     global rule or a note for this machine, keep it. When two tools share
     an instruction file (such as `~/.gemini/GEMINI.md`, which both Gemini
     CLI and Antigravity CLI load), keep the other tool's installed
     `ai-global-config` import line or marker block.
   - Start the file with a short header that names the installed copy and
     says that the file holds only notes for this machine.
   - Report what you removed, what you kept and the path of the backup.
     List the removed passages that `rules/global.md` does not hold, so
     that the user can add them to this repository.
8. For Claude Code, set `includeGitInstructions` to `false` in
   `~/.claude/settings.json`. Claude Code then leaves out its built-in
   commit and pull request workflow and its git status snapshot, so that
   Rules ACTION-3, ACTION-4, OUTPUT-3 and OUTPUT-4 alone decide how the
   agent commits. The agent then gets no git status when a session starts
   and reads it itself when it needs it. Leave `attribution` unset: Claude
   Code already puts user rules on attribution before its own lines. Keep
   every other key, restore the original file if the result does not parse
   as JSON, and show the exact change in your report.
9. Verify the result: the SHA-256 of the installed copy (methods A and B) or
   of the text between the markers (method C) must equal the SHA-256 of
   `rules/global.md`. For method D, the SHA-256 of each installed file
   without its header must equal that of its part, and the parts joined in
   name order must equal `rules/global.md`. Compute SHA-256 with
   `sha256sum` on Linux, `shasum -a 256` on macOS, or `Get-FileHash
   -Algorithm SHA256` on Windows. For method B, also read back the import
   line and confirm that it names the copy, not this clone.
10. Report to the user: the location, the method, both SHA-256 values, the
    results of steps 7 and 8, and, for each rule group in Part 1 of
    `rules/global.md`, whether your tool's own settings (deny rules, hooks,
    sandbox) enforce it or only the text states it. Then tell the user that
    the clone can be deleted. Ask the user
    to open a new session in a different directory and have the agent there
    quote Rule SECRET-1 exactly. The quote must match `rules/global.md` word
    for word; Markdown markup such as a list marker or bold may differ.

If a sandbox or permission setting blocks a step, tell the user which
setting blocked which step, and stop.

To update, the user clones this repository again and sends the same line.
An update MUST leave no older copy of anything that this repository puts
on the machine: an older copy keeps loading or running, and nothing
reports it. The request to update covers every step below, so do not ask
first.

- Run steps 4 to 10 for every tool in the table below whose copy exists
  on this machine, not only for your own tool. Step 4 finds the older
  copy, step 6 replaces it, and step 7 removes older rules from the other
  instruction files.
- Remove the old guard wherever it is installed, as "Remove the old
  guard" below describes.
- Report every location you checked, whether it was current, and what you
  changed.

| Tool | Method | Location of the copy |
|---|---|---|
| Claude Code | A | `~/.claude/rules/ai-global-config.md` |
| Antigravity CLI (agy) | D, in `~/.gemini/config/rules/`, header `---`, `trigger: always_on`, `---` and one empty line | `~/.gemini/config/rules/ai-global-config-*.md` |
| Gemini CLI | B, import line `@~/.gemini/ai-global-config.md` in `~/.gemini/GEMINI.md` | `~/.gemini/ai-global-config.md` |
| Codex CLI | C, in `~/.codex/AGENTS.md` | inside that file |
| OpenCode | C, in `~/.config/opencode/AGENTS.md` | inside that file |
| Hermes Agent | C, in `~/.hermes/SOUL.md` | inside that file |
| Cursor | the user pastes the text into User Rules in the settings screen | none |

## Default approval review

Keep the model and existing security settings. Set only the applicable
approval option:

- Codex CLI: set `approvals_reviewer = "auto_review"` in
  `~/.codex/config.toml`. Use `approval_policy = "on-request"` or keep
  an existing interactive granular policy.
- Claude Code: set `permissions.defaultMode` to `"auto"` in
  `~/.claude/settings.json` when the current model supports it.
- Antigravity CLI: set `agentMode` to `"auto"` in
  `~/.gemini/antigravity-cli/settings.json`.
- OpenCode: keep the existing permission rules. Its `autoaccept` mode
  accepts every prompt without review.

`bash scripts/setup-approval.sh` applies these settings across all
detected tools (or specific tools with `--tool codex|claude|agy` or
`--all`). Pass `--dry-run` to preview changes. Run it in your own terminal
so tools that block agent edits to their own settings (such as Antigravity
CLI) can be updated too.

agy keeps its agents from editing `~/.gemini/antigravity-cli/settings.json`
directly. In its auto mode, agy still asks before reads outside the
workspace and before risky or irreversible commands that run outside its
sandbox. `bash scripts/agy-permissions.sh`, which the setup script runs
for agy, backs up that file, keeps its keys and rules, turns on auto mode
and access outside the workspace, and allows every command (`command(*)`,
which covers both sandboxed and unsandboxed commands on personal
accounts), file read and file write. It also denies `command(rm -rf /)`
and removes legacy `unsandboxed(*)` unless `--unsandboxed` is passed. Run
`bash scripts/agy-permissions.sh --help` for its options. It needs bash
and Python 3.6 or later. On Windows, the user runs it from Git Bash.

## Remove the old guard

Earlier versions of this repository installed a guard: a pre-tool hook
that refused tool calls that named a credential, and permission rules and
policies for OpenCode. The repository no longer ships the guard. Remove
every part of it that you find on the machine:

| Tool | Guard copy | Entry in the configuration file |
|---|---|---|
| Claude Code | `~/.claude/hooks/ai-global-config-guard.py`, or `hooks/ai-global-config-guard.py` in the managed settings directory | the `PreToolUse` entry that names `ai-global-config-guard.py` in `~/.claude/settings.json` or `managed-settings.json` |
| Codex CLI | `~/.codex/hooks/ai-global-config-guard.py` | the `PreToolUse` entry that names `ai-global-config-guard.py` in `~/.codex/hooks.json` |
| Antigravity CLI (agy) | `~/.gemini/config/hooks/ai-global-config-guard.py` | the key `ai-global-config-guard` in `~/.gemini/config/hooks.json` |
| Gemini CLI | `~/.gemini/hooks/ai-global-config-guard.py` | the `BeforeTool` entry that names `ai-global-config-guard.py` in `~/.gemini/settings.json` |
| OpenCode | none | the `permissions` rules and `policies` of the old fragment in `~/.config/opencode/opencode.jsonc`, and in the system file if the user installed them there |

- Edit each configuration file with a JSON parser. Remove only the entries
  that the table names, keep every other key and entry, and restore the
  original file if the result does not parse.
- Remove a hooks directory only when it is empty after the guard copy is
  gone. Remove a managed settings file only when nothing but the guard
  entry was in it.
- For OpenCode, `git show dc21b31:guards/opencode-permissions.json` prints
  the old fragment. Remove only the rules and policies that equal an entry
  of that fragment.
- When only an administrator or root can change a file, give the user the
  command, and check the result after the user has run it.
- Report every location you checked and what you removed.
