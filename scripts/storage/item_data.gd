# 아이템 종류 정의 (ItemData). NFR-05: 종류 데이터와 개체 상태 분리
class_name ItemData
extends Resource

@export var item_id: String = ""
@export var display_name: String = ""
@export var category: String = ""
@export var footprint: Vector2 = Vector2(16, 16)
@export var allowed_facilities: Array[String] = ["shelf_basic"]
## 아이콘: 256×256 RGBA 원본 (ITEM-ASSET-01-STEP05). 투명 여백을 포함한 정사각 캔버스 전체를 같은 크기로 그린다.
## 그림의 불투명 영역 · 알파로 크기나 판정을 바꾸지 않는다 (판정은 ItemView.SIZE 등 고정 값)
@export var icon_texture: Texture2D

## 원본 한 변 (px) 과 맵에서의 표시 한 변 (게임 좌표, 예전 16px x 1.25 와 같다)
const ICON_PX := 256
const WORLD_PX := 20.0
const WORLD_SCALE := Vector2(WORLD_PX / ICON_PX, WORLD_PX / ICON_PX)
## 아이템 그림에만 쓰는 축소 필터 (프로젝트 전역 설정은 바꾸지 않는다. .import 에서 밉맵 생성)
const FILTER := CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func is_valid() -> bool:
	return item_id != ""


## 아이콘 (캔버스 전체). 없으면 null
func icon() -> Texture2D:
	return icon_texture
