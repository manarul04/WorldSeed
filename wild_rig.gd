extends RefCounted
# Code-drawn wildlife. The body, skull, foliage and rocks are built once.
# Steps are ground distance. There are no baked walk frames or animation timers.
const INK=Color("322433")
const BARK=Color("4c2930")
const CHESTNUT=Color("84412a")
const FUR=Color("bd6231")
const AMBER=Color("ed9543")
const MILK=Color("fff3c6")
const WOOL=Color("ece2bf")
const SAND=Color("c6ae91")
const DUSK=Color("8c7b80")
const HOOVES=Color("292232")
const DARK=Color("4c3e48")
const LUSH=[Color("1e3537"),Color("234b3c"),Color("30603f"),Color("478048"),Color("6f9f4f"),Color("99bb59"),Color("c2d376")]
const FALL=[Color("472c34"),Color("763639"),Color("a7492f"),Color("c96533"),Color("df8d46"),Color("f3b657"),Color("ffe08a")]
const PINE=[Color("1c3135"),Color("203e37"),Color("265346"),Color("316d52"),Color("508952"),Color("6ea458"),Color("9ebf6f")]
const STONE=[Color("322839"),Color("534657"),Color("675c71"),Color("857d88"),Color("aaa3a4"),Color("cec8bb"),Color("f2e8d3")]
var canvas: Image
var random=RandomNumberGenerator.new()
var terrain=[]
var parts={}
var contact
var stump

func _init():
	canvas=Image.create_empty(29,11,false,Image.FORMAT_RGBA8)
	oval(14,5,14,5,Color(0.08,0.14,0.10,0.21))
	oval(14,5,8,3,Color(0.06,0.14,0.10,0.16))
	contact=texture()
	canvas=Image.create_empty(17,11,false,Image.FORMAT_RGBA8)
	roots(8,10,8)
	oval(8,3,5,3,BARK)
	oval(8,3,4,2,AMBER)
	oval(8,3,2,1,FUR)
	pixel(7,3,MILK)
	stump=texture()
	for kind in 4:
		terrain.append([])
		for v in 3:
			random.seed=1348+v*17+kind*7
			if kind==3:
				canvas=Image.create_empty(27,19,false,Image.FORMAT_RGBA8)
				rocks(v)
			elif kind==1:
				canvas=Image.create_empty(41,50,false,Image.FORMAT_RGBA8)
				fir(v)
			else:
				canvas=Image.create_empty(43,43,false,Image.FORMAT_RGBA8)
				oak(FALL if kind==2 else LUSH,v)
			terrain[kind].append(texture([LUSH,PINE,FALL,STONE][kind][0]))
	canvas=null

func texture(edge=Color.TRANSPARENT):
	if edge.a>0.5:
		# Darken exposed bright edges against grass, preserving thin antler branches.
		var bounds=Rect2i(Vector2i.ZERO,canvas.get_size())
		for y in bounds.size.y:
			for x in bounds.size.x:
				var base=canvas.get_pixel(x,y)
				if base.a==0.0 or base.v<0.51: continue
				for delta in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
					var pos=Vector2i(x,y)+delta
					if !bounds.has_point(pos) or canvas.get_pixelv(pos).a<0.5:
						canvas.set_pixel(x,y,edge.lerp(base,0.18))
						break
	# Integer oversampling keeps the texel edges crisp under the world's mip filter.
	canvas.resize(canvas.get_width()*3,canvas.get_height()*3,Image.INTERPOLATE_NEAREST)
	canvas.generate_mipmaps()
	return ImageTexture.create_from_image(canvas)

func pixel(x:int,y:int,color:Color):
	if x>=0 and y>=0 and x<canvas.get_width() and y<canvas.get_height():
		canvas.set_pixel(x,y,color)

func bar(x:int,y:int,w:int,h:int,color:Color):
	if w>0 and h>0: canvas.fill_rect(Rect2i(x,y,w,h),color)

func oval(x:int,y:int,rx:int,ry:int,color:Color):
	for j in range(-ry,ry+1):
		var d=int((rx+0.45)*sqrt(1.0-pow(j/(ry+0.4),2)))
		bar(x-d,y+j,2*d+1,1,color)

