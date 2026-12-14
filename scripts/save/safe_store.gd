# 저장 파일 안전 쓰기 · 복구 (v0.19.0 TECH-001). 본 파일은 직접 덮어쓰지 않는다.
# 쓰기: 임시본(.tmp) 기록 → 다시 열어 검증 → 기존 정상본을 백업(.bak)으로 복사 → 본 파일 제거 → 임시본을 본 파일로 교체.
# 복구 우선순위: 본 파일(정상) > 임시본(검증 통과, 교체 전 중단) > 백업(.bak). 손상 원본은 .corrupt 로 보존하고 지우지 않는다.
class_name SafeStore
extends RefCounted

enum Status { OK, MISSING, IO_ERROR, CORRUPT, UNSUPPORTED }
const SUFFIX_TMP := ".tmp"
const SUFFIX_BAK := ".bak"
const SUFFIX_CORRUPT := ".corrupt"


static func tmp_of(path: String) -> String:
	return path + SUFFIX_TMP


static func bak_of(path: String) -> String:
	return path + SUFFIX_BAK


static func _abs(path: String) -> String:
	return ProjectSettings.globalize_path(path)


static func exists(path: String) -> bool:
	return FileAccess.file_exists(path)


## 파일 제거 (없으면 아무 일도 없다). 성공 여부
static func remove(path: String) -> bool:
	if not exists(path):
		return true
	return DirAccess.remove_absolute(_abs(path)) == OK


## 바이트 복사 후 대상은 임시 이름을 거쳐 만든다. 원본은 건드리지 않는다
static func copy(src: String, dst: String) -> bool:
	var bytes := FileAccess.get_file_as_bytes(src)
	if bytes.is_empty() and FileAccess.get_open_error() != OK:
		return false
	var tmp := tmp_of(dst)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_buffer(bytes)
	f.close()
	remove(dst)
	return DirAccess.rename_absolute(_abs(tmp), _abs(dst)) == OK


## 쓰기 절차. write(path) -> bool 은 임시 경로에 기록하고, check(path) -> Status 는 다시 열어 검증한다.
## 기존 본 파일이 정상일 때만 백업으로 순환한다. 어느 단계든 실패하면 본 파일과 백업은 그대로 둔다.
static func commit(path: String, write: Callable, check: Callable) -> bool:
	var tmp := tmp_of(path)
	remove(tmp)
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
			copy(path, path + SUFFIX_CORRUPT)  # 손상 원본은 지우지 않고 보존
		else:
			remove(tmp)  # 미지원 · 읽기 오류 원본은 덮어쓰지 않는다
			return false
		remove(path)
	if DirAccess.rename_absolute(_abs(tmp), _abs(path)) != OK:
		remove(tmp)
		return false
	return true


## 읽기 전 복구 판정. 결과 Status 는 최종 본 파일 상태를 돌려준다 (OK 면 path 를 읽으면 된다).
## UNSUPPORTED 는 대체하지 않는다 (미지원 원본 보존). IO_ERROR 도 대체하지 않는다 (일시 오류일 수 있다).
static func resolve(path: String, check: Callable) -> int:
	var main := int(check.call(path))
	if main == Status.OK or main == Status.UNSUPPORTED or main == Status.IO_ERROR:
		return main
	var tmp := tmp_of(path)
	if exists(tmp) and int(check.call(tmp)) == Status.OK:
		if main == Status.CORRUPT:
			copy(path, path + SUFFIX_CORRUPT)
		remove(path)
		if DirAccess.rename_absolute(_abs(tmp), _abs(path)) == OK and int(check.call(path)) == Status.OK:
			return Status.OK
	var bak := bak_of(path)
	if exists(bak) and int(check.call(bak)) == Status.OK:
		if main == Status.CORRUPT:
			copy(path, path + SUFFIX_CORRUPT)
		if copy(bak, path) and int(check.call(path)) == Status.OK:
			return Status.OK
	return main
