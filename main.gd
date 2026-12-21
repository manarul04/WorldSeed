extends "res://settlement_art.gd"
var life
var observer
var god_yaw=0.0
var return_to_observer=false
var ui=Node2D.new()
var lighting=preload("res://sunlight.gd").new()
var ground_revision=0
var people=preload("res://people_rig.gd").new()
var wild=preload("res://wild_rig.gd").new()
var ground
var roads={}
var road_counts=[]
var terrain_layer=Sprite2D.new()
var cam=Vector2(505,465)
var zoom=2.35
var speed=1
var acc=0.0
var clock=0.0
var frame=0
var tool=0
var selected=0
var target=0
var show_panel=false
var show_map=false
var history=false
var drag=false
var buttons=[]
var msg=""
var until=0.0
var confirm=false
var demo=false
const ORIGIN=Vector2(640,355)
const TOOLS=["Amati","Warga","Tanah","Laut","Pohon","Berkah","Meteor","Perang","Aliansi","Pajak","Domba","Rusa","Pasir","Danau","Sungai","Kelinci","Sapi","Babi hutan","Serigala","Beruang","Ikan","Katak","Buaya","Ubur-ubur","Elf","Dwarf","Orc","Peri"]
const GROUPS=[[0],[2,12,3,13,14,4],[1,24,25,26,27,10,11,15,16,17,18,19,20,21,22,23],[5,6,7,8,9]]
const CREATURE_ART={1:0,24:0,25:0,26:0,27:0,10:12,11:13,15:16,16:17,17:18,18:19,19:20,20:21,21:22,22:23,23:24}
const CREATURE_WORLD={10:"land",11:"land",15:"land",16:"land",17:"land",18:"land",19:"land",20:"water",21:"shore",22:"shore",23:"water"}
var icons=preload("res://glyphs.gd").make()
var tab=0
var brush=1
var painting=false
var last_point=Vector2.ZERO
const RADII=[12,36,84]
const PALE=Color("e5f0ee")
const SLOT="user://island_v1.dat"
func _ready():
	game=preload("res://sim.gd").new()
	fx=preload("res://effects.gd").new()
	RenderingServer.set_default_clear_color(Color("246d87"))
	terrain_layer.z_index=-1
	terrain_layer.centered=false
	terrain_layer.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	terrain_layer.material=ShaderMaterial.new()
	terrain_layer.material.shader=preload("res://tide.gdshader")
	add_child(terrain_layer)
	lighting.setup(self)
	ui.z_index=10
	add_child(ui)
	ui.draw.connect(draw_interface)
	architecture=preload("res://buildings.gd").new().make()
	game.new_world(124)
	demo="preview" in OS.get_cmdline_user_args()
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
var img=Image.create_empty(900,600,false,Image.FORMAT_RGBA8)
var patch=Rect2i()
func paint(p,finish=true):
	var r=RADII[brush]+36
	var area=Rect2i(Vector2i((p-Vector2.ONE*r)/2),Vector2i(r+2,r+2))
	patch=patch.merge(area) if patch.has_area() else area
	game.power(tool,p,RADII[brush],finish)
func bake():
	ground_revision+=1
	roads.clear()
	var area=Rect2i(0,0,900,600)
	if patch.has_area() and ground: area=area.intersection(patch)
	patch=Rect2i()
	var pal=[Color("29657a"),Color("e8c084"),Color("85a54c"),Color("608f4c"),Color("a8b453")]
	var noise=FastNoiseLite.new()
	noise.frequency=0.056
	noise.seed=game.s.world
	var seed_value=game.s.world
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			var p=Vector2(x*2,y*2)
			var k=game.tile(p)
			var c=pal[k]
			var n=noise.get_noise_2d(x,y)
			if k==0 and game.terrain(p)==game.LAKE:
				var depth=3
				for offset in [Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]:
					for step in [2,6,14]:
						if game.tile(p+offset*step):
							depth=mini(depth,0 if step==2 else (1 if step==6 else 2))
							break
				c=[Color("89c5a3"),Color("54aa97"),Color("3d928b"),Color("326e7d")][depth]
				if depth==3 and n>0.15: c=Color("368587")
			elif k==0 and game.terrain(p)==game.RIVER:
				c=Color("449aa6") if n<0.3 else Color("6eb2b7")
				if game.tile(p+Vector2(12,0)) or game.tile(p+Vector2(0,12)): c=Color("9ad6c6")
			elif k==0:
				if game.tile(p+Vector2(12,0)) or game.tile(p-Vector2(12,0)) or game.tile(p+Vector2(0,12)) or game.tile(p-Vector2(0,12)): c=Color("55e1cf") if n<0.32 else Color("cefff2")
				elif game.tile(p+Vector2(28,28)) or game.tile(p-Vector2(28,28)) or game.tile(p+Vector2(28,-28)) or game.tile(p+Vector2(-28,28)): c=Color("0da9b6")
				else: c=Color("076292").lerp(Color("13b2bf"),0.42+n*0.56)
			var grain=posmod(hash(Vector3i(x,y,seed_value)),1024)/1024.0
			if k and grain>0.95: c=c.lightened(0.05)
			if k>=1:
				var n2=noise.get_noise_2d(x*0.29,y*0.29)
				var other=game.tile(p+Vector2(8*n,9*n2))
				if other>=1 and other!=k: c=c.lerp(pal[other],0.48)
				if k>=2: c=c.lerp(Color("e7cd62"),smoothstep(-0.13,0.51,n2)*0.20)
				elif other==0: c=c.lerp(Color("986943"),0.24+grain*0.25)
			var tone=c*(1.0+n*0.14+(grain-0.5)*0.062)
			if !k: tone=Color("246d87").lerp(tone,smoothstep(0,42,mini(mini(x,899-x),mini(y,599-y))))
			if k:
				tone.a=1.0
			elif game.terrain(p)==0:
				tone.a=0.5 if c in [Color("55e1cf"),Color("cefff2")] else (0.25 if c==Color("0da9b6") else 0.0)
			else: tone.a=0.8
			img.set_pixel(x,y,tone)
	if ground: ground.update(img)
	else: ground=ImageTexture.create_from_image(img)
	terrain_layer.texture=ground
	game.dirty=false
