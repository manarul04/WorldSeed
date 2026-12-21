extends RefCounted
const SIZE=Vector2i(150,100)
const JOB=["Petani","Nelayan","Penebang","Penambang","Pedagang","Prajurit","Pandai besi","Anak","Penyintas","Penenun","Penjahit","Pemburu"]
const NAMES=["Rana","Nara","Bima","Tara","Mira","Sena","Arga","Elin","Sari","Jati","Kira","Bayu","Ayu","Raka","Surya","Indra"]
const GOODS=["Pangan","Kayu","Besi"]
const LOT=[Vector2(0,-46),Vector2(-126,-56),Vector2(126,-56),Vector2(0,86),Vector2(-126,85),Vector2(126,85),Vector2(-65,-150),Vector2(65,-150),Vector2(-65,180),Vector2(65,180)]
var s={}
var rng=RandomNumberGenerator.new()
var land=AStarGrid2D.new()
var sea=AStarGrid2D.new()
var dirty=true
# Input ownership is transient. Only the resident ID persists in the save.
var controlled=0

func soul():
	for a in s.folk:
		if a.id==s.get("soul",0) and a.hp>0: return a
	return null

func incarnate(preferred):
	var a=soul()
	if a==null:
		var pairs=[]
		var singles=[[],[],[]]
		for b in s.folk:
			if b.hp<=0 or b.age<18 or b.age>50 or b.get("next_birth",0)>s.tick: continue
			if b.mate==0:
				singles[b.home].append(b)
				continue
			if b.id>b.mate: continue
			for d in s.folk:
				if d.id==b.mate and d.mate==b.id and d.home==b.home and d.hp>0 and d.age>=18 and d.age<=50 and d.next_birth<=s.tick:
					pairs.append([b,d])
		if pairs.is_empty():
			for group in singles:
				for b in group:
					for d in group:
						if b.id>=d.id or b.id in d.parents or d.id in b.parents: continue
						if b.parents.any(func(id):return id in d.parents): continue
						pairs.append([b,d])
						break
		if pairs.is_empty(): return null
		var local=pairs.filter(func(pair):return pair[0].home==preferred)
		var family=pick(local if local.size() else pairs)
		var b=family[0]
		var d=family[1]
		var t=s.towns[b.home]
		var place=null
		for center in [b.p,d.p,t.p]:
			for offset in [Vector2(16,8),Vector2(-16,8),Vector2(0,18),Vector2.ZERO]:
				var q=center+offset
				if Rect2(0,0,1800,1200).has_point(q) and !land.is_point_solid(cell(q)):
					place=q
					break
			if place!=null: break
		if place==null: return null
		if !b.mate:
			b.mate=d.id
			d.mate=b.id
			s.weddings+=1
			log_event(b.title+" menikah dengan "+d.title)
		b.next_birth=s.tick+8
		d.next_birth=s.tick+8
		a=born(t,0,[b.id,d.id])
		a.p=place
		s.soul=a.id
		arrive(a)
	controlled=a.id
	for town in s.towns:
		if town.get("logging",{}).get("owner")==a.id:
			if town.logging.get("carrying",false):
				town.stock[1]=mini(420,town.stock[1]+8)
			town.erase("logging")
	a.path.clear()
	a.walking=false
	a.erase("wave_lift")
	a.workplace=null
	a.wait=0.0
	a.action="confused" if a.has("arrival") else ""
	return a

var forestry=preload("res://forestry.gd").new()
var encounters=preload("res://encounters.gd").new()
func cell(p):
	return Vector2i(clampi(int(p.x/12),0,149),clampi(int(p.y/12),0,99))
const LAKE=5
const RIVER=6
const RACES=["Manusia","Elf","Dwarf","Orc","Peri"]
const RACE_MOD=[{"pace":1.0,"hp":1.0,"food":1.0,"longevity":1.0},{"pace":1.12,"hp":0.9,"food":1.0,"longevity":1.5},{"pace":0.9,"hp":1.3,"food":1.15,"longevity":1.35},{"pace":1.06,"hp":1.25,"food":1.25,"longevity":0.95},{"pace":1.35,"hp":0.65,"food":0.7,"longevity":2.2}]
# art 12 domba, 13 rusa, 16 kelinci, 17 sapi, 18 babi hutan, 19 serigala, 20 beruang, 21 ikan, 22 katak, 23 buaya, 24 ubur-ubur
const SPECIES={
12:{"name":"Domba","habitat":"land","diet":"herbivore","pace":23,"lifespan":12,"food":6},
13:{"name":"Rusa","habitat":"land","diet":"herbivore","pace":32,"lifespan":16,"food":12},
16:{"name":"Kelinci","habitat":"land","diet":"herbivore","pace":30,"lifespan":7,"food":4},
17:{"name":"Sapi","habitat":"land","diet":"herbivore","pace":20,"lifespan":18,"food":16},
18:{"name":"Babi hutan","habitat":"land","diet":"omnivore","pace":28,"lifespan":12,"food":14},
19:{"name":"Serigala","habitat":"land","diet":"predator","pace":38,"lifespan":14,"food":0},
20:{"name":"Beruang","habitat":"land","diet":"omnivore","pace":27,"lifespan":22,"food":0},
21:{"name":"Ikan","habitat":"water","diet":"prey","pace":24,"lifespan":6,"food":5},
22:{"name":"Katak","habitat":"shore","diet":"prey","pace":18,"lifespan":8,"food":3},
23:{"name":"Buaya","habitat":"shore","diet":"predator","pace":26,"lifespan":28,"food":0},
24:{"name":"Ubur-ubur","habitat":"water","diet":"predator","pace":13,"lifespan":4,"food":0}}
func prey_art(art):
	match art:
		16,17,21,22: return [16,17,21,22]
		18: return [16,22,21]
		19: return [16,13,12]
		20: return [16,13,21,22]
		23: return [22,21,13]
		24: return [21,22]
		_: return []
func species(art):
	return SPECIES.get(art,SPECIES[12])
func tile(p):
	var raw=terrain(p)
	return 0 if raw in [LAKE,RIVER] else raw
func terrain(p):
	var c=cell(p)
	return s.tiles[c.y*150+c.x]
func set_tile(c,v):
	if Rect2i(Vector2i.ZERO,SIZE).has_point(c):
		s.tiles[c.y*150+c.x]=v
func rebuild():
	for grid in [land,sea]:
		grid.region=Rect2i(Vector2i.ZERO,SIZE)
		grid.cell_size=Vector2(12,12)
		grid.offset=Vector2(6,6)
		grid.update()
	for y in 100:
		for x in 150:
			var c=Vector2i(x,y)
			land.set_point_solid(c,s.tiles[y*150+x] in [0,LAKE,RIVER])
			sea.set_point_solid(c,s.tiles[y*150+x]!=0)
	for t in s.towns:
		for i in t.build.size(): obstacle(t,i)
		if t.fire: fire_boundary(t,true)
	dirty=true
