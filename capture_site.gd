extends SceneTree
func _init():
	run.call_deferred()
func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.cam=m.game.s.towns[0].p
	m.zoom=4
	m.bake()
	var seen=[]
	for i in 700:
		m.game.advance(0.05)
		if i%60==59: m.game.season()
		var z=m.game.s.towns[0].site
		if z.step in [3,5,8,9] and !seen.has(z.step) and (z.step!=5 or z.load.has(1)):
			seen.append(z.step)
			m.queue_redraw()
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../campstudy/game%d.png"%z.step))
			if z.step==9: break
	print(seen)
	quit(int(seen.size()!=4))
