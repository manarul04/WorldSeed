extends Node3D
# Perspective scene. Map X/Y become X/Z, one map pixel per world unit.
var main
var player
var camera=Camera3D.new()
var atlas=preload("res://life_atlas.gd").new()
var sheet=SubViewport.new()
var floor_view=SubViewport.new()
var terrain=Sprite2D.new()
var yaw=0.0
var distance=172.0
var sprites=[]
var used=0
var focus=Vector2.ZERO
var greeting=0.0
var work={}
var flower
var marker
var candidates=[]
var old_speed=1
var free_view=false
const LEAN=0.41

# Tilt the upright quads partway toward the lens, around their feet.
func anchor(p,altitude):
	if !free_view: return Vector3(p.x,altitude,p.y)
	var offset=Vector2.UP.rotated(-yaw)*sin(LEAN)*altitude
	return Vector3(p.x+offset.x,cos(LEAN)*altitude,p.y+offset.y)

var revision=-1
var light_rev=-1
var tree_count=-1
var sheets=[]
var atlases=[]
var path_layer=Node2D.new()
var sites_layer=preload("res://settlement_art.gd").new()

func setup(m,a):
	main=m
	player=a
	old_speed=m.speed
	free_view=a==null
	if free_view:
		focus=m.cam
		yaw=m.god_yaw
	else:
		m.speed=1
		focus=a.p
	add_child(camera)
	camera.current=true
	camera.fov=30 if free_view else 41
	camera.near=1
	camera.far=6400 if free_view else 980
	var env=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("c9eee1")
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_light_color=env.background_color
	env.fog_depth_begin=distance+50
	env.fog_depth_end=distance+540
	env.fog_depth_curve=1.25
	camera.environment=env
	for screen in [sheet,floor_view]:
		screen.disable_3d=true
		screen.transparent_bg=true
		screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		add_child(screen)
	sheet.size=Vector2i(atlas.COLS*atlas.CELL,atlas.ROWS*atlas.CELL+atlas.SITE)
	sheet.add_child(atlas)
	atlas.setup(self)
	sheets.append(sheet)
	atlases.append(atlas)
	floor_view.size=Vector2i(1800,1200)
	terrain.centered=false
	terrain.scale=Vector2(2,2)
	terrain.texture=main.ground
	terrain.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	terrain.material=main.terrain_layer.material
	floor_view.add_child(terrain)
	floor_view.add_child(path_layer)
	path_layer.draw.connect(draw_paths)
	sites_layer.game=m.game
	sites_layer.architecture=m.architecture
	floor_view.add_child(sites_layer)
	sites_layer.draw.connect(draw_sites)
	var plane=MeshInstance3D.new()
	plane.mesh=PlaneMesh.new()
	plane.mesh.size=Vector2(1800,1200)
	plane.position=Vector3(900,0,600)
	var mat=StandardMaterial3D.new()
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_texture=floor_view.get_texture()
	mat.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	plane.material_override=mat
	add_child(plane)
	# Continue the sea beyond the map edge.
	var ocean=MeshInstance3D.new()
	ocean.mesh=PlaneMesh.new()
	ocean.mesh.size=Vector2(16000,16000)
	ocean.position=Vector3(900,-0.25,600)
	var water=StandardMaterial3D.new()
	water.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	water.albedo_color=Color("246d87")
	ocean.material_override=water
	add_child(ocean)
	var img=Image.create_empty(9,7,false,Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(4,2,1,5),Color("406b32"))
	img.fill_rect(Rect2i(1,4,3,2),Color("669833"))
	img.fill_rect(Rect2i(5,4,3,1),Color("e4e879"))
	img.fill_rect(Rect2i(2,1,5,2),Color("fff7cb"))
	img.fill_rect(Rect2i(3,0,3,4),Color("fff7cb"))
	img.set_pixel(4,2,Color("ffb93c"))
	flower=ImageTexture.create_from_image(img)
	var ring=Image.create_empty(42,42,false,Image.FORMAT_RGBA8)
	for y in 42:
		for x in 42:
			var d=Vector2(x-20.5,y-20.5).length()
			if d>17 and d<20: ring.set_pixel(x,y,Color("fff3a3"))
	marker=ImageTexture.create_from_image(ring)
	refresh(0.0)

