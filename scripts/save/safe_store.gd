# 저장 파일 안전 쓰기 · 복구 (v0.19.0 TECH-001 · 2차 · 3차 보완).
#
# 파일 역할 (불변조건: 정상 복구 가능한 데이터는 실패한 저장으로 사라지지 않고, 미지원 데이터는 보존 없이 파괴하지 않는다)
#   본 파일 (path)      : 현재 저장. 정상이면 읽는다.
#   백업 (.bak)          : 직전 정상 본 파일. 정상 백업은 1개만 유지한다.
#   교체 찌꺼기 (.old)   : 교체 도중 옮겨 둔 이전 본 파일. 복구 후보다.
#   구버전 임시본 (.tmp) : 예전 쓰기의 잔여물. 읽기 복구 후보로만 쓴다. 신규 쓰기는 이 경로를 쓰지 않는다.
#   신규 작업 파일 (.writing) : 신규 쓰기 전용. 복구 후보가 아니다. 설치 확정 전까지 기존 파일을 건드리지 않는다.
#   복사 작업 파일 (.copying) : 복사 전용. 복구 후보가 아니다.
#   보존본 (.corrupt, .unsupported.NNN): 손상 · 미지원 원본을 바이트 그대로 보존한 사본. 복구 후보가 아니다.
#
# 쓰기 순서: 작업 파일에 쓰고 재열기 검증 → 기존 정상 본 파일을 백업으로 복사 · 검증 → 설치 (기존 본 파일은 .old 로 옮겨 두고 실패 시 되돌린다)
#   → 설치가 확정된 뒤에만 구버전 임시본을 정리한다.
# 복구 후보 순서: 본 파일 > 구버전 임시본 > 백업 > .old > 백업의 .old. 복구는 복사로 하며 후보 원본을 지우지 않는다.
class_name SafeStore
extends RefCounted

enum Status { OK, MISSING, IO_ERROR, CORRUPT, UNSUPPORTED }
const SUFFIX_TMP := ".tmp"
const SUFFIX_WRITE := ".writing"
const SUFFIX_COPY := ".copying"
const SUFFIX_BAK := ".bak"
const SUFFIX_OLD := ".old"
const SUFFIX_CORRUPT := ".corrupt"
## 미지원 (스키마 2~4 · 미래 버전) 원본 보존본: 원본 이름 + .unsupported.001 … .100. 복구 후보가 아니다
const SUFFIX_UNSUPPORTED := ".unsupported"
const PRESERVE_LIMIT := 100


static func tmp_of(path: String) -> String:
	return path + SUFFIX_TMP


## 신규 쓰기 작업 파일 (commit 전용)
static func writing_of(path: String) -> String:
	return path + SUFFIX_WRITE


## 복사 작업 파일 (copy 전용). 대상마다 따로 두어 다른 작업과 겹치지 않는다
static func copying_of(dst: String) -> String:
	return dst + SUFFIX_COPY


## 작업 파일 슬롯 수. 기본 이름이 비어 있지 않으면 .1 · .2 … 순서로 빈 슬롯을 고른다 (상한까지만, 무제한 탐색 없음)
const WORK_SLOTS := 8


## 이번 작업이 쓸 빈 작업 경로를 고른다. 기존 파일 · 디렉터리는 상태와 관계없이 건드리지 않는다. 빈 슬롯이 없으면 "" (안전 실패)
static func _claim(base: String) -> String:
	for i in range(0, WORK_SLOTS):
		var p := base if i == 0 else "%s.%d" % [base, i]
		if not exists(p):
			return p
	return ""


## 작업 파일인지 (기본 이름 또는 그 번호 슬롯). 검사 콜백이 기대 본문 비교 대상을 고를 때 쓴다
static func is_work_slot(q: String, base: String) -> bool:
	if q == base:
		return true
	return q.begins_with(base + ".") and q.substr(base.length() + 1).is_valid_int()


static func bak_of(path: String) -> String:
	return path + SUFFIX_BAK


static func old_of(path: String) -> String:
	return path + SUFFIX_OLD


## 복구 후보 (본 파일 제외) 의 순서: 구버전 임시본 > 백업 > 교체 중 .old > 백업의 .old. has_save 와 resolve 가 같은 목록을 쓴다
static func candidates(path: String) -> Array:
	var bak := bak_of(path)
	return [tmp_of(path), bak, old_of(path), old_of(bak)]