func stroke(start:Vector2,end:Vector2,color:Color,width=1):
	var hops=ceili(start.distance_to(end))
	for i in hops+1:
		var pos=start.lerp(end,i/float(maxi(1,hops))).round()
		bar(pos.x-int(width/2),pos.y-int(width/2),width,width,color)

func roots(x:int,y:int,length:int):
	# Feet spread along the ground. Keep independent of canopy rotation.
	for side in [-1,1]:
		stroke(Vector2(x,y-5),Vector2(x+side*6,y-1),BARK,3)
		stroke(Vector2(x,y-5),Vector2(x+side*6,y-2),CHESTNUT)
	bar(x-4,y-length,9,length,BARK)
	bar(x-3,y-length,6,length-1,CHESTNUT)
	bar(x-2,y-length,2,length-2,FUR)
	bar(x+1,y-6,1,5,BARK)
	pixel(x-2,y-4,AMBER)

func crown(x:int,y:int,r:int,pal:Array,light:int):
	# Several interlocking tiers. Every clump has a dark underside and sunlit rim.
	var h=int(r*0.8)
	oval(x,y+1,r,h,pal[0])
	oval(x,y,r-1,h,pal[1])
	oval(x-1,y-1,r-1,h-1,pal[2])
	for i in 8:
		var angle=TAU*i/8.0
		var rx=x+roundi(cos(angle)*(r-2))
		var ry=y+roundi(sin(angle)*(h-1))
		var level=clampi(light+int(-sin(angle)-0.6*cos(angle)),2,5)
		oval(rx,ry,3,2,pal[0])
		oval(rx,ry-1,2,2,pal[level-1])
		oval(rx-1,ry-2,1,1,pal[level])
		pixel(rx,ry,pal[level])
	oval(x,y-2,r-1,h-1,pal[light])
	for j in range(-h+1,h,2):
		for i in range(-r+1,r,3):
			if i*i+j*j>r*r-r*2: continue
			var k=clampi(light+random.randi_range(-1,1)-int((j+i*0.45)/3.0),2,6)
			var xx=x+i+random.randi_range(-1,1)
			var yy=y+j-2
			bar(xx,yy,2,2,pal[k])
			pixel(xx-1,yy+1,pal[k])
			pixel(xx+1,yy-1,pal[k-1])
			if k>=5: pixel(xx,yy,pal[6])
	for pos in [Vector2i(-3,-3),Vector2i(1,-4),Vector2i(-4,1)]:
		bar(x+pos.x,y+pos.y-1,2,1,pal[light+1])

func oak(pal:Array,v:int):
	roots(21,42,21)
	for side in [-1,1]:
		var a=Vector2(21,36)
		var b=a+Vector2(side*11,-9)
		stroke(a,b,BARK,4)
		stroke(a,b,CHESTNUT,2)
		stroke(a-Vector2.ONE,b-Vector2.ONE,FUR)
	crown(20,26,8,pal,2)
	crown(10,23-v,9,pal,3)
	crown(32,20+v,9,pal,3)
	crown(21+v,21,10,pal,4)
	crown(12+v,13,8,pal,4)
	crown(29,12+v,9,pal,4)
	crown(20-v,10,8,pal,5)

func fir(v:int):
	roots(20,49,25)
	for band in 5:
		var radius=18-band*3
		var center=20+random.randi_range(-1,1)
		var base=39-band*6
		var height=14+v%2
		for i in range(-radius,radius+1):
			var distance=absf(float(i)/radius)
			var top=base-height+int(sqrt(distance)*(height-1))
			var bottom=base+random.randi_range(0,2)-int(distance*2)
			bar(center+i,top-1,1,bottom-top+2,PINE[0])
			bar(center+i,top,1,bottom-top,PINE[1])
			var k=clampi((4 if i<0 else 3)+random.randi_range(-1,1)+int(band/3),2,5)
			bar(center+i,top,1,maxi(1,bottom-top-2),PINE[k-1])
			bar(center+i,top,1,maxi(1,int((bottom-top)*0.66)),PINE[k])
			pixel(center+i,top,PINE[k+1])
		for side in [-1,1]:
			for j in range(2,radius-1,4):
				var pos=Vector2(center+side*j,base-5+int(float(j)*3/radius))
				stroke(pos,pos+Vector2(side*3,2),PINE[3 if side>0 else 5],2)
				pixel(pos.x,pos.y,PINE[6])
	bar(19,1,2,8,PINE[2])
	bar(19,1,1,5,PINE[5])

