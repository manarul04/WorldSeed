extends SceneTree
func _init():
	run.call_deferred()
func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	var g=m.game
	g.ocean(124)
	var p=Vector2(900,600)
	for x in range(-2,3):
		for y in range(-2,3): g.power(2,p+Vector2(x,y)*105,84,x==2 and y==2)
	for i in 12: g.power(4,p+Vector2.from_angle(i*TAU/12)*155)
	for i in 7: g.power(1,p+Vector2(i*8,0))
	g.add_animal(p+Vector2(80,24),12)
	g.add_animal(p+Vector2(-82,-34),13)
	m.cam=p
	m.zoom=2.6
	m.bake()
	var dir="C:/Users/manar/OpenBot/Agents/agent-e154f966-8802-42d4-87b8-1d54e780c4f0/rigpreview"
	DirAccess.make_dir_recursive_absolute(dir)
	for i in 420:
		g.advance(0.08)
		if i%60==59: g.season()
		m.queue_redraw()
		await RenderingServer.frame_post_draw
		if i%3==0:
			root.get_texture().get_image().save_png(dir+"/f%04d.png"%i)
	print("RIGPREVIEW DONE")
	quit()