## 작업 파일 목록 (정리 대상). 복구 후보가 아니므로 판 정리 때만 쓴다
static func scratch_files(path: String) -> Array:
	var out := []
	for base in [writing_of(path), copying_of(path), copying_of(bak_of(path))]:
		for i in range(0, WORK_SLOTS):
			out.append(base if i == 0 else "%s.%d" % [base, i])
	return out


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(_abs(path))


## 삭제 결과. 없으면 성공. 실패 (디렉터리 · 잠김 · 권한) 는 false
static func remove(path: String) -> bool:
	if not exists(path):
		return true
	return DirAccess.remove_absolute(_abs(path)) == OK


static func _rename(src: String, dst: String) -> bool:
	return DirAccess.rename_absolute(_abs(src), _abs(dst)) == OK


## 교체: dst 가 있으면 먼저 old 로 옮기고 src 를 dst 로 옮긴다. 옮기기가 실패하면 old 를 되돌려 dst 를 살린다
static func replace(src: String, dst: String) -> bool:
	if not exists(dst):
		return _rename(src, dst)
	var old := old_of(dst)
	if not remove(old):
		return false
	if not _rename(dst, old):
		return false
	if _rename(src, dst):
		remove(old)  # 실패해도 새 dst 는 정상. 남은 old 는 다음 정리 때 지운다
		return true
	_rename(old, dst)
	return false


## 복사: 원본을 끝까지 읽고, 복사 작업 파일에 써서 바이트까지 재확인한 뒤 교체한다. 원본은 건드리지 않는다. 실패하면 false (dst 는 그대로)
static func copy(src: String, dst: String) -> bool:
	var f := FileAccess.open(src, FileAccess.READ)
	if f == null:
		return false
	var length := f.get_length()
	var bytes := f.get_buffer(length)
	var read_ok := f.get_error() == OK and bytes.size() == length  # 원본을 전부 읽었는지 확인한다
	f.close()
	if not read_ok:
		return false
	var work := _claim(copying_of(dst))  # 기존 .copying 은 지우지 않고 다른 슬롯을 쓴다
	if work == "":
		return false
	var w := FileAccess.open(work, FileAccess.WRITE)
	if w == null:
		return false
	w.store_buffer(bytes)
	var ok := w.get_error() == OK
	w.close()
	if not ok or FileAccess.get_file_as_bytes(work) != bytes:
		remove(work)  # 이번 작업이 만든 파일만 정리한다
		return false
	if not replace(work, dst):
		remove(work)
		return false
	return true


## 손상 원본을 .corrupt (필요하면 .corrupt.1 …) 로 보존한다. 기존 보존본은 덮어쓰지 않는다. 실패하면 false
static func preserve_corrupt(path: String) -> bool:
	for i in range(0, PRESERVE_LIMIT):
		var dst := path + SUFFIX_CORRUPT + ("" if i == 0 else ".%d" % i)
		if not exists(dst):
			return copy(path, dst)
	return false


## 미지원 원본을 .unsupported.NNN 로 보존한다 (바이트 그대로). 같은 내용의 보존본이 이미 있으면 새로 만들지 않는다 (재시도 중복 방지).
## 이름이 있으면 다음 번호를 쓴다 (기존 보존본은 덮어쓰지 않는다). 100개를 넘으면 false: 오래된 보존본은 지우지 않는다.
static func preserve_unsupported(path: String) -> bool:
	var src := FileAccess.get_file_as_bytes(path)
	if src.is_empty():
		return false
	for i in range(1, PRESERVE_LIMIT + 1):
		var dst := "%s%s.%03d" % [path, SUFFIX_UNSUPPORTED, i]
		if exists(dst):
			if FileAccess.get_file_as_bytes(dst) == src:
				return true
			continue
		return copy(path, dst)
	return false


## 슬롯을 교체하거나 지우기 전에 정리한다.
## 정상 → 그대로 (회전 정책대로 덮어써도 된다). 손상 → .corrupt 보존. 미지원 → .unsupported 보존. 읽기 불가 → 실패 (건드리지 않는다)
static func retire(path: String, check: Callable) -> bool:
	if not exists(path):
		return true
	var st := int(check.call(path))
	if st == Status.OK:
		return true
	if st == Status.CORRUPT:
		return preserve_corrupt(path)
	if st == Status.UNSUPPORTED:
		return preserve_unsupported(path)
	return false


