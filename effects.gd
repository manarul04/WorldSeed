extends RefCounted
# World-space ink. Emotes and effects share the simulation clock with the joints.
const SHADE=Color("202038")
const GOLD=Color("ffd064")
const WHITE=Color("fff5d2")
const LEAF=Color("90eac1")
const RED=Color("ff7951")
const CYAN=Color("a0ebf6")
const SIGNS={
"confused":["01110","10001","00001","00110","00100","00000","00100"],
"talk":["00000","00000","00000","10101","00000","00000","00000"],
"argue":["00100","00100","00100","00100","00100","00000","00100"],
"salute":["00000","01010","11111","11111","01110","00100","00000"],
"fight":["10001","10001","01010","00100","01010","11011","10001"]}
func emote(c,p,a,now):
	var state=a.get("action","")
	var role=a.get("mission","")
	if !role.is_empty() and role!="return":
		var tint=c.COLORS[a.home]
		var q=p-Vector2(0,33)
		c.draw_rect(Rect2(q-Vector2(4,2),Vector2(8,4)),SHADE)
		c.draw_rect(Rect2(q-Vector2(3,1),Vector2(6,2)),tint)
	if !SIGNS.has(state): return
	if state=="confused" and a.get("arrival",0.0)<0.5: return
	if state=="talk" and sin(now*3+a.id)<-0.25: return
	var mid=p-Vector2(0,round(40+sin(now*4+a.id)*1.2)+(6 if role else 0))
	var fill=RED if state in ["argue","fight"] else (GOLD if state=="confused" else LEAF)
	if c.zoom<1.1:
		c.draw_rect(Rect2(mid-Vector2(3,3),Vector2(6,6)),SHADE)
		c.draw_rect(Rect2(mid-Vector2(2,2),Vector2(4,4)),fill)
		return
	for i in 2:
		var col=SHADE if i==0 else fill
		c.draw_rect(Rect2(mid+Vector2(-7+i,-5+i),Vector2(14-2*i,10-2*i)),col)
		c.draw_rect(Rect2(mid+Vector2(-5+i,-6+i),Vector2(10-2*i,12-2*i)),col)
	c.draw_rect(Rect2(mid+Vector2(-2,5),Vector2(4,3)),SHADE)
	c.draw_rect(Rect2(mid+Vector2(-1,5),Vector2(2,2)),fill)
	var rows=SIGNS[state]
	for y in 7:
		for x in 5:
			if rows[y][x]=="1":
				c.draw_rect(Rect2(mid+Vector2(x-2.5,y-3.5),Vector2(1.2,1.2)),SHADE)
func arrival(c,p,t,human):
	if t>1.1: return Vector2.ZERO
	var tint=GOLD if human else CYAN
	var pulse=1.0-smoothstep(0.33,1.1,t)
	var r=5.0+18*smoothstep(0.0,0.9,t)
	for i in 32:
		var angle=i*TAU/32+0.5*t
		var offset=Vector2(cos(angle)*r,sin(angle)*r*0.42)
		c.draw_rect(Rect2(p+offset.round(),Vector2(2.5,1.5)),Color(WHITE if i%4 else tint,pulse))
	for j in 11:
		var freq=2.4*j+t*0.7
		var h=fmod(t*0.8+j*0.19,1.0)
		var pos=p+Vector2(15*cos(freq)*(1-h*0.6),-h*38+4*sin(freq)).round()
		var col=Color(tint if j%3 else WHITE,pulse)
		c.draw_rect(Rect2(pos,Vector2(2,2)),col)
		if h>0.4 and j%2==0:
			c.draw_rect(Rect2(pos-Vector2(1,0),Vector2(4,1)),col)
			c.draw_rect(Rect2(pos-Vector2(0,1),Vector2(1,4)),col)
	return Vector2(0,-17*(1-smoothstep(0.0,0.36,t))-2.5*sin(PI*smoothstep(0.36,0.58,t)))
func smoke(c,p,time):
	for j in 5:
		var u=fmod(time*0.65+j*0.2,1.0)
		var q=p+Vector2(round(6*sin(j+u*3)*u),-18-round(30*u))
		c.draw_rect(Rect2(q,Vector2(2,2)),Color(GOLD if j%2 else WHITE,1-u))
func transport(c,p,k,now,dir):
	if k==15:
		for i in 9:
			var t=fmod(now*1.9+i/9.0,1.0)
			var q=p+Vector2(sin(i*2.5)*14+4*t,cos(i*2.5)*6-29*t)
			c.draw_rect(Rect2(q,Vector2(10,12)*(1.0-t*0.8)),RED if t<0.52 else GOLD)
		smoke(c,p,now)
		return
	if k==11:
		var q=p-Vector2(0,round(1.25*sin(now*5)))
		c.draw_rect(Rect2(q-Vector2(14,2),Vector2(30,3)),CYAN)
		for j in 4:
			var w=21-j*2
			c.draw_rect(Rect2(q+Vector2(-w,-10+j*2),Vector2(2*w,2)),[SHADE,Color("be703a"),Color("80452f"),SHADE][j])
		c.draw_rect(Rect2(q-Vector2(2,33),Vector2(3,25)),SHADE)
		for j in 17:
			var w=4+int(j*0.58)
			c.draw_rect(Rect2(q+Vector2(1,-31+j),Vector2(w,1)),WHITE if j<15 else GOLD)
		c.draw_rect(Rect2(q-Vector2(10,34),Vector2(10,4)),RED)
		for i in 4:
			var u=fmod(now*2+i/4.0,1.0)
			c.draw_rect(Rect2(p-Vector2(dir*(18+u*16),i*2-5),Vector2(6,1)),Color(WHITE,1-u))
	else:
		c.shadow(p,35)
		var q=p-Vector2(0,round(abs(sin(now*9))))
		c.draw_rect(Rect2(q-Vector2(14,17),Vector2(28,12)),SHADE)
		c.draw_rect(Rect2(q-Vector2(13,16),Vector2(26,9)),Color("b4683e"))
		for x in [-11,-4,3]:
			c.draw_rect(Rect2(q+Vector2(x,-21),Vector2(7,6)),GOLD)
			c.draw_rect(Rect2(q+Vector2(x+3,-21),Vector2(1,7)),SHADE)
		for x in [-9,9]:
			var hub=p+Vector2(x,-5)
			c.draw_circle(hub,5,SHADE)
			c.draw_circle(hub,3.5,Color("d99054"))
			var spoke=Vector2.from_angle(now*12*dir)*3
			c.draw_line(hub-spoke,hub+spoke,SHADE,1.5)