func _process(dt):
	clock+=dt
	lighting.fade=minf(1.0,lighting.fade+dt*2.6)
	if demo:
		frame+=1
		speed=1 if frame<110 else (8 if frame<475 else 1)
		var v=smoothstep(86,190,frame)
		zoom=lerpf(2.85,1.65,v)+smoothstep(475,590,frame)*0.9
		cam=Vector2(505,465)
		show_panel=(frame>=195 and frame<460)
	elif !life and !confirm:
		var dir=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
		dir+=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		if observer:
			god_yaw+=dt*1.35*(int(Input.is_key_pressed(KEY_Q))-int(Input.is_key_pressed(KEY_E)))
			dir=dir.rotated(-god_yaw)
		cam+=dir.limit_length()*dt*460/zoom
	cam=cam.clamp(Vector2.ZERO,Vector2(1800,1200))
	if speed>0 and !confirm:
		var elapsed=minf(dt,0.1)*speed
		while elapsed>0.000001:
			var step=minf(0.1,elapsed)
			game.advance(step)
			acc+=step
			elapsed-=step
			if acc>=2.999999:
				acc=maxf(0.0,acc-3)
				game.season()
	if game.dirty: bake()
	if life:
		if life.player.hp<=0 or game.controlled!=life.player.id: leave_life(true)
		else: life.update(dt)
	elif observer:
		observer.refresh(dt)
	queue_redraw()

# The free camera has no resident, no time controls and no simulation of its own.
func toggle_view():
	if life or confirm: return
	drag=false
	painting=false
	if observer:
		observer.camera.current=false
		observer.hide()
		observer.queue_free()
		observer=null
		terrain_layer.visible=true
	else:
		if game.dirty: bake()
		terrain_layer.visible=false
		observer=preload("res://life_view.gd").new()
		add_child(observer)
		observer.setup(self,null)
	queue_redraw()

func ground_at(screen):
	if !observer: return (screen-ORIGIN)/zoom+cam
	var c=observer.camera
	var from=c.project_ray_origin(screen)
	var ray=c.project_ray_normal(screen)
	if ray.y>=-0.0001: return Vector2.INF
	var point=from-ray*(from.y/ray.y)
	return Vector2(point.x,point.z)

func project(p,height=0.0):
	var view=life if life else observer
	if !view: return (p-cam-Vector2(0,height))*zoom+ORIGIN
	var pos=view.anchor(p,height)
	if view.camera.is_position_behind(pos): return Vector2.INF
	return view.camera.unproject_position(pos)

func enter_life():
	if life: return
	var a=game.incarnate(selected)
	if a==null:
		toast("Perlu dua warga dewasa siap berkeluarga. Tambah warga atau tunggu.")
		return
	if game.dirty: bake()
	drag=false
	painting=false
	confirm=false
	history=false
	show_panel=false
	demo=false
	return_to_observer=observer!=null
	if observer: toggle_view()
	terrain_layer.visible=false
	life=preload("res://life_view.gd").new()
	add_child(life)
	life.setup(self,a)
	buttons.clear()
	toast("Kamu lahir di "+game.s.towns[a.home].title+" sebagai "+a.title if a.has("arrival") else "Kembali sebagai "+a.title)
	queue_redraw()

