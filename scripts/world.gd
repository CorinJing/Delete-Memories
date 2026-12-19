extends Node3D

signal arrived(key)
var cam: Camera3D
var scene_id := ""
var hero: Node3D
var limbs := []
var mats := {}
var spots := {}
var mouse_look := false
var active := false
var testing := false
var moving := ""
var dest := Vector3.ZERO
var clock := 0.0
var home := false
var drift := []
var city = preload("res://art/city.png")
var rng := RandomNumberGenerator.new()
var memories := {}
var ending := -1
var removed := []

func group(p, pos):
	var n = Node3D.new()
	p.add_child(n)
	n.position = pos
	return n

func mat(c, lit=false):
	var k = str(c)+str(lit)
	if k in mats: return mats[k]
	var m = StandardMaterial3D.new()
	m.albedo_color = Color(c)
	m.roughness = 0.78
	if lit: m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if m.albedo_color.a < 1: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mats[k] = m
	return m

func piece(p, shape, c, pos, dim, lit=false):
	var n = MeshInstance3D.new()
	n.mesh = shape
	n.material_override = mat(c,lit)
	p.add_child(n)
	n.position = pos
	n.scale = dim
	if lit: n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

var brick := BoxMesh.new()
var ball := SphereMesh.new()
var tube := CylinderMesh.new()
func box(p,c,x,y,z,w,h,d,on=false):
	return piece(p,brick,c,Vector3(x,y,z),Vector3(w,h,d),on)

func oval(p,c,x,y,z,w,h,d):
	return piece(p,ball,c,Vector3(x,y,z),Vector3(w,h,d))

func rod(p,c,x,y,z,r,h,top=1.0,on=false):
	var mesh = tube
	if top != 1.0:
		mesh = CylinderMesh.new()
		mesh.top_radius = .5*top
		mesh.radial_segments = 12
	return piece(p,mesh,c,Vector3(x,y,z),Vector3(r*2,h,r*2),on)

func lamp(p,x,y,z,hue,power,reach):
	var l = OmniLight3D.new()
	l.light_color = Color(hue)
	l.light_energy = power
	l.omni_range = reach
	p.add_child(l)
	l.position = Vector3(x,y,z)

func picture(p,tex,x,y,z,w,h,angle=0):
	var q = QuadMesh.new()
	q.size = Vector2(w,h)
	var n = piece(p,q,"ffffff",Vector3(x,y,z),Vector3.ONE,true)
	n.rotation.y = angle
	var m = StandardMaterial3D.new()
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("8fa6b7") if scene_id=="bus" else Color("c9d7ee")
	n.material_override = m
	return n

func setup(id, state, final_id=-1, erased=[]):
	if hero and ending==-1:
		memories[scene_id]=[hero.position,hero.rotation,cam.rotation]
	for n in get_children():
		remove_child(n)
		n.queue_free()
	spots.clear()
	drift.clear()
	limbs.clear()
	moving=""
	mouse_look=false
	scene_id=id
	home=id=="home"
	ending=final_id
	removed=erased
	rng.seed=935
	ball.radial_segments=16
	ball.rings=8
	ball.height=1
	tube.height=1
	tube.radial_segments=12
	cam=Camera3D.new()
	cam.near=.025
	var env = Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("081722")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a3c5e5") if not home else Color("dcdddc")
	env.ambient_light_energy=.54 if id!="bus" else .44
	cam.environment=env
	if id=="bus":
		build_bus(state)
	else:
		add_child(cam)
		build_room(state)
	if memories.has(id) and ending==-1:
		hero.position=memories[id][0]
		hero.rotation=memories[id][1]
		cam.rotation=memories[id][2]
	cam.current=true