func boulder(x:int,y:int,w:int,h:int):
	for j in range(-h,h+1):
		var cut=maxi(0,abs(j)-h/2)
		var left=x-w+cut
		var right=x+w-cut
		bar(left,y+j,right-left+1,1,STONE[0])
		if abs(j)==h: continue
		var split=clampi(x+int(j*0.6)+1,left+2,right)
		bar(left+1,y+j,right-left-1,1,STONE[2 if j<2 else 1])
		bar(left+1,y+j,split-left-1,1,STONE[5 if j<-h/3 else 4 if j<h/2 else 3])
		if j<0: pixel(left+1,y+j,STONE[6])
		if j==-h+1: bar(left+1,y+j,right-left-2,1,STONE[6])
	pixel(x-2,y,STONE[5])
	pixel(x+1,y+1,STONE[3])

func rocks(v:int):
	boulder(11+v,8,8,7)
	boulder(20,12,6,5)
	boulder(6,13,5,4)
	boulder(13,15,3,3)
	bar(20,9,3,1,STONE[5])

func tree(c,p:Vector2,kind:int,width:float,now:float,fall=-1.0,hit=0.0):
	var tag=posmod(hash(Vector2i(p)),3)
	var tex=terrain[kind][tag]
	var height=width*tex.get_height()/tex.get_width()
	var rock=kind==3
	var span=(0.94 if rock else 0.74)*width
	if fall>=0: span=lerpf(span,width*0.35,fall)
	c.draw_texture_rect(contact,Rect2(p-Vector2(span*0.5,span*0.16),Vector2(span,span*0.28)),false)
	if fall<0.0 and hit<=0.0 or rock:
		c.draw_texture_rect(tex,Rect2(p-Vector2(width*0.5,height),Vector2(width,height)),false)
		return
	var scale=width/43.0
	if fall>=0:
		c.draw_texture_rect(stump,Rect2(p-Vector2(8.5,11)*scale,Vector2(17,11)*scale),false)
		if fall>=1: return
	var sign_x=1 if tag%2==0 else -1
	var pivot=p-Vector2(0,7*scale)
	var angle=hit*0.08*sin(now*27.0)
	var alpha=1.0
	if fall>=0.0:
		var u=clampf(fall/0.76,0.0,1.0)
		angle=sign_x*(u*u*1.50-0.105*sin(PI*u))
		alpha=1.0-smoothstep(0.80,1.0,fall)
	c.draw_set_transform(c.ORIGIN+(pivot-c.cam)*c.zoom,angle,Vector2.ONE*c.zoom)
	var size=Vector2(width,height-7*scale)
	c.draw_texture_rect_region(tex,Rect2(-size.x*0.5,-size.y,size.x,size.y),Rect2(Vector2.ZERO,Vector2(tex.get_width(),tex.get_height()*size.y/height)),Color(1,1,1,alpha))
	c.draw_set_transform(c.ORIGIN-c.cam*c.zoom,0,Vector2.ONE*c.zoom)
	if fall<0:
		c.draw_texture_rect_region(tex,Rect2(p-Vector2(width*0.5,7*scale),Vector2(width,7*scale)),Rect2(0,tex.get_height()*(1-7*scale/height),tex.get_width(),tex.get_height()*7*scale))
		for i in 4:
			var u=fmod(now*3.0+i/4.0,1.0)
			var chip=pivot+Vector2((-1 if i%2 else 1)*(4+u*9),-sin(u*PI)*9+u*6)
			c.draw_rect(Rect2(chip,Vector2(2,1.5)),AMBER if i%2 else MILK)
	else:
		for i in 9:
			var t=clampf(fall*1.3-i*0.04,0,1)
			var q=Vector2((t*width*(0.4+i/12.0)+i-4)*sign_x,-height*(1-t)*(0.35+i*0.04)+sin(t*TAU+i)*6)
			var leaf=[LUSH,PINE,FALL][kind][3+i%4]
			c.draw_rect(Rect2(pivot+q,Vector2(3,2)),Color(leaf,alpha))

func flock(x:int,y:int,r:int):
	oval(x,y,r,r-1,DUSK)
	oval(x,y-1,r,r-1,WOOL)
	oval(x-1,y-2,r-1,r-2,MILK)