func draw_sites():
	main.lighting.resident_shadows(sites_layer,Rect2(0,0,1800,1200))
	for t in main.game.s.towns:
		if free_view and main.show_map and t.king:
			sites_layer.draw_circle(t.p,242,Color(main.COLORS[t.id],0.22))
			var other=main.game.s.towns[(t.id+1)%3]
			if other.king:
				sites_layer.draw_dashed_line(t.p,other.p,main.relation_ink(main.game.s,t),3.0/main.zoom,9.0/main.zoom)
		if t.pop and t.build.size()<4:
			var p=t.p+Vector2(0,10)
			sites_layer.draw_site(t,p)
			sites_layer.hearth(t,p,"ground")
		if !t.get("project",{}).is_empty(): sites_layer.draw_project(t.project,"ground")

func draw_paths():
	var bounds=Rect2(0,0,1800,1200)
	main.lighting.meadow(path_layer,bounds)
	for t in main.game.s.towns:
		for j in t.build.size():
			main.lighting.trail(path_layer,main.road(t,j))
	main.lighting.ground_shadows(path_layer,Transform2D.IDENTITY,bounds)

func card(tex,p,pixel,height,rect=Rect2(),flat=false):
	if used==sprites.size():
		var sprite=Sprite3D.new()
		sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sprite.shaded=false
		add_child(sprite)
		sprites.append(sprite)
	var node=sprites[used]
	used+=1
	node.visible=true
	node.texture=tex
	node.region_enabled=rect.has_area()
	if rect.has_area(): node.region_rect=rect
	node.pixel_size=pixel
	node.position=Vector3(p.x,height,p.y) if flat else anchor(p,height)
	node.rotation=Vector3(-PI/2 if flat else (-LEAN if free_view else 0.0),0 if flat else yaw,0)
	node.modulate=Color.WHITE
	node.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED if flat else SpriteBase3D.ALPHA_CUT_DISCARD
	node.render_priority=0
	return node

func shade(p,width):
	var sh=card(main.wild.contact,p,width*1.18/main.wild.contact.get_width(),0.16,Rect2(),true)
	sh.modulate=Color(1,1,1,0.85)

func hidden_by_camera(p,size):
	var gap=(p-focus).rotated(yaw)
	return !free_view and gap.y>0 and gap.y<distance and gap.y*0.56<size.y+12 and absf(gap.x)<size.x*0.52+13

func standing(tex,p,scale_px,angle=0.0):
	var size=tex.get_size()*scale_px
	var offset=(p-focus).rotated(yaw)
	var depth=offset.y
	# Cut away scenery in the line of sight to the controlled resident.
	var block=hidden_by_camera(p,size)
	if !free_view and (depth>distance+35 or depth< -555): return
	shade(p,size.x*0.8)
	var sprite=card(tex,p,scale_px,size.y*0.5)
	if block:
		sprite.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
		sprite.modulate.a=0.12+0.88*smoothstep(size.x*0.34,size.x*0.52+13,absf(offset.x))
	if angle!=0:
		sprite.rotation.z=angle
		sprite.position=anchor(p,cos(angle)*size.y*0.5)
		sprite.position+=Vector3(cos(yaw),0,-sin(yaw))*(-sin(angle)*size.y*0.5)

func visible_point(p):
	var q=(p-focus).rotated(yaw)
	if free_view:
		var z=distance-q.y*0.77
		return z>0 and absf(q.x)<z*0.55+116 and q.y> -distance*0.81-180 and q.y<distance*0.34+191
	return q.y<distance-22 and q.y> -535 and absf(q.x)<85+(distance-q.y)*0.82

func position_camera():
	if free_view:
		focus=main.cam
		yaw=main.god_yaw
		distance=360.0/(tan(deg_to_rad(camera.fov*0.5))*main.zoom)
		var pitch=deg_to_rad(40.0)
		var center=Vector3(focus.x,0,focus.y)
		var offset=Vector2.DOWN.rotated(-yaw)*distance*cos(pitch)
		camera.position=center+Vector3(offset.x,distance*sin(pitch),offset.y)
		camera.look_at(center,Vector3.UP)
		camera.environment.fog_depth_begin=distance*1.09
		camera.environment.fog_depth_end=distance*1.98
	else:
		var lift=0.48+0.13*smoothstep(140,270,distance)
		var to_cam=Vector2.DOWN.rotated(-yaw)*distance
		camera.position=Vector3(focus.x+to_cam.x,14+distance*lift,focus.y+to_cam.y)
		camera.look_at(Vector3(focus.x,16,focus.y),Vector3.UP)
		camera.environment.fog_depth_begin=distance+65
		camera.environment.fog_depth_end=distance+500
	camera.environment.fog_light_color=main.lighting.haze()

