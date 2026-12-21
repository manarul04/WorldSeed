extends SceneTree
func _init():
	run.call_deferred()
func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	for k in range(4,11):
		if m.architecture[k].size()!=3: quit(1); return
		for tex in m.architecture[k]:
			if tex.get_image().get_used_rect().end.y!=tex.get_height(): quit(1); return
	m.game.new_world(124,3)
	for i in 175: m.game.advance(0.05)
	for node in m.game.s.trees:
		if !m.game.open_ground(node[0]): quit(1); return
	m.bake()
	var t=m.game.s.towns[0]
	m.cam=t.p+Vector2(0,-5)
	m.zoom=1.02
	await shot(m,"Kota")
	m.zoom=1.85
	m.cam=t.p+Vector2(0,-56)
	await shot(m,"Desa")
	m.cam=t.p+t.lots[8]-Vector2(0,32)
	await shot(m,"Benteng")
	print("BUILDINGS PASS")
	quit()
func shot(m,title):
	m.queue_redraw()
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../bangunan/"+title+".png"))