func leave_life(died=false):
	if !life: return
	var a=life.player
	game.controlled=0
	a.erase("walking")
	a.erase("wave_lift")
	a.action=""
	cam=a.p
	selected=a.home
	target=0 if died else a.id
	speed=life.old_speed
	life.camera.current=false
	life.hide()
	life.queue_free()
	life=null
	terrain_layer.visible=true
	if return_to_observer: toggle_view()
	tool=0
	tab=0
	buttons.clear()
	toast(a.title+" wafat pada usia "+str(a.age)+" tahun. Kamu kembali ke mode dewa." if died else "Mode dewa   /   Pilih Kembali untuk melanjutkan hidup "+a.title)
	queue_redraw()

func refresh_roads():
	var s=game.s
	var counts=s.towns.map(func(t):return t.build.size())
	if counts!=road_counts:
		road_counts=counts
		roads.clear()
		return true
	return false

func road(t,j):
	var p=t.p+game.lot(t,j)
	var key=Vector2i(t.id,j)
	if !roads.has(key):
		var origin=t.p+Vector2(36,0) if t.fire else t.p
		if j>0:
			for i in j:
				var gate=t.p+game.lot(t,i)+Vector2(0,12)
				if gate.distance_to(p)<origin.distance_to(p) and !game.land.is_point_solid(game.cell(gate)): origin=gate
		roads[key]=game.land.get_point_path(game.cell(origin),game.cell(p+Vector2(0,12)))
	return roads[key]

func toast(value):
	msg=value
	until=clock+3
func command(id):
	painting=false
	if id=="load" or id.begins_with("mode"): patch=Rect2i()
	if id!="new": confirm=false
	match id:
		"camera": toggle_view()
		"turn": god_yaw+=PI*0.25
		"light": lighting.cycle()
		"less","more": lighting.adjust(1 if id=="more" else -1)
		"birth": enter_life()
		"ascend": leave_life()
		"pause": speed=1 if speed==0 else 0
		"x1","x3","x8": speed=int(id.substr(1))
		"map": show_map=!show_map
		"book": history=!history
		"close": show_panel=false
		"save": toast("Dunia tersimpan" if game.save(SLOT) else "Gagal menyimpan")
		"load":
			if game.restore(SLOT):
				target=0
				acc=0
				toast("Dunia dimuat")
			else: toast("Simpanan belum tersedia")
		"new":
			confirm=!confirm
		"mode0","mode1","mode2","mode3","mode4":
			var start=int(id.right(1))
			if start==4: game.ocean(randi()%900000)
			else: game.new_world(randi()%900000,start)
			acc=0
			target=0
			selected=0
			cam=Vector2(900,600) if start in [0,4] else game.s.towns[0].p
			zoom=0.61 if start in [0,4] else 2.0
			show_panel=false
			history=false
			tool=2 if start==4 else (1 if start==0 else 0)
			tab=1 if start==4 else (2 if start==0 else 0)
			toast("Laut kosong   /   Seret kuas untuk membuat benua" if start==4 else game.MODES[start])
		_:
			if id.begins_with("tab"):
				tab=int(id.right(1))
				tool=GROUPS[tab][0]
				show_panel=false
				history=false
			elif id.begins_with("page"):
				var items=GROUPS[tab]
				var per_page=6 if tab==1 else 8
				var cur=int(id.right(1))
				var pages=maxi(1,ceili(items.size()/float(per_page)))
				var np=cur+1 if cur<pages-1 else 0
				var first=items[mini(items.size()-1,np*per_page)]
				tool=first
			elif id.begins_with("size"): brush=int(id.right(1))
			elif id.begins_with("town"):
				selected=int(id.substr(4))
				cam=game.s.towns[selected].p
				zoom=1.42
				target=0
				show_panel=true
			else:
				tool=int(id)
				if tool in [7,8,9]: toast("Pilih desa sumber. Tujuan mengikuti urutan Aruna > Selat > Rimba > Aruna")
func over_view_tools(m):
	return Rect2(471,73,472 if observer else 408,46).has_point(m)
