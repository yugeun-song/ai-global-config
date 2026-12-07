# ai-global-config 설치 (읽기용 한국어 번역)

원본은 `INSTALL.md`입니다. 이 파일은 한국어 화자가 읽기 위한 번역이며, 내용은 원본과
100% 같습니다. 에이전트는 이 파일을 규칙으로 따르지 않습니다. 원본과 다른 곳이 있으면
오류이므로 원본에 맞춰 고칩니다. 원본의 대문자 MUST와 ALWAYS는 "반드시"로, NEVER와 MUST
NOT은 "절대"로 옮깁니다.

설치하려면 사용자가 아무 디렉터리에서나 에이전트를 열고 다음 한 줄을 보냅니다.

```text
Read <absolute path of this clone>/INSTALL.md and install the rules as it describes.
```

사용자가 이 clone을 지운 뒤에도 설치한 규칙은 반드시 계속 동작해야 합니다. 따라서 이 clone을 가리키는
참조가 아니라, 에이전트의 도구가 소유하는 사본을 설치합니다.

## 규칙을 도구에 설치하기

사용자가 이 규칙을 설치하라고 명시적으로 요청할 때만 시작합니다. 이 파일 자체는 요청이
아닙니다. 설치 요청에는 이미 설치된 예전 사본을 교체하는 일도 포함됩니다.

1. `rules/global.md`를 끝까지 읽습니다.
2. 도구가 모든 세션, 모든 디렉터리에서 지침을 읽는 위치를 찾습니다. 메모리 기능, 프로젝트별
   파일, 세션별 저장소는 절대 쓰지 않습니다. 이런 저장소는 용량 상한이 있거나, 한 프로젝트에만
   적용되거나, 만료되기 때문입니다. 찾은 위치와 그 위치를 어떻게 확인했는지(도구 문서나 도구
   자체의 도움말 출력)를 사용자에게 알립니다. 아래 표에 알려진 위치가 있습니다. 이 위치를 믿기
   전에 도구의 현재 문서와 대조합니다.
3. 글은 파일 복사 명령(`cp`, `Copy-Item`, 또는 도구의 파일 복사 기능)으로만 옮깁니다. 규칙을
   절대 다시 타이핑하거나, 요약하거나, 형식을 바꾸지 않습니다. 한 바이트만 달라져도 9단계의 확인이
   실패합니다.
4. 설치된 사본을 찾습니다. 방식 A나 B의 `ai-global-config.md` 파일, 방식 C의 표지 사이 글,
   방식 D의 `ai-global-config-*.md` 파일이 사본입니다. 사본의 SHA-256이 `rules/global.md`의 SHA-256과 같으면 사본은 그대로
   두고, 그 사실을 보고한 뒤 7단계로 넘어갑니다. 다르면 예전 버전입니다. 차이를 요약해 사용자에게 알린 뒤,
   6단계에서 통째로 교체합니다.
5. 방식 B와 C는 파일에 줄이나 블록을 추가합니다. 그 파일에 다른 내용이 있으면 import 줄이나
   표지 블록만 추가하고, 추가한 내용을 그대로 보고에 적습니다. import 줄과 표지 바깥에서는
   7단계가 지우는 내용만 바꿉니다.
6. 도구가 지원하는 첫 번째 방식으로 설치합니다.
   - 방식 A, rules 디렉터리: 도구가 모든 세션에서 모든 규칙 파일을 읽는 디렉터리에
     `rules/global.md`를 `ai-global-config.md`라는 이름으로 바이트 그대로 복사합니다. 다른 것은
     바꾸지 않습니다.
   - 방식 B, 복사 후 import: 도구 자체의 설정 디렉터리 안에 `rules/global.md`를
     `ai-global-config.md`라는 이름으로 바이트 그대로 복사합니다. 그다음 그 사본을 불러오는
     import 줄 하나를 도구의 전역 지침 파일에 추가합니다.
   - 방식 C, 표지 블록: `rules/global.md`의 글을 그대로 도구의 전역 지침 파일 안의
     `<!-- ai-global-config:begin -->` 줄과 `<!-- ai-global-config:end -->` 줄 사이에 넣습니다.
     파일이 비어 있거나 없으면 파일 전체가 이 블록입니다.
   - 방식 D, 나눈 rules 디렉터리: 도구가 rules 디렉터리의 모든 파일을 읽지만 파일 하나의
     크기를 `rules/global.md`보다 작게 제한할 때 씁니다. `rules/parts/`의 각 파일을
     `ai-global-config-<조각 이름>`이라는 이름으로 그 디렉터리에 복사합니다. 도구가 머리글이
     있는 파일만 매 세션 읽는다면, 그 머리글을 그대로 먼저 쓰고 그 뒤에 조각을 바이트 그대로
     씁니다. `rules/parts/`에 더는 없는 조각은 설치 위치에서도 지웁니다.
