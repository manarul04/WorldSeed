extends SceneTree
class Study extends Node2D:
	var rig=preload("res://people_rig.gd").new()
	var game=preload("res://sim.gd").new()
	var count=0
	var failures=0
	var sample=0
	var zoom=6.0
	var poses=["salute","salute","salute","confused","talk","argue","walk","walk","carry","axe","hammer","guard"]
	func _ready():
		game.new_world(124)
		texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	func _draw():
		draw_rect(Rect2(0,0,1280,720),Color("173644"))
		for i in poses.size():
			var a=game.s.folk[i].duplicate()
			var p=Vector2(108+212*(i%6),285+330*(i/6))
			draw_rect(Rect2(p-Vector2(100,253),Vector2(200,310)),Color("285361"))
			draw_string(ThemeDB.fallback_font,p+Vector2(-98,37),["Lambai","Lambai","Lambai","Bingung","Bicara","Berselisih","Langkah","Langkah","Angkut","Tebang","Bangun","Jaga"][i],HORIZONTAL_ALIGNMENT_CENTER,196,17,Color("ffe5a6"))
			a.action=poses[i]
			a.face=[0,1,3,0,1,3,1,0,1,1,3,1][i]
			a.dir=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][a.face]
			if a.action=="walk":
				a.walking=true
				a.action=""
			a.steps=sample*0.58
			a.age=23
			if i==11: a.gear=5
			if i==9: p.x-=30
			if i==10: p.x+=30
			draw_set_transform(p,0,Vector2(6,1.35))
			draw_circle(Vector2.ZERO,9,Color("15323e"))
			draw_set_transform(p,0,Vector2.ONE*zoom)
			rig.paint(self,a,Vector2.ZERO,sample/30.0,i==2)
			var upper=rig.near_shoulder.distance_to(rig.near_elbow)/rig.unit
			var lower=rig.near_hand.distance_to(rig.near_elbow)/rig.unit
			if absf(upper-rig.UPPER)>0.01 or absf(lower-rig.FORE)>0.01: failures+=1
			if i<4 and absf(rig.near_hand.x-rig.head_anchor.x)/rig.unit<8.0: failures+=1
			count+=1
			draw_set_transform(Vector2.ZERO)
func _init():
	run.call_deferred()
func run():
	var canvas=Study.new()
	root.add_child(canvas)
	for i in 90:
		canvas.sample=i
		canvas.queue_redraw()
		await RenderingServer.frame_post_draw
		if i==18 and "capture" in OS.get_cmdline_user_args():
			root.get_texture().get_image().save_png(ProjectSettings.globalize_path("res://../ws_life_checks/WorldSeed-Pose.png"))
	print("RIG samples ",canvas.count," FAIL ",canvas.failures)
	quit(int(canvas.failures>0 or canvas.count<1080))
