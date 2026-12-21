extends RefCounted
# Save only IDs and plain data. All transient references are rebuilt after loading.
const VISIT_TIME=2.4
const FIELD_TIME=3.4
const MAX_TRAVEL=46.0
const TALK_GAP=3.2

func _ensure(s):
	if !s.has("meetings"): s.meetings=[]
	if !s.has("journeys"): s.journeys=[]
	if !s.has("dispatch"): s.dispatch=[]
	if !s.has("allies"): s.allies=[false,false,false]
	if !s.has("next_visit"): s.next_visit=[0,0,0]
	if !s.has("next_raid"): s.next_raid=[0,0,0]

func season(g,groups):
	var s=g.s
	_ensure(s)
	var alive={}
	for group in groups:
		for a in group:
			if a.hp>0: alive[a.id]=true
	for group in groups:
		for a in group:
			if a.friend and !alive.has(a.friend): a.friend=0
			if a.rival and !alive.has(a.rival): a.rival=0
	s.dispatch.clear()
	for i in s.towns.size():
		var a=s.towns[i]
		var b=s.towns[(i+1)%s.towns.size()]
		var ready=a.pop>0 and b.pop>0 and alive.has(a.king) and alive.has(b.king)
		if s.allies[i] and (!ready or a.war or s.relations[i]<20):
			s.allies[i]=false
			g.log_event("Persekutuan %s dan %s berakhir"%[a.title,b.title])
		if !ready: continue
		if a.war: s.next_visit[i]=0
		else: s.next_raid[i]=0
		if a.war>1 and s.tick>=s.next_raid[i]:
			s.dispatch.push_front(i)
		elif !a.war and s.relations[i]>=55 and s.tick>=s.next_visit[i]:
			s.dispatch.append(i)

func advance(g,dt,busy,people=null):
	var s=g.s
	if s.folk.is_empty():
		for key in ["journeys","meetings","dispatch"]:
			if s.has(key): s[key].clear()
		return
	_ensure(s)
	var due=s.motion>=s.get("next_chat",TALK_GAP)
	if !due and !s.dispatch.size() and !s.journeys.size() and !s.meetings.size(): return
	if people==null:
		people={}
		for a in s.folk:
			if a.hp>0: people[a.id]=a
	for trip in s.journeys.duplicate():
		_tick_trip(g,trip,dt,people,busy)
	for edge in s.dispatch:
		if s.journeys.any(func(t):return t.edge==edge and !t.back): continue
		_depart(g,edge,busy)
	s.dispatch.clear()
	if due:
		s.next_chat=s.motion+TALK_GAP
		_pair(g,busy)
	for meeting in s.meetings.duplicate():
		var a=people.get(meeting.a)
		var b=people.get(meeting.b)
		if a==null or b==null or a.hp<=0 or b.hp<=0 or a.home!=b.home or busy.has(a.id) or busy.has(b.id) or a.p.distance_to(b.p)>38 or !g.tile(a.p.lerp(b.p,0.5)):
			s.meetings.erase(meeting)
			continue
		_face(a,b,meeting.act)
		busy[a.id]=true
		busy[b.id]=true
		meeting.left-=dt
		if meeting.left<=0:
			_settle(g,a,b,meeting.act=="argue")
			s.meetings.erase(meeting)

func _face(a,b,act):
	a.action=act
	b.action=act
	a.face=1 if a.p.x<=b.p.x else 3
	b.face=4-a.face
	a.dir=Vector2.RIGHT if a.face==1 else Vector2.LEFT
	b.dir=-a.dir

func _pair(g,busy):
	# Each town samples a few people from a rotating roster, not all possible pairs.
	var s=g.s
	var local=[[],[],[]]
	for a in s.folk:
		if a.age<12 or a.hp<=0 or busy.has(a.id) or a.get("mission","")!="" or a.wait>=10: continue
		if a.get("workplace")!=null and a.path.is_empty() and a.wait>0: continue
		if a.get("rest_social",0.0)>s.motion: continue
		local[a.home].append(a)
	for t in s.towns:
		var group=local[t.id]
		var n=group.size()
		if n<2: continue
		var offset=(s.tick*7+t.id*5+int(s.motion))%n
		var count=0
		for index in mini(10,n):
			var a=group[(index+offset)%n]
			if a.get("rest_social",0.0)>s.motion: continue
			var closest=null
			var score=INF
			for b in group:
				if a.id==b.id or b.get("rest_social",0.0)>s.motion: continue
				var d=a.p-b.p
				if absf(d.x)<12 or absf(d.y)>15 or d.length_squared()>1089: continue
				var rank=absf(absf(d.x)-21)+absf(d.y)
				if rank>=score: continue
				if g.land.is_point_solid(g.cell(a.p.lerp(b.p,0.5))): continue
				score=rank
				closest=b
			if closest==null: continue
			var b=closest
			var chance=posmod(hash(Vector3i(a.id,b.id,s.tick+s.world)),100)
			var tension=t.mood<45 or (t.build.size()>=4 and t.stock[0]<t.pop)
			var quarrel=a.age>=16 and b.age>=16 and a.mate!=b.id and chance<(58 if tension or a.rival==b.id else 17 if a.friend!=b.id else 4)
			for person in [a,b]:
				person.rest_social=s.motion+6
				person.path.clear()
				person.workplace=null
				person.wait=0.12
			s.meetings.append({"a":a.id,"b":b.id,"act":"argue" if quarrel else "talk","left":2.3 if quarrel else 1.9})
			count+=1
			if count>=clampi(int(n/16),1,3): break

