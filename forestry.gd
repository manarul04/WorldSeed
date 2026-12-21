extends RefCounted
# Jobs are dictionaries inside the save, keyed by resident id rather than object references.
const SWING=2.35 # the second axe impact in people_rig.gd
func update(g,dt):
	var s=g.s
	if !s.has("stumps"): s.stumps=[]
	for stump in s.stumps.duplicate():
		stump.age+=dt
		if stump.age>14.0 or !g.tile(stump.p): s.stumps.erase(stump)
	for t in s.towns:
		if t.has("chop") and float(s.motion)-t.chop.last>0.35: t.erase("chop")

func cut(g,t,point):
	for tree in g.s.trees:
		if tree[0]==point and tree[1]!=3:
			g.s.stumps.append({"p":point,"art":tree[1],"age":0.0})
			g.s.trees.erase(tree)
			t.erase("chop")
			g.s.felled=g.s.get("felled",0)+1
			return true
	return false

func choose(g,t,a,stone=false):
	var best=466.0
	var point=null
	var spot
	var occupied=[]
	for other in g.s.towns:
		if other.has("logging"): occupied.append(other.logging.tree)
		if other.get("project",{}).has("clear"): occupied.append(other.project["clear"].tree)
		if other.site.step==5: occupied.append(other.site.source[0])
	for node in g.s.trees:
		var p=node[0]
		var d=t.p.distance_to(p)
		if d>=best or p in occupied or (node[1]==3)!=stone or !g.tile(p): continue
		for offset in [Vector2(-15,7),Vector2(15,7),Vector2(-11,12),Vector2(11,12),Vector2.ZERO]:
			var q=p+offset
			if g.land.is_point_solid(g.cell(q)) or g.land.get_point_path(g.cell(a.p),g.cell(q)).is_empty(): continue
			if g.land.is_point_solid(g.cell(p)) and !stone: continue
			point=p
			spot=q
			best=d
			break
	if point==null: return {}
	return {"tree":point,"spot":spot,"time":0.0,"owner":a.id,"timeout":0.0}

func swing(g,t,a,job,dt,stone=false):
	# First reach the right cell, then step up to the trunk before swinging.
	if a.p.distance_to(job.spot)>1.4:
		if g.cell(a.p)==g.cell(job.spot):
			a.path=PackedVector2Array([job.spot])
		elif a.path.is_empty(): g.route(a,job.spot)
		g.move(a,dt*g.pace(a))
		return false
	a.path.clear()
	a.face=1 if job.tree.x>a.p.x else 3
	a.dir=Vector2.RIGHT if a.face==1 else Vector2.LEFT
	a.action="pick" if stone else "axe"
	job.time+=dt
	if !stone:
		a.chop_elapsed=job.time
		t.chop={"p":job.tree,"last":g.s.motion,"elapsed":job.time}
	return job.time>=(SWING if !stone and job.get("timber",false) else 1.35)

func site_load(g,t,a,i,dt):
	var z=t.site
	var stone=i==2
	var key="mining" if stone else "felling"
	if !stone and z.has("logs"):
		if g.land.is_point_solid(g.cell(z.logs)): z.erase("logs")
		elif g.approach(a,z.logs,dt):
			z.load[i]=1
			z.source[i]=z.logs
		return
	if !stone and i==1 and z.load[0]==0: return
	if !z.has(key):
		if z.get("retry"+key,0.0)>g.s.motion: return
		var job=choose(g,t,a,stone)
		if job.is_empty():
			z["retry"+key]=g.s.motion+1.5
			t.need="Perlu batu di dekat kemah" if stone else "Perlu pohon di dekat kemah"
			return
		z[key]=job
		z.source[i]=job.tree
		a.path.clear()
	var j=z[key]
	j.timeout+=dt
	if j.timeout>38 or !g.tile(j.tree) or !g.s.trees.any(func(v):return v[0]==j.tree):
		z.erase(key)
		z.source[i]=null
		a.path.clear()
		return
	if !swing(g,t,a,j,dt,stone): return
	z.erase(key)
	if stone:
		t.stone=maxi(0,t.stone-2)
	elif cut(g,t,j.tree):
		z.logs=j.spot
		z.wood_bonus=true
		g.log_event(t.title+" menebang pohon pertama")
	else: return
	z.load[i]=1