func fire_boundary(t,enabled):
	var center=t.p+Vector2(0,10)
	for x in range(-2,3):
		for y in range(-2,3):
			var c=cell(center)+Vector2i(x,y)
			var point=Vector2(c)*12+Vector2(6,6)
			if point.distance_to(center)<18: land.set_point_solid(c,enabled or !tile(point))
	if !enabled: return
	for a in s.folk+s.animals+s.cargo:
		if a.get("art",0)==11: continue
		if a.p.distance_to(center)<24 and land.is_point_solid(cell(a.p)):
			a.p=center+Vector2(-27 if a.p.x<center.x else 27,0)
		if a.path.size() and Array(a.path).any(func(pt):return pt.distance_to(center)<18):
			var end=a.path[-1]
			a.path.clear()
			route(a,end)
func obstacle(t,i):
	var base=cell(t.p+lot(t,i))
	var kind=t.build[i]
	var radius=1 if kind==9 else (5 if kind==7 else 3)
	for x in range(-radius,radius+1):
		for y in range(-6 if kind==7 else -4,0):
			var c=base+Vector2i(x,y)
			if Rect2i(Vector2i.ZERO,SIZE).has_point(c): land.set_point_solid(c)
	for a in s.folk+s.animals+s.cargo:
		if a.get("art",0)==11: continue
		var final=a.path[-1] if a.path.size() else a.p
		if land.is_point_solid(cell(a.p)): a.p=t.p+lot(t,i)+Vector2(0,10)
		if a.path.size() and Array(a.path).any(func(pt):return land.is_point_solid(cell(pt))):
			a.path.clear()
			route(a,final)
func log_event(msg):
	s.news.push_front("T%d  %s"%[1+int(s.tick/4),msg])
	s.news.resize(mini(s.news.size(),60))
func pick(a):
	return a[rng.randi()%a.size()]
const MODES=["Dunia kosong","Awal kehidupan","Desa berkembang","Dunia matang"]
const QUALITY=["Lusuh","Sederhana","Biasa","Berkualitas","Mewah"]
const PLAN=[4,5,8,9,6,5,5,8,7,5]
func new_world(number,mode=1):
	controlled=0
	rng.seed=number
	s={"world":number,"tiles":PackedByteArray(),"towns":[],"folk":[],"trees":[],"animals":[],"cargo":[],"fires":[],"news":[],"tick":0,"next":0,"births":0,"deaths":0,"deals":0,"wars":0,"weddings":0,"boats":0,"revolts":0,"relations":[42,62,8]}
	s.mode=mode
	s.sold=0
	var noise=FastNoiseLite.new()
	noise.seed=number
	noise.frequency=0.055
	var centers=[Vector2(505,465),Vector2(1270,443),Vector2(917,862)]
	for y in 100:
		for x in 150:
			var pos=Vector2(x*12+6,y*12+6)
			var n=noise.get_noise_2d(x,y)
			var d=((pos-Vector2(900,600))/Vector2(818,515)).length()+n*0.24
			for center in centers:
				d=min(d,pos.distance_to(center)/302.0)
			s.tiles.append(0 if d>1 else (1 if d>0.93 else (3 if n>0.24 else (4 if n< -0.36 else 2))))
	rebuild()
	for i in 3:
		var p=centers[i]
		var t={"id":i,"title":["Aruna","Selat","Rimba"][i],"p":p,"stock":[80,16,8],"cash":110,"tax":0.16,"mood":78,"build":[4,5,8,9],"king":0,"port":p,"price":[3,3,4],"war":0,"arms":0,"pop":0,"bonus":0}
		init_town(t)
		if mode<2:
			t.stock=[0,0,0]
			t.cash=0
			t.tax=0.0
			t.build=[]
		else:
			t.stock[i]+=85
			if mode==3: t.build=PLAN.duplicate()
		t.lots=[]
		for j in t.build.size():
			var offset=LOT[j]
			var style=(s.world+t.id)%3
			if style==1: offset=Vector2(-offset.x*1.13,offset.y*1.08)
			if style==2: offset.x+=round(offset.y*0.22)
			offset.x*=1 if (s.world+t.id)%2 else -1
			t.lots.append(offset)
		s.towns.append(t)
		dock(t)
		for j in [0,6+i,18,32][mode]:
			var person=born(t,rng.randi_range(18,32),[],8 if mode<2 else j%7)
			person.look=(j+i)%4
			if mode==1: arrive(person)
			if mode==1: person.p=t.p+Vector2((j%4-1.5)*45,(-16 if j<4 else 36)+i*2)
			if mode>=2:
				person.money=6
				if mode==3:
					person.quality=2+j%3
					person.wear=30
		if mode>=2: t.king=s.next
	for t in s.towns:
		for i in t.build.size(): obstacle(t,i)
	for j in 720:
		var p=random_point()
		if tile(p)<2 or !open_ground(p) or mode!=0 and p.distance_to(nearest(p).p)<214: continue
		s.trees.append([p,3 if j%9==0 else (1 if tile(p)==3 else (2 if tile(p)==4 else 0))])
	if mode==1:
		for town in s.towns:
			for offset in [Vector2(-130,10),Vector2(-91,-38),Vector2(108,14),Vector2(119,62),Vector2(90,-40),Vector2(-104,70),Vector2(0,-85),Vector2(-48,88)]:
				s.trees.append([town.p+offset,3 if offset.y in [14.0,-38.0] else (town.id+int(abs(offset.x)))%3])
	log_event(MODES[mode]+"  /  "+str(s.folk.size())+" warga")
func random_point():
	return Vector2(rng.randf_range(40,1760),rng.randf_range(40,1160))
func nearest(p):
	var best=s.towns[0]
	for t in s.towns:
		if t.p.distance_squared_to(p)<best.p.distance_squared_to(p): best=t
	return best
func dock(t):
	var dist=INF
	t.port=t.p
	for y in 100:
		for x in 150:
			var p=Vector2(x*12+6,y*12+6)
			if s.tiles[y*150+x]==0 and p.distance_to(t.p)<dist:
				dist=p.distance_to(t.p)
				t.port=p
func born(t,age,parents=[],job=7):
	s.next+=1
	var p=t.p+Vector2(rng.randf_range(-60,60),rng.randf_range(-10,24))
	if land.is_point_solid(cell(p)): p=t.p
	var a={"id":s.next,"title":pick(NAMES)+" "+["Wana","Aru","Loka","Banyu","Langit","Sora","Senja","Daun"][s.next%8],"p":p,"path":PackedVector2Array(),"age":age,"job":job,"home":t.id,"hp":100,"money":0,"mate":0,"parents":parents,"friend":0,"rival":0,"face":0,"steps":0,"wait":0}
	init_person(a)
	a.race=0
	a.hp=maxi(1,roundi(100*RACE_MOD[0].hp))
	if parents.size():
		var family=s.folk.filter(func(v):return parents.has(v.id))
		if family.size():
			a.look=pick(family).look
			a.tone=pick(family).tone
			a.body=pick(family).body
			a.race=pick(family).get("race",0)
			a.hp=maxi(1,roundi(100*RACE_MOD[a.race].hp))
	s.folk.append(a)
	t.pop+=1
	if age==0:
		s.births+=1
		log_event(a.title+" lahir di "+t.title)
	return a
