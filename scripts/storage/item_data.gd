# 아이템 종류 정의 (ItemData). NFR-05: 종류 데이터와 개체 상태 분리
class_name ItemData
extends Resource

@export var item_id: String = ""
@export var display_name: String = ""
@export var category: String = ""
@export var footprint: Vector2 = Vector2(16, 16)
@export var allowed_facilities: Array[String] = ["shelf_basic"]
## 아이콘: 스프라이트 시트와 16px 칸 좌표 (열, 행)
@export var icon_sheet: Texture2D
@export var icon_cell := Vector2i.ZERO
## 시트 대신 따로 그린 아이콘 (16px). 있으면 시트 칸보다 우선한다 (주문서)
@export var icon_texture: Texture2D
## 빛 색 (알파가 0 이면 빛 없음). 있으면 아이콘 둘레에 옅은 빛을 그린 그림을 쓴다 (주문서: 노란빛)
@export var glow_color := Color(0, 0, 0, 0)

const ICON_PX := 16
const GLOW_PAD := 2  # 빛을 그릴 여백 (픽셀)
var _glow_tex: Texture2D


func is_valid() -> bool:
	return item_id != ""


## 아이콘 한 칸을 잘라 낸 텍스처. 시트가 없으면 null
func icon() -> Texture2D:
	if icon_texture != null and glow_color.a <= 0.0:
		return icon_texture
	if icon_sheet == null and icon_texture == null:
		return null
	if glow_color.a > 0.0:
		if _glow_tex == null:
			_glow_tex = _make_glow_icon()
		return _glow_tex
	var atlas := AtlasTexture.new()
	atlas.atlas = icon_sheet
	atlas.region = Rect2(Vector2(icon_cell) * ICON_PX, Vector2(ICON_PX, ICON_PX))
	return atlas


## 아이콘 둘레에 빛 색 띠를 그린 그림 (여백 GLOW_PAD 만큼 키운다). 그림 한 칸을 복사해 가장자리 바깥 픽셀에 옅은 빛을 칠한다
func _make_glow_icon() -> Texture2D:
	var cell: Image
	if icon_texture != null:
		cell = icon_texture.get_image()
	else:
		cell = icon_sheet.get_image().get_region(Rect2i(Vector2i(icon_cell) * ICON_PX, Vector2i(ICON_PX, ICON_PX)))
	var size := ICON_PX + GLOW_PAD * 2
	var out := Image.create(size, size, false, Image.FORMAT_RGBA8)
	out.fill(Color(0, 0, 0, 0))
	out.blit_rect(cell, Rect2i(0, 0, ICON_PX, ICON_PX), Vector2i(GLOW_PAD, GLOW_PAD))
	var glow := Color(glow_color.r, glow_color.g, glow_color.b, 0.6)
	var copy := out.duplicate() as Image
	for y in size:
		for x in size:
			if copy.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for dy in range(-GLOW_PAD, GLOW_PAD + 1):
				for dx in range(-GLOW_PAD, GLOW_PAD + 1):
					var nx := x + dx
					var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < size and ny < size and copy.get_pixel(nx, ny).a > 0.5:
						near = true
			if near:
				out.set_pixel(x, y, glow)
	return ImageTexture.create_from_image(out)
