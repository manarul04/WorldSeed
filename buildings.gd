extends RefCounted
# All coordinates are logical pixels from the front threshold.
const PAL=["292332","4c2f30","794435","a36142","cd8553","f3cd90","fff0c6",
"6b3540","9e4438","c46543","e78b58","ffcf69","4d5566","848181","bfb3a0",
"ecd7ba","203447","305e77","4b8b88","87b9a3","395338","68904b","adbf60",
"a5364b","db564c","684331","895336","2d4561","49698b","8aa8bc"]
var img
var colors=[]
var variant=0
func make():
	for c in PAL: colors.append(Color(c))
	var out={}
	for k in range(4,11):
		out[k]=[]
		for v in 3:
			variant=v
			var cx=44 if k==7 else 32
			var floor_y=92 if k==7 else 64
			img=Image.create_empty(2*cx,floor_y,false,Image.FORMAT_RGBA8)
			match k:
				4: tent()
				5: home()
				6: market()
				7: keep()
				8: field()
				9: well()
				10: jetty()
			# Preserve the footing when cropping transparent sky.
			var used=img.get_used_rect()
			var half=maxi(cx-used.position.x,used.end.x-cx)
			var pic=img.get_region(Rect2i(cx-half,used.position.y,half*2,floor_y-used.position.y))
			light_materials(pic,k)
			pic.resize(pic.get_width()*4,pic.get_height()*4,Image.INTERPOLATE_NEAREST)
			pic.generate_mipmaps()
			out[k].append(ImageTexture.create_from_image(pic))
	return out

# Bake subtle relief at native pixel resolution before scaling. Preserve the feet and alpha.
func light_materials(pic,k):
	var w=pic.get_width()
	var h=pic.get_height()
	for y in h:
		for x in w:
			var c=pic.get_pixel(x,y)
			if c.a==0: continue
			var u=(x+0.5)/w
			var v=(y+0.5)/h
			var grain=posmod(hash(Vector3i(x/2,y,variant)),29)/29.0
			var occlusion=0.13*smoothstep(0.63,1.0,v)+0.15*smoothstep(0.32,0.85,u)
			if k==5 and h-y in [18,17,16,15]: occlusion+=0.23-0.044*(18-h+y)
			if k==8: occlusion*=0.52
			# Window lights and golden trims stay warm in the shade.
			if c.r>0.95 and c.g>0.69 and c.b<0.45: continue
			var gain=1.09-occlusion+0.068*(grain-0.5)
			var rgb=Color(c.r*gain,c.g*gain,c.b*gain,1)
			pic.set_pixel(x,y,rgb.lerp(Color("30283e"),occlusion*0.43))

func r(x,y,w,h,c):
	if w>0 and h>0: img.fill_rect(Rect2i(x+int(img.get_width()/2),y+img.get_height(),w,h),colors[c])
func panel(x,y,w,h,c):
	r(x,y,w,h,0)
	r(x+1,y+1,w-2,h-2,c)
func beam(x,y,h):
	panel(x,y,4,h,2)
	r(x+1,y+1,1,h-3,4)
	r(x+1,y+1,2,1,5)
func flag(x,y):
	r(x,y,1,9,0)
	r(x-1,y,3,2,11)
	r(x+1,y+2,7,4,7)
	r(x+1,y+2,6,3,24)
	r(x+7,y+3,2,1,23)
func masonry(x,y,w,h):
	panel(x,y,w,h,12)
	for j in range(1,h-2,3):
		for i in range(-3 if j%2 else 1,w-1,6):
			var a=maxi(1,i)
			r(x+a,y+j,mini(w-1,i+5)-a,2,14 if (i+j)%5 else 13)
	r(x+1,y+1,w-2,1,15)
	r(x+w-4,y+2,3,h-3,13)
func window(x,y):
	panel(x,y,7,8,16)
	r(x+1,y+1,2,4,11)
	r(x+4,y+1,2,4,4)
	r(x+1,y+3,5,1,1)
	r(x-1,y+7,9,2,1)
	r(x,y+7,7,1,4)
func door(x,y):
	panel(x,y,10,16,2)
	for i in [1,4,7]: r(x+i,y+1,2,14,3)
	for j in [3,12]: r(x+1,y+j,8,1,0)
	r(x+7,y+8,1,2,11)
	r(x-1,y+15,12,1,14)
