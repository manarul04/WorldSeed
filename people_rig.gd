extends RefCounted
# Original 31-unit modular pixel rig. No pre-baked action frames.
# Keep cached parts independent of world coordinates, action, and elapsed time.
const EDGE = Color("2a202c")
const DARK = Color("452d32")
const WOOD = Color("965234")
const OAK = Color("de9850")
const IRON = Color("708398")
const STEEL = Color("d4e8e7")
const GOLD = Color("ffca4b")
const LINEN = Color("fff0be")
const RED = Color("c23546")
const SKIN = [Color("ffce9a"),Color("f2b181"),Color("de9665"),Color("bf754d"),Color("9d5941"),Color("854335")]
const HAIR = [Color("713b2c"),Color("b34c29"),Color("493035"),Color("d6923f"),Color("444056"),Color("91633c")]
const ROUGH = [Color("ab8055"),Color("ae6650"),Color("7b884f"),Color("699187"),Color("c39569"),Color("958267")]
const DYES = [Color("75a84b"),Color("328ba3"),Color("c46835"),Color("82706d"),Color("965799"),Color("3877a6"),Color("965139"),Color("61a492"),Color("949268"),Color("bd6965"),Color("588a7c"),Color("79984b")]
# 14 wide; the top five rows are hair even on bareheaded children.
const FACE = [
	"....######....",
	"..##hhbbhh##..",
	".#hhllbbbhhh#.",
	".#hllbbbbbhd#.",
	"#hllbbhbbhhd#.",
	"#hbbhhsbshhdd#",
	"#hbhssSSSSshd#",
	"#hhSSSSSSSShd#",
	"#shSKSSSSKShs#",
	"#ssSKSSSSKSss#",
	".#sSSSSSSSSs#.",
	"..#sSSSmSSs#..",
	"...#ssSSss#...",
	"....######...."
]
const PROFILE = [
	"....######....",
	"..##hhbbhh##..",
	".#hhllbbbbhh#.",
	".#hllbbbbbhd#.",
	"#hllbbbhbbhhd#",
	"#hbbbhhhsshdd#",
	"#hbbbhhSSSSs#.",
	"#hhbhhSSSSSS#.",
	"#hhhsshSSSKS#.",
	".#hdsssSSSKSs#",
	".#hhdssSSSSS#.",
	"..#hdsSSSSSm#.",
	"...##ssssss#..",
	".....######..."
]
const REAR = [
	"....######....",
	"..##hhbbhh##..",
	".#hhllbbbbhh#.",
	".#hllbbbbbbd#.",
	"#hllbbbhbbhhd#",
	"#hbbbhhbbhhhd#",
	"#hbhbbhbbbhhd#",
	"#hbbbbhbhhhhd#",
	"#shbbhhbhhdhs#",
	"#shbhhhhhhdhs#",
	".#hhhhhdhddd#.",
	"..#hdhddddd#..",
	"...#ddssdd#...",
	"....######...."
]
const CROWN = [
	".....#.....",
	".#..#y#..#.",
	"#y##yWy##y#",
	"#ryyyryyyr#",
	".#YWYYYyY#.",
	".#yyyryyy#.",
	"..#######.."
]
const HAT = [
	"......#####......",
	".....#WWYYy#.....",
	"....#YYYYyyw#....",
	"....#rRRRRrr#....",
	"..##WWYYYYYyy##..",
	".#WYYYYYYYYyyww#.",
	"#YYYYyyyyywwwwwr#",
	".###############."
]
const HELM = [
	".....#####.....",
	"...##UUIYI##...",
	"..#UUUIIYIII#..",
	".#UUIIIIYIIIi#.",
	".#UIIIIIYIIIi#.",
	"#IIIiIIiYiiIiI#",
	"#ii####iYi###i#",
	".#i#...#y#..#i#",
	".###...###..###"
]
const COAT = [
	"..######..",
	".#LsSSsL#.",
	".#Clsslc#.",
	".#ClLCcc#.",
	".#ClLCcc#.",
	".#CcLCcc#.",
	".#wwYYww#.",
	".#dddWWd#.",
	"#ClCLCccc#",
	".########."
]
const JACKET = [
	"..######..",
	".#LssSLc#.",
	".#ClLccL#.",
	".#ClLccC#.",
	".#ClLccC#.",
	".#ClLccC#.",
	".#wwwwwY#.",
	".#dddddd#.",
	"#CcClCccc#",
	".########."
]
const BACK = [
	"..######..",
	".#LssssL#.",
	".#ClLLcc#.",
	".#ClLccc#.",
	".#ClLCcc#.",
	".#ClLCcc#.",
	".#wwwwww#.",
	".#dddddd#.",
	"#ClCLCCCC#",
	".########."
]
var heads = {}
var shirts = {}
var canvas: Node2D
var unit: float
var forward: float
var skin: Color
var dye: Color
var shoulders: Vector2
var foot: Vector2
var near_hand: Vector2
var far_hand: Vector2
var handle: Vector2
const UPPER=4.5
const FORE=4.25
var near_elbow: Vector2
var far_elbow: Vector2
var palm_open=false
var near_shoulder: Vector2
var head_anchor: Vector2
var distant: bool
var chop_phase: float