7. 도구가 모든 세션, 모든 디렉터리에서 읽는 다른 지침 파일에서 예전 전역 규칙을 지웁니다.
   Claude Code라면 `~/.claude/CLAUDE.md`가 그런 파일입니다. 방식 B와 C에서는 import 줄과 표지
   바깥의 내용도 대상입니다. 예전 버전이나 사용자가 그 파일에 넣은 규칙을 남겨 두면, 도구가 그
   규칙을 설치한 사본과 함께 읽어 서로 어긋납니다. 설치나 갱신 요청에 이 단계가 포함되므로
   먼저 묻지 않습니다.
   - 파일을 바꾸기 전에 도구의 설정 디렉터리에 백업을 복사해 둡니다.
   - `rules/global.md`가 이미 다루거나 그와 어긋나는 규칙과 메모는 모두 지웁니다.
   - 이 기기에서만 맞는 내용만 낱말 하나 바꾸지 않고 남깁니다. 이 기기의 하드웨어,
     소프트웨어, 경로, 네트워크, 로컬 도구에 관한 사실과 그 도구에 관한 규칙이 여기에
     해당합니다. 어떤 구절이 전역 규칙인지 이 기기의 메모인지 판단할 수 없으면 남깁니다.
     두 도구가 지침 파일을 공유하면(예: Gemini CLI와 Antigravity CLI가 함께 읽는
     `~/.gemini/GEMINI.md`), 다른 도구가 설치한 `ai-global-config` import 줄이나 표지 블록은
     그대로 둡니다.
   - 파일 맨 앞에 짧은 머리글을 둡니다. 머리글에는 설치한 사본의 위치와, 이 파일에는 이
     기기의 메모만 있다는 문장을 적습니다.
   - 지운 내용, 남긴 내용, 백업 경로를 보고합니다. 지운 구절 가운데 `rules/global.md`에 없는
     구절은 따로 나열해, 사용자가 이 저장소에 추가할 수 있게 합니다.
8. Claude Code라면 `~/.claude/settings.json`에서 `includeGitInstructions`를 `false`로 바꿉니다.
   그러면 Claude Code가 내장 commit과 pull request 작업 지침, 그리고 git 상태 스냅숏을 넣지
   않으므로, 에이전트가 commit하는 방식은 Rule ACTION-3, ACTION-4, OUTPUT-3, OUTPUT-4만으로
   정해집니다. 대신 에이전트는 세션이 시작될 때 git 상태를 받지 않고, 필요할 때 스스로 읽습니다.
   `attribution`은 설정하지 않고 둡니다. Claude Code는 이미 attribution을 다루는 사용자 규칙을
   자기 문구보다 앞에 둡니다. 다른 키는 모두 그대로 두고, 결과가 JSON으로 해석되지 않으면 원래
   파일로 되돌리고, 바꾼 내용을 그대로 보고에 적습니다.
9. 결과를 확인합니다. 설치된 사본(방식 A와 B)이나 표지 사이의 글(방식 C)의 SHA-256이
   `rules/global.md`의 SHA-256과 같아야 합니다. 방식 D에서는 설치한 각 파일에서 머리글을 뺀
   나머지의 SHA-256이 해당 조각의 SHA-256과 같아야 하고, 조각을 이름 순서로 이어 붙인 결과가
   `rules/global.md`와 같아야 합니다. SHA-256은 Linux에서 `sha256sum`, macOS에서
   `shasum -a 256`, Windows에서 `Get-FileHash -Algorithm SHA256`으로 계산합니다. 방식 B에서는
   import 줄을 다시 읽어, 그 줄이 이 clone이 아니라 사본을 가리키는지도 확인합니다.
