extends SceneTree
var passed=0
var failed=0
func check(ok,description):
	if ok: passed+=1
	else:
		print("FAIL ",description)
		failed+=1
func _init():
	var game=preload("res://sim.gd").new()
	for number in [124,548,17]:
		game.new_world(number)
		var s=game.s
		check(s.folk.size()==21,"initial")
		check(s.towns.all(func(t):return !t.king and t.build.is_empty() and !t.cash),"no settlement")
		check(s.folk.all(func(a):return a.job==8 and a.gear==-1 and a.quality==1 and !a.money),"basic clothes")
		check(s.towns.all(func(t):return game.tile(t.port)==0),"port")
		for k in 400:
			game.season()
			if k==0: check(s.towns.all(func(t):return !t.fire and !t.king and t.site.step==0),"zona sebelum api")
			if k==15: check(s.towns.all(func(t):return t.site.step==9 and t.site.load.count(2)==3),"pengiriman selesai")
			if k==20: print("year 5: ",s.sold," sales ",s.towns.map(func(t):return [t.build.size(),t.fiber,t.cloth,t.cash]))
			for j in 4: game.advance(0.75)
			check(s.folk.size()==21+s.births-s.deaths,"census")
			check(s.towns.all(func(t):return t.cash>=0 and t.stock.min()>=0 and t.price.min()>0),"stock")
			check(s.folk.all(func(a):return game.tile(a.p)>0),"water")
		check(s.sold>0 and s.folk.any(func(a):return a.quality>=2),"clothes market")
		check(s.births>0 and s.deaths>0 and s.weddings>0,"generations")
		check(s.deals>s.boats and s.boats>0,"sea/land")
		check(s.towns.all(func(t):return t.pop>0 and t.build.size()>4),"growth")
		print(number," population ",s.folk.size()," births ",s.births," deaths ",s.deaths," deals ",s.deals," voyages ",s.boats," wars ",s.wars)
	game.new_world(124,2)
	var s=game.s
	var p=Vector2(505,465)
	game.power(1,p)
	check(s.folk.size()==55,"spawn")
	game.power(2,Vector2(30,30))
	check(game.tile(Vector2(30,30))>0,"raise")
	game.power(3,Vector2(30,30))
	check(game.tile(Vector2(30,30))==0,"lower")
	game.power(4,p)
	check(s.trees.back()[0]==p,"plant")
	game.power(5,p)
	check(s.towns[0].bonus>0,"bless")
	game.power(6,p)
	check(s.fires.size()==1 and s.folk.back().hp==20,"meteor")
	game.power(7,p)
	game.season()
	check(s.towns[0].war>0,"war")
	game.power(8,p)
	check(!s.towns[0].war and s.relations[0]==80,"ally")
	game.power(9,p)
	for i in 26:
		s.towns[0].stock[0]=400
		game.season()
	check(s.revolts==0 and s.towns[0].mood==22,"tax pressure")
	for i in 2: game.season()
	check(s.revolts>0,"revolt")
	game.advance(0.1)
	check(game.save("user://test_ws.dat"),"save")
	game.new_world(67)
	check(game.restore("user://test_ws.dat") and game.s.world==124 and game.s.tick==29,"restore")
	game.season()
	game.advance(1)
	game.new_world(45,3)
	check(game.s.towns.all(func(t):return t.build.has(7)),"mature")
	var old=game.s.duplicate(true)
	old.erase("mode")
	old.random_state=game.rng.state
	for t in old.towns: t.erase("garments")
	for a in old.folk: a.erase("look")
	var f=FileAccess.open("user://old_test.dat",FileAccess.WRITE)
	f.store_var(old)
	f.close()
	check(game.restore("user://old_test.dat") and game.s.folk[0].has("look") and game.s.towns[0].has("garments"),"old save")
	game.season()
	game.new_world(22,0)
	check(game.s.folk.is_empty(),"empty")
	game.power(1,p)
	check(game.s.folk[0].job==8 and !game.s.folk[0].money,"spawn")
	for frame in 1400:
		game.advance(0.05)
		if frame%60==59: game.season()
		if frame==80:
			var site=game.s.towns[0].site.duplicate(true)
			check(game.save("user://camp_test.dat") and game.restore("user://camp_test.dat") and game.s.towns[0].site==site,"resume zone")
		if game.s.towns[0].fire: break
	check(game.s.towns[0].fire and game.s.towns[0].site.load.count(2)==3,"solo camp")
	game.new_world(22,2)
	var t=game.s.towns[0]
	t.build.append(6)
	var worker=game.s.folk[0]
	worker.money=30
	t.cloth=10
	game.tailoring(t,[worker])
	check(worker.gear==-1 and worker.quality==1,"no tailor")
	game.s.folk[1].job=10
	game.tailoring(t,[worker,game.s.folk[1]])
	check(worker.quality==2 and worker.gear==0 and worker.money==23,"paid sickle and hat")
	worker.wear=1
	worker.money=0
	game.tailoring(t,[worker])
	check(worker.quality==0 and worker.gear==-1,"wear")
	var child=game.born(t,0,[1,2])
	check(child.look in [worker.look,game.s.folk[1].look] and child.body in [worker.body,game.s.folk[1].body] and child.tone in [worker.tone,game.s.folk[1].tone],"inherit")
	game.new_world(124)
	game.s.trees.clear()
	for k in 5: game.season()
	check(game.s.towns.all(func(v):return !v.fire and !v.king and v.build.size()==0),"scarcity")
	print("PASS ",passed," FAIL ",failed)
	quit(int(failed>0))