func click_at(m):
	for b in buttons:
		if confirm and !b[1].begins_with("mode"): continue
		if b[0].has_point(m):
			command(b[1])
			return
	if confirm:
		confirm=false
		return
	if over_view_tools(m) or m.y<67 or m.y>=619 or (m.x<436 and m.y>=580): return
	if show_map and !show_panel and m.x>=948 and m.y<=226: return
	if (show_panel and m.x>970 and m.y<458) or (history and m.x<442 and m.y<590): return
	var p=ground_at(m)
	if !Rect2(0,0,1800,1200).has_point(p): return
	selected=game.nearest(p).id
	target=0
	if tool==0:
		var dist=28.0
		for a in game.s.folk+game.s.animals:
			var delta=m.distance_to(project(a.p,13 if a.id>0 else 7))
			if delta<dist:
				dist=delta
				selected=a.get("home",selected)
				target=a.id
		show_panel=true
	elif tool in CREATURE_ART:
		var art=CREATURE_ART[tool]
		var world_needed=CREATURE_WORLD.get(tool,"land")
		var on_water=game.tile(p)==0
		if world_needed=="land" and on_water:
			toast("Makhluk darat butuh daratan bebas.")
			return
		if world_needed=="water" and !on_water:
			toast("Makhluk air butuh laut, danau, atau sungai.")
			return
		if world_needed=="shore" and on_water and game.terrain(p)==game.LAKE:
			pass
		if art==0:
			if game.spawn_person(p,0 if tool==1 else tool-23)==null:
				toast("Pilih daratan yang bebas.")
				return
		else:
			game.add_animal(p,art)
		until=0
	elif tool in [2,3,12,13,14]:
		painting=true
		last_point=p
		until=0
		paint(p)
	else: game.power(tool,p)
func _input(e):
	if e is InputEventKey and e.pressed and !e.echo and !confirm:
		match e.keycode:
			KEY_L: command("light")
			KEY_BRACKETLEFT: command("less")
			KEY_BRACKETRIGHT: command("more")
			KEY_V: command("camera")
	if life:
		life.handle(e)
		return
	if e is InputEventKey and e.pressed and !e.echo:
		if e.keycode==KEY_SPACE: command("pause")
		if e.keycode==KEY_ESCAPE:
			confirm=false
			tool=0
			tab=0
			painting=false
			history=false
			show_panel=false
	if e is InputEventMouseMotion and drag and !confirm:
		cam+=ground_at(e.position-e.relative)-ground_at(e.position)
		cam=cam.clamp(Vector2.ZERO,Vector2(1800,1200))
		if observer: observer.position_camera()
	if e is InputEventMouseMotion and painting and !drag:
		var p=ground_at(e.position)
		if over_view_tools(e.position) or e.position.y<68 or e.position.y>=619 or (e.position.x<436 and e.position.y>=580) or (show_panel and e.position.x>970 and e.position.y<458) or (history and e.position.x<442 and e.position.y<590) or !Rect2(0,0,1800,1200).has_point(p) or buttons.any(func(b):return b[0].has_point(e.position)):
			painting=false
		else:
			while last_point.distance_to(p)>=RADII[brush]*0.75:
				last_point=last_point.move_toward(p,RADII[brush]*0.75)
				paint(last_point,last_point.distance_to(p)<RADII[brush]*0.75)
	if e is InputEventMouseButton:
		painting=false
		if e.button_index==MOUSE_BUTTON_RIGHT or e.button_index==MOUSE_BUTTON_MIDDLE: drag=e.pressed
		if !e.pressed: return
		if e.button_index==MOUSE_BUTTON_LEFT: click_at(e.position)
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if confirm: return
			var anchor=ground_at(e.position)
			zoom=clampf(zoom*(1.15 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1/1.15),0.48,3.5)
			if observer: observer.position_camera()
			cam=(cam+anchor-ground_at(e.position)).clamp(Vector2.ZERO,Vector2(1800,1200))
			if observer: observer.position_camera()
func shadow(p,w):
	draw_set_transform((p-cam)*zoom+ORIGIN,0,Vector2(zoom,zoom*0.3))
	draw_circle(Vector2.ZERO,w*0.45,Color(0.08,0.16,0.05,0.29))
	draw_set_transform(ORIGIN-cam*zoom,0,Vector2.ONE*zoom)