func arrive(a):
	a.arrival=0.0
	a.dir=Vector2.DOWN
	a.steps=0.0
	if a.id>0: a.action="confused"
func route(a,p,water=false):
	var grid=sea if water else land
	if grid.is_point_solid(cell(p)) or grid.is_point_solid(cell(a.p)): return
	var path=grid.get_point_path(cell(a.p),cell(p))
	if path.size()>1: a.path=path.slice(1)
func route_animal(a,p):
	var sp=species(a.art)
	if sp.habitat=="water":
		route(a,p,true)
	elif sp.habitat=="shore":
		var here_water=tile(a.p)==0
		var there_water=tile(p)==0
		if here_water and there_water: route(a,p,true)
		elif here_water!=there_water:
			# Walk to the nearest bank on the current side, then cross by sea.
			var bank=a.p
			for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
				var q=a.p
				for i in 24:
					q+=dir*12
					if !Rect2(0,0,1800,1200).has_point(q): break
					if here_water and tile(q)>0: bank=q; break
					if !here_water and tile(q)==0: bank=q; break
				if bank!=a.p: break
			if here_water:
				a.path.clear()
				route(a,bank,true)
				if bank!=a.p: a.path.append(p)
			else:
				a.path.clear()
				route(a,bank,false)
				var save=a.p
				a.p=bank
				var tmp={"p":bank,"path":PackedVector2Array()}
				route(tmp,p,true)
				a.path.append_array(tmp.path)
				a.p=save
		else: route(a,p,false)
	else: route(a,p,false)
func move(a,delta):
	var dist=delta
	while dist>0.001 and a.path.size():
		var d=a.path[0]-a.p
		if d.length()>0.001:
			a.p=a.p.move_toward(a.path[0],dist)
			a.dir=d.normalized()
			if a.has("id"): a.steps=a.get("steps",0.0)+min(dist,d.length())
			if a.has("face"):
				a.face=(1 if d.x>0 else 3) if abs(d.x)>abs(d.y) else (0 if d.y>0 else 2)

		dist-=d.length()
		if a.p.distance_to(a.path[0])<0.001: a.path.remove_at(0)
const POSTS=[Vector2(-30,-20),Vector2(30,-20),Vector2(30,20),Vector2(-30,20)]
const TASKS=["Mematok zona","Membersihkan","Angkut bahan","Susun batu","Susun kayu","Menyalakan"]
func reset_site(t):
	t.site={"step":0,"work":0.0,"load":[0,0,0],"crew":[0,0,0],"source":[null,null,null]}
func approach(a,q,dt):
	if a.p.distance_to(q)<=7:
		a.path.clear()
		return true
	if a.path.is_empty():
		route(a,q)
		if a.path.is_empty() and cell(a.p)==cell(q): a.path.append(q)
	move(a,dt*pace(a))
	return false
func site_work(t,dt,busy):
	var z=t.site
	var center=t.p+Vector2(0,10)
	var adults=s.folk.filter(func(a):return a.home==t.id and a.age>=16 and a.hp>0)
	if adults.is_empty(): return
	for i in (3 if z.step==5 else 1):
		if z.step==5 and z.load[i]==2: continue
		var available=adults.filter(func(v):return !busy.has(v.id))
		if available.is_empty(): break
		var a=available[0]
		busy[a.id]=true
		for slot in 3:
			if slot!=i and z.crew[slot]==a.id: z.crew[slot]=0
		if z.crew[i]!=a.id:
			z.crew[i]=a.id
			a.path.clear()
		if z.step==5:
			var stone=i==2
			if z.load[i]==0:
				forestry.site_load(self,t,a,i,dt)
				continue
			a.action="carry"
			a.stone_load=stone
			if approach(a,center+Vector2([-20,-20,20][i],i*5),dt):
				z.load[i]=2
				if !stone and z.get("wood_bonus",false):
					t.stock[1]+=8
					z.wood_bonus=false
				if z.load.count(2)==3:
					z.step=6
					z.crew=[0,0,0]
			continue
		var q=center+(POSTS[z.step] if z.step<4 else Vector2(-24,-9))
		if !approach(a,q,dt): continue
		a.face=0
		a.action="dig" if z.step==4 else "hammer"
		z.work+=dt
		if z.work<[0.45,0.45,0.45,0.45,2.0,0,1.6,1.2,1.0][z.step]: continue
		z.work=0.0
		z.step+=1
		if z.step==4: log_event(t.title+" menandai zona kemah")
		if z.step==9:
			t.fire=true
			fire_boundary(t,true)
			log_event(t.title+" menyalakan api pertama")
func advance(dt):
	s.motion=s.get("motion",0.0)+dt
	var busy={}
	var by_id={}
	forestry.update(self,dt)
	for person in s.folk:
		by_id[person.id]=person
		if person.id==controlled: busy[person.id]=true
		person.action=""
		person.erase("chop_elapsed")
		person.stone_load=false
		if person.has("arrival"):
			person.arrival+=dt
			if person.arrival<2.35+(person.id%4)*0.17:
				busy[person.id]=true
				person.action="confused"
				person.face=[0,1,3,0][mini(3,int(person.arrival*1.65))]
			else: person.erase("arrival")
	for town in s.towns:
		if town.pop and !town.fire and town.build.size()<4: site_work(town,dt,busy)
		construction(town,dt,busy)
	for town in s.towns: forestry.supply(self,town,dt,busy,by_id)
	encounters.advance(self,dt,busy,by_id)
	for a in s.folk:
		if busy.has(a.id): continue
		if a.path.is_empty():
			a.wait-=dt
			if a.wait<=0:
				var t=s.towns[a.home]
				var dest=t.p+Vector2(rng.randf_range(-160,160),rng.randf_range(-112,119))
				if t.build.size()<4:
					dest=t.p+Vector2(rng.randf_range(-96,96),rng.randf_range(-64,64))
					if (a.id+s.tick)%4==0: dest=t.p+Vector2(-75,18)
					if (a.id+s.tick)%4==1: dest=t.p+Vector2(108,18)
				elif rng.randf()<0.54 and a.job not in [2,7]:
					var i=[2,3,0,3,4,0,5,3,0,2,4,1][a.job]%t.build.size()
					if a.job==0: i=t.build.find(8) if t.build.has(8) else 0
					dest=t.p+lot(t,i)+Vector2(a.id%5*9-18,14)
					if a.job==1:
						for side in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
							var bank=t.port+side*12
							if tile(bank) and !land.is_point_solid(cell(bank)):
								dest=bank
								break
					if a.job in [3,11]:
						var best=330.0
						for node in s.trees:
							var d=node[0].distance_to(t.p)
							if (node[1]==3)==(a.job==3) and d<best and !land.is_point_solid(cell(node[0])):
								best=d
								dest=node[0]+Vector2(0,12)
					a.workplace=dest
				else: a.workplace=null
				route(a,dest)
				a.wait=rng.randf_range(0.8,2.1)
			elif a.get("workplace")!=null and a.p.distance_to(a.workplace)<12 and a.age>=16:
				a.action=["hoe","fish","","pick","trade","guard","forge","","","weave","sew","bow"][a.job]
				a.face=1
				if a.job==1:
					a.action=""
					for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
						var water=Vector2(cell(a.p))*12+Vector2(6,6)+dir*12
						if tile(water) or !Rect2(0,0,1800,1200).has_point(water): continue
						if !tile(water+dir*12) and Rect2(0,0,1800,1200).has_point(water+dir*12): water+=dir*12
						a.bob=water
						a.face=3 if dir.x<0 else 1
						a.action="fish"
						break
		else: move(a,dt*pace(a))
	for a in s.animals:
		if a.has("arrival"):
			a.arrival+=dt
			if a.arrival<0.84: continue
			a.erase("arrival")
		if a.path.is_empty():
			a.rest=a.get("rest",0.0)-dt
			if a.rest>0: continue
			var sp=species(a.art)
			if sp.diet=="predator" or sp.diet=="omnivore":
				var best=null
				var best_d=330.0
				for prey in s.animals:
					if prey.art==a.art or !prey_art(a.art).has(prey.art): continue
					var habitat_ok=true
					if sp.habitat=="water" and tile(prey.p)>0: habitat_ok=false
					if sp.habitat=="land" and tile(prey.p)==0: habitat_ok=false
					if !habitat_ok: continue
					var d=a.p.distance_to(prey.p)
					if d<best_d: best_d=d; best=prey
				if best:
					a.hunting=true
					route_animal(a,best.p)
					if a.p.distance_to(best.p)<26:
						s.animals.erase(best)
						if best.art in [12,13,17,18]: s.towns[nearest(best.p).id].stock[0]+=5
			if a.path.is_empty():
				var dest=a.p+Vector2(rng.randf_range(-90,90),rng.randf_range(-90,90))
				if sp.habitat=="water":
					if tile(dest)>0:
						var found=false
						for dir in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
							dest=a.p+dir*70
							if tile(dest)==0: found=true; break
						if !found: dest=a.p
				elif sp.habitat=="land" and tile(dest)==0: dest=a.p+Vector2(24,0) if tile(a.p+Vector2(24,0))>0 else a.p
				route_animal(a,dest)
			a.rest=rng.randf_range(0.8,2.4) if a.path.size() else 0.24
		else: move(a,dt*pace(a))
	for a in s.cargo.duplicate():
		move(a,dt*115)
		if a.path.is_empty():
			var dest=s.towns[a.to]
			dest.stock[a.item]+=a.qty
			s.deals+=1
			if a.art==11: s.boats+=1
			s.cargo.erase(a)
