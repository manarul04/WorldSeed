extends SceneTree
func _init():
	run.call_deferred()
func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.bake()
	m.command("tab1")
	m.cam=Vector2(900,600)
	m.zoom=0.62
	await shot(m,"Benua")
	m.command("tab2")
	m.cam=m.game.s.towns[0].p
	m.zoom=2.85
	m.command("10")
	m.click_at(Vector2(464,354))
	m.command("11")
	m.click_at(Vector2(753,475))
	await shot(m,"Makhluk")
	m.command("27")
	m.click_at(m.ORIGIN+Vector2(40,10))
	await shot(m,"Peri")
	m.command("tab0")
	var a=m.game.s.folk[1]
	m.click_at((a.p-Vector2(0,11)-m.cam)*m.zoom+m.ORIGIN)
	await shot(m,"Profil")
	# Wave/salute pose: two-segment arm, hand away from the mouth.
	m.show_panel=false
	a.action="salute"
	a.face=1
	m.cam=a.p
	m.zoom=3.2
	m.queue_redraw()
	await shot(m,"Lambai")
	quit()
func shot(m,title):
	m.queue_redraw()
	await RenderingServer.frame_post_draw
	print(root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../HUD-"+title+".png")))