func _draw():
	lighting.refresh()
	ui.queue_redraw()
	if life or observer or !ground: return
	var s=game.s
	terrain_layer.position=ORIGIN-cam*zoom
	terrain_layer.scale=Vector2.ONE*zoom*2.0
	terrain_layer.material.set_shader_parameter("seconds",clock)
	draw_set_transform(ORIGIN-cam*zoom,0,Vector2.ONE*zoom)
	refresh_roads()
	var render=[]
	var now=s.get("motion",0.0)
	var view=Rect2(cam-ORIGIN/zoom,Vector2(1280,720)/zoom).grow(185)
	var hits={}
	var emotes=[]
	for t in s.towns:
		if t.has("chop"): hits[t.chop.p]=maxf(0.0,cos((t.chop.elapsed-0.8)*TAU/1.55))**6

	lighting.meadow(self,view)
	for j in 1300:
		var p=Vector2((j*271+13)%1796,(j*j*43+21*j+71)%1197)
		if !view.has_point(p): continue
		var k=game.tile(p)
		if k==0 and game.terrain(p)==game.RIVER:
			var flow=fmod(clock*0.8+j*0.17,1.0)
			if flow<0.82:
				var off=Vector2(sin(j*1.7)*3,(flow-0.4)*10)
				draw_line(p+off,p+off+Vector2(4,0),Color(0.9,1,0.98,0.55*(1-flow)),1.5)
		elif k==0 and game.terrain(p)==game.LAKE:
			var phase=fmod(clock*(0.22+j%4*0.03)+j*0.273,1.0)
			if phase>0.68 or j%3==0: continue
			var radius=3+floor(phase*14)
			var last=Vector2.INF
			for i in 36:
				var angle=i*TAU/36
				var point=p+Vector2(cos(angle)*radius,sin(angle)*radius*0.48).round()
				if point==last or game.terrain(point)!=game.LAKE: continue
				last=point
				var glint=0.42+0.38*sin(angle*3+j)
				draw_rect(Rect2(point,Vector2(1.5,1)),Color(0.78,1,0.95,sin(phase*PI/0.68)*glint))
	for stump in s.get("stumps",[]):
		if view.has_point(stump.p): render.append([stump.p,stump.art,46+int(stump.p.x)%23,minf(1,stump.age/0.93)])
	for pair in s.trees:
		if !view.has_point(pair[0]): continue
		render.append([pair[0],pair[1],46+int(pair[0].x)%23 if pair[1]!=3 else 32])
	for t in s.towns:
		if t.pop and t.build.size()<4 and game.tile(t.p+Vector2(-75,18)):
			var spring=t.p+Vector2(-75,18)
			for j in 3:
				draw_circle(spring+Vector2(j*7-7,sin(j*2.0)*4),10,Color("c9b369"))
				draw_circle(spring+Vector2(j*7-7,sin(j*2.0)*4),8,Color("3acbc4"))
			draw_line(spring-Vector2(4,1),spring+Vector2(4,0),Color.WHITE,1)
		if t.pop and t.build.size()<4:
			var center=t.p+Vector2(0,10)
			draw_site(t,center)
			render.append([center,-2,0,t])
		if t.get("project",{}).size():
			render.append([t.project.p,-3,0,t.project])
		if show_map and t.king:
			draw_circle(t.p,242,Color(COLORS[t.id],0.22))
			var neighbor=s.towns[(t.id+1)%3]
			if neighbor.king:
				var hue=relation_ink(s,t)
				var begin=t.p.lerp(neighbor.p,0.21)
				var end=t.p.lerp(neighbor.p,0.79)
				draw_line(begin,end,Color(INK,0.45),6/zoom)
				draw_dashed_line(begin,end,hue,3/zoom,9/zoom)
		for j in t.build.size():
			var p=t.p+game.lot(t,j)
			var k=t.build[j]
			var path=road(t,j)
			lighting.trail(self,path)
			render.append([p,k,(s.world+t.id+j)%3])
		if t.build.size()>=6 and game.tile(t.port)==0: render.append([t.port,10,0])
	for a in s.animals: render.append([a.p,a.art,25,a])
	for a in s.cargo: render.append([a.p,a.art,51,a])
	for a in s.folk: render.append([a.p,-1,0,a])
	for f in s.fires: render.append([f.p,15,58+sin(clock*13)*6])
	lighting.ground_shadows(self,Transform2D(0,Vector2.ONE*zoom,0,ORIGIN-cam*zoom),view)
	lighting.resident_shadows(self,view)
	render.sort_custom(func(a,b):return a[0].y<b[0].y)
	for o in render:
		var p=o[0]
		var k=o[1]
		if !view.has_point(p): continue
		if k==-3: draw_project(o[3])
		elif k==-2: hearth(o[3],p)
		elif k>=4 and k<=10:
			var tex=architecture[k][o[2]]
			var size=tex.get_size()*0.5
			var corner=(p-Vector2(size.x*0.5,size.y)).round()
			if k!=8: draw_texture_rect(wild.contact,Rect2(p-Vector2(size.x*0.56,9),Vector2(size.x*1.12,18)),false)
			draw_texture_rect(tex,Rect2(corner,size),false)
		elif k>=0 and k<=3:
			wild.tree(self,p,k,o[2],now,o[3] if o.size()>3 else -1.0,hits.get(p,0.0))
		elif k in [11,14,15]:
			fx.transport(self,p,k,now,-1 if k!=15 and o[3].get("dir",Vector2.RIGHT).x<0 else 1)
		else:
			var a=o[3]
			if show_panel and a.id==target: draw_arc(p,15,0,TAU,24,GOLD,2)
			if k not in [21,24]: shadow(p,21 if k==-1 else 26)
			var foot=p
			if a.has("arrival"): foot+=fx.arrival(self,p,a.arrival,k==-1)
			if k==-1:
				var t=s.towns[a.home]
				people.paint(self,a,foot,now,a.id==t.king and t.build.has(7))
				if a.get("action","")!="" or a.get("mission","")!="": emotes.append(a)
			else: wild.paint(self,a,foot,now)
	for a in emotes: fx.emote(self,a.p,a,now)
	for t in s.towns:
		if !t.king: continue
		var p=t.p+Vector2(-49,-13)
		draw_line(p,p-Vector2(0,39),INK,2)
		for j in 9:
			var y=round(1.5*sin(now*4-j*0.6))
			draw_rect(Rect2(p+Vector2(j*2,-39+y),Vector2(2,10)),COLORS[t.id])
			draw_rect(Rect2(p+Vector2(j*2,-39+y),Vector2(2,1)),PALE)
	draw_set_transform(Vector2.ZERO)