func _ink(pic:Image,rows:Array,x:int,y:int,pal:Dictionary):
	for j in rows.size():
		for i in rows[j].length():
			var chr0=rows[j][i]
			if chr0!=".": pic.set_pixel(i+x,j+y,pal[chr0])

func _face(tex_angle:int,look:int,tone:int,pigment:int,headpiece:int,eyes:int) -> Texture2D:
	var key=((((tex_angle*8+look)*8+tone)*8+pigment)*4+headpiece)*4+eyes
	if heads.has(key): return heads[key]
	var hair=Color("b9b6aa") if pigment==6 else HAIR[pigment]
	var low=hair.darkened(0.38)
	var shade=skin.lerp(Color("7a3229"),0.41)
	var pal={"#":EDGE,"K":Color("241927") if eyes!=1 else skin,"S":skin,"s":shade,"m":Color("8a4539"),
		"b":hair,"h":low,"l":hair.lightened(0.25),"d":low.darkened(0.25),"y":Color("d78124"),"Y":GOLD,
		"W":LINEN,"w":WOOD,"r":Color("972443"),"R":RED,"U":STEEL,"I":IRON,"i":Color("465171")}
	var pic=Image.create_empty(20,20,false,Image.FORMAT_RGBA8)
	var bits=PROFILE if tex_angle==1 else (REAR if tex_angle==2 else FACE)
	_ink(pic,bits,3,5,pal)
	# Preserve head contact when the gaze changes between directions.
	match look:
		0:
			_ink(pic,[".###..##","#hlb##h#",".#lbbb#."],6,4,pal)
		1:
			_ink(pic,["..###.","##llbh","#hblbh","#hbbhd",".#dhhd","..###d"],1,7,pal)
			if tex_angle==0:
				_ink(pic,["hb.","hh.","hd.","#d.","#h.","#d.",".#."],4,11,pal)
				_ink(pic,[".bh",".hd",".hd",".h#",".d#",".d#",".#."],13,11,pal)
		2:
			_ink(pic,["#hh","#hb","#hb","#hh","#hd","##d","..#"],3,11,pal)
			if tex_angle!=1: _ink(pic,["hh#","bh#","hb#","hh#","dh#","dd#","#.."],14,11,pal)
		3:
			if tex_angle==1: _ink(pic,["#hd.....",".#hhhbh.",".#hhbhh.","..####.."],8,15,pal)
			elif tex_angle==0: _ink(pic,["h......h","hhbmmbhh",".hbbhh#.","..####.."],6,15,pal)
	if tex_angle==0 and look!=3:
		_ink(pic,["s......s"],6,15,pal)
		_ink(pic,["mm"],9,16,pal)
	elif tex_angle==1 and look!=3:
		pic.set_pixel(12,15,shade)
		pic.set_pixel(14,16,shade.darkened(0.32))
	if eyes==0 and tex_angle!=2:
		var eye_x=[7,12] if tex_angle==0 else [13]
		for x in eye_x:
			pic.set_pixel(x,13,Color("241927"))
			pic.set_pixel(x,14,Color("241927"))
		if look!=3: pic.set_pixel(10 if tex_angle==0 else 14,16,shade.darkened(0.34))
	if eyes==1 or eyes==2:
		if tex_angle==0:
			_ink(pic,["##...##"],7,14,pal)
			if eyes==2: _ink(pic,["h....h",".h..h."],7,11,pal)
		elif tex_angle==1:
			_ink(pic,["##"],13,14,pal)
			if eyes==2: _ink(pic,["h.",".h"],13,11,pal)
	if headpiece==3: _ink(pic,CROWN,5+int(tex_angle==1),1,pal)
	elif headpiece==2: _ink(pic,HELM,3,4,pal)
	elif headpiece==1: _ink(pic,HAT,2,4,pal)
	heads[key]=ImageTexture.create_from_image(pic)
	return heads[key]

