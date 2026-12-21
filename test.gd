extends SceneTree
func _init():
	var game=preload("res://sim.gd").new()
	for number in [124,548,17]:
		game.new_world(number)
		var s=game.s
		for k in 400:
			game.season()
			for j in 4: game.advance(0.75)
			if k%100==99: print(number," ",k," ",s.towns.map(func(t):return [t.pop,t.build.size(),t.stock])," births=",s.births," deaths=",s.deaths," boats=",s.boats," deals=",s.deals," wars=",s.wars)
	quit()