func trade(t,b):
	var best=-1
	var gap=7
	for k in 3:
		var diff=t.stock[k]-b.stock[k]
		if diff>gap and t.stock[k]>[45,15,8][k]:
			best=k
			gap=diff
	if best<0: return
	var price=b.price[best]
	var qty=mini(16,mini(int(gap/2),int(b.cash/price)))
	if qty<1: return
	var boat=t.build.size()>=6 and b.build.size()>=6 and rng.randf()<0.55
	var a={"p":t.port if boat else t.p,"path":PackedVector2Array(),"to":b.id,"item":best,"qty":qty,"art":11 if boat else 14}
	route(a,b.port if boat else b.p,boat)
	if a.path.is_empty(): return
	b.cash-=qty*price
	t.cash+=qty*price
	t.stock[best]-=qty
	s.cargo.append(a)
	log_event("%s > %s  %d %s"%[t.title,b.title,qty,GOODS[best]])
func politics(groups):
	for i in 3:
		var j=(i+1)%3
		var a=s.towns[i]
		var b=s.towns[j]
		if !a.pop or !b.pop or !a.king or !b.king: continue
		s.relations[i]=clampi(s.relations[i]+rng.randi_range(-9,9),-80,90)
		if a.war>0:
			a.war-=1
			if a.war==0:
				s.relations[i]=25
				log_event("Damai: "+a.title+" & "+b.title)
		elif s.relations[i]< -30 and (mini(a.pop,b.pop)>=14 or s.relations[i]< -53):
			a.war=16
			if s.has("allies"): s.allies[i]=false
			s.wars+=1
			log_event("Perang: "+a.title+" vs "+b.title)
		elif (s.tick%3==0 or s.relations[i]>=55) and groups[i].any(func(v):return v.job==4) and groups[j].any(func(v):return v.job==4):
			trade(a,b)
			trade(b,a)