func roof(cx,y,w,h,pal):
	for j in h:
		var span=w-5+int(5.0*j/h)
		var x=cx-span
		r(x-1,y+j,2*span+2,1,0)
		r(x,y+j,span*2,1,pal[[2,1,1,0][j%4]])
		r(x+span*2-3,y+j,3,1,pal[0])
		for i in range(1+int(j/4)%2*2,span*2-4,5):
			var tile=posmod(hash(Vector3i(i,j/4,variant)),11)
			if j%4 in [1,2]:
				r(x+i,y+j,1,1,pal[0])
				if tile<3: r(x+i+1,y+j,3,1,pal[2])
			if j%4==0:
				r(x+i,y+j,1,1,pal[1])
				if tile<6: r(x+i+1,y+j,2,1,pal[3])
			if j%4==2 and tile==10: r(x+i+2,y+j,2,1,pal[0])
	panel(cx-w+3,y-2,w*2-6,4,pal[2])
	r(cx-w+4,y-1,w*2-9,1,pal[3])
	r(cx-w,y+h,2*w,2,0)
	r(cx-w+1,y+h,2*w-2,1,2)

func home():
	var tiles=[[7,8,9,10],[1,2,3,4],[7,8,3,10]][variant]
	masonry(-21,-8,42,8)
	panel(-20,-22,40,19,15)
	r(-19,-20,38,4,3)
	for i in 6:
		for x in [-17,13]: r(x+(i if x<0 else -i),-19+i,2,1,1)
	for x in [-20,-8,4,16]: beam(x,-21,19)
	door(-5,-16)
	for x in [-16,9]:
		window(x,-14)
		for j in 4:
			r(x+j*2,-6-j%2,2,2,20)
			r(x+j*2,-7-j%2,1,1,24 if j%2 else 22)
		r(x-1,-5,9,2,1)
		r(x,-5,7,1,3)
		r(x+1,-6,2,1,15)
	roof(0,-43,24,23,tiles)
	var chimney=9 if variant!=1 else -14
	masonry(chimney,-45,6,12)
	panel(chimney-1,-46,8,4,13)
	r(chimney+1,-45,4,1,0)
	if variant!=1:
		panel(-8,-30,13,9,4)
		window(-5,-30)
		for j in 7:
			r(-2-j,-36+j,j*2+2,1,1)
			r(-2-j,-36+j,2,1,5)
			r(-2+j,-36+j,2,1,3)

	# Lantern, threshold and climbing ivy.
	r(5,-14,3,1,0)
	r(6,-13,1,1,1)
	panel(5,-12,3,5,11)
	r(6,-11,1,2,6)
	r(-5,-2,10,1,13)
	r(-4,-2,5,1,15)
	for step in (12 if variant==2 else 8):
		var x=-20+int(step*0.6) if variant!=1 else 20-int(step*0.6)
		var y=-19+step%3+int(step/4)
		r(x-1,y,3,2,20)
		r(x,y,1,1,21 if step%3 else 22)
		if step%4==0: r(x,y+2,1,1,24)
	if variant==2:
		for j in range(-14,-8,2):
			r(-21,j,2,3,20)
			r(-21,j,1,1,21)

func tent():
	# Canvas ridge extends away from the entrance.
	for j in 24:
		var d=2+int(j*0.63)
		for k in range(12,-1,-1):
			var x=int(k*0.72)
			r(x-d-1,-24+j-k,d*2+2,1,0)
			r(x-d,-24+j-k,d*2,1,3 if j%6==5 else 4)
	for k in 13:
		r(int(k*0.72)-1,-25-k,4,2,5)
	flag(8,-45)
	for j in 24:
		var d=2+int(j*0.63)
		r(-d-1,-24+j,d*2+2,1,0)
		if j==23: break
		r(-d,-24+j,d*2,1,4)
		r(-d,-24+j,d+1,1,6)
		r(-d+2,-24+j,1,1,5)
		r(int(d*0.58),-24+j,2,1,3)
		if j>7:
			var gap=int((j-7)*0.44)
			r(-gap-1,-24+j,2*gap+2,1,2)
			r(-gap,-24+j,2*gap,1,0)
	for x in [-18,14,23]: beam(x,-5 if x!=23 else -17,5)
	for j in 16:
		r(1+int(j*0.55),-17+j,1,1,5)
		r(-2-int(j*0.55),-17+j,1,1,3)
	r(-6,-3,12,2,1)
	r(-4,-2,9,1,3)
	r(-4,-25,8,2,2)
	r(-3,-25,6,1,5)

func market():
	for x in [-17,13]: beam(x,-25,25)
	panel(-17,-10,34,9,3)
	r(-16,-9,32,1,5)
	for x in range(-15,15,5): r(x,-7,1,5,2)
	for i in 3:
		panel(i*10-15,-12,10,6,4)
		for j in 4:
			r(i*10-14+j*2,-12-j%2,2,4,[24,21,10][i])
			r(i*10-14+j*2,-12-j%2,1,1,[10,22,11][i])
	panel(-20,-30,40,15,16)
	for i in 8:
		var x=i*5-20
		var cols=[17,28,18][variant]
		r(x,-29,5,13,cols if i%2 else 15)
		r(x,-29,5,2,16 if i%2 else 4)
		r(x,-27,4,10,[19,29,19][variant] if i%2 else 6)
		r(x,-19,5,2,17 if i%2 else 5)
		r(x,-16,5,3,0)
		r(x+1,-16,3,2,cols if i%2 else 5)
	r(-20,-31,40,2,1)
	r(-18,-31,36,1,5)

