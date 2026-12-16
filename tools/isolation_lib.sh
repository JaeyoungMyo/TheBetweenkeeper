#!/usr/bin/env bash
# 테스트 격리 공통 함수 (DEF-05-01-B-R01, Linux). source 해서 쓴다. 직접 실행하지 않는다.
# 실행마다 고유 루트 (betweenkeeper-test-XXXX) 를 만들고 owner.token 을 쓴다.
# Godot 시작 전에 XDG_DATA_HOME 등을 루트 안으로 돌려, autoload 의 user:// 접근도 루트 안에서만 일어나게 한다.
# 정리는 이 루트의 소유 표식 · 경로 · 링크 검사를 모두 통과한 경우에만 지운다. 하나라도 어긋나면 남기고 보고한다.

# 임시 기준 폴더 (realpath 로 정규화). 루트는 항상 이 아래에만 만든다
bk_base() { realpath -e -- "${TMPDIR:-/tmp}"; }

# 새 루트를 만들고 경로를 출력한다. 실패하면 1
bk_make_root() {
  local base root token
  base="$(bk_base)" || return 1
  root="$(mktemp -d "$base/betweenkeeper-test-XXXXXXXX")" || return 1
  token="$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')"
  if [ "${#token}" -lt 48 ] || ! mkdir -- "$root/data" "$root/config" "$root/home" 2>/dev/null \
     || ! printf '%s\n' "$token" >"$root/owner.token"; then
    rm -rf -- "$root"; return 1
  fi
  printf '%s\n' "$root"
}

# 루트 검사: 디렉터리이고, 입력 경로가 정규화 경로와 같고 (심볼릭 링크 · .. 거부), 기준 폴더 아래이며,
# 하위 항목에 링크가 없고, 소유 표식이 있어야 한다. 하나라도 어긋나면 1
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
bk_run() {
  local root="$1"; shift
  local token
  token="$(cat -- "$root/owner.token")" || return 1
  env XDG_DATA_HOME="$root/data" XDG_CONFIG_HOME="$root/config" HOME="$root/home" \
      BK_TEST_ROOT="$root" BK_TEST_TOKEN="$token" "$@"
}

# 정리: 검사를 통과한 자기 루트만 지운다. 실패하면 남기고 1
bk_cleanup() {
  local root="$1"
  if ! bk_check_root "$root"; then
    echo "[정리] 확인 실패로 남김: $root" >&2
    return 1
  fi
  if ! rm -rf -- "$root" || [ -e "$root" ]; then
    echo "[정리] 삭제 실패 (남김): $root" >&2
    return 1
  fi
  return 0
}
