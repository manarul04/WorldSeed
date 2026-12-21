extends Node2D
var game
var architecture
var fx
const COLORS=[Color("ffcd68"),Color("79e6df"),Color("ff9b93")]
const INK=Color("112637")
const GOLD=Color("ffdb8e")
const MINT=Color("98ead1")
func stamp(p,rows,palette):
	for y in rows.size():
		for x in rows[y].length():
			var n=int(rows[y][x])
			if n: draw_rect(Rect2(p+Vector2(x,y)*2,Vector2(2,2)),palette[n-1])
const STONE=[Color("332b36"),Color("655868"),Color("a39492"),Color("e2d2b5")]
const WOOD=[Color("42202a"),Color("84432a"),Color("c17433"),Color("ffd27b")]
func bundle(p,stone):
	if stone: stamp(p-Vector2(5,5),["01110","14331","13221","01110"],STONE)
	else: stamp(p-Vector2(8,4),["01111110","14333331","13222221","01111110"],WOOD)
func draw_site(t,p):
	var z=t.site
	var step=9 if t.fire else z.step
	if step>=4:
		var r=minf(1,z.work/2.0) if step==4 else 1.0
		for y in range(-8,9):
			var w=int(sqrt(1.0-y*y/81.0)*13*r)
			if w<1: continue
			draw_rect(Rect2(p+Vector2(-w*2,y*2),Vector2(w*4,2)),Color("ac713e") if y>=7 else Color("d79c58"))
			for x in range(-w,w):
				if posmod(x*17+y*y*7,23)<2: draw_rect(Rect2(p+Vector2(x,y)*2,Vector2(3,2)),Color("eaba70") if x%2 else Color("bc8546"))
	if step<9:
		for i in mini(step,4):
			var q=p+game.POSTS[i]
			if i>0 or step>=4:
				var prev=p+game.POSTS[(i+3)%4]
				for j in range(0,int(prev.distance_to(q)),6):
					draw_rect(Rect2(prev.move_toward(q,j),Vector2(3,2)),Color("ffe58e"))
			stamp(q-Vector2(3,10),["111","143","132","132","121","111"],WOOD)
		for i in 3:
			if z.load[i]==2 and step<(7 if i==2 else 8):
				bundle(p+Vector2(20 if i==2 else -19,6+i*5),i==2)
func hearth(t,p,layer="both"):
	var z=t.site
	var step=9 if t.fire else z.step
	if step<6: return
	if layer!="fire":
		firewood(p,step,z)
	if !t.fire or layer=="ground": return
	flame(p)

func firewood(p,step,z):
	draw_rect(Rect2(p-Vector2(11,4),Vector2(22,11)),Color("633d34"))
	for i in (mini(10,int(z.work*6.25)+1) if step==6 else 10):
		bundle(p+Vector2(round(cos(i*TAU/10)*12),round(sin(i*TAU/10)*7)),true)
	if step>=7:
		bundle(p+Vector2(-2,2),false)
		if step>=8 or z.work>0.6: bundle(p+Vector2(2,-2),false)

func flame(p):
	fx.smoke(self,p,game.s.get("motion",0.0))
	var f=int(game.s.get("motion",0.0)*9)%3
	var rows=[["00001000","00011000","00012000","00122010"],["00000000","00100000","00110010","00121010"],["00010000","00011000","01012000","01212000"]][f]
	stamp(p-Vector2(8,20),rows+["01212210","01223210","12233221","12334321","12344321","01233210","00111000"],[Color("bc3821"),Color("ff7020"),Color("ffbe23"),Color("fff8b2")])

func draw_project(z,layer="both"):
	var p=z.p
	var tex=architecture[z.kind][z.get("variant",0)]
	var size=tex.get_size()*0.5
	var w=int(size.x/2)
	var phase=z.phase
	var u=clampf(z.time/[1.1,1.4,0.7,0.6,1.6,2.0,1.4][phase],0,1)
	var now=game.s.get("motion",0.0)
	if layer!="structure":
		var ground_h=32 if z.kind!=7 else 55
		if phase>=1:
			var cleared=round(ground_h*u) if phase==1 else ground_h
			draw_rect(Rect2(p-Vector2(w,cleared),Vector2(w*2,cleared+3)),Color("a16a46"))
			for i in range(0,int(cleared),4):
				draw_rect(Rect2(p+Vector2(-w+1,-i),Vector2(w*2-2,3)),Color("d39c61"))
		var posts=[Vector2(-w,-ground_h),Vector2(w,-ground_h),Vector2(w,3),Vector2(-w,3)]
		for j in 4:
			if phase==0 and j>int(u*4): break
			var q=p+posts[j]
			var length=posts[j].distance_to(posts[(j+1)%4])
			var r=clampf(u*4-j,0,1) if phase==0 else 1.0
			for i in range(0,int(r*length),7):
				draw_rect(Rect2(q.move_toward(p+posts[(j+1)%4],i),Vector2(4,2)),GOLD)
			stamp(q-Vector2(3,10),["111","143","132","132","121","111"],WOOD)
	if layer=="ground": return
	if phase>=4:
		var amount=u if phase==4 else 1.0
		for x in range(-w,-w+int(2*w*amount),9):
			draw_rect(Rect2(p+Vector2(x,-5),Vector2(8,6)),STONE[1])
			draw_rect(Rect2(p+Vector2(x,-5),Vector2(8,3)),STONE[3])
		if phase<6:
			for j in 3: bundle(p+Vector2(-w+5,-12-j*5),j==0)
	if phase>=5:
		# Reveal the actual structure in courses from the ground up.
		var part=lerpf(0,0.52,u) if phase==5 else lerpf(0.52,1,u)
		var h=round(size.y*part/2)*2
		if h>0:
			draw_texture_rect_region(tex,Rect2(p-Vector2(w,h),Vector2(2*w,h)),Rect2(0,2*(size.y-h),4*w,2*h))
		if z.kind!=8:
			var height=mini(size.y-2,h+12)*(1.0-smoothstep(0.83,1.0,part))
			for x in [-w+4,w-4]:
				draw_rect(Rect2(p+Vector2(x-2,-height),Vector2(4,height)),WOOD[0])
				draw_rect(Rect2(p+Vector2(x-1,-height),Vector2(2,height)),WOOD[3])
			for j in range(11,int(height),21):
				draw_rect(Rect2(p+Vector2(-w,-j),Vector2(w*2,3)),WOOD[1])
				draw_rect(Rect2(p+Vector2(-w,-j),Vector2(w*2,1)),WOOD[3])
		if z.time>0:
			for j in 5:
				var a=fmod(now*2+j/5.0,1)
				var q=p+Vector2(11+j*2+a*6,-4-10*sin(a*PI))
				draw_rect(Rect2(q,Vector2(2,2)),Color(GOLD,1-a))
	var height=maxf(50,size.y+9)
	draw_rect(Rect2(p-Vector2(28,height),Vector2(56,5)),INK)
	draw_rect(Rect2(p-Vector2(27,height-1),Vector2(54*(phase+u)/7,3)),MINT)
