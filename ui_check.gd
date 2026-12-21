extends SceneTree
var count=0
var failures=0
func check(ok,desc):
	if ok: count+=1
	else:
		print("FAIL ",desc)
		failures+=1
func _init():
	run.call_deferred()
func run():
	var m=load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	await process_frame
	m.click_at(Vector2(433,38))
	check(m.speed==0,"pause")
	var start=m.game.s.tick
	for i in 100: m._process(0.05)
	check(m.game.s.tick==start,"frozen")
	m.click_at(Vector2(600,41))
	check(m.speed==8,"speed")
	m.click_at(Vector2(44,98))
	check(m.show_panel and m.zoom>1,"town")
	var a=m.game.s.folk[0]
	m.click_at((a.p-Vector2(0,11)-m.cam)*m.zoom+m.ORIGIN)
	check(m.target>0,"inspect")
	await process_frame
	await process_frame
	m.click_at(Vector2(1230,104))
	check(!m.show_panel,"close")
	m.click_at(Vector2(314,652))
	m.click_at(m.ORIGIN)
	check(m.game.s.folk.size()==22,"spawn")
	m.click_at(Vector2(790,38))
	check(m.show_map,"territory")
	m.click_at(Vector2(877,38))
	check(m.history,"history")
	m.click_at(Vector2(1204,38))
	check(m.confirm and m.game.s.world==124,"confirm")
	await process_frame
	await process_frame
	m.click_at(Vector2(380,323))
	check(m.game.s.mode==0 and m.game.s.folk.is_empty(),"empty mode")
	m.click_at(m.ORIGIN)
	check(m.game.s.folk.size()==1 and m.game.s.folk[0].job==8,"manual settler")
	await process_frame
	m.command("pause")
	m.click_at(Vector2(1204,38))
	await process_frame
	await process_frame
	m.click_at(Vector2(408,373))
	check(m.tab==1 and m.game.s.tiles.count(0)==15000 and m.game.s.animals.is_empty(),"ocean")
	await process_frame
	await process_frame
	m.click_at(Vector2(1209,655))
	check(m.brush==2,"large")
	m.click_at(m.ORIGIN)
	var motion=InputEventMouseMotion.new()
	motion.position=m.ORIGIN+Vector2(180,0)
	m._input(motion)
	check(m.game.tile(m.cam+Vector2(140,0))==2,"stroke")
	m.click_at(Vector2(311,650))
	await process_frame
	await process_frame
	m.command("tab2")
	await process_frame
	m.click_at(Vector2(1010,651))
	check(m.tool==10,"sheep tool")
	m.click_at(m.ORIGIN)
	check(m.game.s.animals.map(func(v):return v.art)==[12],"sheep")
	m.click_at(Vector2(1090,651))
	check(m.tool==11,"deer tool")
	m.click_at(m.ORIGIN+Vector2(95,0))
	check(m.game.s.animals.map(func(v):return v.art)==[12,13],"species")
	m.click_at(Vector2(576,651))
	m.click_at(m.ORIGIN+Vector2(45,0))
	check(m.game.s.folk.size()==1 and m.game.tile(m.game.s.towns[m.game.s.folk[0].home].p)>0,"founder")
	# Fairy (Peri) spawn from the creature tab.
	m.click_at(Vector2(539+4*80+39,651))
	check(m.tool==27,"peri tool")
	var before_folk=m.game.s.folk.size()
	var peri_spot=(m.game.s.folk[0].p+Vector2(30,10)-m.cam)*m.zoom+m.ORIGIN
	m.click_at(peri_spot)
	check(m.game.s.folk.size()==before_folk+1 and m.game.s.folk.back().race==4,"peri spawn")
	# River brush.
	m.command("tab1")
	await process_frame
	m.click_at(Vector2(539+4*80+39,651))
	check(m.tool==14,"river tool")
	m.click_at(Vector2(1135,655))
	var river=m.cam+Vector2(215,0)
	m.click_at(m.ORIGIN+Vector2(215,0)*m.zoom)
	check(m.game.terrain(river)==6 and m.game.tile(river)==0,"river paint")
	m.click_at(Vector2(55,650))
	m.click_at(m.ORIGIN)
	check(m.target==-1 and m.show_panel,"inspect sheep")
	await process_frame
	await process_frame
	var file="user://hud_test.dat"
	var animal=m.game.s.animals[0].duplicate(true)
	check(m.game.save(file) and m.game.restore(file) and m.game.s.animals[0]==animal,"profile save")
	m.command("tab1")
	await process_frame
	await process_frame
	m.click_at(Vector2(539+3*80+39,654))
	check(m.tool==13,"lake hud")
	m.click_at(Vector2(1135,655))
	var lake=m.cam+Vector2(215,0)
	m.click_at(m.ORIGIN+Vector2(215,0)*m.zoom)
	check(m.game.terrain(lake)==5 and m.game.tile(lake)==0,"lake paint")
	check(m.game.land.is_point_solid(m.game.cell(lake)) and m.game.sea.is_point_solid(m.game.cell(lake)),"no paths")
	check(m.game.s.towns.all(func(t):return m.game.terrain(t.port)==0),"ports")
	check(m.game.save(file) and m.game.restore(file) and m.game.terrain(lake)==5,"lake save")
	m.game.power(13,m.cam,84)
	check(m.game.tile(m.cam)>0,"protect animal")
	m.game.power(13,Vector2(100,100),84)
	check(m.game.terrain(Vector2(100,100))==0,"no lake in sea")
	m.game.power(2,lake,36)
	check(m.game.tile(lake)==2,"fill lake")
	print("UI PASS ",count," FAIL ",failures)
	quit(int(failures>0))
