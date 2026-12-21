extends "res://settlement_art.gd"
# Draw animated objects together in one transparent texture, with gutters.
# Coordinates stay in world pixels until this last rendering step.
var view
var actors=[]
var sites=[]
var zoom=2.0
const CELL=152
const COLS=10
const ROWS=9
const SITE=224
const FOOT=12
const DIRS=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]

func setup(scene):
	view=scene
	game=view.main.game
	architecture=view.main.architecture
	fx=view.main.fx
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func region(index):
	return Rect2((index%COLS)*CELL,(index/COLS)*CELL,CELL,CELL)

func site_region(index):
	return Rect2(index*SITE,ROWS*CELL,SITE,SITE)

func shadow(_p,_w): pass

func _draw():
	var s=game.s
	var now=s.get("motion",0.0)
	for i in actors.size():
		var a=actors[i].duplicate()
		var rect=region(i)
		var p=rect.position+Vector2(CELL*0.5,CELL-FOOT)
		draw_set_transform(p,0,Vector2.ONE*zoom)
		var pos=Vector2.ZERO
		if a.has("art") and a.art in [11,14,15]:
			fx.transport(self,pos,a.art,now,-1 if a.get("dir",Vector2.RIGHT).rotated(view.yaw).x<0 else 1)
			continue
		var human=a.id>0
		if a.has("arrival"): pos+=fx.arrival(self,pos,a.arrival,human)
		a.dir=a.get("dir",Vector2.RIGHT).rotated(view.yaw)
		if human:
			var look=DIRS[a.face].rotated(view.yaw)
			a.face=(1 if look.x>0 else 3) if absf(look.x)>absf(look.y) else (0 if look.y>0 else 2)
			if a.has("bob"): a.bob=(a.bob-a.p).rotated(view.yaw)
			var town=s.towns[a.home]
			view.main.people.paint(self,a,pos,now,town.king==a.id and town.build.has(7))
			var gap=clampf(40.0*(1.0-view.main.people.unit),-4.0,15.0)
			fx.emote(self,Vector2(0,gap),a,now)
		else: view.main.wild.paint(self,a,pos,now)
	for i in sites.size():
		var rect=site_region(i)
		var slot=sites[i]
		draw_set_transform(rect.position+Vector2(SITE/2,SITE-28)-slot.p)
		if slot.has("kind"): draw_project(slot,"structure")
		else: hearth(slot.town,slot.p,"fire")
	draw_set_transform(Vector2.ZERO)
