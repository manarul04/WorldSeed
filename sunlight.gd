extends Node2D
# All light controls are display settings. They never use the simulation's clock or RNG.
const NAMES=["Pagi","Siang","Senja","Malam"]
const SHADE=[Vector3(0.68,0.79,0.84),Vector3(0.71,0.84,0.92),Vector3(0.63,0.57,0.75),Vector3(0.24,0.34,0.59)]
const SUN=[Vector3(1.18,1.09,0.92),Vector3(1.11,1.10,1.01),Vector3(1.28,0.93,0.68),Vector3(0.46,0.56,0.83)]
const MIST=[Color("f6e8bb"),Color("c7e3dc"),Color("e9a681"),Color("6a82ad")]
const CAST=[Vector2(0.65,0.29),Vector2(0.21,0.16),Vector2(-0.79,0.35),Vector2(0.4,0.21)]
var mode=0
var fade=1.0
var start_sun=SUN[0]
var start_shade=SHADE[0]
var start_mist=MIST[0]
var start_night=0.0
var start_bloom=0.14
const LANTERNS=[0.14,0.065,0.59,1.0]
var strength=90
var revision=0
var main
var grade=ColorRect.new()
var shine=Node2D.new()
var glow
var shadows={}
var foliage=[]
var bloom=0.0
var patches=[]

func title():
	return "Cahaya  "+NAMES[mode]

func transition():
	return smoothstep(0.0,1.0,fade)

func night_amount():
	return lerpf(start_night,1.0 if mode==3 else 0.0,transition())

func lamp_amount():
	return lerpf(start_bloom,LANTERNS[mode],transition())

func cycle():
	# When cycling quickly, take the current blend as the new starting colour.
	start_sun=start_sun.lerp(SUN[mode],transition())
	start_shade=start_shade.lerp(SHADE[mode],transition())
	start_mist=start_mist.lerp(MIST[mode],transition())
	start_night=night_amount()
	start_bloom=lamp_amount()
	fade=0.0
	mode=(mode+1)%NAMES.size()
	revision+=1

func adjust(delta):
	strength=clampi(strength+int(delta)*10,0,100)
	revision+=1

func haze():
	return Color("c4ddd9").lerp(start_mist.lerp(MIST[mode],transition()),strength*0.01)

func periodic_noise(noise,p,frequency):
	var u=smoothstep(0,128,p.x)
	var v=smoothstep(0,128,p.y)
	var a=noise.get_noise_2dv(p*frequency)
	var b=noise.get_noise_2dv((p-Vector2(128,0))*frequency)
	var c=noise.get_noise_2dv((p-Vector2(0,128))*frequency)
	var d=noise.get_noise_2dv((p-Vector2(128,128))*frequency)
	return lerpf(lerpf(a,b,u),lerpf(c,d,u),v)

func setup(m):
	main=m
	m.add_child(self)
	z_index=4
	grade.mouse_filter=Control.MOUSE_FILTER_IGNORE
	grade.size=Vector2(1280,720)
	grade.material=ShaderMaterial.new()
	grade.material.shader=preload("res://sunlight.gdshader")
	add_child(grade)
	shine.material=CanvasItemMaterial.new()
	shine.material.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	shine.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(shine)
	shine.draw.connect(emit_lights)
	var noise=FastNoiseLite.new()
	noise.seed=914
	noise.frequency=0.022
	var cloud=Image.create_empty(128,128,false,Image.FORMAT_RGBA8)
	var halo=Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var p=Vector2(x,y)
			var q=(p-Vector2(47.5,47.5))/48.0
			if x<96 and y<96:
				var a=maxf(0,1.0-q.length())
				halo.set_pixel(x,y,Color(1,1,1,a*a*(0.55+0.45*a)))
			cloud.set_pixel(x,y,Color(0.5+periodic_noise(noise,p,1.0)*0.86,0.5+periodic_noise(noise,p,5.2)*0.82,0.0))
	glow=ImageTexture.create_from_image(halo)
	grade.material.set_shader_parameter("canopy",ImageTexture.create_from_image(cloud))
	make_grass()

