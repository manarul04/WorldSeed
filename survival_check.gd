extends SceneTree
var g=preload("res://sim.gd").new()
var failed=0
func check(ok,desc):
	if !ok:
		failed+=1
		print("FAIL ",desc)
func years(n):
	for i in n*4:
		for j in (30 if g.s.tick<60 else 4): g.advance(0.1 if g.s.tick<60 else 0.75)
		g.season()
func _init():
	var p=Vector2(900,600)
	for seed_id in [124,548,17,129,556,23]:
		g.ocean(seed_id)
		for x in range(-2,3):
			for y in range(-2,3): g.power(2,p+Vector2(x,y)*105,84,x==2 and y==2)
		if seed_id in [124,548,17]:
			for i in 12: g.power(4,p+Vector2.from_angle(i*TAU/12)*155)
		if seed_id==23: g.s.trees.clear()
		for i in 7: g.power(1,p+Vector2(i*8,0))
		var t=g.nearest(p)
		years(20)
		print(seed_id," 20y ",t.pop," buildings ",t.build.size()," births ",g.s.births," resources ",t.stock)
		check(t.build.size()>=4 and g.s.births>0,"growth")
		years(80)
		print(seed_id," 100y ",t.pop," births ",g.s.births," deaths ",g.s.deaths)
		check(t.pop>0 and t.pop==7+g.s.births-g.s.deaths,"survival")
	g.ocean(124)
	g.power(2,p,84)
	g.add_animal(p,12)
	for i in 100: g.wildlife_year()
	check(g.s.animals.is_empty(),"lone animal")
	g.add_animal(p,12)
	g.add_animal(p,13)
	g.wildlife_year()
	check(g.s.animals.size()==2,"species")
	g.add_animal(p,12)
	g.wildlife_year()
	check(g.s.animals.size()==4,"pair")
	print("SURVIVAL FAIL ",failed)
	quit(int(failed>0))