func torso(deer:bool,view:int):
	# view -2 back, -1 up diagonal, 0 profile, 1 down diagonal, 2 front.
	var key=100+int(deer)*10+view
	if parts.has(key): return parts[key]
	canvas=Image.create_empty(27,23,false,Image.FORMAT_RGBA8)
	var lateral=abs(view)<2
	var dx=5 if view==0 else 3 if lateral else 0
	var dy=0 if view==0 else signi(view)*(2 if lateral else 3)
	var r=6 if deer else 7
	var h=5 if deer else 6
	for i in range(-2,3):
		var x=13+roundi(dx*i*0.5)
		var y=11+roundi(dy*i*0.5)
		oval(x,y,r,h,INK)
	for i in range(-2,3):
		var x=13+roundi(dx*i*0.5)
		var y=11+roundi(dy*i*0.5)
		oval(x,y,r-1,h-1,CHESTNUT if deer else DUSK)
		oval(x,y-1,r-1,h-2,FUR if deer else WOOL)
	if deer:
		for i in range(-2,3):
			oval(13+roundi(dx*i*0.5),9+roundi(dy*i*0.5),r-2,2,AMBER)
		if view!=-2:
			oval(13-dx,12-dy,3,2,FUR)
			bar(10-dx,11-dy,2,1,MILK)
			bar(13-dx,10-dy,2,1,MILK)
			pixel(13-dx,12-dy,MILK)
			bar(16-dx,11-dy,2,1,MILK)
			bar(11,14,6,1,SAND)
		else: oval(13,15,4,2,SAND)
	else:
		for i in [-1,0,1]:
			flock(13-4,11+i*dy,3)
			flock(13+4,11+i*dy,3)
		for i in [-1,1]:
			flock(13+i*dx,11+i*dy,4)
			flock(13+i*dx,14+i*dy,3)
		flock(13,11,4)
		flock(11,10,3)
		flock(15,12,3)
	parts[key]=texture(INK)
	canvas=null
	return parts[key]

func face(deer:bool,view:int,antlers:bool,blink:bool):
	var key=int(deer)*10+view+int(antlers)*20+int(blink)*40
	if parts.has(key): return parts[key]
	canvas=Image.create_empty(23,25,false,Image.FORMAT_RGBA8)
	var side=abs(view)<2
	var x=11
	var y=15
	for f in [-1,1]:
		if f>0 and view==0: continue
		var sx=x+f*4
		if deer:
			var offset=f if side else 0
			stroke(Vector2(sx,y-2),Vector2(sx+f*4,y-5+offset),INK,3)
			stroke(Vector2(sx,y-3),Vector2(sx+f*4,y-6+offset),AMBER,2)
			stroke(Vector2(sx,y-2),Vector2(sx+f*2,y-4+offset),Color("e89878"))
		else:
			oval(sx+f*2,y-1,3,2,INK)
			oval(sx+f*2,y-2,2,1,DUSK)
			pixel(sx+f*2,y-1,Color("db8e82"))
	oval(x,y,5,5,INK)
	oval(x,y,4,4,FUR if deer else DARK)
	oval(x,y-2,4,2,AMBER if deer else DUSK)
	if deer and antlers:
		for f in [-1,1]:
			var base=Vector2(x+f*2,y-4)
			var branch=base+Vector2(f*2,-3)
			for w in [3,1]:
				var col=BARK if w==3 else SAND
				stroke(base,branch,col,w)
				stroke(branch,branch+Vector2(f,-4),col,w)
				stroke(branch,branch+Vector2(-f*2,-2),col,w)
				stroke(branch+Vector2(0,-1),branch+Vector2(f*3,-2),col,w)
	if !deer:
		for i in [-1,1]:
			oval(x+i*2,y-4,3,2,INK)
		flock(x-2,y-4,2)
		flock(x+2,y-4,2)
		flock(x,y-5,2)
	if view>=0:
		var nose=x+((5 if deer else 4) if view==0 else 2 if view==1 else 0)
		oval(nose,y+3,3 if deer else 2,2,INK)
		oval(nose,y+3,2 if deer else 1,1,MILK if deer else Color("e8b6a2"))
		bar(nose+(1 if view==0 and deer else -1),y+2,2,1,HOOVES)
		if deer: pixel(nose,y+3,SAND)
		for f in [-1,1]:
			if view==0 and f<0: continue
			var e=x+3*f+(1 if view==1 else 0)
			if blink: bar(e-1,y+1,2,1,INK)
			else:
				bar(e-1,y-1,2,3,HOOVES)
				pixel(e,y-2,INK)
				pixel(e-2,y,MILK)
				pixel(e-1,y-1,Color.WHITE)
	else:
		bar(x-2,y+2,4,1,CHESTNUT if deer else INK)
	parts[key]=texture(INK)
	canvas=null
	return parts[key]