func _coat(tex_angle:int,quality:int,color_index:int,tone:int,armour:bool) -> Texture2D:
	var key=((((tex_angle*8+quality)*16+color_index)*8+tone)*2+int(armour))
	if shirts.has(key): return shirts[key]
	var pic=Image.create_empty(10,10,false,Image.FORMAT_RGBA8)
	var surface=IRON if armour else dye
	var pal={"#":EDGE,"c":surface.darkened(0.25),"C":surface,"l":surface.lightened(0.2),
		"L":(GOLD if quality>=4 else surface.lightened(0.3)),"s":skin.darkened(0.25),"S":skin,
		"w":WOOD,"d":DARK,"Y":GOLD if quality>=2 else OAK,"W":LINEN if quality>=2 else DARK}
	_ink(pic,[COAT,JACKET,BACK][tex_angle],0,0,pal)
	if quality==0:
		pic.set_pixel(3,4,WOOD)
		pic.set_pixel(4,4,WOOD)
		pic.set_pixel(6,8,EDGE)
	if armour: _ink(pic,["LLL","LwL",".L."],3,2,pal)
	shirts[key]=ImageTexture.create_from_image(pic)
	return shirts[key]

func _part(texture:Texture2D,center:Vector2,w:float,h:float,flip:bool):
	var size=Vector2(w,h)*unit
	canvas.draw_texture_rect(texture,Rect2(center-size*0.5,Vector2(-size.x if flip else size.x,size.y)),false)

func _box(center:Vector2,w:float,h:float,col:Color):
	canvas.draw_rect(Rect2(center-Vector2(w,h)*unit*0.5,Vector2(w,h)*unit),col)
func _line(start:Vector2,end:Vector2,w:float,col:Color):
	canvas.draw_line(start,end,col,w*unit)
func _v(x:float,y:float) -> Vector2:
	return Vector2(x*forward,y)*unit
func _held(at:Vector2,w:float,h:float,col:Color):
	_box(at,w+1.5,h+1.5,EDGE)
	_box(at,w,h,col)


