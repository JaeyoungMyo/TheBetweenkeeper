#!/usr/bin/env bash
# 테스트 격리 공통 함수 (DEF-05-01-B-R01 · R03, Linux). source 해서 쓴다. 직접 실행하지 않는다.
# 실행마다 고유 루트 (betweenkeeper-test-XXXX) 를 만들고 owner.token 을 쓴다.
# Godot 시작 전에 XDG_DATA_HOME 등을 루트 안으로 돌려, autoload 의 user:// 접근도 루트 안에서만 일어나게 한다.
# 보호 범위: 루트 안의 저장 · 메타 · 설정 · 정산 기록과 복구 후보 파일. 엔진이 만드는 로그와 캐시는 루트 안에서만 허용한다.
# 정리는 (1) 루트 경로 검사, (2) 링크 없음 검사, (3) 생성 시 보관한 토큰과 현재 owner.token 이 같음 을 모두 통과해야 지운다.
# 호출 규칙: bk_make_root 는 명령 치환 ($(...)) 으로 부르지 않는다. 결과는 전역 BK_ROOT · BK_CREATED_TOKEN 으로 받는다.

# Windows (Cygwin · MSYS · Git Bash) 인지. Windows 의 Godot 은 user:// 를 APPDATA 아래에 두므로 따로 돌린다
bk_is_windows() {
  case "$(uname -s)" in CYGWIN*|MINGW*|MSYS*) return 0 ;; *) return 1 ;; esac
}

# 임시 기준 폴더 (realpath 로 정규화). 루트는 항상 이 아래에만 만든다
bk_base() { realpath -e -- "${TMPDIR:-/tmp}"; }

# 새 루트를 만든다. 성공 시 BK_ROOT · BK_CREATED_TOKEN 설정, 실패하면 1 (만든 것은 지운다)
bk_make_root() {
  local base root token extra=""
  BK_ROOT=""; BK_CREATED_TOKEN=""
  base="$(bk_base)" || return 1
  root="$(mktemp -d "$base/betweenkeeper-test-XXXXXXXX")" || return 1
  token="$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')"
  # Windows: APPDATA · LOCALAPPDATA 를 루트 안으로 돌리므로 그 폴더도 만든다 (isolation_lib.cmd 와 같은 구조)
  if bk_is_windows; then extra="$root/appdata $root/localappdata"; fi
  if [ "${#token}" -lt 48 ] || ! mkdir -- "$root/data" "$root/config" "$root/home" $extra 2>/dev/null \
     || ! printf '%s\n' "$token" >"$root/owner.token"; then
    rm -rf -- "$root"; return 1
  fi
  BK_ROOT="$root"
  BK_CREATED_TOKEN="$token"
}

# 루트 경로 검사: 디렉터리이고, 입력 경로가 정규화 경로와 같고 (심볼릭 링크 · .. 거부), 기준 폴더 아래이며,
# 하위 항목에 링크가 없고, 소유 표식과 하위 폴더가 있어야 한다. 하나라도 어긋나면 1
bk_check_root() {
  local root="$1" real base p
  [ -n "$root" ] && [ -d "$root" ] && [ ! -L "$root" ] || return 1
  real="$(realpath -e -- "$root")" || return 1
  [ "$real" = "$root" ] || return 1
  base="$(bk_base)" || return 1
  case "$real" in "$base"/betweenkeeper-test-*) ;; *) return 1 ;; esac
  for p in data config home owner.token; do
    [ ! -L "$root/$p" ] || return 1
  done
  [ -f "$root/owner.token" ] && [ -d "$root/data" ] && [ -d "$root/config" ] && [ -d "$root/home" ] || return 1
  return 0
}

# 루트 안에서 명령 실행. 환경: XDG · HOME 을 루트 안으로, BK_TEST_ROOT · BK_TEST_TOKEN 을 준다 (하위 프로세스에도 전파)
# Windows: Godot 이 보는 경로는 Windows 형식이어야 하므로 cygpath -m (슬래시 형식) 으로 바꿔 APPDATA 등을 루트 안으로 돌린다.
bk_run() {
  local root="$1"; shift
  local token w
  token="$(cat -- "$root/owner.token")" || return 1
  if bk_is_windows; then
    w="$(cygpath -m -- "$root")" || return 1
    env APPDATA="$w/appdata" LOCALAPPDATA="$w/localappdata" USERPROFILE="$w/home" \
        XDG_DATA_HOME="$w/data" XDG_CONFIG_HOME="$w/config" HOME="$w/home" \
        BK_TEST_ROOT="$w" BK_TEST_TOKEN="$token" "$@"
    return
  fi
  env XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" HOME="$root/home" \
      BK_TEST_ROOT="$root" BK_TEST_TOKEN="$token" "$@"
}

# 정리: 경로 검사를 통과하고, 현재 owner.token 이 생성 시 보관한 토큰 ($2) 과 같을 때만 지운다.
# 하나라도 어긋나면 삭제하지 않고 경로와 사유를 보고한 뒤 1 을 돌려준다.
bk_cleanup() {
  local root="$1" expected="${2:-}" current
  if ! bk_check_root "$root"; then
    echo "[정리] 경로 확인 실패로 남김: $root" >&2
    return 1
  fi
  current="$(cat -- "$root/owner.token" 2>/dev/null || true)"
  if [ -z "$expected" ] || [ "$current" != "$expected" ]; then
    echo "[정리] 소유 토큰 불일치로 삭제하지 않음 (남김): $root" >&2
    return 1
  fi
  if ! rm -rf -- "$root" || [ -e "$root" ]; then
    echo "[정리] 삭제 실패 (남김): $root" >&2
    return 1
  fi
  return 0
}