func place(c,tex,center:Vector2,unit:float,mirror:bool):
	var size=tex.get_size()*unit/3.0
	c.draw_texture_rect(tex,Rect2(center-size*0.5,Vector2(-size.x if mirror else size.x,size.y)),false)

func leg(c,p:Vector2,heading:Vector2,unit:float,phase:float,walking:bool,bob:float,deer:bool,pair:int,side:int,near:bool):
	var axle=heading*pair*5.5+heading.orthogonal()*side*3.2
	axle.y*=0.58
	# The hoof travels backwards by the distance covered in stance, then lifts.
	var stride=17.0 if deer else 14.0
	var u=fposmod(phase+0.20*pair+(0.5 if side>0 else 0.0),1.0)
	var swing=clampf((u-0.52)/0.48,0,1)
	var reach=stride*(0.26-u if u<0.52 else -0.26+0.52*smoothstep(0,1,swing)) if walking else 0.0
	var flex=sin(swing*PI) if walking else 0.0
	var foot=axle+heading*reach-Vector2(0,flex*(3.2 if deer else 2.5))
	var hip=axle-Vector2(0,(9.5 if deer else 7.0)+bob)
	var knee=hip.lerp(foot,0.53)+heading*(0.8+flex*1.5)*pair
	var tone=AMBER if deer and near else CHESTNUT if deer else SAND if near else DARK
	var h=p+hip*unit
	var k=p+knee*unit
	var f=p+foot*unit
	c.draw_line(h,k,INK,3.6*unit)
	c.draw_line(k,f,INK,2.8*unit)
	c.draw_line(h,k,tone,2*unit)
	c.draw_line(k,f,tone,1.3*unit)
	c.draw_rect(Rect2(f-Vector2(1.3,1.5)*unit,Vector2(2.8,2)*unit),HOOVES)

func paint_marine(c,a,p:Vector2,now:float):
	var heading:Vector2=a.get("dir",Vector2.RIGHT)
	if heading.length_squared()<0.001: heading=Vector2.RIGHT
	heading=heading.normalized()
	var clock=now+a.id*1.37
	# Keep highlights on the waterline, within the same sprite cell as the animal.
	for i in 2:
		var progress=fposmod(now*0.75+i*0.5+a.id*0.13,1.0)
		var radius=6+progress*12
		for side in [-1,1]:
			var start=p+Vector2(side*radius,-2-progress)
			for j in 3:
				c.draw_rect(Rect2((start+Vector2(-side*j*j,j*2-2)).round(),Vector2(j+2,1)),Color(0.84,1,0.95,0.58*(1.0-progress)))
	if a.art==21:
		var body=(p-Vector2(0,7+sin(clock*4))).round()
		var axis=Vector2(heading.x,heading.y*0.63).normalized()
		var normal=axis.orthogonal()
		var tip=(body-axis*8+normal*sin(clock*6)*2).round()
		for side in [-1,1]:
			var fin=(tip-axis*5+normal*side*3).round()
			c.draw_line(tip,fin,Color("244359"),4)
			c.draw_line(tip,fin,Color("ef9959"),2)
		for j in range(-7,10):
			var width=[1,2,2,3,4,4,5,5,5,5,5,5,4,4,3,2,1][j+7]
			var center=(body+axis*j).round()
			c.draw_line(center-normal*width,center+normal*width,Color("214358"),2)
			if width>1:
				c.draw_line(center-normal*(width-1),center+normal*(width-1),Color("4795a5") if j%5 else Color("39708a"),2)
				c.draw_rect(Rect2(center-Vector2(0,1),Vector2(2,2)),Color("91d4c5"))
		var eye=(body+axis*5).round()
		c.draw_rect(Rect2(eye-Vector2.ONE,Vector2(3,3)),Color("ffeead"))
		c.draw_rect(Rect2(eye,Vector2(2,2)),INK)
	else:
		var pulse=sin(clock*4.4)
		var dome=(p-Vector2(0,14+2*pulse)).round()
		for i in 5:
			for j in 5:
				var sway=round(sin(clock*4.0+i*1.2-j*0.6)*(1+j*0.36))
				var pos=dome+Vector2(-6+3*i+sway,2+j*2)
				c.draw_rect(Rect2(pos,Vector2(2,3)),Color("faabbd") if j%2 else Color("cb729a"))
		for j in 9:
			var w=[4,6,7,8,9,9,10,10,9][j]+roundi(pulse)
			c.draw_rect(Rect2(dome+Vector2(-w,-6+j),Vector2(2*w,1)),Color("763f6a"))
			if j>0 and j<8:
				c.draw_rect(Rect2(dome+Vector2(1-w,-6+j),Vector2(2*w-2,1)),Color("ef90ae") if j>4 else Color("ffc6c1"))
		c.draw_rect(Rect2(dome+Vector2(-5,-3),Vector2(4,2)),Color("fff3d7"))
		c.draw_rect(Rect2(dome+Vector2(-3,-4),Vector2(4,1)),Color("fff3d7"))