func season():
	if s.tick%4==3: wildlife_year()
	s.tick+=1
	var groups=[[],[],[]]
	if s.trees.size()<400:
		for m in 5:
			var spot=random_point()
			if tile(spot)>1 and spot.distance_to(nearest(spot).p)>210 and open_ground(spot): s.trees.append([spot,rng.randi()%3])
	var alive={}
	for a in s.folk:
		groups[a.home].append(a)
		alive[a.id]=a
	for t in s.towns:
		var g=groups[t.id]
		t.pop=g.size()
		if g.is_empty(): continue
		if t.build.size()<4:
			survive(t,g)
			early_family(t,g)
			continue
		var had_king=alive.has(t.king)
		if t.mood<20 and had_king:
			s.revolts+=1
			t.tax=0.1
			t.mood=55
			t.king=0
			log_event("Pemberontakan di "+t.title+" — takhta kosong")
			had_king=false
		if !had_king and kingdom_ready(t,g):
			var chosen=elect_king(t,g)
			if chosen:
				log_event(chosen.title+" dinobatkan memimpin "+t.title)
				var tal=chosen.get("talent",0)
				if tal==1: log_event(chosen.title+" sang Ksatria kini memimpin "+t.title)
				elif tal==2: log_event(chosen.title+" sang Penyihir kini memimpin "+t.title)
		if t.stock[0]<t.pop:
			for animal in s.animals:
				if tile(animal.p)>0 and species(animal.art).diet in ["herbivore","omnivore"] and animal.p.distance_to(t.p)<330:
					t.stock[0]+=species(animal.art).food
					s.animals.erase(animal)
					log_event("Perburuan di "+t.title)
					break
		var singles=[]
		var soldiers=0
		var shortage=t.stock[0]<g.size()*2
		var needed=ceili(g.size()/5.0) if t.stock[0]<g.size()*4 else 1
		var farmers=g.filter(func(v):return v.job==0).size()
		if farmers<needed:
			for adult in g:
				if adult.age<16 or adult.job==0 or adult.id==controlled: continue
				adult.job=0
				farmers+=1
				if farmers>=needed: break
		t.stock[0]=int(t.stock[0]*0.955)
		t.stock[1]=maxi(0,t.stock[1]-int(t.pop/24))
		t.stock[2]=maxi(0,t.stock[2]-int(t.pop/15))
		var ore=0
		for tree in s.trees:
			if tree[0].distance_to(t.p)<440:
				if tree[1]==3: ore+=1
		for a in g:
			if s.tick%4==0: a.age+=1
			if a.job==8: a.job=[0,2,3,1,4,9,10,11][a.id%8]
			if a.id!=controlled and a.job==0 and t.stock[0]>g.size()*5 and rng.randf()<0.08: a.job=rng.randi_range(1,6)
			if a.age>=16 and (a.job==7 or a.id!=controlled and shortage and a.id%3==0 and a.job in [1,5,6,11]): a.job=0 if shortage else rng.randi_range(0,6)
			if a.friend and alive.has(a.friend) and alive[a.friend].money==0 and a.money>6:
				a.money-=2
				alive[a.friend].money+=2
			if a.age>=16 and a.job!=7:
				var wage=mini(t.cash,2 if t.cash<20 else 3)
				t.cash-=wage
				a.money+=wage
				var tax=mini(a.money,roundi(wage*t.tax)+int(a.money*t.tax*0.2))
				a.money-=tax
				t.cash+=tax
				if a.get("talent",0)==2 and a.job!=5:
					# A mage who is not on campaign still turns the town's stores a little.
					t.cash+=1
				match a.job:
					0: t.stock[0]+=(9 if s.tick%4!=0 else 4)+(2 if t.id==0 or t.bonus>0 else 0)
					1: t.stock[0]+=3 if tile(t.port)==0 else 1
					3:
						if ore>0 and t.stock[2]<t.pop*2+20: t.stock[2]+=2 if t.id==2 else 1
					4: t.cash+=1 if t.build.size()>4 else 0
					5: soldiers+=2 if a.gear==5 else 1
					11: hunt(t)
					6:
						if t.stock[2]>10 or t.war>0 and t.stock[2]>1:
							t.stock[2]-=1
							t.arms=mini(t.arms+1,50)
			var race_mod=RACE_MOD[a.get("race",0)]
			var food_need=race_mod.food
			if t.stock[0]>0:
				t.stock[0]-=1
				if a.money>0:
					var cost=mini(t.price[0],a.money)
					a.money-=cost
					t.cash+=cost
				a.hp=mini(roundi(100*race_mod.hp),a.hp+4)
			else: a.hp-=int(18*food_need)
			var max_age=int(91*race_mod.longevity)
			if (a.age>62*race_mod.longevity and rng.randf()<0.032) or a.age>=max_age: a.hp=0
			if !alive.has(a.mate): a.mate=0
			if a.age>=18 and a.age<=53 and !a.mate: singles.append(a)
			if a.mate>a.id and a.age<=45 and alive[a.mate].age<=50 and t.pop<8*t.build.size() and t.stock[0]>t.pop and s.tick>=a.next_birth and rng.randf()<(0.19 if t.pop<20 else 0.085):
				a.next_birth=s.tick+8
				alive[a.mate].next_birth=s.tick+8
				born(t,0,[a.id,a.mate])
		for profession in [0,2,3,4,9,10]:
			if g.size()>=6 and !g.any(func(v):return v.job==profession):
				for v in g:
					if v.job==0 and g.filter(func(person):return person.job==0).size()<=needed: continue
					if v.id!=controlled and v.age>=16 and g.filter(func(person):return person.job==v.job).size()>1:
						v.job=profession
						break
		tailoring(t,g)
		if singles.size()>1:
			var a=pick(singles)
			singles.erase(a)
			var b=pick(singles)
			if a!=b and !a.parents.has(b.id) and !b.parents.has(a.id) and (a.parents.is_empty() or !b.parents.has(a.parents[0]) and !b.parents.has(a.parents[1])):
				a.mate=b.id
				b.mate=a.id
				s.weddings+=1
				log_event(a.title+" menikah dengan "+b.title)
		t.bonus=maxi(0,t.bonus-1)
		t.mood=clampi(t.mood+(-9 if shortage else 2)-(5 if t.tax>0.3 else 0),0,100)
		t.arms=clampi(military_of(g)+t.arms/4,0,60)
		for k in 3:
			t.stock[k]=mini(t.stock[k],420)
			t.price[k]=clampi(int((g.size()+8)*5.0/(t.stock[k]+4)),1,12)
		var n=t.build.size()
		# One project at a time, with a season gap after each completion: slow pace.
		if !t.get("project",{}).size() and s.tick>=t.get("next_build",0) and (n<10 or (n<20 and t.pop>=n*6)) and t.stock[1]>=n*4 and t.stock[2]>=n:
			plan_site(t,PLAN[n] if n<10 else (8 if n%3==0 else 5),n*4,n)
			t.next_build=s.tick+6
	politics(groups)
	encounters.season(self,groups)
	for a in s.folk.duplicate():
		if a.hp<=0:
			var heir=alive.get(a.mate)
			if heir==null or heir.hp<=0:
				heir=null
				for kid in s.folk:
					if kid.hp>0 and kid.parents.has(a.id):
						heir=kid
						break
			if heir!=null:
				heir.money+=a.money
				if heir.mate==a.id: heir.mate=0
			else: s.towns[a.home].cash+=a.money
			log_event(a.title+" wafat pada usia "+str(a.age))
			s.folk.erase(a)
			if a.id==s.get("soul",0):
				s.erase("soul")
				controlled=0
			s.deaths+=1
			s.towns[a.home].pop-=1
	if s.tick%4==0:
		for source in s.towns:
			var dest=s.towns[(source.id+1)%3]
			if source.war or source.pop<18 or dest.pop>=dest.build.size()*8-2: continue
			if source.mood>38 and source.pop<dest.pop+24: continue
			for person in s.folk:
				if person.id==controlled or person.get("mission","")!="" or person.home!=source.id or person.mate or person.age<18 or person.age>45 or source.king==person.id: continue
				if land.get_point_path(cell(person.p),cell(dest.p)).is_empty(): continue
				person.home=dest.id
				route(person,dest.p)
				source.pop-=1
				dest.pop+=1
				log_event(person.title+" pindah ke "+dest.title)
				break
	for fire in s.fires.duplicate():
		fire.life-=1
		if fire.life<=0: s.fires.erase(fire)

func wildlife_year():
	var paired={}
	for a in s.animals.duplicate():
		a.age+=1
		if a.age>=species(a.art).lifespan: a.hp-=25
		if a.hp<=0: s.animals.erase(a)
	for a in s.animals.duplicate():
		if s.animals.size()>=45: break
		if a.age<2 or a.hp<100 or paired.has(a.id): continue
		for b in s.animals:
			if b.id==a.id or paired.has(b.id) or b.art!=a.art or b.age<2 or b.hp<100: continue
			if a.p.distance_to(b.p)>220: continue
			if species(a.art).habitat=="water" and tile(a.p)>0: continue
			if species(a.art).habitat=="land" and tile(a.p)==0: continue
			if species(a.art).habitat=="land" and land.get_point_path(cell(a.p),cell(b.p)).is_empty(): continue
			if species(a.art).habitat=="water" and sea.get_point_path(cell(a.p),cell(b.p)).is_empty(): continue
			paired[a.id]=true
			paired[b.id]=true
			add_animal(a.p,a.art,0)
			break