# The foot translates opposite to the root over the grounded half-cycle.
# A cubic swing matches that velocity at toe-off and contact.
func _leg(phase:float,walk:bool,dir:Vector2,splay:float,hip:Vector2,near:bool,bare:bool,stride:float):
	var lift=0.0
	var travel=0.0
	if walk:
		if phase<0.5:
			travel=0.25-phase
		else:
			var t=2*phase-1
			travel=-0.25-0.5*t+t*t*(3-2*t)
			lift=2.8*sin(PI*t)
	var lateral=Vector2(splay,0)*unit
	var knee_root=hip+lateral*0.7
	var projection=Vector2(dir.x,dir.y*0.44)
	var ankle=foot+lateral+projection*(travel*unit*stride)-_v(0,1.3+lift)
	if distant:
		_line(knee_root,ankle,3.8,DARK if near else EDGE)
		_box(ankle,4,2.4,WOOD if bare else EDGE)
		return
	var knee=knee_root.lerp(ankle,0.5)+_v(absf(dir.x)*(1+lift*0.45),-lift*0.25)
	_line(knee_root,knee,3.8,EDGE)
	_line(knee,ankle,3.3,EDGE)
	_line(knee_root,knee,2.1,WOOD if near else DARK)
	_line(knee,ankle,1.7,(skin if near else skin.darkened(0.22)) if bare else (WOOD if near else DARK))
	_box(knee,2.4,2.35,WOOD if near else DARK)
	_box(ankle,2.95,2.2,EDGE)
	var toe=ankle+_v(absf(dir.x)*0.65,0.32)
	_box(toe,3.5+absf(dir.x)*0.7,2.1,EDGE)
	_box(toe-_v(0,0.45),2.4+absf(dir.x)*0.75,1.15,(skin if near else skin.darkened(0.26)) if bare else (OAK if near else WOOD))

# Face-local bend direction avoids flipping the elbow at vertical.
func _solve(start:Vector2,target:Vector2,pole:float) -> Array:
	var v=target-start
	var axis=v.normalized() if v.length()>0.01 else Vector2.DOWN
	var span=clampf(v.length()/unit,2.6,UPPER+FORE-0.02)
	var along=(UPPER*UPPER-FORE*FORE+span*span)/(2.0*span)
	var height=sqrt(maxf(0,UPPER*UPPER-along*along))
	var joint=start+(axis*along+Vector2(-axis.y,axis.x)*height*pole*forward)*unit
	return [joint,start+axis*span*unit]

func _arm(start:Vector2,joint:Vector2,end:Vector2,near:bool):
	var cloth=dye if near else dye.darkened(0.29)
	var flesh=skin if near else skin.darkened(0.24)
	_line(start,joint,3.9,EDGE)
	_line(joint,end,3.3,EDGE)
	_box(joint,3.4,3.4,EDGE)
	_box(start,3.6,3.6,EDGE)
	_line(start,joint,2.6,cloth)
	_box(start,2.4,2.4,cloth.lightened(0.12))
	_line(joint,end,1.95,flesh)
	_box(joint,2.1,2.1,flesh.darkened(0.12))
	_box(joint.lerp(start,0.28),2.75,1.75,cloth.darkened(0.23))
	_box(end,3.35,3.45,EDGE)
	_box(end,2.0,2.1,flesh)
	if near and palm_open:
		_box(end-_v(0,1.45),3.35,2.1,EDGE)
		_box(end-_v(0,1.05),1.95,1.85,flesh.lightened(0.08))
		_box(end-_v(1.25,0.25),1.1,1.3,flesh)