func supply(g,t,dt,busy,by_id):
	if !t.pop or (!t.fire and t.build.size()<4): return
	if !t.has("logging"):
		if g.s.motion<t.get("next_cut",0.0): return
		t.next_cut=g.s.motion+1.5
		var n=t.build.size()
		if t.stock[1]>=(20 if n<4 else max(42,n*4+t.pop)): return
		var worker=null
		for a in g.s.folk:
			if a.home!=t.id or a.age<16 or a.hp<=0 or busy.has(a.id) or a.get("mission","")!="": continue
			if a.job==2:
				worker=a
				break
			if worker==null and (n<4 or t.stock[1]<n*4): worker=a
		if worker==null: return
		var j=choose(g,t,worker)
		if j.is_empty(): return
		worker.path.clear()
		worker.workplace=null
		j.timber=true
		t.logging=j
	var job=t.logging
	var a=by_id.get(job.owner)
	if a==null or a.home!=t.id or a.hp<=0 or (a.get("mission","")!=""):
		t.erase("logging")
		return
	if busy.has(a.id):
		job.paused=true
		return
	if job.get("paused",false):
		a.path.clear()
		job.paused=false
	busy[a.id]=true
	job.timeout+=dt
	if job.timeout>52 or (!job.get("carrying",false) and !g.s.trees.any(func(v):return v[0]==job.tree)):
		t.erase("logging")
		a.path.clear()
		return
	if job.get("carrying",false):
		a.action="carry"
		a.stone_load=false
		if g.approach(a,g.store_point(t),dt):
			t.stock[1]=mini(420,t.stock[1]+(26 if t.build.size()<4 else 40+mini(32,t.pop)))
			t.erase("logging")
			t.next_cut=g.s.motion+1.5
			g.s.lumber_deliveries=g.s.get("lumber_deliveries",0)+1
		return
	if !g.tile(job.tree) or g.land.is_point_solid(g.cell(job.spot)):
		t.erase("logging")
		a.path.clear()
		return
	if swing(g,t,a,job,dt):
		if cut(g,t,job.tree): job.carrying=true
		else: t.erase("logging")

# Clear the actual building plot. The worker may need to walk around the lot.
func clear_plot(g,t,a,dt):
	var z=t.project
	if !z.has("queue"):
		z.queue=[]
		for v in g.s.trees:
			if v[1]==3: continue
			if v[0].distance_to(z.p-Vector2(0,24))<=61 or g.blocks_front(v[0],z.p):
				z.queue.append(v[0])
	if !z.has("clear"):
		while !z.queue.is_empty():
			var p=z.queue.pop_back()
			if !g.s.trees.any(func(v):return v[0]==p) or t.get("logging",{}).get("tree")==p: continue
			for offset in [Vector2(-15,7),Vector2(15,7),Vector2(0,12)]:
				var q=p+offset
				if g.land.is_point_solid(g.cell(q)) or g.land.get_point_path(g.cell(a.p),g.cell(q)).is_empty(): continue
				z["clear"]={"tree":p,"spot":q,"timeout":0.0,"time":0.0}
				a.path.clear()
				break
			if z.has("clear"): break
		if !z.has("clear"): return false
	var j=z["clear"]
	j.timeout+=dt
	if j.timeout>38 or !g.tile(j.tree):
		z.erase("clear")
		a.path.clear()
		return true
	if swing(g,t,a,j,dt):
		if cut(g,t,j.tree): t.stock[1]+=4
		z.erase("clear")
	return true
