extends SceneTree
func _init():
	var g=preload("res://sim.gd").new()
	var sites=[]
	for world in [124,17,548]:
		g.new_world(world)
		var t=g.s.towns[0]
		var phases=[]
		var acts={}
		var saved=false
		for i in 2400:
			g.advance(0.05)
			if i%60==59: g.season()
			for a in g.s.folk: acts[a.action if a.has("action") else ""]=1
			if t.build.size(): break
			var z=t.get("project",{})
			if z.is_empty(): continue
			if !phases.has(z.phase): phases.append(z.phase)
			if z.phase==3 and !saved:
				saved=g.save("user://construction_test.dat") and g.restore("user://construction_test.dat")
				t=g.s.towns[0]
				if !saved or t.project!=z: quit(1); return
		print(world," ",phases," ",acts," ",t.lots)
		if phases.size()!=7 or !saved or t.build.size()!=1 or !acts.has("carry") or !acts.has("hammer"): quit(1); return
		sites.append(t.lots[0])
	if sites[0]==sites[1] and sites[0]==sites[2]: quit(1); return
	print("CONSTRUCTION PASS")
	quit()
