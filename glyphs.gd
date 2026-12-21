extends RefCounted
const PALETTE={"k":"142032","w":"fff7d4","s":"a0b5c9","a":"58ede0","b":"328ada","d":"27508d","y":"ffdc63","o":"e99539","r":"ef5653","p":"ffbc85","t":"985037","g":"83df54","l":"d6fa70","f":"27865a"}
const ART={
"0":"..yyyy.../.ywaaby../ywwaaaby./yaaaabby./yaabbbdy./.ybbddy../..yyyyot./......tot/.......to",
"1":"..ooooo../.oyyoot t./.ootpptt./.tppkpkp./..ppppp../...ttt.../.gaaaafg./pggaaafgp/.fftttff.",
"2":"....l..g./.l.gg.g../.ggggggg./lglggglgg/ggggffggf/ftfottfft/tootttoot/ttoottttt/.ttttttt.",
"3":"........./..wwa..../.waaba.../waabb.ww./abbbaaaaw/bbdbaabbb/ddbbbbddd/bbbddddbb/.ddddddd.",
"4":"....l..../...lgg.../..lgggf../...ggf.../.lgggggf./..ggggf../.gggggff./ffffoffff/....t....",
"5":"....w...a/...wyw.../..wyyyw../wwyywyyww/.oyywyy o./..oyyyo../a..oyo.../....o..a./....o....",
"6":"........y/.....y.yr/....yoyr./..ryoyrr./.royoorr./roooorr../rotttor../rtttto.../.rrro....",
"7":"w.......w/sw.....ws/.sw...ws./..sw.ws../...sws.../.y.wsws.y/..ys..yy./.tyy.yy t./t..y.y..t",
"8":"....y..../...yyy.../.yyyyyyy./.waaaaab./.waayaab./.baayaab./..baaab../...bab.../....b....",
"9":"..yyyyy../.ywwyyyo./ywyoooyyo/ywoyyoyyo/yyoyyoyyo/yyoyyoyyo/yyyoooyyo/.yyyyyoo./..ooooo..",
"10":"..wwwww../.wwwwwww./wwwwwwwww/sswwwwwss/kkskskskk/.sssksss./.sskkkss./..sssss../...kkk...",
"11":".o.....o./oo.o.o.oo/.ooo.ooo./...o.o.../tooooooot/.tokwkot./..opwpo../...wkw.../...ttt...",
"13":"...gg..g./.lgfg.glg/ggfaaaffg/gawwaaabf/aabbbbbba/gbbbaawbg/.gabbbaag/..ggfff../.........",
"12":"......y../..w......./....yy.../...yyyo../..yyyyyo./.ywyoyyyo/yyyyyywyo/ooooooooo/..aaa aa..",
"seed":"........./.....lllg/lllg.lggf/.gggfgff./..ffgf.../....g..../...oyo.../..oyyyo../...ooo...",
"map":"..y...w../.ywy.wwy./ywgwygwwy/yggwyagwy/yawgyaggy/ywaaywawy/ywwgygwwy/..yywwy../....yy...",
"book":"..yyyyyy./.yrrrrrt./.y rwwrrt./.yrrrrrt./.yrwwrrt./.yrrrrrt./.ttttttt./.wwwwwwt./..tttttt.",
"save":"bbbbbbbd./bwwwwwwbd/bwwwwwwbd/bbbbbbbbd/bbwwwwwbd/bbwswwwbd/bbwswwwbd/bbwwwwwbd/ddddddddd",
"load":"...a...../..aa...../.aaaaaa../..aa...a./...a...a./.......a./.yyyyy.a./yyyyyyya./ooooooo..",
"new":"..aaa..y./.aggba.y./agggbyyyy/abgbbb.y./abbggbbb./.bbggbb../..bdbb.../....o..../..ooooo..",
"pause":".yyy.yyy./.yyy.yyy./.yyy.yyy./.yyy.yyy./.yyy.yyy./.yyy.yyy./.yyy.yyy./.ooo.ooo.",
"play":"..g....../..gg...../..ggg..../..gggg.../..ggggg../..gggg.../..ggg..../..gg...../..g......",
"heart":".rrr.rrr./rwwrrrrrr/rwrrrrrrr/rrrrrrrrr/.rrrrrrt./..rrrrt../...rrt.../....t....",
"paw":"...w.w.../...w.w.../.w.....w./.w..p..w./...ppp.../..ppppp../.ppppppp./.ppp.ppp./.........",
"15":"........./..w...w../.ww.www./..wwwww../...www.../....w..../...w...../..w.w..../.........",
"16":"........./...tt..../..twwt.../.twwkwtt./..wwww.../...ww..../..w..w.../.ww..ww../.........",
"17":"...w...../..ww...../.wwww..../.wkkww.../..wwww.../.wwwwww../.w....w../.ww..ww../.........",
"18":"........./..www..../.wwwww.../.wwkwww../..wwww.../.wwww..../..ww..w../.ww...ww./.........",
"19":"........./.www..www/.wwwwwwww/.wwkwkwww/..wwww.../.wwwww.../..w..w.../.ww..ww../.........",
"20":"....aaa..../...aa....../..aaaaaa.../.aaakaaaa./..aaaaaa.../..aaaa...../.aa..aa.../aa....aa./.........",
"21":"........./...aaa.../..abbaaa./.aabbbbaa/.abbbbbba/..abbbba./...aaaa.../....a..../.........",
"22":"........./..gg...gg./.ggggggg./.gkkgkgg./..gggg.../.gggggg../.gg..gg../gg....gg./.........",
"23":"........./........./.aaaaaa../.aakaaaa./.aaaaaaa./..aaaa.../...a...../...a...../.a.....a./.........",
"24":"........./..y...y../.yy...yy./..yyyyy../...yky..../....y..../...y...../..y.y..../.........",
"25":"........./...t...../..ttt..../.twwtw.../..wwww.../...tt..../..tt.tt../.tt..tt../.........",
"26":"........./..tttt.../.tttttt../.twwtwt../..wwww.../...tt..../..tt.tt../.tt..tt../.........",
"27":"........./.y..y..../.yyyyy.../.ywwywy../..wwww.../...yy..../..y..y.../.yy..yy../.........",
"14":"........./....a..../...aa..../...aaa.../...aa..../..aaa...../.aa......./..........."
}
static func make():
	var icons={}
	for id in ART:
		var pic=Image.create_empty(12,12,false,Image.FORMAT_RGBA8)
		var rows=ART[id].replace(" ","").split("/")
		for pass_id in 2:
			for y in rows.size():
				for x in rows[y].length():
					var c=rows[y][x]
					if c==".": continue
					if pass_id: pic.set_pixel(x+1,y+1,Color(PALETTE[c]))
					else:
						for v in [Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]:
							pic.set_pixel(x+1+v.x,y+1+v.y,Color("0c1828"))
		pic.resize(24,24,Image.INTERPOLATE_NEAREST)
		icons[id]=ImageTexture.create_from_image(pic)
	return icons