func draw_interface():
	if life:
		life.hud()
		return
	if !ground: return
	var mouse=get_local_mouse_position()
	if tool in [2,3,12,13,14] and mouse.y>68 and mouse.y<619 and !confirm and !over_view_tools(mouse):
		var center=ground_at(mouse)
		var pts=PackedVector2Array()
		for j in 49: pts.append(project(center+Vector2.from_angle(j*TAU/48)*RADII[brush]))
		ui.draw_polyline(pts,GOLD,2)
	if observer and show_panel and target:
		for a in observer.candidates:
			if a.get("id",0)==target:
				ui.draw_arc(project(a.p,12),16,0,TAU,24,GOLD,2)
				break
	hud(game.s)

func view_tools():
	if !life: btn(474,76,113,"V   "+("Dari atas" if observer else "Ke 2,5D"),"camera",observer!=null)
	var x=594 if !life else 465
	btn(x,76,143,"L   "+lighting.title(),"light")
	btn(x+146,76,35,"−","less")
	box(x+184,76,60,38)
	label(x+194,100,str(lighting.strength)+"%",14,GOLD)
	btn(x+247,76,35,"+","more")
	if observer:
		btn(883,76,56,"Putar","turn")


func box(x,y,w,h,c=INK):
	ui.draw_rect(Rect2(x+3,y+4,w-6,h),Color("101929"))
	ui.draw_rect(Rect2(x,y+3,w,h-6),Color("101929"))
	ui.draw_rect(Rect2(x+3,y,w-6,h),Color("101929"))
	ui.draw_rect(Rect2(x+3,y+3,w-6,h-6),c)
	ui.draw_rect(Rect2(x+4,y+3,w-8,2),c.lightened(0.25))
	ui.draw_rect(Rect2(x+4,y+h-5,w-8,2),c.darkened(0.25))