func _settle(g,a,b,quarrel):
	var s=g.s
	if quarrel:
		a.rival=b.id
		b.rival=a.id
		if a.friend==b.id: a.friend=0
		if b.friend==a.id: b.friend=0
		s.arguments=s.get("arguments",0)+1
		if s.arguments==1 or s.tick%24==0: g.log_event("%s berselisih dengan %s"%[a.title,b.title])
	else:
		var reconcile=a.rival==b.id or b.rival==a.id
		if a.rival==b.id: a.rival=0
		if b.rival==a.id: b.rival=0
		a.friend=b.id
		b.friend=a.id
		s.chats=s.get("chats",0)+1
		if reconcile: g.log_event("%s dan %s berdamai"%[a.title,b.title])
		elif s.chats==1: g.log_event("%s berteman dengan %s"%[a.title,b.title])

func _crew(g,t,busy,war):
	var pool=[]
	for a in g.s.folk:
		if a.home!=t.id or a.id==t.king or a.age<18 or a.hp<45 or a.wait>=10: continue
		if a.get("mission","")!="" or busy.has(a.id) or a.get("rest_social",0)>g.s.motion: continue
		if a.id==t.get("project",{}).get("worker",0) or a.p.distance_to(t.p)>400: continue
		if a.job==(5 if war else 4): pool.push_front(a)
		else: pool.append(a)
	return pool

# Two neighboring dry cells for each side of a face-to-face exchange.
func _slots(g,t,k):
	var off=Vector2i(0,0)
	var result=[]
	for y in [3,5,-3,-5,7,-7,9,-9]:
		for x in [-1,2,-4]:
			off=g.cell(t.p)+Vector2i(x,y)
			if !Rect2i(0,0,148,100).has_point(off): continue
			if g.land.is_point_solid(off) or g.land.is_point_solid(off+Vector2i.RIGHT) or g.land.is_point_solid(off+Vector2i.RIGHT*2): continue
			result.append(Vector2(off)*12+Vector2(6,6))
			if result.size()>=k: return result
			break
	return result

func _send(g,a,point,role,busy):
	if g.land.is_point_solid(g.cell(a.p)) or g.land.is_point_solid(g.cell(point)): return false
	if g.cell(a.p)!=g.cell(point):
		var path=g.land.get_point_path(g.cell(a.p),g.cell(point))
		if path.size()<2: return false
		a.path=path.slice(1)
	else: a.path.clear()
	a.mission=role
	a.wait=0
	a.workplace=null
	busy[a.id]=true
	return true

func _depart(g,edge,busy):
	var s=g.s
	var source=s.towns[edge]
	var target=s.towns[(edge+1)%s.towns.size()]
	var war=source.war>0
	if !source.pop or !target.pop or (!war and s.relations[edge]<55): return
	var visitors=_crew(g,source,busy,war)
	var hosts=_crew(g,target,busy,war)
	var size=mini(mini(visitors.size(),hosts.size()),clampi(int(mini(source.pop,target.pop)/9),1,3) if war else 1)
	if !size: return
	var slots=_slots(g,target,size)
	var trip={"edge":edge,"war":war,"pairs":[],"age":0.0,"left":FIELD_TIME if war else VISIT_TIME,"back":false}
	for i in slots.size():
		var a=visitors[i]
		var b=hosts[i]
		var pos=slots[i]
		var dest=pos+Vector2(24,0)
		if !_send(g,a,pos,"attack" if war else "envoy",busy): break
		if !_send(g,b,dest,"defend" if war else "host",busy):
			_release(a)
			break
		trip.pairs.append({"a":a.id,"b":b.id,"pos":pos})
	if trip.pairs.size()==0:
		if war: g.log_event("Invasi tertahan. Jalur ke %s terputus"%target.title)
		return
	s.journeys.append(trip)
	if war:
		s.next_raid[edge]=s.tick+source.war
		g.log_event("Pasukan %s bergerak ke %s"%[source.title,target.title])
	else:
		s.next_visit[edge]=s.tick+24
		g.log_event("Utusan %s menuju %s"%[source.title,target.title])
	
func _release(a):
	a.mission=""
	a.action=""
	a.path.clear()
	a.wait=0.15

func _walk(g,a,point,dt):
	if a.p.distance_to(point)<=5:
		a.path.clear()
		return true
	if a.path.is_empty():
		if g.cell(a.p)==g.cell(point): a.path.append(point)
		else: g.route(a,point)
	if !a.path.is_empty():
		a.action="march"
		g.move(a,dt*maxf(40,g.pace(a)*1.2))
	return false