func refresh():
	grade.visible=strength>0
	shine.visible=strength>0
	if !strength: return
	var mat=grade.material
	var view=main.life if main.life else main.observer
	var origin=main.cam+(Vector2(640,360)-main.ORIGIN)/main.zoom
	var dx=Vector2(1280.0/main.zoom,0)
	var dy=Vector2(0,720.0/main.zoom)
	var slope=0.0
	if view:
		var camera=view.camera
		var forward=-camera.global_transform.basis.z
		var scale=2.0*tan(deg_to_rad(camera.fov*0.5))
		var dist=camera.position.y/maxf(0.01,-forward.y)
		origin=Vector2(camera.position.x+dist*forward.x,camera.position.z+dist*forward.z)
		dx=Vector2(1280.0/720*dist*scale,0).rotated(-view.yaw)
		dy=Vector2(0,dist*scale/(-forward.y)).rotated(-view.yaw)
		slope=scale*sqrt(maxf(0.0,1.0-forward.y*forward.y))/(-forward.y)
	mat.set_shader_parameter("center",origin)
	mat.set_shader_parameter("across",dx)
	mat.set_shader_parameter("down",dy)
	mat.set_shader_parameter("foreshortening",slope)
	mat.set_shader_parameter("ambient",start_shade.lerp(SHADE[mode],transition()))
	mat.set_shader_parameter("direct",start_sun.lerp(SUN[mode],transition()))
	mat.set_shader_parameter("night",night_amount())
	mat.set_shader_parameter("wind",main.clock)
	mat.set_shader_parameter("power",strength*0.01)
	bloom=lamp_amount()*strength*0.01
	shine.queue_redraw()

func light_at(p,height,radius,intensity,width=1.0):
	var pt=main.project(p,height)
	if !Rect2(-130,-100,1540,920).has_point(pt): return
	var view=main.life if main.life else main.observer
	var px=main.zoom
	if view:
		px=pt.distance_to(main.project(p+Vector2.RIGHT.rotated(-view.yaw),height))
	var sz=Vector2(width,1)*clampf(px*radius,3,185)
	shine.draw_texture_rect(glow,Rect2(pt-sz,sz*2.0),false,Color(1.0,0.54,0.135,intensity))

func emit_lights():
	var s=main.game.s
	var view=main.life if main.life else main.observer
	var axis=Vector2.RIGHT.rotated(-view.yaw) if view else Vector2.RIGHT
	for t in s.towns:
		if t.fire and t.build.size()<4:
			var fire=t.p+Vector2(0,10)
			var intensity=(0.87+0.09*sin(main.clock*6.8)+0.04*sin(main.clock*17.0))*strength*0.01
			light_at(fire,8,34,(0.24+bloom*0.56)*intensity)
			light_at(fire,2,33,bloom*0.28*intensity,1.6)
		for j in t.build.size():
			var k=t.build[j]
			if k not in [4,5,6,7]: continue
			var p=t.p+main.game.lot(t,j)
			if view and !view.visible_point(p): continue
			if main.life and view.hidden_by_camera(p,main.architecture[k][(s.world+t.id+j)%3].get_size()*0.5): continue
			if k==5:
				for side in [-1,1]: light_at(p+axis*(25*side),22,20,bloom*0.83)
				light_at(p+axis*13,20,13,bloom*0.53)
				if (s.world+t.id+j)%3!=1: light_at(p-axis*3,54,16,bloom*0.65)
			if k==7:
				for side in [-1,1]: light_at(p+axis*56,55,20,bloom*0.65)
				for x in [-23,-1,21]: light_at(p+axis*x,67,16,bloom*0.62)
				for x in [-12,0,12]: light_at(p+axis*x,109,16,bloom*0.54)
			if k==6: light_at(p,21,33,bloom*0.39,1.5)
			light_at(p,3,25,bloom*0.4,1.45)
	for f in s.fires: light_at(f.p,9,42,strength*0.005)
	if main.zoom<0.95 and !main.life: return
	var now=main.clock
	for i in 240:
		var world=patches[i*11]
		var p=world+Vector2(6*sin(now*0.5+i*1.19),3*sin(now*0.78+2*i))
		if view and !view.visible_point(p): continue
		if main.game.tile(p)<2: continue
		var a=sin(now*1.08+i)*0.4+0.58
		var pos=main.project(p,18+10*sin(i+now*0.87))
		if !Rect2(0,0,1280,720).has_point(pos): continue
		var v=a*(0.38+0.62*bloom)*strength*0.01
		shine.draw_texture_rect(glow,Rect2(pos-Vector2(8,8),Vector2(16,16)),false,Color(0.94,1,0.25,v*0.72))
		shine.draw_rect(Rect2(pos.round(),Vector2(2,2)),Color(1,1,0.65,v))

# Low resolution masks follow the real roof and canopy silhouettes, projected onto soil.
func cast(layer,base,p,tex,size):
	if strength==0: return
	if !shadows.has(tex):
		var mask=tex.get_image()
		mask.clear_mipmaps()
		mask.resize(maxi(8,tex.get_width()/8),maxi(8,tex.get_height()/8),Image.INTERPOLATE_BILINEAR)
		mask.resize(tex.get_width()/2,tex.get_height()/2,Image.INTERPOLATE_BILINEAR)
		shadows[tex]=ImageTexture.create_from_image(mask)
	var dir=CAST[mode]
	layer.draw_set_transform_matrix(base*Transform2D(Vector2(0.94,0),-dir,p))
	layer.draw_texture_rect(shadows[tex],Rect2(-size.x/2,-size.y,size.x,size.y),false,Color(0.09,0.13,0.28,strength*0.0038))
	layer.draw_set_transform_matrix(base)