# Keep everyone visible in the free camera, growing the shared texture pool only when needed.
func actor_pages(count):
	var needed=maxi(1,ceili(float(count)/(atlas.COLS*atlas.ROWS)))
	while sheets.size()<needed:
		var page=SubViewport.new()
		page.disable_3d=true
		page.transparent_bg=true
		page.size=sheet.size
		add_child(page)
		var layer=preload("res://life_atlas.gd").new()
		page.add_child(layer)
		layer.setup(self)
		sheets.append(page)
		atlases.append(layer)
	for i in atlases.size():
		sheets[i].render_target_update_mode=SubViewport.UPDATE_ALWAYS if i<needed else SubViewport.UPDATE_DISABLED
		atlases[i].actors.clear()
		if i<needed: atlases[i].queue_redraw()

func refresh(dt):
	var g=main.game
	var s=g.s
	var now=s.get("motion",0.0)
	if !free_view: focus=focus.lerp(player.p,1-exp(-14*dt))
	position_camera()
	terrain.material.set_shader_parameter("seconds",main.clock)
	if main.refresh_roads() or revision!=main.ground_revision or tree_count!=s.trees.size() or light_rev!=main.lighting.revision:
		revision=main.ground_revision
		tree_count=s.trees.size()
		light_rev=main.lighting.revision
		path_layer.queue_redraw()
	sites_layer.queue_redraw()
	used=0
	atlas.sites.clear()
	atlas.actors.clear()
	var hits={}
	for t in s.towns:
		if t.has("chop"): hits[t.chop.p]=sin(now*28)*0.06*maxf(0,cos((t.chop.elapsed-0.8)*TAU/1.55))**6
		for j in t.build.size():
			var p=t.p+g.lot(t,j)
			if !visible_point(p): continue
			var tex=main.architecture[t.build[j]][(s.world+t.id+j)%3]
			if t.build[j]==8:
				card(tex,p-Vector2(0,tex.get_height()*0.25),0.5,0.22,Rect2(),true)
			else: standing(tex,p,0.5)
		if t.build.size()>=6 and g.tile(t.port)==0 and visible_point(t.port):
			var dock=main.architecture[10][0]
			card(dock,t.port-Vector2(0,dock.get_height()*0.25),0.5,0.22,Rect2(),true)
		if t.fire and t.build.size()<4 and visible_point(t.p):
			atlas.sites.append({"p":t.p+Vector2(0,10),"town":t})
		if !t.get("project",{}).is_empty() and visible_point(t.project.p):
			atlas.sites.append(t.project)
	for i in atlas.sites.size():
		var site=atlas.sites[i]
		var local=(site.p-focus).rotated(yaw)
		if !free_view and site.has("kind") and local.y>0 and absf(local.x)<55 and local.y<distance: continue
		card(sheet.get_texture(),site.p,1.0,atlas.SITE/2-28,atlas.site_region(i))
	for node in s.trees:
		var p=node[0]
		if !visible_point(p): continue
		var tex=main.wild.terrain[node[1]][posmod(hash(Vector2i(p)),3)]
		var breeze=0.009*sin(main.clock*1.5+p.x*0.047+p.y*0.03) if node[1]!=3 else 0.0
		standing(tex,p,(32.0 if node[1]==3 else 46.0+int(p.x)%23)/tex.get_width(),hits.get(p,0)+breeze)
	for stump in s.get("stumps",[]):
		if !visible_point(stump.p): continue
		standing(main.wild.stump,stump.p,1.1)
		if stump.age<0.83:
			var tex=main.wild.terrain[stump.art][posmod(hash(Vector2i(stump.p)),3)]
			standing(tex,stump.p,(46.0+int(stump.p.x)%23)/tex.get_width(),1.5*smoothstep(0,0.83,stump.age))
	for i in 400:
		var p=main.lighting.patches[i*7]
		if visible_point(p) and g.tile(p)>=2: card(flower,p,0.8,2.8)
	candidates.clear()
	for a in s.folk+s.animals+s.cargo:
		if visible_point(a.p): candidates.append(a)
	for fire in s.fires:
		if visible_point(fire.p): candidates.append({"p":fire.p,"art":15})
	if !free_view and candidates.size()>atlas.COLS*atlas.ROWS:
		candidates.sort_custom(func(a,b):return a.p.distance_squared_to(player.p)<b.p.distance_squared_to(player.p))
		candidates.resize(atlas.COLS*atlas.ROWS)
		if !candidates.has(player): candidates[-1]=player
	actor_pages(candidates.size())
	for idx in candidates.size():
		var a=candidates[idx]
		var page=idx/(atlas.COLS*atlas.ROWS)
		var layer=atlases[page]
		var i=layer.actors.size()
		layer.actors.append(a)
		if a.get("art",0) not in [11,15,21,24]: shade(a.p,18 if a.get("age",20)>=16 else 13)
		var actor=card(sheets[page].get_texture(),a.p,0.5,atlas.CELL*0.25-atlas.FOOT*0.5,atlas.region(i))
		var relative=(a.p-focus).rotated(yaw)
		if !free_view and a!=player and relative.y>=0 and relative.y<54 and absf(relative.x)<16:
			actor.alpha_cut=SpriteBase3D.ALPHA_CUT_DISABLED
			actor.modulate.a=0.24+0.76*smoothstep(8,16,absf(relative.x))
	if !free_view: card(marker,player.p,0.5,0.32,Rect2(),true)
	atlas.queue_redraw()
	for j in range(used,sprites.size()): sprites[j].visible=false

