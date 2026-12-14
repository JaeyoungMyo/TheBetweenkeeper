# 저장 파일 안전 쓰기 · 복구 (v0.19.0 TECH-001, 보완 SAVE-R01~R04).
# 쓰기: 임시본(.tmp) 기록 → 재열기 검증 → 기존 정상본을 백업(.bak)으로 복사·검증 → 교체 (기존 파일은 .old 로 옮겨 두고 실패 시 되돌린다).
# 복구 후보 순서: 본 파일(정상) > 임시본(검증 통과) > 백업(.bak) > 교체 중 옮겨 둔 .old. 손상 원본은 지우지 않고 .corrupt 로 보존한다.
class_name SafeStore
extends RefCounted

enum Status { OK, MISSING, IO_ERROR, CORRUPT, UNSUPPORTED }
const SUFFIX_TMP := ".tmp"
const SUFFIX_BAK := ".bak"
const SUFFIX_OLD := ".old"
const SUFFIX_CORRUPT := ".corrupt"


static func tmp_of(path: String) -> String:
	return path + SUFFIX_TMP


static func bak_of(path: String) -> String:
	return path + SUFFIX_BAK


static func old_of(path: String) -> String:
	return path + SUFFIX_OLD


## 복구 후보 (본 파일 제외) 의 순서: 임시본 > 백업 > 교체 중 .old > 백업의 .old. has_save 와 resolve 가 같은 목록을 쓴다
static func candidates(path: String) -> Array:
	var bak := bak_of(path)
	return [tmp_of(path), bak, old_of(path), old_of(bak)]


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


## 복사: 원본을 끝까지 읽고, 임시본을 써서 바이트까지 재확인한 뒤 교체한다. 어느 단계든 실패하면 false (dst 는 그대로)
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
	var tmp := tmp_of(dst)
	if not remove(tmp):
		return false
	var w := FileAccess.open(tmp, FileAccess.WRITE)
	if w == null:
		return false
	w.store_buffer(bytes)
	var ok := w.get_error() == OK
	w.close()
	if not ok or FileAccess.get_file_as_bytes(tmp) != bytes:
		remove(tmp)
		return false
	if not replace(tmp, dst):
		remove(tmp)
		return false
	return true


## 손상 원본을 .corrupt (필요하면 .corrupt.1 …) 로 보존한다. 기존 보존본은 덮어쓰지 않는다. 실패하면 false
static func preserve_corrupt(path: String) -> bool:
	for i in range(0, 100):
		var dst := path + SUFFIX_CORRUPT + ("" if i == 0 else ".%d" % i)
		if not exists(dst):
			return copy(path, dst)
	return false


## 쓰기 절차. write(path) -> bool 은 임시 경로에 기록하고, check(path) -> Status 는 다시 열어 검증한다.
## 기존 본 파일이 정상이면 백업으로 순환한다. 손상이면 .corrupt 로 보존한다. 미지원·읽기 오류 원본은 덮어쓰지 않는다.
static func commit(path: String, write: Callable, check: Callable) -> bool:
	var tmp := tmp_of(path)
	if not remove(tmp):
		return false
	if not bool(write.call(tmp)) or int(check.call(tmp)) != Status.OK:
		remove(tmp)
		return false
	if exists(path):
		var old := int(check.call(path))
		if old == Status.OK:
			if not copy(path, bak_of(path)):
				remove(tmp)
				return false
		elif old == Status.CORRUPT:
			if not preserve_corrupt(path):
				remove(tmp)
				return false
		else:
			remove(tmp)
			return false
	if not replace(tmp, path):
		remove(tmp)
		return false
	return true


## 읽기 전 복구 판정. 최종 본 파일 상태를 돌려준다 (OK 면 path 를 읽으면 된다).
## UNSUPPORTED · IO_ERROR 는 대체하지 않는다. 손상 원본은 보존에 성공해야만 대체한다.
static func resolve(path: String, check: Callable) -> int:
	var main := int(check.call(path))
	if main == Status.OK or main == Status.UNSUPPORTED or main == Status.IO_ERROR:
		return main
	var present := main == Status.CORRUPT
	for c in candidates(path):
		if not exists(c):
			continue
		present = true
		if int(check.call(c)) != Status.OK:
			continue
		if main == Status.CORRUPT and not preserve_corrupt(path):
			return Status.CORRUPT
		if exists(path) and not remove(path):
			return Status.CORRUPT
		var restored := replace(c, path) if c == tmp_of(path) else copy(c, path)
		if restored and int(check.call(path)) == Status.OK:
			return Status.OK
		return Status.CORRUPT  # 정상 후보는 있었지만 복구하지 못했다: 정상 부재로 보지 않는다
	# 본 파일이 없어도 깨진 후보가 남아 있으면 부재가 아니다 (진입 차단 대상)
	if main == Status.MISSING and present:
		return Status.CORRUPT
	return main