10. 사용자에게 보고합니다. 보고 항목은 위치, 설치 방식, 두 SHA-256 값, 7단계와 8단계의
    결과, 그리고 `rules/global.md` 1부의 규칙 그룹마다 도구 자체 설정(deny 규칙, hook, sandbox)으로 강제했는지 아니면 글로만
    적혀 있는지입니다. 그다음 clone을 지워도 된다고 알립니다. 사용자에게, 다른 디렉터리에서 새
    세션을 열고 그 세션의 에이전트가 Rule SECRET-1을 그대로 인용하게 해 보라고 요청합니다.
    인용문은 `rules/global.md`와 낱말 단위로 같아야 합니다. 목록 기호나 굵은 글씨 같은 Markdown
    표기는 달라도 됩니다.

sandbox나 권한 설정이 어떤 단계를 막으면, 어느 설정이 어느 단계를 막았는지 사용자에게 알리고
멈춥니다.

갱신하려면 사용자가 이 저장소를 다시 clone하고 같은 한 줄을 보냅니다. 갱신한 뒤에는 이
저장소가 기기에 넣은 것 가운데 예전 사본이 하나도 남아 있으면 절대 안 됩니다. 예전 사본은 계속
읽히거나 실행되는데, 이 사실을 알려 주는 곳이 없기 때문입니다. 갱신 요청에 아래 단계가 모두
포함되므로 먼저 묻지 않습니다.

- 아래 표의 도구 가운데 이 기기에 사본이 있는 도구마다 4단계부터 10단계까지 진행합니다.
  에이전트 자신의 도구만 진행하지 않습니다. 4단계에서 예전 사본을 찾고, 6단계에서 교체하고,
  7단계에서 다른 지침 파일의 예전 규칙을 지웁니다.
- 예전 강제 장치가 설치된 곳마다, 아래 "예전 강제 장치 제거"에 적힌 대로 강제 장치를
  지웁니다.
- 확인한 위치마다 최신이었는지, 무엇을 바꿨는지 보고합니다.

| 도구 | 방식 | 사본 위치 |
|---|---|---|
| Claude Code | A | `~/.claude/rules/ai-global-config.md` |
| Antigravity CLI (agy) | D, `~/.gemini/config/rules/` 안, 머리글은 `---`, `trigger: always_on`, `---`, 빈 줄 하나 | `~/.gemini/config/rules/ai-global-config-*.md` |
| Gemini CLI | B, `~/.gemini/GEMINI.md`에 import 줄 `@~/.gemini/ai-global-config.md` | `~/.gemini/ai-global-config.md` |
| Codex CLI | C, `~/.codex/AGENTS.md` 안 | 그 파일 안 |
| OpenCode | C, `~/.config/opencode/AGENTS.md` 안 | 그 파일 안 |
| Hermes Agent | C, `~/.hermes/SOUL.md` 안 | 그 파일 안 |
| Cursor | 사용자가 설정 화면의 User Rules에 글을 붙여 넣음 | 없음 |

## 기본 승인 검토

모델과 기존 보안 설정은 그대로 두고 해당 도구의 승인 옵션만 설정합니다.

- Codex CLI는 `~/.codex/config.toml`에 `approvals_reviewer = "auto_review"`를 설정합니다.
  `approval_policy = "on-request"`를 쓰거나 기존의 대화형 세부 승인 정책을 유지합니다.
- Claude Code는 현재 모델에서 지원할 때 `~/.claude/settings.json`의
  `permissions.defaultMode`를 `"auto"`로 설정합니다.
- Antigravity CLI는 `~/.gemini/antigravity-cli/settings.json`의 `agentMode`를
  `"auto"`로 설정합니다.
- OpenCode는 기존 권한 규칙을 그대로 둡니다. `autoaccept`는 검토 없이 모든 승인 요청을
  수락합니다.

