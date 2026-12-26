extends SceneTree
const OUT="/workspace/popup-ab/"
func _initialize():
	run.call_deferred()
func run():
	await create_timer(.5).timeout
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	await create_timer(.4).timeout
	root.size=Vector2i(1920,1080)
	var menu=load("res://scenes/main_menu.tscn").instantiate()
	root.add_child(menu)
	await create_timer(.5).timeout
	print("DISPLAY ",DisplayServer.window_get_mode()," ",DisplayServer.window_get_size())
	for name in ["A_recheck","F_rgba_texture","G_rgb_no_nine_patch","A_restore"]:
		menu._open_new_game_confirm()
		await create_timer(.5).timeout
		var dlg=menu._confirm
		var frame=dlg._frame
		var sheet=frame.find_children("*","NinePatchRect",true,false)[0]
		var paper=sheet.get_parent()
		if not sheet.has_meta("orig"):
			sheet.set_meta("orig",sheet.texture)
		var tex: Texture2D=sheet.get_meta("orig")
		if name=="F_rgba_texture":
			var im=tex.get_image()
			im.convert(Image.FORMAT_RGBA8)
			tex=ImageTexture.create_from_image(im)
		sheet.texture=tex
		var plain: TextureRect=null
		if name=="G_rgb_no_nine_patch":
			plain=TextureRect.new()
			plain.texture=tex
			plain.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
			paper.add_child(plain)
			paper.move_child(plain,sheet.get_index()+1)
		sheet.visible=plain==null
		print(name," texture_format=",tex.get_image().get_format())
		var clipping=name not in ["B_no_clip","D_neither"]
		var art=name not in ["C_no_button_art","D_neither"]
		paper.clip_children=CanvasItem.CLIP_CHILDREN_AND_DRAW if clipping else CanvasItem.CLIP_CHILDREN_DISABLED
		for button in frame.buttons.get_children():
			button.get_node("PopupPlate").visible=art
		await create_timer(.5).timeout
		await RenderingServer.frame_post_draw
		var rect=frame.buttons.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,frame.buttons.size)
		var img=root.get_texture().get_image()
		print(name," clip=",paper.clip_children," art=",art," ROI_logical=",rect," image=",img.get_size()," err=",img.save_png(OUT+name+".png"))
		var broken=0
		for y in range(560,720):
			for x in range(540,1380):
				var c=img.get_pixel(x,y)
				if c.g8>c.r8+25 and c.g8>c.b8+15:
					broken+=1
		print("RESULT ",name," broken_pixels=",broken)
		if plain:
			plain.free()
		dlg._on_cancel()
	quit()