func paint_terrestrial(c,a,p:Vector2,now:float):
	var deer=a.art==13
	var scale_map={16:0.45,17:1.25,18:1.0,19:1.05,20:1.35,22:0.38,23:1.3}
	var unit=(0.89 if deer else 0.91)*(0.68 if a.age==0 else 1.0)*float(scale_map.get(a.art,1.0))
	var heading:Vector2=a.get("dir",Vector2.RIGHT)
	if heading.length_squared()<0.001: heading=Vector2.RIGHT
	heading=heading.normalized()
	var mirror=heading.x<0
	var moving=!a.path.is_empty()
	var view=0 if absf(heading.y)<0.38 else (2 if absf(heading.x)<0.38 else 1)*int(signf(heading.y))
	var pace=17.0 if deer else 14.0
	var phase=fposmod(a.get("steps",0.0)/(pace*unit),1.0)
	var clock=now+a.id*1.79
	var bob=0.9*pow(sin(phase*TAU),2) if moving else 0.4*sin(clock*2.9)
	var graze=0.0 if moving else smoothstep(-0.07,0.6,sin(clock*1.7))
	var body=p-Vector2(0,(11.0 if deer else 9.6)+bob)*unit
	var rear=body+Vector2(-9.4*heading.x,-5.9*heading.y-1.0)*unit
	var flip=sin(clock*6.4)
	var tuft=rear+Vector2(-heading.x*3.7+flip*1.2,-1.4+flip*1.5)*unit
	var lower=graze*(11.0 if deer else 6.0)*clampf(1.0-heading.y*0.44,0.55,1.0)
	var head=body+Vector2(heading.x*(10.0+graze*1.8),5.7*heading.y+(-6.0 if deer else -1.3)+lower+bob*0.4)*unit
	var neck=body+Vector2(heading.x*5.4,heading.y*2)*unit
	for front in [false,true]:
		for pair in [-1,1]:
			for side in [-1,1]:
				var near=heading.x*side<0 if abs(view)<2 else heading.y*pair>0
				if near==front: leg(c,p,heading,unit,phase,moving,bob,deer,pair,side,near)
		if front==(view<0):
			c.draw_line(rear,tuft,INK,4*unit)
			c.draw_line(rear,tuft,MILK,2.3*unit)
		if front==(view>=0):
			if deer:
				c.draw_line(neck,head,INK,7*unit)
				c.draw_line(neck,head,FUR,5*unit)
				c.draw_rect(Rect2(neck-Vector2(2,2)*unit,Vector2(4,4)*unit),FUR)
				c.draw_line(neck+Vector2.RIGHT*unit,head+Vector2.RIGHT*unit,AMBER,2*unit)
			var antlers=deer and a.age>=1 and posmod(a.id,3)!=0
			var blink=fposmod(clock,3.7)<0.12
			place(c,face(deer,view,antlers,blink),head-Vector2(0,3)*unit,unit,mirror)
		if !front: place(c,torso(deer,view),body,unit,mirror)
	# Species identity is added by paint_overlay after the shared rig on top.