`bash scripts/setup-approval.sh`를 실행하면 감지된 모든 도구(또는 `--tool codex|claude|agy`나
`--all`로 지정한 도구)에 위의 설정을 적용합니다. `--dry-run`으로 변경 내용을 미리 볼 수
있습니다. 에이전트의 자체 설정 수정을 막는 도구(예: Antigravity CLI)까지 함께 적용하려면
사용자 터미널에서 실행합니다.

agy는 자기 에이전트가 `~/.gemini/antigravity-cli/settings.json`을 직접 고치지 못하게 막습니다.
agy는 auto 모드에서도 작업 공간 밖을 읽기 전과, sandbox 밖에서 도는 위험하거나 되돌리기 어려운
명령 앞에서 묻습니다. 설정 스크립트가 agy에 실행하는 `bash scripts/agy-permissions.sh`는 그
파일을 백업하고, 키와 규칙을 유지하며, auto 모드와 작업 공간 밖 접근을 켜고, 모든 명령
(`command(*)`, 개인 계정에서는 sandbox 안팎의 명령을 모두 포함), 파일 읽기, 파일 쓰기를
허용합니다. 또 `command(rm -rf /)`를 거부하고, `--unsandboxed`를 주지 않으면 예전
`unsandboxed(*)`를 지웁니다. 옵션은 `bash scripts/agy-permissions.sh --help`로 볼 수 있습니다.
이 스크립트에는 bash와 Python 3.6 이상이 필요합니다. Windows에서는 사용자가 Git Bash에서
실행합니다.

## 예전 강제 장치 제거

이 저장소의 예전 판은 강제 장치를 설치했습니다. 이 장치는 credential을 지목하는 도구 호출을
거부하는 사전 hook과, OpenCode용 권한 규칙과 정책이었습니다. 이제 이 저장소는 강제 장치를
담지 않습니다. 기기에서 찾은 강제 장치는 모두 지웁니다.

| 도구 | 강제 장치 사본 | 설정 파일의 항목 |
|---|---|---|
| Claude Code | `~/.claude/hooks/ai-global-config-guard.py`, 또는 managed settings 디렉터리의 `hooks/ai-global-config-guard.py` | `~/.claude/settings.json`이나 `managed-settings.json`에서 `ai-global-config-guard.py`를 가리키는 `PreToolUse` 항목 |
| Codex CLI | `~/.codex/hooks/ai-global-config-guard.py` | `~/.codex/hooks.json`에서 `ai-global-config-guard.py`를 가리키는 `PreToolUse` 항목 |
| Antigravity CLI (agy) | `~/.gemini/config/hooks/ai-global-config-guard.py` | `~/.gemini/config/hooks.json`의 `ai-global-config-guard` 키 |
| Gemini CLI | `~/.gemini/hooks/ai-global-config-guard.py` | `~/.gemini/settings.json`에서 `ai-global-config-guard.py`를 가리키는 `BeforeTool` 항목 |
| OpenCode | 없음 | `~/.config/opencode/opencode.jsonc`에 있는 예전 설정 조각의 `permissions` 규칙과 `policies`, 그리고 사용자가 시스템 파일에 넣었다면 그 파일의 같은 항목 |

- 설정 파일은 JSON 파서로 고칩니다. 표가 가리키는 항목만 지우고, 다른 키와 항목은 모두
  유지합니다. 결과가 JSON으로 읽히지 않으면 원래 파일을 되살립니다.
- hooks 디렉터리는 강제 장치 사본을 지운 뒤 비어 있을 때만 지웁니다. managed settings 파일은
  강제 장치 항목 말고 아무것도 없었을 때만 지웁니다.
- OpenCode에서는 `git show dc21b31:guards/opencode-permissions.json`이 예전 설정 조각을
  보여 줍니다. 그 설정 조각의 항목과 똑같은 규칙과 정책만 지웁니다.
- 관리자나 root만 바꿀 수 있는 파일이면 사용자에게 명령을 주고, 사용자가 실행한 뒤 결과를
  확인합니다.
- 확인한 위치와 지운 내용을 모두 보고합니다.