func passable(p):
	var g=main.game
	if !Rect2(2,2,1796,1196).has_point(p) or g.land.is_point_solid(g.cell(p)): return false
	for obj in g.s.trees:
		var radius=10.0 if obj[1]==3 else 6.0
		if obj[0].distance_squared_to(p)<radius*radius and p.distance_squared_to(obj[0])<player.p.distance_squared_to(obj[0]): return false
	return true

func walk(direction,dt):
	var before=player.p
	player.erase("wave_lift")
	if !player.has("arrival") and direction.length()>0:
		var delta=direction.normalized().rotated(-yaw)*dt*main.game.pace(player)*lerpf(0.62,1.1,minf(1,player.age/16.0))
		for step in [Vector2(delta.x,0),Vector2(0,delta.y)]:
			if passable(player.p+step): player.p+=step
	var shift=player.p-before
	player.walking=shift.length_squared()>0.000001
	if player.walking:
		work.clear()
		greeting=0
		player.steps+=shift.length()
		player.dir=shift.normalized()
		player.face=(1 if shift.x>0 else 3) if absf(shift.x)>absf(shift.y) else (0 if shift.y>0 else 2)
	if greeting>0:
		player.action="salute"
		player.wave_lift=smoothstep(0.0,0.22,1.35-greeting)*smoothstep(0.0,0.22,greeting)
		greeting=maxf(0,greeting-dt)

func nearby():
	var best=null
	var limit=38.0
	for a in main.game.s.folk:
		if a.id==player.id or a.hp<=0: continue
		var d=a.p.distance_to(player.p)
		if d<limit and main.game.tile(a.p.lerp(player.p,0.5)):
			best=a
			limit=d
	return best

func greet():
	if !main.speed or greeting>0 or player.has("arrival"): return
	work.clear()
	greeting=1.35
	var a=nearby()
	player.action="salute"
	if a==null:
		main.toast("Kamu melambai. Dekati warga untuk berkenalan.")
		return
	player.face=1 if a.p.x>=player.p.x else 3
	var g=main.game
	if a.friend!=player.id or player.friend!=a.id: g.encounters._settle(g,player,a,false)
	main.toast("Salam dari "+a.title+"   /   "+g.JOB[a.job]+"   /   "+g.s.towns[a.home].title)

func profession():
	if player.age<16 or main.game.s.towns[player.home].build.size()<4:
		main.toast("Pilih pekerjaan mulai usia 16 tahun setelah desa berdiri.")
		return
	var jobs=[0,1,2,3,4,5,6,9,10,11]
	player.job=jobs[(jobs.find(player.job)+1)%jobs.size()]
	main.toast("Pekerjaanmu   /   "+main.game.JOB[player.job])

func handle(e):
	if e is InputEventKey and e.pressed and !e.echo:
		match e.keycode:
			KEY_ESCAPE: main.leave_life()
			KEY_SPACE: main.command("pause")
			KEY_E: greet()
			KEY_J: profession()
			KEY_F: gather()
			KEY_1: main.speed=1
			KEY_3: main.speed=3
			KEY_8: main.speed=8
	if e is InputEventMouseButton and e.pressed:
		if e.button_index==MOUSE_BUTTON_LEFT:
			for b in main.buttons:
				if b[0].has_point(e.position):
					main.command(b[1])
					return
		if e.button_index==MOUSE_BUTTON_WHEEL_UP: distance=maxf(102,distance-14)
		if e.button_index==MOUSE_BUTTON_WHEEL_DOWN: distance=minf(300,distance+14)
	if e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_RIGHT:
		yaw-=e.relative.x*0.006