func power(tool,p,radius=36,finish=true):
	var t=nearest(p)
	if tool in [7,8] and !s.towns[(t.id+1)%3].king:
		log_event("Belum ada kerajaan tetangga")
		return
	if tool in [7,8,9] and !t.king:
		log_event("Belum ada pemerintahan di "+t.title)
		return
	match tool:
		1: 
			if !land.is_point_solid(cell(p)):
				if !t.pop and !t.build.size() and !t.fire and t.site.step==0:
					if s.get("ocean",false):
						t.p=p
						dock(t)
					var center=p
					for i in 24:
						if s.get("ocean",false): break
						if PLAN.size()==LOT.filter(func(offset):return tile(center+offset)>0).size() and tile(center) and center.x>205 and center.x<1595 and center.y>205 and center.y<995 and s.towns.all(func(v):return v==t or v.p.distance_to(center)>410):
							t.p=center
							dock(t)
							break
						center=center.move_toward(t.p,24)
				var a=born(t,rng.randi_range(18,34),[],8)
				a.p=p
				arrive(a)
		2,3,12,13,14:
			var reach=ceili(radius/12.0)
			for y in range(-reach,reach+1):
				for x in range(-reach,reach+1):
					var c=cell(p)+Vector2i(x,y)
					var q=Vector2(c)*12+Vector2(6,6)
					if q.distance_to(p)>radius or !Rect2i(Vector2i.ZERO,SIZE).has_point(c): continue
					var near=nearest(q)
					if tool in [3,13,14] and ((near.pop and q.distance_to(near.p)<53) or (s.folk+s.animals).any(func(a):return cell(a.p)==c)): continue
					var keep=false
					for h in near.build.size():
						if q.distance_to(near.p+lot(near,h))<44: keep=true
					if tool in [3,13,14] and s.towns.any(func(v):return v.get("project",{}).size() and v.project.p.distance_to(q)<85): keep=true
					if keep: continue
					if tool in [3,13,14]:
						var blocked=false
						for yy in range(c.y-1,c.y+2):
							for xx in range(c.x-1,c.x+2):
								var raw=s.tiles[yy*150+xx] if xx>=0 and xx<150 and yy>=0 and yy<100 else 0
								if raw==(0 if tool==13 else LAKE): blocked=true
								if tool==14 and raw==0: blocked=true
						if blocked: continue
					if tool==2 and !tile(q) and (!near.pop or q.distance_to(near.p)>75):
						var roll=posmod(hash(Vector3i(c.x,c.y,s.world)),100)
						if roll<6 and open_ground(q): s.trees.append([q,3 if roll==0 else roll%3])
					set_tile(c,{2:2,3:0,12:1,13:LAKE,14:RIVER}[tool])
			if !finish: return
			rebuild()
			for v in s.towns: dock(v)
			for tree in s.trees.duplicate():
				if tile(tree[0])==0: s.trees.erase(tree)
			for a in s.folk:
				a.path.clear()
				if !tile(a.p): a.p=nearest(a.p).p
			for a in s.animals:
				a.path.clear()
				var sp=species(a.art)
				if sp.habitat=="water" and tile(a.p)>0: a.p=nearest(a.p).port
				elif sp.habitat=="land" and tile(a.p)==0: a.p=nearest(a.p).p
			for a in s.cargo.duplicate():
				var b=s.towns[a.to]
				a.path.clear()
				route(a,b.port if a.art==11 else b.p,a.art==11)
				if a.path.is_empty():
					s.cargo.erase(a)
					log_event("Muatan hilang setelah medan berubah")
		4:
			if tile(p): s.trees.append([p,0])
		5:
			t.stock[0]+=65
			t.bonus=12
			t.mood=100
			log_event("Panen diberkahi di "+t.title)
		6:
			s.fires.append({"p":p,"life":4})
			for a in s.folk:
				if a.p.distance_to(p)<72: a.hp-=80
			for tree in s.trees.duplicate():
				if tree[0].distance_to(p)<78: s.trees.erase(tree)
			if t.p.distance_to(p)<200:
				t.stock[0]=int(t.stock[0]/2)
				if t.build.size()>4:
					if t.get("project",{}).size():
						t.stock[1]+=t.project.wood
						t.stock[2]+=t.project.other
						t.project={}
					t.build.pop_back()
					t.lots.pop_back()
					rebuild()
			log_event("Meteor dekat "+t.title)
		7:
			s.relations[t.id]=-65
			if s.has("next_raid"): s.next_raid[t.id]=s.tick
		8:
			t.war=0
			s.relations[t.id]=80
			log_event("Usul aliansi "+t.title+" & "+s.towns[(t.id+1)%3].title)
			if s.has("next_visit"): s.next_visit[t.id]=s.tick
		9: t.tax=0.4 if t.tax<0.3 else 0.12
func save(path):
	s.random_state=rng.state
	var f=FileAccess.open(path,FileAccess.WRITE)
	if !f: return false
	f.store_var(s)
	f.close()
	return true
func restore(path):
	var f=FileAccess.open(path,FileAccess.READ)
	if !f: return false
	var data=f.get_var()
	if !(data is Dictionary) or !data.has("random_state"): return false
	s=data
	controlled=0
	if !s.has("mode"):
		s.mode=2
		s.sold=0
		for t in s.towns: init_town(t)
		for a in s.folk: init_person(a)
	for t in s.towns:
		if !t.has("site"): reset_site(t)
		if !t.has("lots"): t.lots=LOT.slice(0,t.build.size())
	for a in s.folk:
		a.erase("walking")
		a.erase("wave_lift")
		if !a.has("trait"): a.trait=(a.id+s.world)%4
		if !a.has("talent"): a.talent=roll_talent(a)
		if !a.has("race"): a.race=0
		if !a.has("hp") or a.hp<=0: a.hp=roundi(100*RACE_MOD[a.race].hp)
	for a in s.animals:
		if !a.has("id"): animal_info(a,1)
		if !a.has("title"): a.title=species(a.art).name
		if !a.has("diet"): a.diet=species(a.art).diet
	rng.state=s.random_state
	rebuild()
	return true
func init_person(a):
	a.trait=(a.id+s.world)%4
	a.talent=roll_talent(a)
	if !a.has("race"): a.race=0
	a.next_birth=0
	a.look=a.id%4
	a.tone=(a.id*7+s.world)%6
	a.body=(a.id*3+s.world)%4
	a.quality=1
	a.wear=24
	a.gear=-1
func init_town(t):
	t.water=0
	t.stone=0
	t.fiber=0
	t.cloth=0
	t.garments=[]
	t.fire=false
	reset_site(t)
func kingdom_ready(t,g):
	# Slow path to independence: a real village first, then a crown.
	return t.build.size()>=6 and t.build.has(6) and t.build.has(7) and g.size()>=16 and t.mood>=45 and t.stock[0]>t.pop
func elect_king(t,g):
	var best=null
	var score=-1
	for v in g:
		if v.age<18 or v.hp<=0: continue
		var sc=v.money*2+v.age+v.get("talent",0)*12+(8 if v.get("race",0)==3 else 0)
		if v.job==5: sc+=10
		if sc>score: score=sc; best=v
	if best: t.king=best.id
	return best
func stage(t):
	if !t.pop: return "Kosong"
	if t.build.is_empty(): return "Api unggun" if t.fire else TASKS[maxi(0,t.site.step-3)]
	if t.build.size()<2: return "Perkemahan"
	if t.build.size()<4: return "Dusun"
	if t.build.size()<6: return "Desa"
	return "Kerajaan" if t.king else "Kota (belum raja)"