func _tool(action:String,b:float,bob:Vector2,stone:bool):
	var wrist=near_hand
	var work=foot+_v(12,-6)
	match action:
		"axe","pick","dig","hoe","hammer","forge":
			if action=="forge":
				_held(work+_v(1,3),5,5,IRON)
				_held(work,12,3,IRON)
				_box(work-_v(0,2),8,1,Color("ff9947"))
			var tip=wrist+handle*((7.7 if action=="axe" else 10.0)*unit)
			var tangent=handle.orthogonal()*unit*forward
			var h=handle*unit
			_line(wrist-h*2,tip,2.8,EDGE)
			_line(wrist-h*2,tip,1.3,OAK)
			if action=="pick":
				_line(tip-tangent*6-h*1.5,tip,3,EDGE)
				_line(tip,tip+tangent*6-h*1.5,3,EDGE)
				_line(tip-tangent*6-h*1.5,tip,1.5,STEEL)
				_line(tip,tip+tangent*6-h*1.5,1.5,STEEL)
			elif action=="dig":
				_line(tip-h*2,tip+h*3,5.3,EDGE)
				_line(tip-h*2,tip+h*3,3,IRON)
				_line(tip+h*2,tip+h*3,3,STEEL)
			else:
				var a=tip+tangent*(1.0 if action=="hoe" else 2.5)
				var z=tip-tangent*(4.6 if action in ["hoe","axe"] else 3)
				_line(a,z,4.4,EDGE)
				_line(a-tangent*0.6,z+tangent*0.6,2.7,IRON)
				if action=="axe":
					_line(z+tangent,z+tangent*3.9,5.8,EDGE)
					_line(z+tangent*1.2,z+tangent*3.6,4.4,IRON)
					_line(z+tangent,z+tangent*2,4.8,STEEL)
				else:
					_line(z+tangent*0.4,z+tangent*1.7,3,STEEL)
			if (chop_phase<0.0 and b>0.85) or (chop_phase>=0.0 and chop_phase<0.17):
				var dust=chop_phase*28 if chop_phase>=0 else (b-0.85)*22
				for i in 3:
					_box(tip+_v(3.1*i-3,-3-i*1.6-dust),1.3,1.4,GOLD if action in ["hammer","forge","pick"] else OAK)
		"carry":
			var middle=(far_hand+near_hand)*0.5-_v(0,1.5)
			if stone:
				_held(middle,9,5,IRON)
				_box(middle-_v(1,1.8),5,1.3,STEEL)
			else:
				for i in 2:
					var p=middle+_v(0,-1.6+i*3.2)
					_held(p,14,2.4,WOOD)
					_box(p+_v(5,0),2,2.2,OAK)
					_box(p-_v(2,0.6),8,0.9,OAK)
				_box(middle-_v(3,0),1.6,6.8,DARK)
		"trade":
			_held(wrist-_v(0,3.7),4,5,WOOD)
			_box(wrist-_v(0,4),2,2,GOLD)
		"guard","march":
			_line(wrist-_v(0,16),wrist+_v(0,9),2.4,EDGE)
			_line(wrist-_v(0,16),wrist+_v(0,9),1.2,OAK)
			_held(wrist-_v(0,15),2,4,STEEL)
			_box(wrist-_v(0,18),1.7,3,IRON)
			_box(wrist+_v(2.5,-11),5,3,RED)
			_shield(far_hand)
		"fight":
			_line(wrist-handle*unit*2,wrist+handle*unit*14,3.8,EDGE)
			_line(wrist+handle*unit*2,wrist+handle*unit*13,2.2,STEEL)
			var quillon=handle.orthogonal()*3.2*unit
			_line(wrist+handle*unit*2-quillon,wrist+handle*unit*2+quillon,1.8,GOLD)
			_shield(far_hand)
		"weave","sew":
			_held(work+_v(0,3),11,6,WOOD)
			_held(work-_v(0,2),15,6,dye.lightened(0.4))
			if action=="weave":
				for i in 4:
					_line(work+_v(3*i-5,-5),work+_v(3*i-5,1),1,DARK)
				_box(wrist+_v(2,-0.5),5,2,GOLD)
			else:
				_line(work-_v(2,2),wrist,1.2,LINEN)
				_line(wrist+_v(1,-3),wrist+_v(-1,1),1,EDGE)
		"fish":
			var tip=wrist+_v(11,-11+b)
			_line(wrist,tip,2.2,EDGE)
			_line(wrist,tip,1.1,OAK)
			var hook=bob+_v(0,b)
			_line(tip,hook,0.7,STEEL)
			_box(hook,2.7,3,RED)
			canvas.draw_arc(hook,4.5+b,0,PI,8,Color("99f2ed"),1.1)
		"bow":
			var center=far_hand
			var top=center+_v(-4,-8)
			var base=center+_v(-4,8)
			_line(top,center,2.3,DARK)
			_line(base,center,2.3,DARK)
			_line(top,wrist,0.9,LINEN)
			_line(base,wrist,0.9,LINEN)
			_line(wrist,center+_v(5,0),1.3,EDGE)
			_box(center+_v(5,0),2.7,2.2,STEEL)

