extends TestBase

const Card := preload("res://scripts/ui/augment_offer_card.gd")
var tree: SceneTree


func test_all_card_names_and_descriptions_fit() -> void:
	var parent := Control.new()
	tree.root.add_child(parent)
	for data: Dictionary in AugmentV22Round.cards():
		var card := Card.new()
		parent.add_child(card)
		card.setup(data, "레어")
		var id := str(data["id"])
		var icon := card._visual.get_child(1) as TextureRect
		expect(icon != null and icon.texture.resource_path == Card.ICON_DIR + id.to_lower() + ".png",
			"dedicated icon is loaded for " + id)
		if icon != null:
			var source := icon.texture.get_image()
			var ink := source.get_used_rect()
			var ratio := icon.size.x / source.get_width()
			var extent := maxf(ink.size.x, ink.size.y) * ratio
			var center := icon.position + (Vector2(ink.position) + Vector2(ink.size) / 2.0) * ratio
			expect(extent >= 84.9 and extent <= 96.01, "visible icon long side fits " + id)
			expect(center.is_equal_approx(Card.ICON_CENTER), "visible icon center is aligned " + id)
		expect(card.text_fits(), "full name and description fit for " + str(data["id"]))
		expect(card.tooltip_text == "", "no hover tooltip on the card (P02)")
		var shown: String = card._description.get_parsed_text().replace("\u2060", "").replace(" ", "")
		expect(shown == str(data["desc"]).replace(" ", ""), "full effect text is shown inside the card")
		card.free()
	parent.free()


func test_v22_visuals_keep_original_selection_and_skip_path() -> void:
	var ui := GrowthUi.new()
	tree.root.add_child(ui)
	EconomyManager.reset_run(true)
	DungeonManager.start_dungeon(1)
	EconomyManager.v22.mark_pending(1)
	ui.open_run_end(Callable())
	expect(tree.paused and ui.panel.visible and ui._offer_canvas.visible, "V2.2 presents the B canvas while paused")
	expect(ui._cards.size() == 3 and ui._cards[0].size == Vector2(288, 448), "three B card input areas")
	ui._move_sel(1)
	expect(ui._sel == 1 and ui._cards[1]._selected and not ui._cards[0]._selected, "only one B card is selected")
	ui._request_skip()
	expect(ui.panel.visible and ui._offer_status.text.contains("이후 다시 등장"), "skip displays original confirmation")
	expect(ui._skip_hints.visible and not ui._normal_hints.visible and ui._offer_warning.visible, "confirmation highlights its own controls")
	ui._move_sel(1)
	expect(ui.panel.visible and ui._normal_hints.visible and not ui._skip_hints.visible and not ui._offer_warning.visible,
		"moving selection cancels confirmation and restores the normal hints")
	ui._request_skip()
	ui._request_skip()
	expect(not ui.panel.visible and not tree.paused and EconomyManager.v22.stage == "done", "skip closes original offer state")
	ui.free()