func spire(x,y,n,tiles):
	for j in n:
		var d=1+int(10.0*j/n)
		r(x-d,y+j,2*d+1,1,0)
		r(x-d+1,y+j,d,1,tiles[2] if j%4 else tiles[1])
		r(x+1,y+j,d-1,1,tiles[1] if j%4 else tiles[0])
		r(x-d+1,y+j,1,1,tiles[3])
	r(x-1,y-1,3,2,11)
	r(x-10,y+n-1,21,1,11)
func keep():
	var tiles=[[16,27,28,29],[16,17,18,19],[7,8,9,10]][variant]
	masonry(-10,-64,21,35)
	spire(0,-80,18,tiles)
	for x in [-6,0,6]:
		panel(x-2,-60,5,10,16)
		r(x-1,-57,2,5,11)
	flag(0,-90)
	r(1,-87,13,4,23)
	r(1,-87,9,1,24)
	r(5,-86,2,2,11)
	masonry(-21,-47,42,38)
	roof(0,-53,24,14,tiles)
	r(-22,-40,44,1,11)
	for x in [-15,-4,7]: window(x,-37)
	masonry(-30,-23,60,23)
	for x in range(-28,29,6): masonry(x,-26,5,6)
	panel(-10,-20,20,20,12)
	door(-5,-16)
	for x in [-8,6]:
		r(x,-17,2,15,15)
		r(x,-15,2,2,11)
	for x in [-28,28]:
		masonry(x-9,-40,19,39)
		window(x-3,-31)
		masonry(x-10,-42,21,6)
		spire(x,-62,20,tiles)
		for j in 14:
			var d=4 if j<10 else 13-j
			r(x-d,-21+j,d*2+1,1,7)
			r(x-d+1,-21+j,d*2-1,1,23)
		r(x-4,-21,9,1,11)
		for j in 5:
			var d=2-abs(2-j)
			r(x-d,-17+j,2*d+1,1,11)
	for j in 4:
		r(-5,-26+j,10,1,7)
		r(-3,-26+j,6,1,11)
	for x in [-3,0,2]: r(x,-28,1,3,11)

func field():
	# Open furrows leave space around the crops so their silhouettes read at a distance.
	panel(-22,-34,44,34,25)
	for y in [-29,-21,-13,-5]:
		r(-21,y-2,42,4,1)
		r(-20,y+1,40,1,3)
		for x in range(-18,21,6):
			var seed_value=posmod(hash(Vector3i(x,y,variant)),13)
			var h=4+seed_value%3
			r(x-2,y-1,5,1,0)
			if variant==0:
				for i in [-2,0,2]:
					var rise=h-abs(i)+1
					r(x+i,y-rise,1,rise,4)
					r(x+i-1,y-rise,2,2,26)
					r(x+i,y-rise-1,1,3,4)
					r(x+i-1,y-rise,1,1,15)
				r(x-2,y-2,4,1,22)
			else:
				r(x-2,y-4,5,4,20)
				r(x-1,y-5,3,4,21)
				r(x-2,y-4,2,1,22)
				r(x+1,y-2,2,1,21)
				if variant==1:
					r(x,y-6,1,3,20)
					r(x-2,y-3,2,2,24)
					r(x+1,y-5,2,2,23)
					r(x+1,y-5,1,1,10)
				elif seed_value>2:
					r(x-1,y-4,2,3,22)
					r(x-1,y-4,1,1,6)
	for y in [-35,-6]:
		panel(-22,y,44,4,3)
		r(-21,y+1,42,1,5)
		for x in [-22,-8,5,18]: beam(x,y-2,8)
func well():
	masonry(-11,-12,22,12)
	panel(-10,-14,20,7,14)
	r(-8,-13,16,4,16)
	r(-6,-12,8,1,18)
	for x in [-10,6]: beam(x,-26,19)
	r(-9,-19,18,2,1)
	r(0,-19,1,8,4)
	panel(-2,-14,5,4,3)
	roof(0,-30,13,8,[1,2,3,5])
func jetty():
	for x in [-12,9]: r(x,-32,4,32,1)
	for j in 8:
		var y=-32+j*4
		var w=16 if j>4 else 10
		r(-w,y,w*2,4,1)
		r(-w+1,y,w*2-2,3,3)
		r(-w+1,y,w*2-2,1,4)
		r(-w+3+j,y+1,4,1,2)
	for x in [-16,12]:
		for y in [-15,-7]: beam(x,y,7)
	for x in [-8,3]:
		panel(x,-12,8,8,2)
		for i in 6: r(x+i+1,-11+i,1,1,5)
		r(x+1,-11,6,1,4)