# Reveal nearby resources on player-made islands, including older saves.
func survey(t):
	var counts=[0,0]
	for node in s.trees:
		if t.p.distance_to(node[0])>320 or land.is_point_solid(cell(node[0])): continue
		if land.get_point_path(cell(t.p),cell(node[0])).size():
			counts[int(node[1]==3)]+=1
		if counts[0]>=8 and counts[1]>=2: return
	for i in 96:
		var q=Vector2(cell(t.p+Vector2.from_angle(i*2.4)*(70+(i*37)%180)))*12+Vector2(6,6)
		if tile(q)<2 or land.is_point_solid(cell(q)) or q.distance_to(t.p)<55: continue
		if !open_ground(q) or s.trees.any(func(v):return v[0].distance_to(q)<31): continue
		if land.get_point_path(cell(t.p),cell(q)).is_empty(): continue
		var stone=counts[1]<2
		s.trees.append([q,3 if stone else i%3])
		counts[int(stone)]+=1
		if counts[0]>=8 and counts[1]>=2: return

func early_family(t,g):
	var alive={}
	for a in s.folk: alive[a.id]=a
	var singles=[]
	for a in g:
		if a.hp>0 and a.age>=18 and a.age<=53 and !a.mate: singles.append(a)
	if singles.size()>1:
		var a=pick(singles)
		singles.erase(a)
		var b=pick(singles)
		if a!=b and !a.parents.has(b.id) and !b.parents.has(a.id) and (a.parents.is_empty() or !b.parents.has(a.parents[0]) and !b.parents.has(a.parents[1])):
			a.mate=b.id
			b.mate=a.id
			s.weddings+=1
			log_event(a.title+" menikah dengan "+b.title)
	for a in g:
		if a.mate<=a.id or !alive.has(a.mate): continue
		var mate=alive[a.mate]
		if a.age<=45 and mate.age<=50 and mate.hp>0 and t.pop<8*maxi(4,t.build.size()) and t.stock[0]>t.pop and s.tick>=a.get("next_birth",0) and rng.randf()<0.16:
			a.next_birth=s.tick+10
			mate.next_birth=s.tick+10
			born(t,0,[a.id,a.mate])

func survive(t,g):
	if s.get("ocean",false) and !t.get("surveyed",false):
		survey(t)
		t.surveyed=true
	var trees=0
	var rocks=0
	for node in s.trees:
		if node[0].distance_to(t.p)>465: continue
		if node[1]==3: rocks+=1
		else:
				trees+=1
	var n=t.build.size()
	var hands=0
	for a in g:
		if s.tick%4==0: a.age+=1
		if a.age>=16:
			hands+=1
			if a.id==controlled and a.job==7: a.job=8
		if a.age>=int(91*RACE_MOD[a.get("race",0)].longevity): a.hp=0
	if !hands: return
	var from_spring=tile(t.p+Vector2(-75,18))>0
	t.water=mini(t.pop*3,t.water+(hands*2 if from_spring else (hands if s.tick%4!=3 else 0)))
	t.stock[0]+=hands+(1 if trees else 0)+(hands if n>=3 else 0)
	if !t.fire and n<1: t.stock[0]+=hands
	if t.stock[0]<t.pop and trees>0: t.stock[0]+=1
	t.stone+=mini(rocks,ceili(hands*0.35))
	for a in g:
		if t.water>0 and t.stock[0]>0:
			t.water-=1
			t.stock[0]-=1
		else: a.hp-=10
	var wood=[7,11,8,6][n]
	var stone=[1,4,1,6][n]
	var reason=""
	if !trees and t.stock[1]<wood: reason="Perlu pohon di dekat kemah"
	elif !rocks and t.stone<stone: reason="Perlu batu di dekat kemah"
	elif t.get("project",{}).size(): return
	elif !from_spring: reason="Perlu daratan di barat untuk mata air"
	if reason!="" and reason!=t.get("need",""): log_event(t.title+" / "+reason)
	t.need=reason
	if t.fire and t.stock[1]>=wood and t.stone>=stone: plan_site(t,PLAN[n],wood,stone)

const BUILD_NAMES=["","","","","Tenda","Rumah","Pasar","Kastil","Ladang","Sumur"]
const PHASES=["Patok","Bersihkan","Ambil bahan","Antar bahan","Fondasi","Rangka","Finishing"]
func blocks_front(p,base):
	var d=p-base
	return absf(d.x)<49 and d.y>=-48 and d.y<72
func open_ground(p):
	for t in s.towns:
		if t.p.distance_to(p)>800: continue
		for i in t.build.size():
			if blocks_front(p,t.p+lot(t,i)): return false
	return true
func lot(t,i):
	return t.lots[i] if i<t.lots.size() else LOT[i]

func plan_site(t,kind,wood,other):
	if t.get("project",{}).size(): return
	var best=INF
	var point=null
	var start=t.p+Vector2(36,0) if t.fire else t.p
	var n=t.build.size()
	# Stagger rows and vary lot priorities without touching the simulation RNG.
	for row in range(-2,3):
		for col in range(-2,3):
			if col==0 and row==0: continue
			var key=hash(Vector3i(s.world+t.id*17,col,row))
			var offset=Vector2(col*117+posmod(key,17)-8+row%2*14,row*99+posmod(key/19,13)-6)
			var style=(s.world+t.id)%3
			if style==1: offset.x+=row*29
			if style==2: offset.y+=col*21
			var q=t.p+offset
			if !Rect2(60,85,1680,1080).has_point(q): continue
			var score=offset.length()+posmod(hash(Vector2i(key,n)),86)
			if style==1: score+=abs(row)*43
			elif style==2: score+=abs(col)*44
			if kind==8: score-=offset.length()*0.35
			if kind==6: score+=offset.distance_to(t.port-t.p)*0.37
			if score>=best: continue
			var valid=true
			for v in s.towns:
				if v!=t and v.pop and v.p.distance_to(q)<100: valid=false
				for j in v.build.size():
					var d=(q-v.p-lot(v,j)).abs()
					if d.x<99 and d.y<81: valid=false
				if v.get("project",{}).size() and v.project.p.distance_to(q)<100: valid=false
			if !valid: continue
			for x in range(-48,49,12):
				for y in range(-60,25,12):
					if !tile(q+Vector2(x,y)): valid=false
			if !valid or land.get_point_path(cell(start),cell(q+Vector2(0,12))).is_empty(): continue
			best=score
			point=q
	if point==null:
		t.need="Perlu lahan datar lebih luas"
		return
	t.need=""
	t.stock[1]-=wood
	if n<4: t.stone-=other
	else: t.stock[2]-=other
	t.project={"variant":(s.world+t.id+n)%3,"p":point,"kind":kind,"worker":0,"phase":0,"time":0.0,"wood":wood,"other":other}
	log_event(t.title+" merencanakan "+BUILD_NAMES[kind])

func store_point(t):
	for offset in [Vector2(36,0),Vector2(-36,0),Vector2(0,-36),Vector2(0,36),Vector2.ZERO]:
		if !land.is_point_solid(cell(t.p+offset)): return t.p+offset
	return t.p

