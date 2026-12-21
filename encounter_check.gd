extends SceneTree
var g=preload("res://sim.gd").new()
var passed=0
var failed=0
var observed={}
var hits=0
var water=0

func check(ok,title):
	if ok: passed+=1
	else:
		failed+=1
		print("FAIL ",title)

func step(n,season=true):
	for i in n:
		g.advance(0.1)
		if season and i%30==29: g.season()
		for a in g.s.folk:
			if a.get("action","") in ["talk","argue","salute","fight","march"]: observed[a.action]=true
			if a.get("mission","")!="":
				if !g.tile(a.p): water+=1
				if a.action=="fight": hits+=1

func _init():
	g.new_world(124,3)
	g.s.relations=[0,0,0]
	g.power(7,g.s.towns[0].p)
	g.power(8,g.s.towns[1].p)
	g.season()
	step(30)
	var s=g.s
	check(s.journeys.any(func(j):return j.war and j.edge==0),"invasion dispatched")
	check(s.journeys.any(func(j):return !j.war and j.edge==1),"envoy dispatched")
	check(s.get("raids",0)==0 and !hits,"no remote fighting")
	var slot="user://encounters_check.dat"
	var trips=s.journeys.duplicate(true)
	var copy=preload("res://sim.gd").new()
	check(g.save(slot) and copy.restore(slot) and copy.s.journeys==trips,"journey saved")
	g=copy
	s=g.s
	step(360)
	print("observed ",observed," social ",s.get("chats",0)," ",s.get("arguments",0)," treaties ",s.get("treaties",0)," raids ",s.get("raids",0))
	check(hits>0 and s.get("raids",0)==1,"invasion after contact")
	check(s.get("treaties",0)>0 and s.allies[1],"treaty after greeting")
	check(s.get("arguments",0)>0 and s.get("chats",0)>0,"talk and disagreements")
	check(s.folk.any(func(a):return a.friend>0) and s.folk.any(func(a):return a.rival>0),"social memory")
	check(observed.size()==5,"five actions")
	check(!water,"land party stays dry")
	step(200)
	check(!s.towns[0].war and s.journeys.all(func(j):return j.edge!=0 or !j.war),"war ends and party returns")
	g.new_world(124,3)
	s=g.s
	s.relations=[0,0,0]
	g.power(7,s.towns[0].p)
	g.season()
	step(38,false)
	check(s.folk.any(func(a):return a.get("mission","")=="attack"),"distant attack")
	g.power(8,s.towns[0].p)
	step(130,false)
	check(s.get("raids",0)==0 and s.journeys.is_empty() and !s.folk.any(func(a):return a.get("mission","")!=""),"forced peace recall")
	g.new_world(124,3)
	s=g.s
	s.relations=[0,0,0]
	for y in 100:
		for x in range(72,74): g.set_tile(Vector2i(x,y),0)
	g.rebuild()
	g.power(7,s.towns[0].p)
	g.season()
	step(30,false)
	check(s.journeys.is_empty() and !s.folk.any(func(a):return a.get("mission","")!=""),"impassable border")
	g.new_world(124,3)
	s=g.s
	s.relations=[0,0,0]
	g.power(7,s.towns[0].p)
	g.season()
	step(30,false)
	if !s.journeys.is_empty():
		var pair=s.journeys[0].pairs[0]
		var bridge=pair.pos+Vector2(12,0)
		g.land.set_point_solid(g.cell(bridge))
	step(100,false)
	check(!s.get("raids",0) and s.journeys.is_empty() and !s.folk.any(func(a):return a.get("mission","")!=""),"interrupted landing zone")
	g.new_world(124,3)
	s=g.s
	s.relations=[0,0,0]
	g.power(7,s.towns[0].p)
	g.season()
	step(40,false)
	if !s.journeys.is_empty():
		var actor=s.journeys[0].pairs[0].a
		s.folk=s.folk.filter(func(a):return a.id!=actor)
	step(130,false)
	check(!s.get("raids",0) and s.journeys.is_empty() and !s.folk.any(func(a):return a.get("mission","")!=""),"participant removed")
	print("ENCOUNTERS PASS ",passed," FAIL ",failed)
	quit(int(failed>0))