func _shield(at:Vector2):
	_held(at,6,8,IRON)
	_box(at,5,7,dye)
	_box(at,1.1,6,GOLD)
	_box(at-_v(0,1),4,1.1,GOLD)


func paint(c:Node2D,a:Dictionary,p:Vector2,now:float,royal:bool):
	canvas=c
	foot=p
	var race:int=a.get("race",0)
	var race_scale=[1.0,0.97,0.82,1.12,0.72][clampi(race,0,4)]
	unit=((1.0+0.018*(a.body-1.5)) if a.age>=16 else 0.58+0.025*a.age)*race_scale
	var action=a.get("action","")
	distant=action=="" and "zoom" in c and c.zoom<0.9
	var posed=action!="" and action not in ["carry","march"]
	var walking=not posed and (a.path.size()>0 or a.get("walking",false))
	var dirs=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
	var dir=dirs[a.face]
	if walking and a.get("dir",Vector2.ZERO).length_squared()>0.2: dir=a.dir.normalized()
	if action=="fish":
		dir=Vector2.LEFT if a.get("bob",p).x<p.x else Vector2.RIGHT
	var side=absf(dir.x)>0.38
	forward=-1 if dir.x<0 else 1
	var back=dir.y < -0.4
	var angle=(1 if side else 0) if !back else 2
	var gaze=angle
	var time=now+a.id*1.27
	var neck_turn=0.0
	if action=="confused":
		neck_turn=sin(time*5.7)
		forward=1 if a.face==1 else -1 if a.face==3 else 1
		gaze=angle if side else 0
	elif side and back:
		gaze=2
	var stride=22.0
	var phase=fposmod(a.steps/(stride*unit),1.0)
	var rhythm=sin(TAU*phase)
	var swing=cos(TAU*phase) if walking else 0.0
	var breath=sin(time*3.0)*0.36
	var tempo=6.0
	match action:
		"axe","pick","hoe","dig": tempo=5.0
		"trade","guard","fish","talk": tempo=3.2
		"hammer","forge","fight","sew": tempo=8.0
	var beat=sin(time*tempo)
	# Timber shakes and the axe head make contact on the same simulation tick.
	chop_phase=-1.0
	if action=="axe" and a.has("chop_elapsed"):
		# Long recovery, brief pause above the shoulder, then a fast downstroke.
		# The first two impacts land at t=0.8 and t=2.35 seconds.
		chop_phase=fposmod(a.chop_elapsed-0.8+0.00001,1.55)
		if chop_phase<1.0: beat=1.0-2.0*smoothstep(0.035,0.96,chop_phase)
		else: beat=2.0*smoothstep(1.03,1.55,chop_phase)-1.0
	var hit=0.5+0.5*beat
	var striking=action in ["axe","pick","hoe","dig","hammer","forge","fight"]
	var lean=hit if striking else (0.6*hit if action in ["argue","bow","trade"] else 0.0)
	var bob=rhythm*rhythm*(1.6 if action=="march" else 1.05) if walking else breath
	var hip=foot+_v(lean*0.9,-9.15-bob*0.65+lean*0.75)
	var chest=foot+_v(lean*2.8+absf(dir.x)*0.45,-12.0-bob+lean*1.6)
	shoulders=chest-_v(0,2.35)
	var chin=chest+_v(lean*1.25+neck_turn*0.6,-4.1+lean*0.15)
	var head=chin-_v(0,7.5)
	if action=="confused": head.y+=neck_turn*unit*0.55
	head_anchor=head
	var spread=1.35 if side else 4.15
	var front_shoulder=shoulders+_v(-spread if side else spread,0)
	var rear_shoulder=shoulders+_v(spread if side else -spread,-0.4)
	var arc_swing=swing*absf(dir.x)*0.63
	near_hand=front_shoulder+_v(sin(0.13-arc_swing)*8 if side else 1.45,8.25*cos(arc_swing)-swing*dir.y*0.7)
	far_hand=rear_shoulder+_v(sin(0.13+arc_swing)*8 if side else -1.45,8.25*cos(arc_swing)+swing*dir.y*0.7)
	palm_open=action=="salute"
	var wave=palm_open or action=="confused"
	if action=="carry":
		near_hand=chest+_v(2 if side else 3,3)
		far_hand=chest+_v(7 if side else -3,3)
	elif striking:
		var end_angle=0.15 if action=="axe" else 0.98
		if action=="fight": end_angle=0.11
		var arc=lerpf(-1.11,end_angle,hit)
		handle=Vector2(cos(arc)*forward,sin(arc))
		near_hand=shoulders+_v(6.1+0.6*sin(PI*hit),-0.4+4.8*hit)
		if action=="axe": near_hand=shoulders+_v(7.25-3.5*hit,0.25+2.55*hit)
		far_hand=near_hand+handle*2.3*unit
	elif wave:
		# Open the shoulder outward. Pivot the palm around a stable elbow.
		front_shoulder=shoulders+_v(4.1,0.25)
		var lift=a.get("wave_lift",1.0)
		var upper=lerpf(1.57,0.15+beat*0.09,lift) if palm_open else 0.68+0.13*neck_turn
		var lower=lerpf(1.18,-1.10+0.24*sin(time*7.6),lift) if palm_open else -0.86+0.19*neck_turn
		near_elbow=front_shoulder+_v(cos(upper),sin(upper))*UPPER
		near_hand=near_elbow+_v(cos(lower),sin(lower))*FORE
		rear_shoulder=shoulders+_v(-3.85,0.0)
		far_hand=rear_shoulder+(_v(-1.8,7.8) if palm_open else _v(-4.1,5.5+neck_turn))
	elif action in ["talk","argue","trade"]:
		near_hand=shoulders+_v(6.25+hit*1.2,3.1+beat*1.4)
		far_hand=rear_shoulder+_v(3.4-hit,5.2-beat)
		if action=="argue": near_hand=shoulders+_v(7.2+hit,2.15+beat*1.9)
	elif action in ["guard","march"]:
		near_hand=shoulders+_v(6,2+0.4*beat)
		far_hand=shoulders+_v(4,3)
	elif action in ["weave","sew"]:
		near_hand=shoulders+_v(6+2*beat,2.7+(beat*2 if action=="sew" else 0.0))
		far_hand=shoulders+_v(8,2)
	elif action=="fish":
		near_hand=shoulders+_v(5,2.2+beat*0.4)
		far_hand=near_hand+_v(1.6,-1.6)
	elif action=="bow":
		near_hand=shoulders+_v(1.1+hit*4,1.1)
		far_hand=shoulders+_v(8,0)
	if action=="fight": far_hand=shoulders+_v(3.5,3)
	if !wave:
		var arm=_solve(front_shoulder,near_hand,-1.0 if !side and action=="" else 1.0)
		near_elbow=arm[0]
		near_hand=arm[1]
	near_shoulder=front_shoulder
	var other=_solve(rear_shoulder,far_hand,1.0 if side or action=="" or wave else -1.0)
	far_elbow=other[0]
	far_hand=other[1]
	skin=SKIN[a.tone]
	var pigment=6 if a.age>=60 else (a.id/4+a.look*2+a.tone)%6
	var look=a.look if a.age>=16 or a.look!=3 else 0
	var quality=4 if royal else a.quality
	var dye_id=(a.id*5+a.id/6+a.body)%6 if quality<2 else a.job
	dye=ROUGH[dye_id] if quality<2 else DYES[dye_id]
	if quality==0: dye=dye.darkened(0.18)
	if royal:
		dye=Color("b63449")
		dye_id=12
	var armour=a.gear==5 and !royal
	var hat=3 if royal else (2 if armour else (1 if a.gear==0 else 0))
	if armour: dye=IRON
	var eyes=2 if action in ["argue","fight"] else int(fposmod(time,3.65)<0.11)
	var face=_face(gaze,look,a.tone,pigment,hat,eyes)
	var jacket=_coat(angle,quality,dye_id,a.tone,armour)
	var bare=quality<2 and !royal
	var width=9.6+(a.body-1)*0.4
	var spacing=1.75 if side else 2.0+0.15*a.body
	if race==4 and !back: _wings(chest,now,a.id)
	if royal and !back: _cape(chest,side,swing)
	_leg(fposmod(phase+0.5,1.0),walking,dir,-spacing*forward,hip,false,bare,stride)
	_leg(phase,walking,dir,spacing*forward,hip,true,bare,stride)
	var arms_out=action!=""
	_box(chest-_v(0,4.8),4,2.7,skin.darkened(0.18))
	_arm(rear_shoulder,far_elbow,far_hand,false)
	_part(jacket,chest,width,10.6,forward<0)
	if !arms_out: _arm(front_shoulder,near_elbow,near_hand,true)
	if royal and back: _cape(chest,false,swing)
	if look==1:
		var pony=head+_v(-5,0)
		var tip=pony+_v(-3-absf(swing),6+beat*0.3)
		_line(pony,tip,4.3,EDGE)
		_line(pony,tip,2.6,Color("b9b6aa") if pigment==6 else HAIR[pigment])
		_box(pony,3.2,2.3,RED)
	_part(face,head,20,20,forward<0)
	# Race markers drawn on the rig itself: pointed ears, beard, tusks and fairy wings.
	if race==1:
		for sign_x in ([-1] if side else [-1,1]):
			var root=head+_v(5.4*sign_x,2.5)
			var tip=head+_v(10.7*sign_x,-1.35)
			_line(root,tip,3.15,EDGE)
			_line(root,tip.lerp(root,0.09),1.85,skin)
			_box(root,2,2,skin.darkened(0.18))
	elif race==2 and !back:
		var beard=head+_v(2 if side else 0,6.25)
		_box(beard,10,4.5,DARK)
		_box(beard+_v(0,2),7.8,3.2,DARK)
		_box(beard+_v(0,0.9),7.8,3.2,HAIR[pigment] if pigment!=6 else Color("b9b6aa"))
		_box(beard+_v(0,2),2,2,OAK)
	elif race==3 and !back:
		_box(head+_v(4,5),1.6,3,LINEN)
		if !side: _box(head+_v(-4,5),1.6,3,LINEN)
	elif race==4 and back: _wings(chest,now,a.id)
	if action!="": _tool(action,beat,a.get("bob",p),a.get("stone_load",false))
	if arms_out: _arm(front_shoulder,near_elbow,near_hand,true)
	elif a.gear>=0 and !royal:
		if a.gear==5:
			var hilt=chest+_v(-3,1)
			_line(hilt,hilt+_v(-4,6),2.3,DARK)
			_line(hilt-_v(1.5,1),hilt+_v(1.5,1),1.35,GOLD)
		else: _held(chest+_v(-3,2),2.5,2.75,WOOD)

func _wings(chest,now,id):
	var root=chest+_v(0,-1)
	var span=9.5+sin(now*14.0+id)*2.3
	for sgn in [-1,1]:
		var tip=root+_v(sgn*span,-7)
		var low=root+_v(sgn*span*0.84,3)
		_line(root,tip,4.3,Color("779fc8"))
		_line(root,tip,2.7,Color("dbeafe"))
		_line(root,low,3.1,Color("8fc3ea"))
		_line(root,low,1.7,Color("eff6ff"))

func _cape(chest:Vector2,side:bool,swing:float):
	var collar=chest-_v(0,3)
	var hem=chest+_v((-4.2-absf(swing)*2) if side else 0.5*swing,7.1)
	_line(collar,hem,10.0,EDGE)
	_line(collar,hem,8.4,Color("902339"))
	_line(collar-_v(2,0),hem-_v(2,0),2,RED)
	_line(hem-_v(4,0),hem+_v(4,0),1.3,GOLD)