func person(p,x,z,guest):
	var n=group(p,Vector3(x,0,z))
	var coat="b43724" if guest else "253e54"
	var hair="211e28"
	var skin="eeb084"
	var boots="201d24"
	rod(n,"19151f50",0,.013,0,.39,.01)
	for side in [-1,1]:
		var leg=group(n,Vector3(.112*side,.74,0))
		rod(leg,"344153",0,-.31,0,.081,.58,1.18)
		oval(leg,boots,0,-.64,.04,.19,.2,.33)
		var arm=group(n,Vector3(.252*side,1.225,0))
		arm.rotation.z=side*.12
		rod(arm,coat,0,-.246,0,.092,.47,1.1)
		oval(arm,coat,0,-.05,0,.197,.213,.207)
		oval(arm,skin,0,-.51,0,.135,.18,.148)
		if not guest: limbs.append_array([leg,arm])
	rod(n,coat,0,.96,0,.294,.73,.77).scale.z*=.73
	rod(n,"6c4032",0,.99,0,.265,.075).scale.z*=.74
	box(n,"b98648",0,.99,.2,.084,.065,.022)
	rod(n,skin,0,1.38,0,.105,.25)
	rod(n,"eec892" if guest else "b26a43",0,1.329,0,.232,.12,1.12)
	oval(n,skin,0,1.604,.033,.51,.574,.477)
	oval(n,hair,0,1.68,-.057,.59,.602,.53)
	oval(n,hair,-.088,1.837,.105,.46,.196,.296).rotation.z=.24
	for s in [-1,1]:
		oval(n,hair,s*.229,1.59,.054,.123,.47 if guest else .326,.244)
		oval(n,"2d2530",s*.102,1.608,.255,.041,.064,.023)
		oval(n,"f0a174",s*.13,1.55,.228,.066,.02,.015)
		box(n,"4c302c",s*.105,1.673,.25,.076,.014,.018)
	box(n,"a75742",0,1.489,.247,.062,.012,.022)
	if not guest:
		oval(n,hair,0,1.45,-.288,.195,.529,.22).rotation.x=.29
		rod(n,"d2a261",0,1.592,-.26,.11,.05)
		box(n,"b78148",.21,.86,.195,.26,.22,.125)
		box(n,"975333",.21,.895,.264,.267,.103,.024)
		box(n,"ba7847",0,1.115,.192,.043,.57,.03).rotation.z=.76
	return n

func table(x,z,w):
	box(self,"83513a",x,.845,z,w,.12,1.06)
	box(self,"b17b50",x,.923,z,w+.065,.045,1.105)
	for s in [-1,1]:
		for k in [-1,1]:
			box(self,"492f27",x+s*(w/2-.15),.409,z+k*.4,.094,.818,.094)
	box(self,"2c162341",x,.018,z,w+.1,.015,1.26)
	for i in range(3):
		var xx=x-w/2+.32+i*.042
		box(self,"f3d8ac",xx,.956+i*.012,z,.41,.012,.55).rotation.y=.23*i

func plant(x,z,scale_factor):
	var n=group(self,Vector3(x,0,z))
	n.scale*=scale_factor
	rod(n,"994f35",0,.27,0,.245,.54,1.38)
	rod(n,"ce8851",0,.519,0,.36,.083)
	rod(n,"452c28",0,.563,0,.316,.02)
	for i in range(13):
		var leaf=group(n,Vector3(0,.54,0))
		leaf.rotation.y=i*2.4
		leaf.rotation.x=i*.075
		oval(leaf,["305647","5c8756","42926b"][i%3],0,.584,0,.24,1.2,.099)

func bag(p,x,y,z):
	var n=group(p,Vector3(x,y,z))
	box(n,"bc6a13",0,.34,0,.64,.64,.32)
	box(n,"ffbc2b",0,.468,.046,.68,.393,.371)
	for s in [-1,1]:
		box(n,"a65219",s*.19,.34,.242,.064,.39,.032)
		box(n,"ffd888",s*.19,.288,.267,.092,.083,.024)
		box(n,"80401b",s*.112,.709,0,.038,.12,.043)
	box(n,"80401b",0,.76,0,.26,.036,.045)
	return n

func bookshelf(x):
	box(self,"483328",x,1.56,-2.97,1.82,3.14,.51)
	var colors=["9b5136","9a835c","627476","c3935d","c4b090","31424c"]
	for i in range(5):
		var y=.19+i*.59
		box(self,"845739",x,y,-2.81,1.85,.06,.546)
		for j in range(12):
			var h=rng.randf_range(.33,.532)
			var xx=x-.76+j*.136
			box(self,colors[rng.randi_range(0,5)],xx,y+h*.5+.035,-2.67,.123,h,.307)
			box(self,"d7c49c",xx,y+.19,-2.512,.084,.07,.015)

func spot(key,x,y,z,walk_x,walk_z):
	spots[key]=[Vector3(x,y,z),Vector3(walk_x,0,walk_z)]

