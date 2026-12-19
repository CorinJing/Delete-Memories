extends Node

const INK="0a1a23"
const PAPER="f6ecd6"
const GOLD="f6bf76"
const TEAL="84dbce"
const DIM="a2b9b9"
const ART=preload("res://art/scenes.png")
const COVER=preload("res://art/last_stop.png")
const CITY=preload("res://art/city.png")
var ui=Control.new()
var face=SystemFont.new()
var serif=SystemFont.new()
var mono=SystemFont.new()
var voice=AudioStreamPlayer.new()
var music=AudioStreamPlayer.new()
var rain=AudioStreamPlayer.new()
var sfx=AudioStreamPlayer.new()
var sound_id=""
var bar=null
var meter=null
var caption=null
var bars=[]
var song_on=true
var quiet=false
var frozen=false
var world=preload("res://scripts/world.gd").new()
var screen=""
var back=Callable()
var default_action=Callable()
var markers={}
var feedback=null

func init_ui():
	face.font_names=PackedStringArray(["Hiragino Sans GB","PingFang SC","Microsoft YaHei","Noto Sans CJK SC"])
	serif.font_names=PackedStringArray(["Songti SC","STSong","Noto Serif CJK SC","PingFang SC"])
	serif.font_weight=700
	mono.font_names=PackedStringArray(["Menlo","Courier New"])
	add_child(world)
	var layer=CanvasLayer.new()
	add_child(layer)
	layer.add_child(ui)
	ui.size=Vector2(1280,720)
	ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for n in [voice,music,rain,sfx]: add_child(n)
	for pair in [[music,"night",-10.0],[rain,"rain",-5.0]]:
		var player=pair[0]
		player.stream=load("res://audio/"+pair[1]+".wav")
		player.volume_db=pair[2]
		player.finished.connect(player.play)
		player.play()
	sfx.volume_db=-9.0
	voice.volume_db=1.6

func clear(id,leave=Callable()):
	screen=id
	back=leave
	default_action=Callable()
	world.active=false
	world.mouse_look=false
	world.visible=false
	world.moving=""
	markers.clear()
	sound_id=""
	voice.stream_paused=false
	voice.stop()
	bar=null
	caption=null
	feedback=null
	bars.clear()
	for c in ui.get_children():
		ui.remove_child(c)
		c.queue_free()

func place(n,x,y,w,h):
	ui.add_child(n)
	n.position=Vector2(x,y)
	n.size=Vector2(w,h)
	n.mouse_filter=Control.MOUSE_FILTER_IGNORE
	return n

func rect(x,y,w,h,c):
	var r=ColorRect.new()
	r.color=Color(c)
	return place(r,x,y,w,h)

func txt(t,x,y,w,h,sz=20,color=PAPER,f=0,align=0):
	var n=Label.new()
	n.size=Vector2(w,h)
	n.add_theme_font_override("font",[face,serif,mono][f])
	n.add_theme_font_size_override("font_size",sz)
	n.add_theme_color_override("font_color",Color(color))
	n.add_theme_constant_override("line_spacing",5)
	n.horizontal_alignment=align
	n.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	n.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	n.text=t
	return place(n,x,y,w,h)

func pic(id,x=0,y=0,w=1280,h=720):
	var n=TextureRect.new()
	if id<0:
		n.texture=COVER if id==-1 else CITY
	else:
		var atlas=AtlasTexture.new()
		atlas.atlas=ART
		var sz=ART.get_size()*.5
		atlas.region=Rect2(Vector2(sz.x*(id%2),sz.y*floori(id/2.0))+Vector2(3,3),sz-Vector2(6,6))
		n.texture=atlas
	n.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	n.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	return place(n,x,y,w,h)

func gradient(x,y,w,h,first,last,vertical=false):
	var t=GradientTexture2D.new()
	t.gradient=Gradient.new()
	t.gradient.colors=PackedColorArray([Color(first),Color(last)])
	t.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
	var r=TextureRect.new()
	r.texture=t
	r.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	place(r,x,y,w,h)

func rain_fx():
	var fx=rect(0,0,1280,720,"ffffff")
	var sh=Shader.new()
	sh.code="""shader_type canvas_item;
	float streak(vec2 p,float scale,float speed){
		p.x+=p.y*.085;
		p.x*=scale;
		float r=fract(sin(floor(p.x)*81.6)*923.8);
		float v=fract(p.y*2.0-TIME*speed*(r+.4)+r*63.);
		return smoothstep(.88,1.,v)*(1.-smoothstep(.02,.16,abs(fract(p.x)-.5)))*r*r;
	}
	void fragment(){
		float a=streak(UV,236.,1.4)+streak(UV,125.,1.89);
		COLOR=vec4(.74,.91,1.,a*.17);
	}"""
	var m=ShaderMaterial.new()
	m.shader=sh
	fx.material=m