func label(x,y,value,size=15,c=PALE):
	ui.draw_string(ThemeDB.fallback_font,Vector2(x,y),str(value),HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func icon(id,x,y):
	ui.draw_texture(icons[id],Vector2(x,y))

func btn(x,y,w,title,id,active=false,glyph="",h=38):
	var rect=Rect2(x,y,w,h)
	var hover=rect.has_point(get_local_mouse_position()) and (!confirm or id.begins_with("mode"))
	box(x,y,w,h,Color("ffcb65") if active else (Color("427889") if hover else Color("27455a")))
	var pad=0
	if glyph!="":
		icon(glyph,x+6,y+int((h-24)/2))
		pad=29
	ui.draw_string(ThemeDB.fallback_font,Vector2(x+pad,y+int(h/2)+5),title,HORIZONTAL_ALIGNMENT_CENTER,w-pad,14,INK if active else PALE)
	buttons.append([rect,id])

func relation(id):
	if !id: return "-"
	for person in game.s.folk:
		if person.id==id: return person.title.get_slice(" ",0)
	return "Alm. #"+str(id)

func relation_ink(s,t):
	if t.war: return Color("ff7e67")
	if s.get("allies",[false,false,false])[t.id]: return MINT
	return GOLD if s.relations[t.id]>=55 else PALE

func hud(s):
	buttons.clear()
	box(12,10,376,56)
	icon("seed",25,25)
	label(55,45,"WORLDSEED",18,GOLD)
	label(190,33,"Tahun %d   /   %s"%[1+int(s.tick/4),["Semi","Panas","Gugur","Dingin"][s.tick%4]],15)
	label(190,53,"%d warga    %d satwa"%[s.folk.size(),s.animals.size()],13,MINT)
	box(395,10,238,56)
	btn(403,18,75,"Main" if !speed else "Jeda","pause",!speed,"play" if !speed else "pause")
	for i in 3:
		var v=[1,3,8][i]
		btn(482+i*48,18,46,str(v)+"x","x"+str(v),speed==v)
	btn(636,18,88,"Kembali" if s.get("soul",0) else "Lahir","birth",true,"" if s.get("soul",0) else "seed")
	box(727,10,541,56)
	for i in 5:
		var key=["map","book","save","load","new"][i]
		btn(735+i*105,18,103,["Wilayah","Riwayat","Simpan","Muat","Baru"][i],key,show_map if i==0 else history and i==1,key)
	for t in s.towns:
		if !t.pop and t.build.is_empty(): continue
		var x=15+t.id*150
		btn(x,76,144,t.title+"   "+str(t.pop)+("   !" if t.war else ""),"town"+str(t.id),show_panel and selected==t.id)
		ui.draw_rect(Rect2(x+12,91,8,8),COLORS[t.id])
	view_tools()
	box(12,619,1256,89)
	for i in 4:
		btn(22+i*124,633,121,["Amati","Benua","Makhluk","Kuasa"][i],"tab"+str(i),tab==i,["0","map","paw","5"][i],44)
	ui.draw_rect(Rect2(523,632,2,61),Color("476071"))
	if tab==0:
		label(545,651,"Pilih warga atau satwa untuk melihat profilnya.",16,GOLD)
		label(545,678,"Klik tanah untuk melihat permukiman terdekat.",14,MINT)
		label(1020,652,"Lahir %d   Wafat %d"%[s.births,s.deaths],14)
		label(1020,677,"Transaksi %d"%s.deals,14)
	else:
		var items=GROUPS[tab]
		var per_page=6 if tab==1 else 8
		var pages=maxi(1,ceili(items.size()/float(per_page)))
		var page=clampi((items.find(tool) if items.has(tool) else 0)/per_page,0,pages-1) if pages>1 else 0
		var shown=items.slice(page*per_page,mini(items.size(),(page+1)*per_page))
		var bw=78
		var step=80
		for i in shown.size():
			var k=shown[i]
			btn(539+i*step,633,bw,TOOLS[k],str(k),tool==k,str(k),44)
		if pages>1:
			btn(539+shown.size()*step,633,62,(">" if page<pages-1 else "<"),"page"+str(page),false,"",44)
		if tab==1 and tool!=4:
			ui.draw_rect(Rect2(1026,637,2,35),Color("476071"))
			for i in 3: btn(1040+i*70,633,66,["Kecil","Sedang","Besar"][i],"size"+str(i),brush==i,"",44)
		var hint="Seret untuk melukis medan. Klik untuk menanam pohon."
		if tool==13: hint="Seret di daratan untuk membuat danau. Sisakan tepian. Tutup lagi dengan Tanah."
		elif tool==14: hint="Seret untuk menggambar sungai tipis di daratan."
		elif tab==2: hint="Klik daratan untuk ras/manusia dan hewan darat, klik air untuk ikan dan buaya. Pilih Amati untuk profil."
		elif tab==3: hint="Pilih lokasi atau wilayah. Diplomasi dan pajak perlu pemerintahan."
		label(546,697,hint,13,MINT)
	label(31,697,"Seret kanan   /   Roda zoom   /   Q E putar   /   Spasi jeda" if observer else "Seret kanan   /   Roda zoom   /   V kamera   /   L cahaya",13,MINT)
	if show_map and !show_panel:
		box(948,78,317,148)
		label(966,108,"Hubungan kerajaan",17,GOLD)
		for t in s.towns:
			var other=s.towns[(t.id+1)%3]
			var status="Belum berdiri"
			if t.king and other.king:
				status="Invasi" if t.war else ("Sekutu" if s.get("allies",[false,false,false])[t.id] else ("Akrab" if s.relations[t.id]>=55 else "Netral"))
				for trip in s.get("journeys",[]):
					if trip.edge==t.id and !trip.back and !trip.war: status="Utusan"
			label(966,139+t.id*30,t.title+" / "+other.title,14)
			label(1106,139+t.id*30,status,14,relation_ink(s,t))
			if t.king and other.king: label(1212,139+t.id*30,str(s.relations[t.id]),14)
	if history:
		box(14,122,420,466)
		label(34,155,"Kronik pulau   /   "+str(s.world),19,GOLD)
		for i in mini(16,s.news.size()): label(34,185+i*25,s.news[i].left(51),14)
	else:
		box(14,580,421,37)
		label(29,605,s.news[0].left(50),14,GOLD)
	if show_panel:
		var t=s.towns[selected]
		var b=s.towns[(selected+1)%3]
		box(972,78,294,379)
		btn(1216,90,36,"X","close")
		if target>=0: label(993,117,t.title+"  /  "+game.stage(t),17,COLORS[selected])
		var leader="-"
		var focus=null
		for a in s.folk:
			if a.id==t.king: leader=a.title
			if a.id==target: focus=a
		if target<0:
			for animal in s.animals:
				if animal.id==target: focus=animal
		if target>=0: label(993,145,"Pemimpin   "+leader)
		elif focus:
			icon(str(focus.art-2),993,96)
			label(1028,115,game.species(focus.art).name+" liar",19,GOLD)
		else: label(993,116,"Satwa sudah pergi",16,GOLD)
		if focus:
			var a=focus
			icon("heart",990,194)
			label(1021,213,"HP %d"%a.hp)
			ui.draw_rect(Rect2(1090,201,150,10),Color("354759"))
			ui.draw_rect(Rect2(1090,201,1.5*clampi(a.hp,0,100),10),MINT)
			var kind_line=""
			if a.id>0: kind_line="   /   "+game.RACES[a.get("race",0)]+" • "+game.JOB[a.job]
			else:
				var sp=game.species(a.art)
				var diet={"herbivore":"Herbivora","predator":"Predator","omnivore":"Omnivora","prey":"Mangsa"}.get(sp.diet,sp.diet)
				kind_line="   /   "+diet+" • "+{"land":"Darat","water":"Air","shore":"Pesisir"}.get(sp.habitat,"")
			label(993,176,a.title+kind_line,17,GOLD)
			var tal=a.get("talent",0) if a.id>0 else 0
			var tal_txt="Bakat "+game.TALENTS[tal] if tal>0 else "Tanpa bakat langka"
			label(993,243,"Usia %d tahun     Sifat %s"%[a.age,game.TRAITS[a.trait]],15,MINT)
			label(993,263,tal_txt,14,GOLD if tal>0 else MINT)
			var state=a.get("action","")
			var activity={"confused":"Menengok kebingungan","talk":"Mengobrol","argue":"Berselisih","fight":"Bertempur","salute":"Bertemu utusan","march":"Berbaris","axe":"Menebang","pick":"Menambang","hoe":"Mencangkul","hammer":"Membangun","dig":"Menggali","fish":"Memancing","guard":"Berjaga","weave":"Menenun","sew":"Menjahit","trade":"Berdagang","forge":"Menempa","bow":"Berburu","carry":"Mengangkut"}
			label(993,285,activity.get(state,"Berjalan" if a.path.size() else "Beristirahat")+"   /   %d px/s"%game.pace(a),14)
			if a.id>0:
				var children=s.folk.filter(func(v):return a.id in v.parents).size()
				var lines=["Koin %d    Anak hidup %d"%[a.money,children],"Pasangan   "+relation(a.mate),"Orang tua   "+("Tidak tercatat" if a.parents.is_empty() else " & ".join(a.parents.map(relation))),"Teman %s    Rival %s"%[relation(a.friend),relation(a.rival)],game.QUALITY[a.quality]+"   /   daya tahan "+str(maxi(0,a.wear))]
				for i in lines.size(): label(993,315+i*31,lines[i])
		elif target>=0:
			label(993,171,"Warga %d    Bahagia %d%%"%[t.pop,t.mood])
			label(993,197,"Kas %d    Pajak %d%%"%[t.cash,roundi(t.tax*100)])
			label(993,233,"Komoditas          Stok       Harga",14,MINT)
			for i in 3:
				label(993,260+26*i,game.GOODS[i])
				label(1117,260+26*i,t.stock[i])
				label(1184,260+26*i,str(t.price[i])+" koin",15,GOLD)
			label(993,350,"%d bangunan    Militer %d"%[t.build.size(),t.arms])
			label(993,380,"Serat %d    Kain %d    Baju %d"%[t.fiber,t.cloth,t.garments.size()],14,MINT)
			if t.get("project",{}).size(): label(993,408,game.BUILD_NAMES[t.project.kind]+" / "+game.PHASES[t.project.phase],14,GOLD)
			elif t.get("need","")!="": label(993,408,t.need,13,GOLD)
			else: label(993,408,b.title+"   "+("Perang" if t.war else ("Sekutu" if s.get("allies",[false,false,false])[selected] else ("Bersahabat" if s.relations[selected]>=55 else "Damai")))+"    "+str(s.relations[selected]),18,GOLD)
			label(993,437,"Air %d    Batu %d"%[t.water,t.stone] if !t.king else "Baju terjual di pulau   "+str(s.sold),14)
	if confirm:
		box(312,208,656,216)
		label(337,249,"Mulai dunia baru",22,GOLD)
		label(337,279,"Pilih kondisi awal. Dunia aktif yang belum disimpan akan diganti.",15)
		for i in 4: btn(337+154*i,305,149,game.MODES[i],"mode"+str(i),i==1)
		btn(337,354,190,"Laut kosong","mode4",false,"3")
		label(550,378,"Bentuk benua sendiri    /    Esc untuk batal",14,MINT)
	if clock<until and !confirm:
		box(312,524,656,44)
		label(330,552,msg,15,GOLD)