func gather():
	if !main.speed or !work.is_empty() or player.has("arrival"): return
	if player.age<16:
		main.toast("Kamu bisa membantu menebang mulai usia 16 tahun.")
		return
	var g=main.game
	var t=g.s.towns[player.home]
	var closest=28.0
	var target=null
	for tree in g.s.trees:
		if tree[1]==3: continue
		var d=tree[0].distance_to(player.p)
		if d>=closest or !g.tile(player.p.lerp(tree[0],0.5)): continue
		if g.s.towns.any(func(v):return v.get("logging",{}).get("tree")==tree[0] or v.site.get("felling",{}).get("tree")==tree[0] or v.get("project",{}).get("clear",{}).get("tree")==tree[0]): continue
		closest=d
		target=tree[0]
	if target==null or target.distance_to(t.p)>465:
		main.toast("Dekati pohon yang belum digarap di sekitar "+t.title+".")
		return
	var point=target+Vector2(-15 if player.p.x<target.x else 15,7)
	if !passable(point) or g.land.get_point_path(g.cell(player.p),g.cell(point)).is_empty():
		main.toast("Coba dekati dari sisi pohon yang lain.")
		return
	greeting=0
	work={"tree":target,"spot":point,"time":0.0,"timber":true}

func tend(dt):
	if work.is_empty(): return
	var g=main.game
	var t=g.s.towns[player.home]
	if !g.s.trees.any(func(obj):return obj[0]==work.tree):
		work.clear()
		return
	if player.p.distance_to(work.spot)>1.4:
		var step=player.p.move_toward(work.spot,dt*36)
		if !passable(step):
			main.toast("Jalur tertutup. Coba dari sisi lain.")
			work.clear()
			return
		player.dir=(step-player.p).normalized()
		player.walking=true
		player.steps+=player.p.distance_to(step)
		player.p=step
		return
	if g.forestry.swing(g,t,player,work,dt):
		if g.forestry.cut(g,t,work.tree):
			var qty=mini(8,420-t.stock[1])
			t.stock[1]+=qty
			var wage=mini(2,t.cash) if qty>0 else 0
			t.cash-=wage
			player.money+=wage
			main.toast("%s menerima %d kayu. Upahmu %d koin."%[t.title,qty,wage])
		work.clear()

func update(dt):
	yaw+=dt*1.8*(int(Input.is_key_pressed(KEY_Q))-int(Input.is_key_pressed(KEY_R)))
	if main.speed:
		var move=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
		walk(move+Input.get_vector("ui_left","ui_right","ui_up","ui_down"),minf(dt,0.1))
		tend(minf(dt,0.1))
	refresh(dt)

func hud():
	var m=main
	var g=m.game
	var t=g.s.towns[player.home]
	m.buttons.clear()
	m.view_tools()
	m.box(16,16,348,91)
	m.icon("seed",30,31)
	m.label(65,49,player.title,21,m.GOLD)
	m.label(65,73,"%s    /    %d tahun    /    %s"%[g.RACES[player.race],player.age,"Raja" if player.id==t.king else g.JOB[player.job]],14)
	m.icon("heart",29,72)
	m.ui.draw_rect(Rect2(65,84,158,7),Color("3a5464"))
	m.ui.draw_rect(Rect2(65,84,158*clampf(player.hp/(100.0*g.RACE_MOD[player.race].hp),0,1),7),m.MINT)
	m.label(241,93,"%d koin"%player.money,14,m.GOLD)
	m.box(934,16,330,59)
	m.btn(943,26,87,"Simpan","save",false,"save")
	m.btn(1034,26,80,"Jeda" if m.speed else "Main","pause",!m.speed)
	m.btn(1118,26,136,"Mode dewa","ascend",false,"map")
	m.box(16,616,1248,87)
	m.label(37,649,t.title+"   /   "+g.stage(t)+"   /   Tahun "+str(1+int(g.s.tick/4))+"   /   "+str(m.speed)+"x",17,m.GOLD)
	m.label(37,681,"WASD  Jalan      Q / R  Putar      Roda  Zoom      E  Sapa      F  Tebang      J  Profesi      1 / 3 / 8  Waktu      Esc  Mode dewa",15,m.MINT)
	var family=" & ".join(player.parents.map(m.relation))
	m.label(568,648,"Orang tua   "+family,14)
	var person=nearby()
	if person: m.label(954,648,"E   Sapa "+person.title,15,m.GOLD)
	if m.clock<m.until:
		m.box(294,553,692,43)
		m.label(313,581,m.msg,16,m.GOLD)