func build_room(state):
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=8.72
	cam.position=Vector3(2.6,12,16)
	cam.look_at(Vector3(0,1.17,0))
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-46,149,0)
	sun.light_color=Color("ffdfab") if home else Color("97d5ff")
	sun.light_energy=1.29 if home else .79
	sun.shadow_enabled=true
	sun.directional_shadow_max_distance=42
	box(self,"342120",0,-.21,0,13.55,.384,7.12)
	for i in range(21):
		for j in range(4):
			var x=-6.69+3.35*(j+.5)
			box(self,["896049","996745","79523d","916447"][rng.randi_range(0,3)],x,-.035,-3.34+i*.334,3.34,.07,.326)
	var wall="b59869" if home else "385864"
	box(self,wall,0,2,-3.51,13.57,4.04,.19)
	box(self,wall,-6.72,2,0,.17,4,7)
	for i in range(38):
		box(self,"523932",-6.5+i*.35,.437,-3.38,.341,.874,.093)
	box(self,"805036",0,.887,-3.29,13.49,.085,.147)
	picture(self,city,-.38,2.42,-3.335,7.36,2.51)
	for i in range(6):
		box(self,"352428",-4.06+i*1.472,2.42,-3.24,.066,2.63,.146)
	for y in [1.18,3.12,3.68]:
		box(self,"412628",-.38,y,-3.23,7.54,.083,.153)
	for side in [-1,1]:
		for i in range(6):
			rod(self,"9e6039" if home else "264758",-.38+side*(3.62-.139*i),2.37,-3.131+i%2*.056,.121,2.822,.8)
	box(self,"bd8551",-.4,1.117,-3.143,7.54,.112,.42)
	bookshelf(-5.54)
	if not home: bookshelf(5.34)
	else:
		box(self,"d6ceaa",5.02,1.183,-2.75,1.47,2.38,1.25)
		for y in [.86,2.04]:
			box(self,"eee0bb",5.02,y,-2.079,1.48,1.635 if y<1 else .68,.147)
			box(self,"b68f5f",4.44,y,-1.97,.068,.328,.093)
		box(self,"ffffff",5.143,1.35,-1.992,.469,.566,.024)
		for j in range(3):
			oval(self,"994539",5.135+(j-1.5)*.156*int(j>0),1.46-int(j>0)*.223,-1.97,.108,.11,.025)
		spot("card",5.04,2.34,-1.93,5,-.65)
	box(self,"7f3930",-.39,.019,.843,7.43,.024,4.27)
	box(self,"e5ae68",-.39,.033,.843,7.19,.012,4.035)
	box(self,"31515a",-.39,.047,.843,7.106,.016,3.954)
	for x in [-3.68,2.9]:
		for i in range(10): box(self,"dfad74",x,.059,-.84+.37*i,.16,.013,.16).rotation.y=PI/4
	table(-2.97,-1.774,3.099)
	table(1.59,-1.774,3.26)
	table(-3.61,2.33,3.44)
	plant(-5.936,-1.45,1.16)
	plant(6,.941,.99)
	for x in [-1.9,2.765,-4.819]:
		var z=-1.844 if x>-4 else 2.31
		rod(self,"392e27",x,1,z,.199,.09)
		rod(self,"bf9966",x,1.383,z,.031,.715)
		rod(self,"ffbf69",x,1.781,z,.382,.38,.59,true)
		lamp(self,x,1.494,z,"ffb55c",1.43,2.64)
	lamp(self,-.4,3.283,.321,"ffc88d",1.39,6.1)
	hero=person(self,.017,.874,false)
	hero.rotation.y=-.5
	if not state.get("cold",false):
		var npc=person(self,3.72,.04,true)
		npc.rotation.y=-.82
	if home:
		spot("woman",3.72,2.09,.04,2.72,.5)
		spot("rec",-3.25,1.559,-1.65,-3.22,-.456)
		spot("photo",1.17,1.422,-1.64,1.1,-.45)
		spot("marks",-3.358,1.21,2.351,-3.32,1.132)
		for j in [0,1]:oval(self,"512622",-3.39+j*.178,.95,2.3,.099,.018,.11)
		bag(self,4.61,.025,2.335).rotation.y=-.29
		spot("bag",4.623,1.099,2.335,4.46,1.185)
		box(self,"e0d9b0",-3.24,1.167,-1.68,.961,.432,.65)
		box(self,"34716b",-3.33,1.21,-1.35,.58,.19,.03)
		oval(self,"fa7334",-2.93,1.21,-1.35,.106,.106,.034)
		box(self,"582e20",1.174,.994,-1.681,1.138,.1,.751)
		box(self,"f0d1a1",1.174,1.05,-1.681,.6,.016,.455)
	else:
		spot("doc",-3.69,1.326,-1.624,-3.684,-.453)
		spot("pc",1.422,1.777,-1.68,1.46,-.443)
		spot("phone",-3.011,1.313,2.3,-2.99,1.16)
		spot("guest",3.72,2.057,.04,2.72,.47)
		box(self,"24262e",-3.034,.993,2.283,.297,.081,.584)
		box(self,"6acccd",-3.034,1.039,2.283,.249,.016,.491,true)
		box(self,"383940",1.422,.991,-1.63,1.22,.052,.677)
		box(self,"212530",1.422,1.378,-1.96,1.216,.801,.049)
		box(self,"336371",1.422,1.378,-1.927,1.121,.706,.018,true)
		for i in range(24):
			box(self,"7ce6c5",.939+i*.042,1.37,-1.91,.016,rng.randf_range(.04,.47),.016,true)
		box(self,"efc88b",1.988,.973,-1.233,.208,.035,.147)