func paint_overlay(c,a,p:Vector2,heading:Vector2,unit:float,now:float,mirror:bool):
	var body=p-Vector2(0,11.0*unit)
	if a.art==16:
		var hop=absf(sin(now*7.0+a.id))*3.0 if a.path.is_empty() else 0.0
		for sgn in [-1,1]:
			c.draw_line(body+Vector2(sgn*6,-2)*unit,body+Vector2(sgn*11,4+hop)*unit,Color("b8a888"),3.5*unit)
			c.draw_line(body+Vector2(sgn*6,-2)*unit,body+Vector2(sgn*11,4+hop)*unit,Color("e8dfc8"),2.0*unit)
	elif a.art==17:
		c.draw_circle(body+Vector2(0,2)*unit,7*unit,Color("c9a876"))
		c.draw_rect(Rect2(body+Vector2(-3,-10)*unit,Vector2(6,4)*unit),Color("a67c52"))
		var tail=body+Vector2(-heading.x*10,-2)*unit
		c.draw_line(tail,tail+Vector2(sin(now*5+a.id)*2,8)*unit,Color("5c4632"),2.0*unit)
	elif a.art==18:
		c.draw_circle(body,10*unit,Color("5c4a3a"))
		c.draw_line(body+heading*8,body+heading*13,Color("e8dcc8"),3*unit)
		c.draw_line(body+Vector2(-heading.x*9,2),body+Vector2(-heading.x*12,6),Color("8a7a68"),3*unit)
		c.draw_circle(body+heading*9,5*unit,Color("6b5847"))
	elif a.art==19:
		c.draw_circle(body,8*unit,Color("7c8594"))
		var rear=body-heading*9*unit
		c.draw_line(rear,rear-heading*9*unit+Vector2(0,3*unit),INK,3.0*unit)
		c.draw_line(rear,rear-heading*9*unit+Vector2(0,3*unit),Color("9aa3b2"),1.8*unit)
		var snout=body+heading*11*unit
		c.draw_line(snout,snout+heading*5*unit,INK,3*unit)
		c.draw_line(snout,snout+heading*5*unit,Color("b6bdc9"),1.8*unit)
	elif a.art==20:
		c.draw_circle(body,12*unit,Color("6b4f35"))
		c.draw_circle(body+heading*10*unit,6*unit,Color("7d5f42"))
		c.draw_circle(body+heading*15*unit-Vector2(0,2*unit),3.5*unit,Color("3a2c1e"))
		c.draw_rect(Rect2(body+heading*12*unit-Vector2(2,1)*unit,Vector2(4,2)*unit),Color("d8c8a8"))
	elif a.art==22:
		var croak=sin(now*3.0+a.id)
		c.draw_circle(body,4.5*unit,Color("8fce62"))
		c.draw_circle(body+heading*4*unit,2.5*unit,Color("c8f0a0"))
		c.draw_circle(body+Vector2(0,2*unit),2.0*unit,Color("e8ffd0"))
		for sgn in [-1,1]:
			c.draw_line(body+Vector2(sgn*4,3)*unit,body+Vector2(sgn*7,6)*unit,Color("5a9c46"),2.5*unit)
	elif a.art==23:
		var swim=sin(now*4.0+a.id)*2.0
		c.draw_line(body-heading*12*unit,body+heading*14*unit,Color("4a6b3a"),5*unit)
		c.draw_line(body-heading*12*unit,body+heading*14*unit,Color("6b9c52"),3*unit)
		c.draw_circle(body+heading*15*unit,4*unit,Color("5a7d44"))
		c.draw_line(body-heading*12*unit,body-heading*20*unit+Vector2(0,swim*unit),Color("4a6b3a"),3*unit)
		c.draw_rect(Rect2(body+heading*17*unit-Vector2(1,1)*unit,Vector2(2,2)*unit),INK)

func paint(c,a,p:Vector2,now:float):
	if a.art in [21,24]:
		paint_marine(c,a,p,now)
	else:
		paint_terrestrial(c,a,p,now)
		var heading:Vector2=a.get("dir",Vector2.RIGHT)
		if heading.length_squared()<0.001: heading=Vector2.RIGHT
		heading=heading.normalized()
		paint_overlay(c,a,p,heading,0.9*(0.68 if a.age==0 else 1.0),now,heading.x<0)
