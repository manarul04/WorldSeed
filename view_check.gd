extends SceneTree
# Run with a rendering driver. No player save, timer or input focus needed.
var m
var checks=0
var failures=0
func check(ok,description):
	checks+=1
	if !ok:
		print("FAIL ",description)
		failures+=1

func _init():
	run.call_deferred()

func key(code):
	var e=InputEventKey.new()
	e.pressed=true
	e.keycode=code
	m._input(e)

func button(code,point,down=true):
	var e=InputEventMouseButton.new()
	e.button_index=code
	e.pressed=down
	e.position=point
	m._input(e)

func frames():
	for i in 3:
		m._process(1.0/60)
		await RenderingServer.frame_post_draw

func run():
	m=load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	var g=m.game
	m.speed=0
	await frames()
	var before=var_to_bytes(g.s)
	var rng=g.rng.state
	var initial=m.cam
	m.click_at(Vector2(518,91))
	await frames()
	check(m.observer!=null and m.life==null and g.controlled==0,"free observer")
	check(!m.terrain_layer.visible and m.observer.camera.current,"perspective on")
	check(m.speed==0 and m.cam==initial,"pause and focus")
	for i in 4:
		key(KEY_L)
		await frames()
		check(m.lighting.mode==(i+1)%4 and m.lighting.grade.visible,"preset "+str(i))
	m.click_at(Vector2(757,92))
	check(m.lighting.strength==80,"dimmer")
	for i in 12: key(KEY_BRACKETLEFT)
	await frames()
	check(m.lighting.strength==0 and !m.lighting.grade.visible and !m.lighting.shine.visible,"lighting off")
	for i in 12: key(KEY_BRACKETRIGHT)
	check(m.lighting.strength==100,"brightness clamped")
	m.click_at(Vector2(907,96))
	await frames()
	check(is_equal_approx(m.god_yaw,PI*0.25),"turn button")
	for angle in [-2.41,-0.47,0,0.94,PI]:
		m.god_yaw=angle
		m.observer.position_camera()
		for pt in [Vector2(117,178),Vector2(640,360),Vector2(918,542)]:
			check(m.project(m.ground_at(pt)).distance_to(pt)<0.02,"project "+str(pt))
	var mx=Vector2(712,313)
	var p=m.ground_at(mx)
	button(MOUSE_BUTTON_WHEEL_UP,mx)
	check(m.ground_at(mx).distance_to(p)<0.05,"wheel anchor")
	button(MOUSE_BUTTON_RIGHT,mx)
	var drag=InputEventMouseMotion.new()
	drag.relative=Vector2(69,10)
	drag.position=mx+drag.relative
	m._input(drag)
	button(MOUSE_BUTTON_RIGHT,drag.position,false)
	check(m.ground_at(drag.position).distance_to(p)<0.05,"drag anchor")
	var a=g.s.folk[0]
	m.cam=a.p
	await frames()
	m.click_at(m.project(a.p,13))
	check(m.target==a.id and m.show_panel,"inspect")
	m.show_panel=false
	key(KEY_V)
	await frames()
	check(!m.observer and m.terrain_layer.visible and m.cam==a.p,"back to map")
	check(before==var_to_bytes(g.s) and g.rng.state==rng,"view did not modify world or RNG")
	m.speed=8
	key(KEY_V)
	check(m.speed==8 and g.controlled==0,"time preserved at 8x")
	m.speed=0
	m.command("birth")
	await frames()
	check(m.life!=null and g.controlled>0 and !m.observer,"birth still separate")
	m.leave_life()
	await frames()
	check(m.observer!=null and !m.life and !g.controlled and m.speed==0,"return from life")
	g.new_world(124,3)
	m.cam=Vector2(900,600)
	m.zoom=0.48
	m.god_yaw=0.0
	await frames()
	check(m.observer.sheets.size()>=2 and m.observer.candidates.size()>=96,"population atlas grows")
	g.ocean(313)
	m.god_yaw=-0.77
	m.zoom=2.0
	m.command("tab1")
	m.brush=2
	await frames()
	var ground=Vector2(842,442)
	var place=m.ground_at(ground)
	m.click_at(ground)
	button(MOUSE_BUTTON_LEFT,ground,false)
	await frames()
	check(g.tile(place)>0 and g.s.folk.is_empty(),"paint land in 3D")
	m.command("tab2")
	m.click_at(ground)
	check(g.s.folk.size()==1 and g.s.folk[0].p.distance_to(place)<0.1,"spawn on painted land")
	m.click_at(Vector2(810,88))
	check(g.s.folk.size()==1,"light panel consumes input")
	m.command("20")
	var water=Vector2(310,266)
	m.click_at(water)
	check(g.s.animals.size()==1 and g.s.animals[0].p.distance_to(m.ground_at(water))<0.1,"fish in sea")
	var file="user://worldseed_view_check.dat"
	check(g.save(file),"save observer world")
	g.ocean(119)
	check(g.restore(file) and g.s.world==313 and g.tile(place)>0 and g.s.folk.size()==1 and g.s.animals.size()==1,"load observer world")
	for art in [12,13,16,17,18,19,20,22,23]:
		g.add_animal(place+Vector2.from_angle(art)*44,art)
	g.add_animal(m.ground_at(water+Vector2(90,0)),24)
	await frames()
	check(m.observer.candidates.filter(func(v):return v.has("art")).size()==11,"all species drawn in free camera")
	key(KEY_V)
	await frames()
	check(g.s.animals.size()==11,"all species on map")
	check(!m.observer and m.terrain_layer.visible and m.lighting.strength==100,"restored map")
	print("VIEW PASS ",checks-failures," FAIL ",failures)
	quit(int(failures>0))