func build_bus(state):
	hero=group(self,Vector3(0,0,4.77))
	hero.add_child(cam)
	cam.position.y=1.544
	cam.fov=73
	cam.rotation.x=-.078
	var dark=ending==0
	var glow="4ad4d7" if not dark else "162938"
	box(self,"203242",0,-.059,0,3.67,.12,13.6)
	box(self,"172431",0,2.95,0,3.73,.18,13.6)
	for z in [-6.71,6.71]:
		picture(self,city,0,1.63,z,5.15,2.72,0 if z<0 else PI)
		box(self,"172838",0,.48,z,3.7,.96,.214)
		box(self,"243f48",0,2.574,z,3.7,.68,.272)
		box(self,"071017",0,2.443,z*.969,2.317,.463,.114)
		var led=Label3D.new()
		add_child(led)
		led.position=Vector3(0,2.437,z*.957)
		led.rotation.y=0 if z<0 else PI
		led.font_size=58
		led.pixel_size=.0035
		led.modulate=Color("ffb357")
		led.text="" if dark else ("白 鹭 桥   /   末 班" if z<0 else "终 点 站  •  17")
	for side in [-1,1]:
		picture(self,city,side*3.19,1.67,0,17,7,-side*PI/2)
		for y in [.391,2.648]:
			box(self,"16404b",side*1.812,y,0,.1,.81 if y<1 else .486,13.6)
		for y in [.815,2.414,2.145]:
			box(self,"739495",side*1.75,y,0,.069,.044,13.5)
		box(self,glow,side*.543,.002,0,.018,.009,13.5,true)
		box(self,"202632",side*1.742,.083,0,.162,.168,13.5)
		rod(self,"b99b64",side*.688,2.44,0,.026,13.46).rotation.x=PI/2
		for i in range(10):
			var z=-6.05+i*1.35
			box(self,"1a3144",side*1.758,1.609,z,.103,1.676,.109)
			box(self,"132d3a",side*.741,2.809,z,.351,.12,1.24)
			box(self,"b0f7fe" if not dark else "182233",side*.741,2.732,z,.258,.035,1.062,true)
			if i%2==0:
				rod(self,"dfa446",side*.719,1.423,z,.026,2.837)
				rod(self,"103348",side*.719,1.08,z,.043,.23)
			var handle=group(self,Vector3(side*.69,2.44,z+.56))
			box(handle,"b64128",0,-.125,0,.04,.25,.04)
			for s in [-1,1]:
				box(handle,"ffbc52",s*.059,-.289,0,.026,.175,.027).rotation.z=s*.72
			box(handle,"ffbc52",0,-.358,0,.22,.036,.039)
			drift.append(handle)
			if i in [0,9] or (side==1 and i==2): continue
			if ending==2 and (i-1)%4 in removed: continue
			var n=group(self,Vector3(side*1.171,0,z))
			rod(n,"112b3c",0,.252,0,.091,.504)
			box(n,"1f4554",0,.492,0,.89,.176,.71)
			box(n,"367685",0,.603,0,.829,.12,.672)
			box(n,"133545",0,.969,.329,.869,.974,.133).rotation.x=.11
			box(n,"296371",0,.999,.256,.799,.811,.129).rotation.x=.11
			box(n,"76999b",0,1.461,.391,.82,.049,.131)
			box(n,"de9851",0,1.303,.439,.291,.044,.018)
			for a in [-1,1]:
				rod(n,"799a9e",a*.212,1.512,.386,.019,.116)
			box(n,"f1b752",0,1.574,.386,.465,.042,.043)
	for i in range(6):
		var z=i*2.17-5.5
		box(self,"324652",0,2.834,z,3.56,.062,.076)
		if not dark: lamp(self,0,2.443,z,"67d7ff" if i%3 else "ffaf63",1.462,3.832)
	box(self,"1d3641",0,.69,-5.971,3.44,1.38,.682)
	box(self,"2acfc3",-.698,1.437,-5.914,.686,.212,.103,true)
	if state.get("oppose",false):
		box(self,"efb43d",1.206,.057,-3.352,1.172,.084,1.18)
		box(self,"73e1eb",1.44,1.49,-3.352,.036,.68,.99,true)
	if state.get("scan",false) and ending in [-1,1,3]:
		bag(self,-.903,.683,4.532)
	if ending==3:
		for j in range(10):box(self,"c1934e",-1.53+j*.34,1.38,-3.42,.04,2.76,.04)
	if ending==6:
		for j in range(16):
			box(self,"c8f4ef",rng.randf_range(-1.6,1.6),rng.randf_range(.68,2.3),rng.randf_range(-5.6,3.21),.21,.38,.02,true)
	if ending==1: box(self,"3ab7b1",0,1.58,-4.34,.03,2.36,.03,true)
	spot("mail",-.71,1.65,-5.95,0,-3.28)
	spot("cut",.688,1.964,-1.444,0,.65)
	spot("cache",-1.106,1.318,3.15,0,5.14)
	if state.get("oppose",false): spot("sms",1.24,1.51,-3.352,0,-.943)
	if state.get("scan",false): spot("real",-.903,1.567,4.532,0,2.31)

