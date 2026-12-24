#!/usr/bin/env bash
# 최초 1회 줄바꿈 정리 (.gitattributes 도입 후, 기존 작업 폴더용). 저장소 루트에서 실행한다.
# 사용: tools/eol_normalize_once.sh          점검만 (기본, 아무 파일도 바꾸지 않음)
#       tools/eol_normalize_once.sh --apply  정리 실행
# 대상: 속성상 LF 여야 하는데 작업 트리가 CRLF 이고, 내용(CR 제외)이 인덱스와 같은 추적 파일
# 보호: 내용이 실제로 바뀐 파일, 스테이징된 파일, 신규(추적 안 됨) 파일은 건드리지 않고 목록만 보고한다.
# 방법: 대상만 `git checkout -- <파일>` 로 인덱스에서 다시 받는다. reset --hard · stash · clean 은 쓰지 않는다.
set -uo pipefail
cd "$(dirname "$0")/.."
mode=dry
[ "${1:-}" = "--apply" ] && mode=apply
[ -z "${1:-}" ] || [ "$1" = "--apply" ] || { echo "사용: $0 [--apply]"; exit 2; }

staged="$(git diff --cached --name-only)"
if [ -n "$staged" ]; then
  echo "스테이징된 변경이 있어 중단합니다 (보호). 먼저 커밋하거나 되돌린 뒤 다시 실행하세요:"; echo "$staged"; exit 1
fi

# 후보 · 보호 대상을 나눠 센다 (정리 전후 같은 기준으로 다시 센다)
detect() {
  cand=(); skipped=()
  # git ls-files --eol: "i/<인덱스> w/<작업트리> attr/<속성>\t<경로>". 속성 eol=lf 이고 작업 트리가 CRLF 인 추적 파일만 후보
  while IFS=$'\t' read -r meta path; do
    case "$meta" in *"w/crlf"*"eol=lf"*) ;; *) continue ;; esac
    if git diff --ignore-cr-at-eol --quiet -- "$path" 2>/dev/null; then cand+=("$path"); else skipped+=("$path"); fi
  done < <(git ls-files --eol)
}
detect
untracked=()
while IFS= read -r u; do untracked+=("$u"); done < <(git ls-files --others --exclude-standard)

echo "모드: $mode"
echo "정리 대상 (내용 동일, 줄바꿈만 CRLF): ${#cand[@]}개"
printf '  %s\n' "${cand[@]+"${cand[@]}"}"
echo "건너뜀 (내용이 실제로 바뀐 파일 — 보호): ${#skipped[@]}개"
printf '  %s\n' "${skipped[@]+"${skipped[@]}"}"
echo "신규 파일 (추적 안 됨 — 보호): ${#untracked[@]}개"
printf '  %s\n' "${untracked[@]+"${untracked[@]}"}"

if [ "$mode" = apply ] && [ "${#cand[@]}" -gt 0 ]; then
  for f in "${cand[@]}"; do git checkout -- "$f" 2>/dev/null || { echo "실패: $f"; exit 1; }; done
  detect
  echo "정리 완료. 남은 정리 대상: ${#cand[@]}개 (0 이어야 함). 보호 파일 ${#skipped[@]}개는 그대로 둠. git status: $(git status --porcelain | wc -l)개"
fi
exit 0