func _home(g,t):
	var point=t.p+Vector2(36,0)
	if !g.land.is_point_solid(g.cell(point)): return point
	var spots=_slots(g,t,1)
	return spots[0] if spots.size() else t.p

func _turn(g,trip,people,busy):
	trip.back=true
	trip.age=0.0
	var dest=_home(g,g.s.towns[trip.edge])
	for pair in trip.pairs:
		var a=people.get(pair.a)
		var b=people.get(pair.b)
		if b!=null and !busy.has(b.id): _release(b)
		elif b!=null: b.mission=""
		pair.b=0
		if a==null: continue
		if busy.has(a.id): a.mission=""
		elif !_send(g,a,dest,"return",busy): _release(a)
		pair.pos=dest

func _tick_trip(g,trip,dt,people,busy):
	var s=g.s
	var edge=trip.edge
	var source=s.towns[edge]
	var target=s.towns[(edge+1)%s.towns.size()]
	trip.age+=dt
	if trip.back:
		var active=false
		for pair in trip.pairs:
			var a=people.get(pair.a)
			if a==null or a.get("mission","")!="return": continue
			if busy.has(a.id): a.mission=""; continue
			busy[a.id]=true
			if trip.age>=MAX_TRAVEL or _walk(g,a,pair.pos,dt) or a.path.is_empty(): _release(a)
			else: active=true
		if !active: s.journeys.erase(trip)
		return
	if !source.pop or !target.pop or trip.age>=MAX_TRAVEL or (trip.war and !source.war) or (!trip.war and (source.war or s.relations[edge]<20)):
		_turn(g,trip,people,busy)
		return
	for pair in trip.pairs:
		var a=people.get(pair.a)
		var b=people.get(pair.b)
		if a==null or b==null or a.hp<=0 or b.hp<=0 or busy.has(pair.a) or busy.has(pair.b) or a.home!=edge or b.home!=target.id or a.id==source.king or b.id==target.king or g.land.is_point_solid(g.cell(pair.pos+Vector2(12,0))):
			_turn(g,trip,people,busy)
			return
	var ready=true
	for pair in trip.pairs:
		var a=people[pair.a]
		var b=people[pair.b]
		var present=_walk(g,a,pair.pos,dt)
		var host_ready=_walk(g,b,pair.pos+Vector2(24,0),dt)
		if !present and a.path.is_empty() and a.p.distance_to(pair.pos)>5 or !host_ready and b.path.is_empty() and b.p.distance_to(pair.pos+Vector2(24,0))>5:
			_turn(g,trip,people,busy)
			return
		if !present or !host_ready:
			ready=false
			if host_ready:
				b.face=3
				b.action="guard" if trip.war else ""
			if present: a.face=1
	for pair in trip.pairs:
		busy[pair.a]=true
		busy[pair.b]=true
		if ready: _face(people[pair.a],people[pair.b],"fight" if trip.war else "salute")
	if !ready: return
	trip.left-=dt
	if trip.left>0: return
	if trip.war:
		var force=source.arms+posmod(hash(Vector2i(s.tick,source.id)),9)
		var defense=target.arms+3
		for pair in trip.pairs:
			var tal_a=people[pair.a].get("talent",0)
			var tal_b=people[pair.b].get("talent",0)
			force+=int(people[pair.a].hp/10)+(3 if people[pair.a].gear==5 else 0)+(8 if tal_a==1 else 6 if tal_a==2 else 0)
			defense+=int(people[pair.b].hp/10)+(3 if people[pair.b].gear==5 else 0)+(8 if tal_b==1 else 6 if tal_b==2 else 0)
		var winner=source if force>defense else target
		var loser=target if winner==source else source
		var prize=mini(4*trip.pairs.size(),int(loser.cash/5))
		loser.cash-=prize
		winner.cash+=prize
		for pair in trip.pairs:
			var a=people[pair.a]
			var b=people[pair.b]
			a.hp=maxi(1,a.hp-(9 if winner==source else 32))
			b.hp=maxi(1,b.hp-(9 if winner==target else 32))
			a.rival=b.id
			b.rival=a.id
			if a.friend==b.id: a.friend=0
			if b.friend==a.id: b.friend=0
		s.raids=s.get("raids",0)+1
		g.log_event("%s menang di %s dan mendapat %d koin"%[winner.title,target.title,prize])
	else:
		s.allies[edge]=true
		s.relations[edge]=mini(90,s.relations[edge]+20)
		s.treaties=s.get("treaties",0)+1
		var a=people[trip.pairs[0].a]
		var b=people[trip.pairs[0].b]
		a.friend=b.id
		b.friend=a.id
		if a.rival==b.id: a.rival=0
		if b.rival==a.id: b.rival=0
		var gift=mini(12,maxi(0,source.stock[0]-source.pop*3))
		source.stock[0]-=gift
		target.stock[0]+=gift
		g.log_event("%s dan %s bersahabat. Hadiah %d pangan"%[source.title,target.title,gift])
	for pair in trip.pairs:
		busy.erase(pair.a)
		busy.erase(pair.b)
	_turn(g,trip,people,busy)