func style(bg,edge):
	var b=StyleBoxFlat.new()
	b.bg_color=Color(bg)
	b.border_color=Color(edge)
	b.set_border_width_all(1)
	b.set_corner_radius_all(3)
	return b

func btn(t,x,y,w,h,cb,kind=0,sz=18):
	var b=Button.new()
	b.text=t
	b.focus_mode=Control.FOCUS_NONE
	b.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font",face)
	b.add_theme_font_size_override("font_size",sz)
	var normal=[["142b34f8","38515a",PAPER],[GOLD,GOLD,INK],["153435f5","5b9d97",TEAL],["0a1923da","3b505a",DIM],["ab4b36","bc624c",PAPER]][kind]
	b.add_theme_stylebox_override("normal",style(normal[0],normal[1]))
	b.add_theme_color_override("font_color",Color(normal[2]))
	b.add_theme_stylebox_override("hover",style("ffe2b0","ffe8c4"))
	b.add_theme_color_override("font_hover_color",Color(INK))
	b.add_theme_stylebox_override("pressed",style("dd925e","efb378"))
	b.add_theme_color_override("font_pressed_color",Color(INK))
	place(b,x,y,w,h)
	b.mouse_filter=Control.MOUSE_FILTER_STOP
	b.pressed.connect(func():
		tone("click")
		cb.call())
	return b

func tone(id):
	sfx.stream=load("res://audio/"+id+".wav")
	sfx.play()

func play(id,offset=0.0):
	sound_id=id
	voice.stream=load("res://audio/"+id+".wav")
	voice.play(offset)

func toggle_play():
	if voice.playing:voice.stream_paused=not voice.stream_paused
	else:voice.play()

func player(id,x,y,w,auto=true):
	sound_id=id
	voice.stream=load("res://audio/"+id+".wav")
	voice.stream_paused=false
	if auto:voice.play()
	var length=voice.stream.get_length()
	rect(x,y,w,95,"08171d")
	btn("播放 / 暂停",x+12,y+13,112,37,toggle_play,2,15)
	meter=txt("",x+w-126,y+10,119,40,14,DIM,2,1)
	# Each bar measures the peak of this interval of the recording.
	var samples=voice.stream.data
	var count=floori((w-278)/5.0)
	var frames=samples.size()/2
	for i in range(count):
		var peak=0.0
		var a=int(frames*float(i)/count)
		var z=int(frames*float(i+1)/count)
		for j in range(a,z,13):peak=maxf(peak,absf(samples.decode_s16(j*2))/32768.0)
		var bh=clampf(sqrt(peak)*46,3,39)
		bars.append(rect(x+141+i*5,y+32-bh*.5,3,bh,"427279"))
	bar=HSlider.new()
	bar.max_value=length
	bar.step=.01
	place(bar,x+134,y+8,w-263,50)
	bar.modulate.a=0.001
	bar.mouse_filter=Control.MOUSE_FILTER_STOP
	bar.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
	bar.value_changed.connect(func(v):voice.play(v))
	caption=txt("",x+12,y+51,w-24,33,16,TEAL,0,1)

func update_audio():
	if not bar: return
	var t=voice.get_playback_position()
	if not voice.playing and not voice.stream_paused:t=bar.value
	bar.set_value_no_signal(t)
	for i in range(bars.size()):
		bars[i].color=Color(GOLD if i<=t/bar.max_value*bars.size() else "407078")
	meter.text="%02d:%02d / %02d:%02d"%[int(t)/60,int(t)%60,int(bar.max_value)/60,int(bar.max_value)%60]
	var subs={
		"bridge":"下一站，白鹭桥。","demo":"下一站，小满。请带好您的随身物品。",
		"knock":"咚。  咚。    [ 两次敲击 ]","safe":"车辆起步，请坐稳扶好。",
		"cut":"那我们用您的声音，以后替您报新站，可以吗？" if t<5.95 else "林素琴　「同意。」",
		"real":"下、下一……   [ 停顿 ]" if t<5 else ("下一站……小满。" if t<10 else "带好你的……小书包。  [ 车铃 ]")
	}
	if sound_id=="review":
		caption.text="您同意把今天的练习发给康复师吗？" if t<11 else ("林素琴　「同意。」" if t<20 else ("那我们用您的声音，以后替您报新站，可以吗？" if t<33 else "咚。  咚。    [ 两次敲击 ]"))
	else:caption.text=subs.get(sound_id,"点按波形，跳至任意位置")

func message(t):
	if feedback: feedback.text=t
	tone("click")

func panel(id,title,sub,leave):
	clear(id,leave)
	pic(-2)
	rect(0,0,1280,720,"04141cf2")
	rect(64,42,3,69,GOLD)
	txt(sub,86,36,850,28,15,TEAL)
	txt(title,84,64,990,55,35,PAPER,1)
	btn("返回   ESC",1080,53,134,42,leave,3,16)
	rect(64,132,1152,1,"344a51")
	feedback=txt("",68,624,762,53,18,GOLD)
