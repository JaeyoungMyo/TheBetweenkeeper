# 공통 버튼 스타일: 비활성 글자 대비를 높이고, 뒤로 같은 보조 버튼에 테두리를 준다 (키보드 포커스 테두리는 기본 그대로)
class_name UiStyle
extends RefCounted

static func button(b: Button) -> Button:
	b.add_theme_color_override("font_disabled_color", Color(0.72, 0.7, 0.78))
	return b


static func panel_box(alpha := 0.95) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(0.11, 0.1, 0.15, alpha)
	box.set_border_width_all(2)
	box.border_color = Color(0.45, 0.4, 0.55)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(12)
	return box
