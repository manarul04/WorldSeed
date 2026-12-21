extends SceneTree
var checks=0
var failures=0
func check(ok,desc):
	checks+=1
	if !ok:
		print("FAIL ",desc)
		failures+=1

func _init():
	run.call_deferred()

func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	var g=m.game
	g.ocean(134)
	m.enter_life()
	check(!m.life and g.s.folk.is_empty(),"empty world")
	g.new_world(124)
	m.bake()
	m.queue_redraw()
	await RenderingServer.frame_post_draw
	m.click_at(Vector2(681,35))
	check(m.life!=null and g.s.births==1,"HUD birth")
	var view=m.life
	var a=view.player
	var id=a.id
	var t=g.s.towns[a.home]
	check(a.age==0 and a.parents.size()==2 and a.job==7 and a.gear==-1,"birth")
	check(g.s.folk.filter(func(b):return b.id in a.parents and b.mate in a.parents).size()==2,"family")
	var pos=a.p
	for i in 35: m._process(0.1)
	check(a.p==pos and a.path.is_empty() and !a.has("arrival"),"no AI override")
	check(view.camera.current and !m.terrain_layer.visible,"perspective")
	view.greet()
	check(a.friend>0 and view.greeting>0,"greet")
	view.profession()
	check(a.job==7,"child")
	view.walk(Vector2.RIGHT,0.08)
	check(a.steps>0 and a.p.x>pos.x,"walk")
	pos=a.p
	view.yaw=PI/2
	view.walk(Vector2.RIGHT,0.08)
	check(a.p.y<pos.y,"relative movement")
	check(!view.passable(Vector2(-1,30)) and !view.passable(Vector2(12,12)),"water boundary")
	m.command("pause")
	var motion=g.s.motion
	m._process(0.1)
	check(g.s.motion==motion,"pause")
	m.command("pause")
	var file="user://life_check.dat"
	pos=a.p
	check(g.save(file),"save")
	m.leave_life()
	await process_frame
	check(!m.life and !g.controlled and m.terrain_layer.visible,"return to god")
	check(g.restore(file) and g.soul().id==id,"saved soul")
	m.enter_life()
	check(m.life.player.p==pos and g.s.births==1 and m.life.player.id==id,"resume")
	a=m.life.player
	for i in 68:
		for j in 30: g.advance(0.1)
		g.season()
	t=g.s.towns[a.home]
	print("age ",a.age," hp ",a.hp," buildings ",t.build.size())
	check(a.age>=16 and a.hp>0 and g.controlled==id,"grow up")
	check(t.build.size()>=4,"village")
	m.life.profession()
	check(a.job!=7 and a.job!=8,"profession")
	a.p=t.p+Vector2(36,0)
	g.s.trees.append([a.p+Vector2(15,-7),0])
	var count=g.s.get("felled",0)
	m.life.gather()
	check(!m.life.work.is_empty(),"start chopping")
	for i in 25: m._process(0.1)
	check(g.s.get("felled",0)>count and m.life.work.is_empty(),"cut")
	a.age=200
	g.season()
	m._process(0.01)
	check(!m.life and !g.controlled and !g.soul(),"death")
	m.enter_life()
	check(m.life!=null and m.life.player.id!=id,"rebirth")
	m.leave_life()
	await process_frame
	print("LIFE PASS ",checks-failures," FAIL ",failures)
	quit(int(failures>0))
