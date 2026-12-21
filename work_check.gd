extends SceneTree
func _init():
	run.call_deferred()
func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	var g=m.game
	g.new_world(124,3)
	var t=g.s.towns[0]
	var layouts=[]
	for v in g.s.towns:
		if v.lots in layouts: quit(1); return
		layouts.append(v.lots)
		for o in v.lots:
			if !g.tile(v.p+o): quit(1); return
	for i in 3: g.s.folk[7+i].job=9+i
	t.stock[1]=0
	var actions={}
	for j in 650:
		g.advance(0.1)
		for a in g.s.folk:
			if a.action!="": actions[a.action]=1
	print("live ",actions)
	var jobs=[0,1,2,3,4,5,6,9,10,11]
	var expected=["hoe","fish","axe","pick","trade","guard","forge","weave","sew","bow"]
	if !expected.all(func(act):return actions.has(act)): quit(1); return
	g.s.folk.resize(10)
	for k in ["journeys","meetings","dispatch"]: g.s[k]=[]
	for town in g.s.towns: town.erase("logging")
	for a in g.s.folk: a.erase("mission")
	g.s.trees.clear()
	g.s.animals.clear()
	m.zoom=3.4
	m.cam=Vector2(820,535)
	for v in g.s.towns: v.pop=0; v.build.clear()
	for i in 10:
		var a=g.s.folk[i]
		a.job=jobs[i]
		a.p=m.cam+Vector2((i%5-2)*65-6,(i/5)*73-23)
		a.path.clear()
		a.wait=20
		a.workplace=a.p
	# Let the lumberjack perform a real job rather than swinging into empty space.
	t.pop=10
	t.stock[1]=0
	t.fire=true
	t.next_cut=0.0
	g.s.trees.append([g.s.folk[2].p+Vector2(15,-7),0])
	t.p=g.s.folk[2].p+Vector2(35,-30)
	g.power(13,g.s.folk[1].p+Vector2(25,0),17)
	g.s.news=["Studio profesi   /   10 gerakan kerja"]
	m.bake()
	for j in 120:
		g.advance(1.0/30)
		for i in 10:
			if i==1 and g.tile(g.s.folk[i].get("bob",g.s.folk[i].p)): quit(1); return
			if i==2 and j>69:
				if g.s.get("felled",0)<1: quit(1); return
				continue
			if g.s.folk[i].action!=expected[i]: print("FAIL ",i," ",j," ",g.s.folk[i].action);quit(1); return
		m.queue_redraw()
		await RenderingServer.frame_post_draw
	print("WORK PASS")
	quit()