func construction(t,dt,busy):
	var z=t.get("project",{})
	if z.is_empty(): return
	var worker=null
	var destination=z.p+Vector2(0,12)
	if z.phase==2: destination=store_point(t)
	for a in s.folk:
		if a.home!=t.id or a.age<16 or a.hp<=0 or busy.has(a.id) or a.get("mission","")!="": continue
		if a.id==z.worker:
			worker=a
			break
		if worker==null: worker=a
	if worker==null: return
	if z.worker!=worker.id:
		worker.path.clear()
		z.worker=worker.id
	busy[worker.id]=true
	worker.action=""
	if z.phase==1 and forestry.clear_plot(self,t,worker,dt): return
	if !approach(worker,destination,dt):
		if z.phase==3: worker.action="carry"
		return
	worker.face=1
	worker.action=["hammer","dig","carry","carry","hammer","hoe" if z.kind==8 else "hammer","hoe" if z.kind==8 else "hammer"][z.phase]
	z.time+=dt
	if z.time<[1.1,1.4,0.7,0.6,1.6,2.0,1.4][z.phase]: return
	z.time=0.0
	z.phase+=1
	if z.phase==2:
		for v in s.trees.duplicate():
			if v[0].distance_to(z.p-Vector2(0,24))<=61 or blocks_front(v[0],z.p):
				if v[1]==3:
					s.trees.erase(v)
					t.stone+=1
				elif forestry.cut(self,t,v[0]): t.stock[1]+=4
	if z.phase<7: return
	var n=t.build.size()
	t.lots.append(z.p-t.p)
	s.trees=s.trees.filter(func(v):return !blocks_front(v[0],z.p))
	t.build.append(z.kind)
	t.project={}
	t.next_build=s.tick+2
	worker.action=""
	obstacle(t,n)
	log_event(t.title+" menyelesaikan "+BUILD_NAMES[z.kind])
	var g=s.folk.filter(func(a):return a.home==t.id)
	var hands=g.filter(func(a):return a.age>=16).size()
	if n==1:
		for i in g.size():
			if g[i].age>=16 and g[i].id!=controlled: g[i].job=[2,11,3,1][i%4]
	if n==3:
		fire_boundary(t,false)
		t.fire=false
		t.tax=0.12
		t.cash=8*hands
		for i in g.size():
			if g[i].age>=16 and g[i].id!=controlled: g[i].job=[0,2,3,4,9,10,1,11][i%8]
func hunt(t):
	if t.stock[0]>t.pop*2: return
	var prey=[13,17,18,16,12]
	for art in prey:
		for animal in s.animals:
			if animal.art==art and tile(animal.p)>0 and animal.p.distance_to(t.p)<400:
				s.animals.erase(animal)
				t.stock[0]+=species(art).food
				return
func tailoring(t,g):
	var weavers=0
	var tailors=0
	var wool=0
	var cotton=0
	for animal in s.animals:
		if animal.art==12 and animal.p.distance_to(t.p)<350: wool+=1
	for a in g:
		if a.job==9: weavers+=1
		if a.job==10: tailors+=1
		if a.job==0 and s.tick%4!=0: cotton+=2
		a.wear-=1
		if a.wear<=0:
			a.wear=0
			a.quality=0
			a.gear=-1
	t.fiber=mini(50,t.fiber+cotton+mini(wool,4))
	var woven=mini(weavers*2,mini(int(t.fiber/2),30-t.cloth))
	t.fiber-=2*woven
	t.cloth+=woven
	for i in tailors:
		if t.cloth<2 or t.garments.size()>=20: break
		t.cloth-=2
		t.garments.append(4 if t.build.has(7) and s.tick%4==0 else (3 if t.build.size()>=6 else 2))
	if !t.build.has(6): return
	for a in g:
		if a.quality<2 and !t.garments.is_empty():
			var price=t.garments.front()*2
			if a.money>=price:
				a.money-=price
				t.cash+=price
				a.quality=t.garments.pop_front()
				a.wear=16*a.quality
				s.sold+=1
				if s.sold==1: log_event(a.title+" membeli pakaian pertama")
		if a.gear!=a.job: a.gear=-1
		if a.gear<0 and a.job!=7 and a.job!=8 and a.money>=3 and a.quality>=2 and t.stock[1]>10 and t.stock[2]>6:
			a.money-=3
			t.cash+=3
			t.stock[1]-=1
			t.stock[2]-=1
			a.gear=a.job

const TRAITS=["Gesit","Tenang","Aktif","Santai"]
const TALENTS=["—","Ksatria","Penyihir"]
# Rare innate gifts. Kept on the person so saves and inheritance stay simple.
# 0 none, 1 knight, 2 mage. Deterministic roll on birth/spawn; about 2.5% each.
func roll_talent(a):
	var r=posmod(a.id*37+s.world*11+a.get("race",0)*7,100)
	if r<3: return 1
	if r<6: return 2
	return 0
func military_of(group):
	var total=0
	for v in group:
		if v.age<16: continue
		var tal=v.get("talent",0)
		if tal==1: total+=8
		elif tal==2: total+=6
		if v.job==5: total+=2 if v.gear==5 else 1
	return total
func pace(a):
	if a.id>0:
		var base=36+a.id%16 if a.id>0 else 36
		return roundi(base*[1.25,0.95,1.1,0.8][a.trait]*RACE_MOD[a.get("race",0)].pace*0.9)
	var sp=species(a.get("art",12))
	return roundi(sp.pace*[1.15,0.95,1.05,0.85][a.get("trait",0)])

func animal_info(a,age):
	s.serial=s.get("serial",0)+1
	a.id=-s.serial
	a.title=["Awan","Embun","Lumi","Biru","Kopi","Rintik","Bintik","Madu"][s.serial%8]+" • "+species(a.get("art",12)).name
	a.diet=species(a.get("art",12)).diet
	a.trait=(s.world+s.serial)%4
	a.age=age
	a.hp=100

func spawn_person(p,race):
	var t=nearest(p)
	if land.is_point_solid(cell(p)): return null
	if !t.pop and !t.build.size() and !t.fire and t.site.step==0 and s.get("ocean",false):
		t.p=p
		dock(t)
	var a=born(t,rng.randi_range(18,34),[],8)
	a.race=clampi(race,0,RACES.size()-1)
	a.hp=roundi(100*RACE_MOD[a.race].hp)
	if a.race==4: a.title="Luna "+["Wana","Aru","Loka","Banyu","Langit","Sora","Senja","Daun"][a.id%8]
	a.p=p
	arrive(a)
	if a.talent==1: a.job=5
	elif a.talent==2: log_event(a.title+" lahir dengan bakat Penyihir di "+nearest(p).title)
	return a

func add_animal(p,art,age=1):
	var a={"p":p,"path":PackedVector2Array(),"art":art}
	animal_info(a,age)
	if age>0: arrive(a)
	s.animals.append(a)
	return a

func ocean(number):
	new_world(number,0)
	s.ocean=true
	s.serial=0
	s.tiles.fill(0)
	s.animals.clear()
	s.trees.clear()
	s.news.clear()
	log_event("Gambar daratan lalu pilih Makhluk")
	rebuild()
