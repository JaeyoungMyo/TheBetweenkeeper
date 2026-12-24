# 공통 버튼 스타일: 비활성 글자 대비를 높이고, 뒤로 같은 보조 버튼에 테두리를 준다 (키보드 포커스 테두리는 기본 그대로)
class_name UiStyle
extends RefCounted

static func button(b: Button) -> Button:
	b.add_theme_color_override("font_disabled_color", Color(0.72, 0.7, 0.78))
	return b


## 메인 메뉴와 같은 그림 버튼 (일반 · 선택 · 비활성). 모서리 22px 9-슬라이스
static func menu_button(b: Button) -> Button:
	b.add_theme_stylebox_override("normal", menu_button_style("normal"))
	b.add_theme_stylebox_override("hover", menu_button_style("focus"))
	b.add_theme_stylebox_override("focus", menu_button_style("focus"))
	b.add_theme_stylebox_override("pressed", menu_button_style("focus"))
	b.add_theme_stylebox_override("disabled", menu_button_style("disabled"))
	b.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	b.add_theme_color_override("font_disabled_color", Color(0.82, 0.78, 0.88))
	return b


static func menu_button_style(kind: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load("res://assets/art/ui/menu_button/%s.png" % kind)
	sb.texture_margin_left = 22
	sb.texture_margin_right = 22
	sb.texture_margin_top = 12
	sb.texture_margin_bottom = 12
	return sb