func go(k):
	if not spots.has(k): return
	dest=spots[k][1]
	moving=k
	if scene_id=="bus": face(k)

func face(k):
	var d=spots[k][0]-hero.position
	hero.rotation.y=atan2(-d.x,-d.z)
	cam.rotation.x=clampf(atan2(d.y-1.54,Vector2(d.x,d.z).length()),-.48,.48)

func nearest():
	var best=""
	var dist=2.92 if scene_id=="bus" else 2.04
	for k in spots:
		var point=spots[k][0]
		var d=(point-hero.position-Vector3.UP).length()
		if d<dist and (scene_id!="bus" or not cam.is_position_behind(point)):
			best=k
			dist=d
	return best

func _unhandled_input(event):
	if not active or testing: return
	if event is InputEventMouseButton:
		if scene_id=="bus" and event.button_index in [1,2]:
			mouse_look=event.pressed
		elif event.button_index==1 and event.pressed:
			var p=Plane(Vector3.UP,0).intersects_ray(cam.project_ray_origin(event.position),cam.project_ray_normal(event.position))
			if p:
				dest=Vector3(clampf(p.x,-5.31,5.28),0,clampf(p.z,-.628,1.325))
				moving="walk"
	if event is InputEventMouseMotion and mouse_look:
		hero.rotation.y-=event.relative.x*.005
		cam.rotation.x=clampf(cam.rotation.x-event.relative.y*.004,-.891,.891)

func _process(dt):
	clock+=dt
	for i in range(drift.size()):drift[i].rotation.x=.058*sin(clock*1.6+i*.61)
	if not active: return
	var v=Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	if scene_id=="bus":
		hero.rotation.y+=dt*1.84*(float(Input.is_key_pressed(KEY_LEFT))-float(Input.is_key_pressed(KEY_RIGHT)))
		v.z+=float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP))
		v=hero.basis*v
	else:
		v.x+=float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT))
		v.z+=float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP))
	if testing:v=Vector3.ZERO
	if v.length()>.01: moving=""
	if moving!="":
		v=dest-hero.position
		if v.length()<=dt*5.4+.024:
			var k=moving
			moving=""
			hero.position=dest
			if k!="walk":
				if scene_id=="bus":face(k)
				else:
					var d=spots[k][0]-dest
					hero.rotation.y=atan2(d.x,d.z)
				arrived.emit(k)
			return
	hero.position+=v.normalized()*dt*(5.4 if moving!="" else 3.25)
	if scene_id=="bus":
		hero.position.x=clampf(hero.position.x,-.427,.427)
		hero.position.z=clampf(hero.position.z,-5.12,5.94)
		cam.position.y=1.544+.02*sin(clock*12)*minf(v.length(),1)
	else:
		hero.position.x=clampf(hero.position.x,-5.36,5.36)
		hero.position.z=clampf(hero.position.z,-.68,1.38)
		if v.length()>.01: hero.rotation.y=lerp_angle(hero.rotation.y,atan2(v.x,v.z),minf(dt*14,1))
		for i in range(4):
			limbs[i].rotation.x=sin(clock*12)*.446*(1 if i in [0,3] else -1)*minf(1,v.length())