## 쓰기 절차. write(path) -> bool 은 작업 파일 (writing_of) 에 기록하고, check(path) -> Status 는 다시 열어 검증한다.
## 기존 본 파일이 정상이면 백업으로 순환한다. 손상 · 미지원이면 보존에 성공한 뒤에만 교체한다. 읽기 불가 원본은 건드리지 않는다.
## 구버전 임시본 (.tmp) 은 설치가 확정된 뒤에만 정리한다. 이 함수는 설치 전 실패 시 기존 본 파일 · 백업 · 임시본을 바꾸지 않는다.
static func commit(path: String, write: Callable, check: Callable) -> bool:
	var work := _claim(writing_of(path))  # 기존 .writing 은 상태와 관계없이 지우지 않는다. 빈 슬롯이 없으면 안전 실패
	if work == "":
		return false
	if not bool(write.call(work)) or int(check.call(work)) != Status.OK:
		remove(work)
		return false
	var bak := bak_of(path)
	if exists(path):
		var st := int(check.call(path))
		if st == Status.OK:
			# 정상 본 파일 → 백업으로 회전. 기존 백업 · .old 는 정상일 때만 덮어쓰고, 손상 · 미지원이면 먼저 보존한다
			if not retire(bak, check) or not retire(old_of(bak), check) or not copy(path, bak):
				remove(work)
				return false
		elif st == Status.CORRUPT or st == Status.UNSUPPORTED:
			if not retire(path, check):
				remove(work)
				return false
		else:
			remove(work)  # 읽기 불가: 교체하지 않는다
			return false
	if not retire(old_of(path), check):
		remove(work)
		return false
	if not replace(work, path):
		remove(work)
		return false
	# 설치 확정 뒤에만 구버전 임시본을 정리한다 (새 본 파일이 그 내용을 대체한다). 정리 실패는 저장 성공을 바꾸지 않는다
	_retire_legacy_tmp(path, check)
	return true


## 구버전 임시본 정리: 보존 정책을 적용한 뒤 지운다. 실패하면 남겨 둔다 (읽기 후보로 계속 남는다)
static func _retire_legacy_tmp(path: String, check: Callable) -> bool:
	var t := tmp_of(path)
	if not exists(t):
		return true
	if not retire(t, check):
		return false
	return remove(t)


## 읽기 전 복구 판정. 최종 본 파일 상태를 돌려준다 (OK 면 path 를 읽으면 된다).
## UNSUPPORTED · IO_ERROR 는 대체하지 않는다. 손상 원본은 보존에 성공해야만 대체한다.
## 복구는 후보를 복사해 수행한다. 후보 원본은 지우지 않는다 (구버전 임시본은 본 파일과 같은 바이트가 된 뒤에만 정리한다).
static func resolve(path: String, check: Callable) -> int:
	var main := int(check.call(path))
	if main == Status.OK or main == Status.UNSUPPORTED or main == Status.IO_ERROR:
		return main
	var leftover := main == Status.CORRUPT  # 깨진 흔적이 남아 있으면 부재가 아니다
	var unsupported := false  # 정상 후보는 없고 미지원 후보만 있다 (복구하지 않고 미지원으로 알린다)
	for c in candidates(path):
		if not exists(c):
			continue
		var cs := int(check.call(c))
		if cs == Status.UNSUPPORTED:
			unsupported = true
			continue
		if cs != Status.OK:
			leftover = true
			continue
		if main == Status.CORRUPT and not preserve_corrupt(path):
			return Status.CORRUPT
		if exists(path) and not remove(path):
			return Status.CORRUPT
		if not copy(c, path) or int(check.call(path)) != Status.OK:
			return Status.CORRUPT  # 정상 후보는 있었지만 복구하지 못했다: 후보는 그대로 둔다
		if c == tmp_of(path):
			remove(c)  # 본 파일과 같은 바이트가 되었으므로 구버전 임시본은 정리한다
		return Status.OK
	# 본 파일이 없어도 깨진 후보가 남아 있으면 부재가 아니다 (진입 차단 대상)
	if main == Status.MISSING and leftover:
		return Status.CORRUPT
	if main == Status.MISSING and unsupported:
		return Status.UNSUPPORTED
	return main