func ground_shadows(layer,base,view):
	for pair in main.game.s.trees:
		var p=pair[0]
		if !view.has_point(p): continue
		var tex=main.wild.terrain[pair[1]][posmod(hash(Vector2i(p)),3)]
		var w=32.0 if pair[1]==3 else 46.0+int(p.x)%23
		cast(layer,base,p,tex,tex.get_size()*(w/tex.get_width()))
	var s=main.game.s
	for t in s.towns:
		for j in t.build.size():
			var k=t.build[j]
			var p=t.p+main.game.lot(t,j)
			if k==8 or !view.has_point(p): continue
			var tex=main.architecture[k][(s.world+t.id+j)%3]
			cast(layer,base,p,tex,tex.get_size()*0.5)

func resident_shadows(layer,rect):
	if strength==0: return
	# Project feet to head on the ground plane, including a smaller cast for children.
	var dir=CAST[mode]
	var ink=Color(0.10,0.12,0.22,0.003*strength)
	for a in main.game.s.folk:
		if !rect.has_point(a.p): continue
		var size=clampf(0.58+0.025*a.age,0.58,1.0)
		var head=dir*23.0*size
		var along=head.normalized()
		var cross=along.orthogonal()
		var end=a.p+head
		var shoulder=end+along*3*size
		var foot=a.p-along*size
		layer.draw_colored_polygon(PackedVector2Array([foot-cross*2*size,(a.p+head*0.62)-cross*4*size,end-cross*5*size,shoulder-cross*3*size,shoulder+cross*3*size,end+cross*5*size,(a.p+head*0.62)+cross*4*size,foot+cross*2*size]),ink)

func make_grass():
	var rng=RandomNumberGenerator.new()
	rng.seed=1301
	for j in 3200:
		patches.append(Vector2(rng.randi_range(8,1791),rng.randi_range(5,1194)))
	for variant in 12:
		var img=Image.create_empty(20,11,false,Image.FORMAT_RGBA8)
		for j in 6:
			var x=rng.randi_range(2,17)
			var y=rng.randi_range(6,9)
			var h=rng.randi_range(2,5)
			img.fill_rect(Rect2i(x-1,y,3,1),Color("475a3659"))
			img.fill_rect(Rect2i(x,y-h,h%2+1,h),Color("47663a98"))
			img.set_pixel(x-1,y-h,Color("c1cc65bf"))
			img.set_pixel(x+1,y-h+1,Color("bac659b2"))
			if variant>7 and j%2==0:
				var c=[Color("fff2bc"),Color("ef9a7b"),Color("f7c04f"),Color("c0a4d9")][variant-8]
				img.fill_rect(Rect2i(x-1,y-h,3,1),c)
				img.set_pixel(x,y-h-1,c.lightened(0.25))
				img.set_pixel(x,y-h,Color("faac4d"))
		foliage.append(ImageTexture.create_from_image(img))

func meadow(layer,rect):
	for j in 3200:
		var p=patches[j]
		if !rect.has_point(p) or main.game.tile(p)<2: continue
		var scale=0.74+0.105*(j%5)
		var size=Vector2(20,11)*scale
		layer.draw_texture_rect(foliage[(j*7)%12],Rect2(p-size*0.5,size),false)

func trail(layer,path):
	if path.size()<2: return
	layer.draw_polyline(path,Color("796440a6"),16)
	layer.draw_polyline(path,Color("ae8654"),14)
	layer.draw_polyline(path,Color("c5a46d"),10)
	for i in range(1,path.size()):
		var a=path[i-1]
		var b=path[i]
		var side=(b-a).normalized().orthogonal()
		for j in range(0,roundi(a.distance_to(b)),4):
			var pt=a.move_toward(b,j)
			var code=posmod(hash(Vector2i(pt)),43)
			var q=(pt+side*(code%13-6)).round()
			var size=Vector2(2+code%4,2)
			layer.draw_rect(Rect2(q+Vector2.DOWN,size),Color("9b6d4f"))
			layer.draw_rect(Rect2(q,size),Color("e5c289") if code%2 else Color("cca26b"))
			if code%3==0: layer.draw_rect(Rect2(pt+side*(8 if code%2 else -8),Vector2(4,2)),Color("b39655"))

