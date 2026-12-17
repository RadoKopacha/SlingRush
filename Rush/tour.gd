extends Node3D
const NAMES=["Rookie","Rally GT","Trail Boss","Viper RS","Formula X","Dune Scout","Apex GT","Ion Jet","Interceptor","Summit 4X4","Falcon R","Nova RX","Night Patrol","Atlas Raid","Solaris","Hypernova"]
const PAINT=["ff4929","00cbd1","ffad17","aa62ff","dcff42","ff7938","e12654","30acff","efefef","48ae72","ffdf32","b538f5","293851","c58b52","ff501c","16edd9"]
const ZONES=["SUNSET DUNES","PINE VALLEY","FROST PASS","EMBER RIDGE","SAKURA HILLS"]
const INK=Color("101c30")
const ACCENT=Color("ff622b")
var cash=100
var best=0
var lv=[0,0,0,0]
var tier=0
var mode=""
var car=Node3D.new()
var cam=Camera3D.new()
var ui=CanvasLayer.new()
var world=Node3D.new()
var launcher=Node3D.new()
var bands=[]
var hazards=[]
var wheels=[]
var v=Vector3.ZERO
var pull=0.0
var fuel=0.0
var time=0.0
var hud:Label
var status:Label
var note=""
var timer=0.0
var zone=-1
var ground:MeshInstance3D
var env=Environment.new()

func box(parent,pos,size,col,mesh=null):
	var m=MeshInstance3D.new()
	if mesh==null:
		mesh=BoxMesh.new()
		mesh.size=size
	m.mesh=mesh
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color(col)
	m.material_override=mat
	parent.add_child(m)
	m.position=pos
	return m

func wipe(n):
	if n==ui:
		if is_instance_valid(menu_tween):
			menu_tween.kill()
		ui.offset=Vector2.ZERO
		if mode not in ["run","aim"]:
			animate_menu.call_deferred()
	for child in n.get_children():
		n.remove_child(child)
		child.queue_free()

func _ready():
	var cfg=ConfigFile.new()
	if cfg.load("user://tour.cfg")==OK:
		profile.merge(cfg.get_value("game","tour",{}),true)
		sound_on=cfg.get_value("game","audio",true)
		cash=cfg.get_value("game","cash",100)
		best=cfg.get_value("game","best",0)
		lv=cfg.get_value("game","levels",lv)
	if not profile.has("sensitivity"):
		profile.sensitivity=[75,100,120][clampi(int(profile.feel),0,2)]
	profile.sensitivity=clampi(int(profile.sensitivity),50,150)
	normalize_levels()
	
	init_audio()
	for n in [world,car,cam,ui]:
		add_child(n)
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("83cafa")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color.WHITE
	env.ambient_light_energy=.32
	env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure=.83
	env.fog_enabled=true
	env.fog_density=.006
	env.fog_sun_scatter=0
	env.fog_light_energy=.62
	env.fog_light_color=Color("ffdfc4")
	cam.environment=env
	cam.far=160
	var sun=DirectionalLight3D.new()
	add_child(sun)
	sun.rotation_degrees=Vector3(-52,-35,0)
	sun.shadow_enabled=false
	sun.light_energy=.72
	light_source=sun
	setup_tour()
	add_child(launcher)
	for s in [-1,1]:
		box(launcher,Vector3(s*4,1.3,0),Vector3(.4,2.6,.4),"593843")
		box(launcher,Vector3(s*4,1.12,0),Vector3(.6,.4,.6),"ffad17")
		for h in [.22,1.92,2.2]:
			box(launcher,Vector3(s*4,h,0),Vector3(.48,.12,.48),"252e43")
		box(launcher,Vector3(s*4,.12,0),Vector3(.91,.24,.92),"344258")
		for h in [.6,1.1,1.6]:
			box(launcher,Vector3(s*4,h,.21),Vector3(.32,.14,.03),"ffba29").rotation.z=.34
		bands.append(box(self,Vector3.ZERO,Vector3(.13,.13,1),"482035"))
	build()
	menu()

func save():
	var cfg=ConfigFile.new()
	cfg.set_value("game","cash",cash)
	cfg.set_value("game","best",best)
	cfg.set_value("game","levels",lv)
	cfg.set_value("game","audio",sound_on)
	cfg.set_value("game","tour",profile)
	cfg.save("user://tour.cfg")

func total():
	return lv.reduce(func(a,b): return a+b,0)

var body:Node3D
var steering=0.0
var radius=.39
var rebound=0.0
var meter:ColorRect
var showroom=0.0

func shell(rows,color):
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prev=[]
	for row in rows:
		var z=row[0]
		var w=row[1]
		var y=row[2]
		var top=row[3]
		var t=row[4]
		var ring=[]
		for s in [-1,1]:
			var edge=[Vector3(s*w*.91,y,z),Vector3(s*w,y+.08,z),Vector3(s*w,top-.10,z),Vector3(s*t,top,z)]
			if s==1:
				edge.reverse()
			ring.append_array(edge)
		if prev:
			for i in 8:
				var j=(i+1)%8
				for point in [prev[i],ring[i],ring[j],prev[i],ring[j],prev[j]]:
					st.add_vertex(point)
		if not prev or row==rows.back():
			for i in range(1,7):
				for point in [ring[0],ring[i],ring[i+1]]:
					st.add_vertex(point)
		prev=ring
	st.generate_normals(true)
	var mat=box(body,Vector3.ZERO,null,color,st.commit()).material_override
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.roughness=.29
	mat.metallic=.23

func build():
	normalize_levels()
	wipe(car)
	body=Node3D.new()
	car.add_child(body)
	wheels.clear()
	jets.clear()
	for side in [-1,1]:
		var jet=Node3D.new()
		body.add_child(jet)
		jet.position=Vector3(side*.63,.32,2.2)
		piece(jet,Vector3(0,0,.62),Vector3(.26,1.3,.26),"00cbff",2,Vector3(PI/2,0,0))
		piece(jet,Vector3(0,0,.32),Vector3(.29,.69,.29),"fff7bb",2,Vector3(PI/2,0,0))
		jet.hide()
		jets.append(jet)
	tier=unlocked()
	trim.clear()
	tune()
	var c=PAINT[tier] if profile.paint==0 else LACQUER[profile.paint]
	var dark="121928"
	radius=.49 if tier in [2,5,9,13] else .39
	body.position.y=radius-.39
	shell([[-2.25,.84,.26,.56,.73],[-1.85,.99,.22,.71,.83],[-1.31,1.02,.22,.83,.88],[-.65,.95,.22,.84,.86],[.56,.95,.22,.85,.82],[1.33,1.04,.22,.91,.86],[2.12,.96,.29,.82,.83]],c)
	var roof=[1.36,1.31,1.58,1.22,1.15,1.51,1.17,1.22,1.34,1.56,1.11,1.18,1.29,1.59,1.09,1.13][tier]
	var end=.62 if tier in [2,5,9,13] else 1.52
	shell([[-1.04,.84,.76,.95,.75],[-.35,.72,.79,roof,.64],[.38,.71,.79,roof,.64],[end+.12,.83,.77,.96,.74]],"203449")
	box(body,Vector3(0,roof,.02),Vector3(1.33,.06,.81),c)
	box(body,Vector3(0,.54,2.13),Vector3(1.81,.32,.06),dark)
	box(body,Vector3(0,.59,2.17),Vector3(1.68,.034,.02),"ff2449")
	box(body,Vector3(0,.44,2.18),Vector3(.43,.13,.02),"f8edd6")
	box(body,Vector3(0,.37,-2.25),Vector3(1.41,.2,.05),dark)
	box(body,Vector3(0,.22,-2.18),Vector3(1.93,.07,.29),dark)
	for s in [-1,1]:
		box(body,Vector3(s*.74,.52,-2.26),Vector3(.41,.084,.04),"dfffff")
		box(body,Vector3(s*.73,.64,2.18),Vector3(.39,.075,.03),"ff183b")
		box(body,Vector3(s*.77,(roof+.84)/2,.23),Vector3(.085,roof-.84,.12),dark)
		trim.append(box(body,Vector3(s*.94,.98,-.53),Vector3(.28,.11,.17),c))
		box(body,Vector3(s*.97,.24,0),Vector3(.14,.14,1.92),dark)
		box(body,Vector3(s*.96,.69,.32),Vector3(.03,.04,.22),dark)
		box(body,Vector3(s*.63,.32,2.14),Vector3(.26,.11,.15),"748194")
		if tier>0:
			box(body,Vector3(s*.64,1,1.84),Vector3(.06,.43,.15),dark)
		for z in [-1.36,1.36]:
			var pivot=Node3D.new()
			car.add_child(pivot)
			pivot.position=Vector3(s*1.01,radius,z)
			var wheel=Node3D.new()
			pivot.add_child(wheel)
			wheels.append(wheel)
			for part in [[radius,.34,0,"10131b"],[radius*.73,.02,.174,"838e9a"],[radius*.63,.02,.188,dark],[.079,.04,.21,c]]:
				var cyl=CylinderMesh.new()
				cyl.top_radius=part[0]
				cyl.bottom_radius=part[0]
				cyl.height=part[1]
				box(wheel,Vector3(s*part[2],0,0),null,part[3],cyl).rotation.z=PI/2
			for i in 5:
				box(wheel,Vector3(s*.205,0,0),Vector3(.024,.043,radius*1.39),ALLOY[profile.rim]).rotation.x=i*PI/5
	if tier>0:
		box(body,Vector3(0,1.22,1.84),Vector3(2.15,.07,.32),dark)
	if tier==4:
		box(body,Vector3(0,.26,-2.29),Vector3(2.5,.1,.44),c)


	if tier>=5:
		var variant=tier%4
		for s in [-1,1]:
			box(body,Vector3(s*.975,.47,0),Vector3(.06,.12,1.8),"fff3d4" if tier%2 else dark)
			box(body,Vector3(s*.23,.87,1.86),Vector3(.16,.045,.58),dark)
			if variant==1:
				box(body,Vector3(s*.86,1.45,.02),Vector3(.1,.14,1.57),dark)
				box(body,Vector3(s*.84,.65,2.24),Vector3(.09,.86,.12),"c3cdd5")
			elif variant==2:
				box(body,Vector3(s*.9,1.35,1.86),Vector3(.07,.61,.53),c)
				box(body,Vector3(s*1.04,.24,0),Vector3(.22,.09,2.18),c)
			elif variant==3:
				box(body,Vector3(s*.49,1.02,1.78),Vector3(.42,.43,.75),dark)
				piece(body,Vector3(s*.49,1.02,2.17),Vector3(.35,.15,.35),"51efff",4,Vector3(PI/2,0,0))
			else:
				box(body,Vector3(s*.63,roof+.09,0),Vector3(.1,.17,1.23),dark)
				box(body,Vector3(s*.29,roof+.19,.07),Vector3(.57,.14,.29),"ff2042" if s<0 else "328fff")
		if variant==1:
			box(body,Vector3(0,1.57,0),Vector3(1.87,.14,1.66),dark)
			for i in 5:
				box(body,Vector3(i*.31-.62,1.7,-.71),Vector3(.24,.18,.16),"ffefa4")
			piece(body,Vector3(0,.93,2.31),Vector3(.89,.33,.89),dark,4,Vector3(PI/2,0,0))
			piece(body,Vector3(0,.93,2.5),Vector3(.5,.08,.5),"97a2b3",4,Vector3(PI/2,0,0))
		if variant==2:
			box(body,Vector3(0,1.57,1.85),Vector3(2.48,.08,.42),dark)
		if tier>=9:
			for i in 6:
				box(body,Vector3(i*.24-.6,.24,2.12),Vector3(.055,.25,.49),dark).rotation.x=.22
		if tier>=13:
			for s in [-1,1]:
				box(body,Vector3(s*.87,.96,1.54),Vector3(.09,.72,.92),c).rotation.z=-s*.32
				box(body,Vector3(s*.68,.48,2.19),Vector3(.49,.045,.06),"38ffed")


	trim_car(c,roof)
	trim.append(box(body,Vector3(0,.26,2.19),Vector3(1.93,.13,.15),dark))
	if total()>=3:
		for side in [-1,1]:
			trim.append(box(body,Vector3(side*1.04,.21,0),Vector3(.16,.11,2.05),c))

var batches={}
func prop(pos,size,tint,shape=0,rot=Vector3.ZERO):
	var key=[shape,tint]
	if not batches.has(key):
		batches[key]=[]
	batches[key].append(Transform3D(Basis.from_euler(rot) * Basis.from_scale(size),pos))

func geometry(shape):
	if shape==0:
		return BoxMesh.new()
	if shape==1:
		var sphere=SphereMesh.new()
		sphere.radial_segments=7
		sphere.rings=3
		return sphere
	var m=CylinderMesh.new()
	m.radial_segments=9
	m.height=1
	m.top_radius=[0,0,.03,.35,.5][shape]
	return m

func bake():
	for key in batches:
		var node=MultiMeshInstance3D.new()
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=geometry(key[0])
		var mat=StandardMaterial3D.new()
		mat.albedo_color=Color(key[1])
		mat.roughness=1.0
		mm.mesh.material=mat
		mm.instance_count=batches[key].size()
		for j in mm.instance_count:
			mm.set_instance_transform(j,batches[key][j])
		node.multimesh=mm
		section.add_child(node)
	batches.clear()

func tree(p,k,r):
	var h=r.randf_range(4.6,9.4)
	var bark="684335"
	prop(p+Vector3.UP*h*.28,Vector3(.58,h*.61,.58),bark,3)
	for j in 4:
		var a=j*PI*.5
		var side=Vector3(cos(a),0,sin(a))
		prop(p+side*.31+Vector3.UP*.19,Vector3(.29,.92,.3),bark,3,Vector3(0,-a,.94))
		prop(p+side*.66+Vector3.UP*h*.45,Vector3(.22,2,.22),bark,3,Vector3(0,-a,-.86))
	if k in [1,2]:
		for j in 4:
			var w=h*(.66-.104*j)
			var center=p+Vector3.UP*h*(.41+j*.15)
			prop(center,Vector3(w,h*.35,w),["12483f","166251","268163","49a873"][j],2,Vector3(0,j,0))
			if k==2:
				prop(center+Vector3.UP*.38,Vector3(w*.89,h*.32,w*.89),"bcd5ef",2,Vector3(0,j,0))
	elif k==0:
		for j in 10:
			var a=j*TAU/10
			var out=Vector3(cos(a),0,sin(a))
			prop(p+Vector3.UP*(h*.59+j%2*.34)+out*1.14,Vector3(3,.23,.92),["22775b","65a84d"][j%2],1,Vector3(0,-a,.3-j%2*.65))
		for j in 6:
			prop(p+Vector3.UP*(.6+j*h*.078),Vector3(.61-j*.021,.13,.61-j*.021),"996345",3)
	else:
		var colors=["ef6739","b33832","ffab41"] if k==3 else ["ff80aa","ffbad1","ffe0e4"]
		for j in 9:
			var a=j*2.4
			prop(p+Vector3(cos(a)*1.46,h*.56+j*.21,sin(a)*1.46),Vector3(3.2,2.7,3),colors[j/3],1,Vector3(.2,a,.23))
		prop(p+Vector3.UP*(h*.56+2),Vector3(3,2,3),colors[2],1)

func roadside(k,r,s,z,i):
	tree(Vector3(s*r.randf_range(12,21),0,z+r.randf_range(-3,3)),k,r)
	var green=["b1a843","468948","87b7c8","cc6232","83ad65"][k]
	for j in 7:
		var p=Vector3(s*r.randf_range(8.7,16),0,z+r.randf_range(-5,5))
		if j%2:
			prop(p,Vector3(.82,.59,.65),"787782",1,Vector3(.3,j,.23))
		else:
			for u in [-1,0,1]:
				prop(p+Vector3(u*.16,.23,0),Vector3(.18,.84,.21),green,2,Vector3(0,j,-u*.48))
	prop(Vector3(s*8.15,.02,z),Vector3(.6,.15,10),"adb1b5")
	prop(Vector3(s*7.26,.012,z),Vector3(.08,.02,10),"ffffff")
	prop(Vector3(s*8.69,.49,z),Vector3(.19,1.14,.19),"eef2ea")
	prop(Vector3(s*8.69,.83,z),Vector3(.21,.29,.21),"192738")
	prop(Vector3(s*8.69,.83,z+.11),Vector3(.14,.14,.03),"ffba31")
	if i%6 in [2,3,4]:
		for dy in [.38,.67]:
			prop(Vector3(s*9,dy,z),Vector3(.17,.21,10),"98a5b1")
		for dz in [-4,0,4]:
			prop(Vector3(s*9.15,.35,z+dz),Vector3(.18,.88,.18),"52586a")
	if i%4==0:
		prop(Vector3(s*9.6,1.13,z),Vector3(.12,2.5,.12),"505463")
		prop(Vector3(s*9.6,2.34,z),Vector3(1.05,1.05,.1),"252637",0,Vector3(0,0,PI/4))
		prop(Vector3(s*9.6,2.34,z+.06),Vector3(.93,.93,.05),"ffc43c",0,Vector3(0,0,PI/4))
		for d in [-1,1]:
			prop(Vector3(s*9.6,2.34+.13*d,z+.1),Vector3(.14,.42,.04),"262938",0,Vector3(0,0,-s*d*.78))
	if i%3==0:
		var h=r.randf_range(9,31)
		prop(Vector3(61*s,0,z),Vector3(65,h*2,53),"927c81" if k!=2 else "7893ab",2)
		if k==2:
			prop(Vector3(61*s,h*.72,z),Vector3(20,h*.62,17),"ffffff",2)
		prop(Vector3(r.randf_range(12,56)*s,r.randf_range(18,39),z+r.randf_range(-15,15)),Vector3(r.randf_range(10,28),r.randf_range(2,6),12),"fff5ec",1)

func piece(n,p,size,c,shape=0,rot=Vector3.ZERO):
	var m=box(n,p,null,c,geometry(shape))
	m.scale=size
	m.rotation=rot
	return m

func obstacle(n,kind):
	match kind:
		0:
			for j in 7:
				var a=j*2.4
				piece(n,Vector3(.62*cos(a),.18,.56*sin(a)),Vector3(.72,.76,.66),["686473","908995"][j%2],1,Vector3(.4,a,.5))
			piece(n,Vector3(0,.64,0),Vector3(1.76,1.72,1.53),"787681",1,Vector3(.2,.6,.34))
			piece(n,Vector3(-.25,1.17,.08),Vector3(1.14,.69,1.09),"ada5a2",1,Vector3(.1,.2,.4))
		1:
			var axis=Vector3(0,0,PI/2)
			piece(n,Vector3(0,.47,0),Vector3(.93,5,.93),"673b2b",4,axis)
			for j in 12:
				var a=j*TAU/12
				box(n,Vector3(0,.47+.45*cos(a),.45*sin(a)),Vector3(4.93,.085,.14),["865139","4a3027"][j%2]).rotation.x=a
			for s in [-1,1]:
				for j in 5:
					var d=.81-.15*j
					piece(n,Vector3(s*(2.51+.009*j),.47,0),Vector3(d,.02,d),["efba79","c58347"][j%2],4,axis)
				piece(n,Vector3(s*.86,.98,0),Vector3(.28,.92,.27),"76442c",3,Vector3(0,0,-s*.55))
				piece(n,Vector3(s*1.1,1.39,0),Vector3(.19,.035,.19),"ffd18e",4,Vector3(0,0,-s*.55))
		2:
			for s in [-1,1]:
				box(n,Vector3(.17*s,.39,0),Vector3(.23,.78,.26),"203655")
				box(n,Vector3(.17*s,.09,.07),Vector3(.26,.17,.43),"171f31")
				box(n,Vector3(.42*s,1.15,0),Vector3(.19,.75,.22),"ffa476").rotation.z=s*.8
				box(n,Vector3(.32*s,1.27,0),Vector3(.24,.34,.3),"f18a14").rotation.z=s*.8
				box(n,Vector3(.11*s,1.77,.25),Vector3(.065,.08,.04),"282031")
			box(n,Vector3(0,1.11,0),Vector3(.64,.8,.44),"ffca16")
			box(n,Vector3(0,1.01,0),Vector3(.65,.12,.45),"fffcea")
			box(n,Vector3(0,1.76,0),Vector3(.48,.48,.48),"ffb78b")
			box(n,Vector3(0,1.95,0),Vector3(.54,.18,.54),"a33133")
			box(n,Vector3(0,1.89,.3),Vector3(.54,.05,.22),"702338")
			piece(n,Vector3(.66,1,.1),Vector3(.16,.39,.16),"15804b",4)
			piece(n,Vector3(.66,1.23,.1),Vector3(.08,.15,.08),"185642",4)
		3:
			box(n,Vector3(0,.71,0),Vector3(2,.72,.28),"ff5722")
			for j in 5:
				box(n,Vector3(j*.38-.76,.71,.15),Vector3(.18,.75,.035),"fff3db").rotation.z=-.42
			for s in [-1,1]:
				box(n,Vector3(s*.76,.14,0),Vector3(.4,.28,.97),"1a2233")
				box(n,Vector3(s*.76,.33,0),Vector3(.17,.25,.18),"52586a")
				piece(n,Vector3(s*.76,1.13,0),Vector3(.24,.13,.24),"343945",4)
				piece(n,Vector3(s*.76,1.27,0),Vector3(.2,.2,.2),"ffbc19",3)


		4: # Roadwork drums
			for s in [-1,1]:
				for i in 6:
					piece(n,Vector3(.51*s,.12+i*.22,0),Vector3(.94 if i==0 else .8,.22,.94 if i==0 else .8),["29282a","f96519","fff3d4","f96519","fff3d4","f96519"][i],4)
		5: # Rolling tire
			var hoop=TorusMesh.new()
			hoop.inner_radius=.36
			hoop.outer_radius=.82
			box(n,Vector3.ZERO,null,"18191d",hoop).rotation.x=PI/2
			for s in [-1,1]:
				piece(n,Vector3(0,0,.17*s),Vector3(.98,.08,.98),"aca99a",4,Vector3(PI/2,0,0))
				for i in 5:
					var a=i*TAU/5
					piece(n,Vector3(.3*cos(a),.3*sin(a),.22*s),Vector3(.21,.02,.21),"212532",4,Vector3(PI/2,0,0))
		6: # Cargo
			for j in 3:
				var p=Vector3([-.58,.58,0][j],.57+int(j==2)*1.12,0)
				box(n,p,Vector3.ONE*1.1,"b87339")
				for s in [-1,1]:
					box(n,p+Vector3(.48*s,0,.56),Vector3(.12,1.1,.07),"efbc79")
					box(n,p+Vector3(0,.48*s,.56),Vector3(1,.12,.07),"efbc79")
				box(n,p+Vector3(0,0,.57),Vector3(1.24,.12,.06),"edbf86").rotation.z=.785
		7: # Oil
			for j in 7:
				piece(n,Vector3(.78*sin(j),.03+j*.002,.54*cos(j)),Vector3(1.86,.015,1.73),"19172e",4)
			for j in 3:
				box(n,Vector3(.5*j-.7,.056,.3*j-.35),Vector3(.82,.01,.085),"8274be").rotation.y=.24
		8: # Maintenance van
			box(n,Vector3(0,1.27,0),Vector3(2.15,1.94,3.8),"f6a729")
			box(n,Vector3(0,.46,1.93),Vector3(2.22,.24,.14),"262a30")
			box(n,Vector3(0,2.32,0),Vector3(1.5,.18,.36),"fff677")
			for s in [-1,1]:
				box(n,Vector3(.48*s,1.77,1.91),Vector3(.85,.62,.06),"243945")
				box(n,Vector3(.96*s,.94,1.92),Vector3(.15,.55,.09),"fa3923")
				box(n,Vector3(.34*s,1,1.94),Vector3(.87,.17,.05),"fff2d5").rotation.z=-s*.55
				for z in [-1.22,1.22]:
					piece(n,Vector3(s,.41,z),Vector3(.83,.36,.83),"202128",4,Vector3(0,0,PI/2))
		9: # Road cones
			for j in 3:
				var p=Vector3((j-1)*1.05,0,.28*j)
				box(n,p+Vector3.UP*.075,Vector3(.8,.15,.8),"242636")
				piece(n,p+Vector3.UP*.62,Vector3(.7,1,.7),"ff591b",2)
				piece(n,p+Vector3.UP*.65,Vector3(.41,.19,.41),"fffbea",3)

const SOIL=["ec995c","70ae70","94afc7","9c5043","e898ab"]
const SKY=["70c6ee","8fd9ff","b8d5fa","ff987a","96cef4"]
const MIST=["ffe0bd","d5ebdf","e7f6ff","ffb69e","ffdfea"]
var sections={}
var section:Node3D
var cursor=-1

func blend(d):
	var edge=maxi(1,floori((d+150)/300.0))
	return Vector2(edge-1,smoothstep(-110.0,110.0,d-edge*300.0))

func shade(colors,mix):
	var index=int(mix.x)%5
	return Color(colors[index]).lerp(Color(colors[(index+1)%5]),mix.y)

func stream(d):
	var mix=blend(d)
	env.background_color=shade(SKY,mix)
	env.fog_light_color=shade(MIST,mix)
	zone=floori(d/300.0)
	var current=floori(d/100.0)
	if current==cursor:
		return
	cursor=current
	for id in sections.keys():
		if id<current-1 or id>current+3:
			var old=sections[id]
			hazards=hazards.filter(func(a): return a[0].get_parent()!=old)
			pickups=pickups.filter(func(a): return a[0].get_parent()!=old)
			world.remove_child(old)
			old.queue_free()
			sections.erase(id)
	for id in range(maxi(0,current-1),current+4):
		if not sections.has(id):
			generate_section(id)

func generate_section(id):
	section=Node3D.new()
	world.add_child(section)
	sections[id]=section
	var slope=(altitude(id*100+100)-altitude(id*100))*.01
	section.transform=Transform3D(Basis(Vector3.RIGHT,Vector3.UP,Vector3(0,-slope,1)),Vector3.UP*(altitude(id*100)+slope*(origin_m-id*100)))
	var start_m=id*100 if id>0 else -50
	var end_m=(id+1)*100
	var k=floori(id/3.0)
	var base=k*300
	var strip=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for m in range(start_m,end_m+1,5):
		strip.set_color(Color("45849a") if motif(id) in [2,12] else shade(SOIL,blend(m)))
		strip.set_normal(Vector3.UP)
		for x in [400,-400]:
			strip.add_vertex(Vector3(x,-3. if motif(id) in [2,12] else -.07,origin_m-m))
	var floor_mesh=box(section,Vector3.ZERO,null,"ffffff",strip.commit())
	floor_mesh.material_override.vertex_color_use_as_albedo=true
	floor_mesh.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	box(section,Vector3(0,-.1,origin_m-(start_m+end_m)*.5),Vector3(16,.2,end_m-start_m),"384256")
	var decor=RandomNumberGenerator.new()
	decor.seed=452+id
	for m in range(start_m,end_m,10):
		var i=int(m/10.0)
		var z=origin_m-m-5
		var mix=blend(m+5)
		for s in [-1,1]:
			prop(Vector3(s*7.7,.01,z),Vector3(.3,.02,10),"fff8cd" if i%2 else "fa573b")
			prop(Vector3(s*2.6,.01,z),Vector3(.12,.02,4),"eee5cd")
			var ratio=fposmod(i*.618+s*.25,1.0)
			architecture(id,s,z,i)
			if motif(id) in [1,2,7,8,9,10,12]:
				continue
			roadside((int(mix.x)+int(ratio<mix.y))%5,decor,s,z,i)
	bake()
	spawn_hazards(id)
	make_route(base,id%3)

func spawn_hazards(id):
	var start_m=id*100
	var end_m=start_m+100
	var k=floori(id/3.0)
	var base=k*300
	var rng=RandomNumberGenerator.new()
	rng.seed=hash(Vector2i(run_seed,k))
	var rows=hazard_rows(k)
	for row in rows:
		var distance=base+row+rng.randi_range(-2,2)
		var x=[-4.7,0.,4.7][rng.randi_range(0,2)]
		var kind=rng.randi_range(0,9)
		if k>=3 and rng.randf()<minf(.30,(k-2)*.035):
			kind=[0,1,5,8][rng.randi_range(0,3)]
		if distance<100:
			kind=[4,6,9][rng.randi_range(0,2)]
			x=4.7 if rng.randf()>.5 else -4.7
		elif kind==1 and x==0:
			x=4.7 if rng.randf()>.5 else -4.7
		if distance<start_m or distance>=end_m:
			continue
		var n=Node3D.new()
		sections[id].add_child(n)
		n.position=Vector3(x,0,origin_m-distance)
		hazards.append([n,kind,x,false,false,999.0])
		obstacle(n,kind)

func label(txt,x,y,sz,col=Color.WHITE):
	var l=Label.new()
	ui.add_child(l)
	l.position=Vector2(x,y)
	l.text=txt
	l.add_theme_font_size_override("font_size",sz)
	l.add_theme_color_override("font_color",col)
	l.add_theme_color_override("font_shadow_color",Color("#65000000"))
	l.add_theme_constant_override("shadow_offset_y",2)
	return l

func panel(x,y,w,h):
	var p=ColorRect.new()
	ui.add_child(p)
	p.position=Vector2(x,y)
	p.size=Vector2(w,h)
	p.color=Color("232220fa")
	p.mouse_filter=Control.MOUSE_FILTER_IGNORE

func button(txt,x,y,w,action,hot=false):
	var b=Button.new()
	ui.add_child(b)
	b.position=Vector2(x,y)
	b.size=Vector2(w,54)
	b.text=txt
	b.focus_mode=Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size",19)
	for state in ["normal","hover","pressed"]:
		var style=StyleBoxFlat.new()
		style.bg_color=(ACCENT if hot else Color("393733")) if state=="normal" else Color("c34719")
		style.set_corner_radius_all(3)
		style.border_width_bottom=5
		style.border_color=Color("b63a10") if hot else Color("171614")
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",Color("201d18") if hot else Color.WHITE)
	b.pressed.connect(action,CONNECT_DEFERRED)

func menu(shop=false):
	reset_run()
	reset_touch()
	launcher.hide()
	world.show()
	
	env.fog_enabled=true
	for jet in jets:
		jet.hide()
	mode="shop" if shop else "home"
	wipe(ui)
	if origin_m!=0 or cursor!=0:
		reset_route()
	stream(0.0)
	car.position=Vector3(0,0,6)
	car.rotation=Vector3.ZERO
	for b in bands:
		b.hide()
	body.rotation=Vector3.ZERO
	body.position.y=radius-.39
	for wheel in wheels:
		wheel.get_parent().rotation.y=0
	cam.fov=68 if shop else 54
	cam.h_offset=-1.52
	cam.position=Vector3(0,2.6,11.9)
	cam.look_at(Vector3(0,-.53 if shop else .19,6))
	car.rotation.y=-.95+.13*sin(showroom*.65)
	draw_lobby(shop)

const PARTS=["Sling","Income","Boost","Steering","Armor"]
const HINT=["Stronger launch","More credits","Longer thrust","Faster turns","Less impact loss"]
func normalize_levels():
	if lv.size()==5:
		return
	while lv.size()<15:
		lv.append(0)
	lv=[lv[0]+lv[12]+lv[13],lv[3]+lv[9]+lv[10],lv[1]+lv[4]+lv[11],lv[5]+lv[6]+lv[14],lv[2]+lv[7]+lv[8]]

var origin_m=0

func unlocked():
	return mini(15,int(total()/5.0))

var run_seed=0
var evolved=false
const PAPER=Color("f4efe3")
const OUT=Color("202224")
const SUN=Color("ffbc78")
const GREEN=Color("ec5422")
const BERRY=Color("41484b")
const BLUE=Color("495054")

func bubble(x,y,w,h,tint,action=Callable(),radius=24):
	var b=Button.new()
	ui.add_child(b)
	b.position=Vector2(x,y)
	b.size=Vector2(w,h)
	b.focus_mode=Control.FOCUS_NONE
	if action.is_valid():
		b.pressed.connect(fx.bind("click_001"))
		b.pressed.connect(action,CONNECT_DEFERRED)
	else:
		b.mouse_filter=Control.MOUSE_FILTER_IGNORE
	for state in ["normal","hover","pressed"]:
		var st=StyleBoxFlat.new()
		st.bg_color=tint.lightened(.12) if state=="hover" else (tint.darkened(.13) if state=="pressed" else tint)
		st.set_corner_radius_all(mini(12,radius))
		st.set_border_width_all(0)
		st.border_color=OUT
		st.shadow_color=OUT
		st.shadow_offset=Vector2(0,5)
		st.shadow_size=0
		b.add_theme_stylebox_override(state,st)
	return b

func pop(txt,x,y,w,sz,col=Color.WHITE,stroke=7):
	var l=label(txt,x,y,sz,col)
	l.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var f=SystemFont.new()
	f.font_names=PackedStringArray(["Segoe UI","Arial"])
	f.font_weight=700
	l.add_theme_font_override("font",f)
	l.add_theme_color_override("font_outline_color",OUT)
	l.add_theme_constant_override("outline_size",0)
	l.add_theme_color_override("font_shadow_color",Color.TRANSPARENT)
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.size.x=w
	return l

func slant(x,y,w,h,lean,color):
	var shape=Polygon2D.new()
	shape.polygon=PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w-lean,y+h),Vector2(x-lean,y+h)])
	shape.color=color
	ui.add_child(shape)
	return shape

func draw_lobby(_shop):
	var ink=Color("191d20")
	var bone=Color("fff0ce")
	var red=Color("fa5029")
	var gold=Color("ffbb41")
	slant(0,0,456,502,124,ink)
	slant(456,0,14,502,124,red)
	slant(476,0,5,502,124,bone)
	for i in 3:
		slant(42+i*17,35,11,20,7,red)
	pop("SLINGRUSH   /   TOUR",100,32,220,17,bone)
	for row in 2:
		var title=pop(["SLING","RUSH"][row],22,51+row*79,338,85,bone if row==0 else red)
		title.get_theme_font("font").font_italic=true
		title.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	slant(32,249,305,2,0,Color("535658"))
	pop("CLASS  %02d   /   16"%(tier+1),31,270,265,16,gold).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	pop(NAMES[tier].to_upper(),30,297,298,31,bone).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	for j in 5:
		slant(36+j*57,353,50,9,4,red if tier==15 or j<total()%5 else BLUE)
	pop("FINAL EVOLUTION" if tier==15 else "%d upgrades to %s"%[5-total()%5,NAMES[tier+1]],31,377,312,17,PAPER).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	pop("BEST    %d m"%best,31,432,296,22,bone).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	bubble(506,24,213,64,ink,wallet)
	coin(536,56)
	pop("%d CR"%cash,552,41,162,20,gold)
	for i in 3:
		var x=743+i*173
		bubble(x,24,161,64,ink,[garage,journal,settings][i])
		pop(["GARAGE","MISSIONS","SETTINGS"][i],x,43,161,18,bone)
	slant(0,500,1280,220,0,ink)
	slant(0,500,1280,4,0,bone)
	for i in 5:
		var x=16+i*177
		var ready=lv[i]<15 and cash>=price(i)
		bubble(x,521,165,180,Color("34383a"),buy.bind(i))
		pop(PARTS[i].to_upper(),x,536,165,21,bone)
		pop(HINT[i],x,566,165,15,Color("ced3d5"))
		pop("LEVEL  %d / 15"%lv[i],x,594,165,14,gold)
		for j in 15:
			slant(x+16+j*9,621,7,6,2,gold if j<lv[i] else Color("626567"))
		bubble(x+10,638,145,51,bone if ready else BLUE,Callable(),7)
		pop("MAX" if lv[i]==15 else "%d CR"%price(i),x,649,165,20,ink if ready else PAPER)
	bubble(912,521,351,180,red,start)
	for j in 3:
		slant(1181+j*23,521,14,180,64,Color("de3e21"))
	pop("DRIVE",929,556,274,49,bone)
	pop("HOLD   /   RELEASE TO GO",922,633,303,16,bone)

func price(i):
	return 50+lv[i]*18+unlocked()*17

func buy(i):
	if lv[i]<15 and cash>=price(i):
		var old=unlocked()
		cash-=price(i)
		lv[i]+=1
		evolved=unlocked()>old
		build()
		fx("confirmation_001",1.25 if evolved else 1.0)
		save()
		if mode=="wallet":
			wallet()
		else:
			menu(mode=="shop")


func rank_effect(index):
	return lv[[0,2,4,1,2,3,3,4,1,1,1,2,0,0,3][index]]/3.0

func start():
	reset_run()
	close_calls=0
	clean=0
	slick=0
	launcher.show()
	
	world.show()
	env.fog_enabled=true
	evolved=false
	run_seed=randi()
	reset_route()
	loot=0
	chain=0
	peak=0
	flare=0
	for jet in jets:
		jet.hide()
	origin_m=0
	stream(0.0)
	cam.h_offset=0
	cam.fov=65
	steering=0
	rebound=0
	body.rotation=Vector3.ZERO
	body.position.y=radius-.39
	pull=0
	timer=0
	fuel=nitro_capacity()
	v=Vector3.ZERO
	car.position=Vector3.ZERO
	car.rotation=Vector3.ZERO
	for a in hazards:
		a[3]=false
		a[4]=false
		a[0].show()
	mode="aim"
	print("SR_AIM")
	display()

var fingers={}
var press_ms=-1
var touch_keys={}
var zones={
	"left":Rect2(12,488,204,212),
	"right":Rect2(224,488,216,212),
	"brake":Rect2(856,510,190,172),
	"boost":Rect2(1058,510,198,172)
}

func held(action):
	return fingers.values().has(action)

func reset_touch():
	press_ms=-1
	fingers.clear()
	touch_keys.clear()

func finger(e):
	if e is InputEventScreenTouch and (not e.pressed or e.canceled):
		if mode=="aim" and fingers.get(e.index,"")=="pull" and press_ms>=0:
			var elapsed=(Time.get_ticks_msec()-press_ms)*.001
			var charge=(sqrt(1+.15*elapsed*9.5*(1+rank_effect(13)*.1))-1)/.075
			pull=clampf(maxf(pull,charge),0,12)
			print("SR_RELEASE ",pull)
			press_ms=-1
		fingers.erase(e.index)
	elif mode=="aim":
		if e is InputEventScreenTouch and not Rect2(0,0,205,130).has_point(e.position):
			if not held("pull"):
				press_ms=Time.get_ticks_msec()
				print("SR_HOLD")
			fingers[e.index]="pull"
	elif mode=="run":
		fingers.erase(e.index)
		for action in zones:
			if profile.wheel and action in ["left","right"]:
				continue
			var hit=zones[action]
			if action in ["left","right"]:
				hit=Rect2(0 if action=="left" else 220,425,220 if action=="left" else 265,295)
			if hit.has_point(e.position):
				if e is InputEventScreenTouch:
					print("SR_INPUT ",action)
				fingers[e.index]=action
				break
	for action in touch_keys:
		touch_keys[action].modulate=Color.WHITE if held(action) else Color(1,1,1,.69)

func toggle_pause():
	if mode=="run":
		reset_touch()
		mode="paused"
		print("SR_PAUSE")
		wipe(ui)
		bubble(392,122,496,463,OUT)
		pop("PAUSED",392,153,496,48,SUN)
		big_action("RESUME",264,GREEN,resume_run)
		big_action("RESTART",362,BLUE,start)
		big_action("HOME",460,BERRY,menu)
	elif mode=="paused":
		resume_run()
	elif mode!="home":
		menu()
	else:
		get_tree().quit()

func _notification(what):
	if what==NOTIFICATION_WM_GO_BACK_REQUEST:
		toggle_pause()
	if what==NOTIFICATION_APPLICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()
		if mode=="run":
			toggle_pause()
		elif mode=="aim":
			pull=0

func display():
	dial=null
	reset_touch()
	wipe(ui)
	if mode=="aim":
		bubble(404,559,472,131,OUT)
		status=pop("POWER    0%",404,567,472,27)
		pop("Release in the green zone for +12% launch speed",410,614,460,16,PAPER)
		panel(432,658,416,10)
		ui.get_child(-1).color=BLUE
		panel(432,658,0,10)
		meter=ui.get_child(-1)
		meter.color=ACCENT
		panel(432+416*PERFECT_MIN,656,416*(PERFECT_MAX-PERFECT_MIN),14)
		ui.get_child(-1).color=Color("78eab2")
		launch_marker=ColorRect.new()
		launch_marker.position=Vector2(432,652)
		launch_marker.size=Vector2(3,22)
		launch_marker.color=PAPER
		launch_marker.mouse_filter=Control.MOUSE_FILTER_IGNORE
		ui.add_child(launch_marker)
	else:
		bubble(1008,24,248,134,OUT)
		hud=pop("",1008,34,248,36)
		status=pop("",1008,77,248,23,SUN)
		panel(1032,133,200,6)
		ui.get_child(-1).color=BLUE
		panel(1032,133,200,6)
		meter=ui.get_child(-1)
		meter.color=Color("55e4fa")
		nitro_label=pop("NITRO",1016,108,232,15,Color("79eafa"))


	if mode=="aim":
		bubble(28,26,155,83,OUT,menu)
		pop("HOME",28,49,155,24)
	else:
		bubble(28,26,155,83,OUT,toggle_pause)
		pop("PAUSE",28,49,155,24)
		for action in zones:
			if profile.wheel and action in ["left","right"]:
				continue
			var r=zones[action]
			var key=bubble(r.position.x,r.position.y,r.size.x,r.size.y,ACCENT if action=="boost" else OUT)
			key.modulate=Color(1,1,1,.69)
			touch_keys[action]=key
			pop({"left":"<","right":">","brake":"BRAKE","boost":"NITRO"}[action],r.position.x,560 if r.position.x<500 else 574,r.size.x,52 if r.position.x<500 else 27)

	if mode=="run":
		if profile.wheel:
			dial=preload("res://wheel.gd").new()
			ui.add_child(dial)
		feedback=pop("",338,45,604,24,SUN)
		clean_label=pop("",1010,165,244,16,PAPER)
		run_credits=pop("",1010,190,244,20,GOLD)
		biome_label=pop("",340,79,600,18,PAPER)
		speed_overlay=Node2D.new()
		ui.add_child(speed_overlay)
		ui.move_child(speed_overlay,0)
		speed_overlay.draw.connect(draw_speed_effects)

func resume_run():
	mode="run"
	display()

func _input(e):
	if mode=="run" and is_instance_valid(dial) and dial.capture(e):
		return
	if e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and mode in ["aim","run"] and e.device!=-1:
		var pointer=InputEventScreenTouch.new()
		pointer.index=99
		pointer.position=e.position
		pointer.pressed=e.pressed
		finger(pointer)
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		finger(e)
	if e.is_action_pressed("ui_cancel"):
		toggle_pause()
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_SPACE and mode in ["home","done"]:
		start()

func finish(d):
	reset_touch()
	mode="done"
	var record=d>best
	var reward=int((15+d*.45)*(1+rank_effect(3)*.25))+loot
	var extra=rewards(d)
	reward+=extra
	profile.receipt=[reward-loot-extra,loot,extra,reward]
	cash+=reward
	best=maxi(best,d)
	save()
	wipe(ui)
	bubble(370,56,540,600,OUT)
	pop("NEW RECORD!" if record else "RUN COMPLETE",370,81,540,40,SUN)
	pop("%d m"%d,370,145,540,53)
	pop("%d km/h    /    %d coins    /    %d close passes"%[peak,chain,close_calls],370,231,540,20)
	
	pop("+%d CR"%reward,370,276,540,39,SUN)
	if extra:
		pop("Includes %d CR tour bonus"%extra,370,328,540,16,SUN)
	big_action("PLAY AGAIN",359,GREEN,start)
	big_action("UPGRADES",455,BLUE,menu)
	big_action("QUIT",551,BERRY,get_tree().quit)

func big_action(txt,y,tint,action):
	bubble(422,y,436,76,tint,action)
	pop(txt,422,y+15,436,30)

func _physics_process(dt):
	if mode=="garage":
		car.rotation.y+=dt*.48
		return
	if mode in ["home","shop"]:
		showroom+=dt
		car.rotation.y=-.95+.13*sin(showroom*.65)
		return
	if mode not in ["run","aim"]:
		return
	time+=dt
	timer-=dt
	slick=maxf(0,slick-dt)
	var p=car.position
	p.y=maxf(0,p.y-altitude(origin_m-p.z))
	var axis=float(held("right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(held("left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	if mode=="run" and is_instance_valid(dial):
		var analog=dial.axis(dt)
		if axis==0:
			axis=analog
	# Ease into turns, but take up opposite lock quickly when dodging.
	var response_rate=27.0 if axis!=0 else 35.0
	if axis*steering<0:
		response_rate=52.0
	steering=lerpf(steering,axis,1.-exp(-response_rate*dt*(1.+.04*rank_effect(6))))
	if absf(steering-axis)<.018:
		steering=axis
	if mode=="aim":
		if held("pull") or Input.is_key_pressed(KEY_SPACE) or (not OS.has_feature("android") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
			pull=minf(12,pull+dt*9.5*(1+rank_effect(13)*.1)/(1+.075*pull))
		elif pull>=1.6:
			mode="run"
			perfect_launch=perfect_power(launch_power(pull))
			launch_multiplier=1.2544 if perfect_launch else 1.0
			if perfect_launch:
				note="PERFECT LAUNCH   +12% SPEED"
				timer=1.65
				fx("confirmation_001",1.3)
			shake=.17*pull/12.
			rumble(int(18+pull*3))
			fx("launch",.82+pull*.024)
			print("SR_DRIVE")
			display()
		else:
			pull=move_toward(pull,0,dt*10)
		p.z=pull
		p.x=clampf(p.x+steering*dt*2,-1.6,1.6)
	var attached=p.z>0
	var force=Vector3.ZERO
	
	for i in 2:
		var side=2*i-1
		var anchor=Vector3(side*4,1.12,0)
		var hook=p+Vector3(side*1.08,.65,.0)
		var delta=anchor-hook
		var b=bands[i]
		b.visible=attached or mode=="aim"
		if b.visible:
			b.position=(anchor+hook)*.5
			b.look_at(anchor)
			# Two elastic bands, lightly preloaded, with axial damping on recoil.
			var stretch=maxf(0,delta.length()-2.86)
			var width=1.0/sqrt(1+stretch*.29)
			b.scale=Vector3(width,width,delta.length())
			var rate=-v.dot(delta.normalized())
			var k=(10500.+rank_effect(0)*2180.)*launch_multiplier
			if stretch>0:
				force+=delta.normalized()*maxf(0,k*stretch*(1.+.0036*stretch*stretch)+355.*rate)
	if mode=="aim":
		var power=launch_power(pull)
		meter.size.x=416*power
		meter.color=Color("78eab2") if perfect_power(power) else ACCENT
		launch_marker.position.x=431+416*power
		status.text=("RELEASE NOW   " if perfect_power(power) else "POWER    ")+"%d%%"%floori(power*100)

	var speed=maxf(0,-v.z)
	# Gentle near centre, more authority at full steering travel.
	var turn=steering*(.78+.22*absf(steering))
	var side_speed=turn*14.2*steer_sensitivity()*(1.+.035*rank_effect(6))
	var angle=atan2(side_speed,maxf(speed,13.))
	for wheel in wheels:
		wheel.get_parent().rotation.y=-angle if wheel.get_parent().position.z<0 else 0
	if mode=="run":
		var mass=1060.0-mini(4,tier)*35-maxi(0,tier-4)*6-rank_effect(12)*22
		var acc=force/mass+Vector3.DOWN*9.81-v*v.length()*.00072
		var grounded=p.y<=.001
		var lateral=0.0
		var braking=held("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
		slide=move_toward(slide,1. if braking and axis!=0 and speed>10 and grounded else 0.,dt*4.)
		if not attached and grounded:
			var reversing=axis*v.x<0.
			var grip=108. if axis==0 else (132. if reversing else 78.)
			var response=36. if axis==0 else (33. if reversing else 23.)
			var limit=grip*(1.+.06*rank_effect(5))
			lateral=clampf((speed*tan(angle)-v.x)*response,-limit,limit)
			acc.z+=9.81*(altitude(origin_m-p.z+1.)-altitude(origin_m-p.z))
			acc.x+=lateral*(1.-slide*.47-wet*.11)*(.56 if slick>0 else 1.0)
			acc.z+=2.35-rank_effect(2)*.26+absf(lateral)*.024
			if braking:
				acc.z+=8
		if not attached and not grounded:
			acc.x+=clampf((side_speed-v.x)*8.,-28.,28.)
		if not attached and fuel>0 and (held("boost") or Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_SHIFT)):
			acc.z-=14.2+rank_effect(4)*1.45
			fuel=maxf(0,fuel-dt)
			flare=.09
		flare-=dt
		for jet in jets:
			jet.visible=flare>0
			jet.scale.z=(1+rank_effect(1)*.16)*(1.1+.24*sin(time*51))
		v+=acc*dt
		p+=v*dt
		if p.y<0:
			if v.y< -1:
				rebound=clampf(v.y*.013,-.092,0)
			p.y=0
			v.y=-v.y*.13 if v.y< -2 else 0
		rebound=lerpf(rebound,0,dt*9)
		body.position.y=radius-.39+rebound
		if absf(p.x)>6.7:
			if absf(v.x)>3.:
				v.z*=.98
			v.x=0.
			p.x=clampf(p.x,-6.7,6.7)
		for wheel in wheels:
			wheel.rotate_x(v.z*dt/radius)
		var heading=atan2(-v.x,maxf(10,-v.z))
		var turn_in=-steering*.07*smoothstep(3.,16.,speed)
		car.rotation.y=lerp_angle(car.rotation.y,heading+turn_in-slide*steering*.33,1.-exp(-16.*dt))
		suspension(dt,p,acc,lateral)

	if p.z< -4000:
		origin_m+=3000
		for child in trail.get_children():
			child.position.z+=3000
		for entry in coin_flights:
			entry[1].z+=3000
		p.z+=3000
		for chunk in sections.values():
			chunk.position.z+=3000
	var d=maxi(0,int(origin_m-p.z))
	stream(maxf(0,origin_m-p.z))
	for a in hazards:
		var obj=a[0]
		if a[1]==2:
			obj.position.x=a[2]+sin(time*1.35+a[2])*1.15
			obj.rotation.z=.24*sin(time*4)
		var kind=a[1]
		if kind==5:
			obj.position.y=.81
			obj.position.x=a[2]+1.25*sin(time*1.35+a[2])
			obj.rotation.z=-obj.position.x/.82
		var gap=obj.global_position.z-p.z
		var reach=3.82 if kind==8 else 2.35
		var width=[1.9,3.5,1.42,2.05,1.95,1.82,2.12,2.32,2.11,2.4][kind]
		var clearance=absf(obj.position.x-p.x)-(width-.17)
		if mode=="run" and not a[3] and not a[4]:
			if absf(gap)<=reach and speed>=12 and p.y<.5:
				a[5]=minf(a[5],clearance)
			if gap>reach:
				a[4]=true
				if kind!=2 and a[5]!=999.0:
					if a[5]>=0 and a[5]<.85:
						award_near_miss()
					clean_pass()

		if a[3] or absf(gap)>reach:
			continue
		if mode=="run" and clearance<0 and p.y<1.6:
			a[3]=true
			timer=.95
			note=["ROCK","FALLEN TREE","EMERGENCY BRAKE","BARRIER","DRUMS","LOOSE TIRE","CARGO","OIL   /   LOW GRIP","VAN","CONES"][kind]
			crash(obj,kind)
			fx("impact" if kind not in [2,7] else "error_001")
			if kind==7:
				slick=.92
			v.z*=lerpf([.64,.52,.36,.73,.77,.8,.69,.94,.46,.88][kind],1,rank_effect(7)*.08)
			if a[1]==2:
				obj.position.x=8.6
			else:
				obj.hide()
	if mode=="run":
		route_tick(p,d)
		traffic_tick(dt,p,origin_m-p.z)
		climate(dt,d,p+Vector3.UP*altitude(origin_m-p.z))
		effects_tick(dt,p+Vector3.UP*altitude(origin_m-p.z))
	p.y+=altitude(origin_m-p.z)
	car.position=p
	car.rotation.x=atan(altitude(origin_m-p.z+1.)-altitude(origin_m-p.z))
	cam.fov=lerpf(cam.fov,63+minf(13,speed*.26)+(4 if flare>0 else 0)+pull*.42,dt*4)
	cam.position=Vector3(p.x*.81-v.x*.032,3.45+p.y,p.z+7.6+speed*.023)
	cam.look_at(p+Vector3(v.x*.065,.38,-5))
	if mode=="run":
		hud.text="%d km/h"%roundi(maxf(0,-v.z)*3.6)
		status.text="%d m"%d
		meter.size.x=200*clampf(fuel/nitro_capacity(),0,1)
		if is_instance_valid(nitro_label):
			nitro_label.text="NITRO  %.1fs"%fuel
	if mode=="run" and not attached and v.z>=-.8:
		finish(d)









var pickups=[]
var jets=[]
var loot=0
var chain=0
var peak=0.0
var flare=0.0

func make_route(base,part):
	
	for i in 10:
		if floori((25+i*29)/100.0)!=part:
			continue
		var lane=[0,-4,4,0,4,-4,0,4,0,-4][i]
		if base>0:
			lane=[-4,0,4][posmod(hash(Vector2i(base,i)),3)]
		var z=origin_m-base-25-i*29
		for j in 3:
			var coin=Node3D.new()
			section.add_child(coin)
			coin.position=Vector3(lane,.98,z+19-j*2.35)
			piece(coin,Vector3.ZERO,Vector3(.94,.17,.94),"ff9d16",4,Vector3(PI/2,0,0))
			for s in [-1,1]:
				piece(coin,Vector3(0,0,s*.092),Vector3(.74,.03,.74),"ffdc42",4,Vector3(PI/2,0,0))
				box(coin,Vector3(0,0,s*.12),Vector3(.28,.28,.04),"fff8bf").rotation.z=.785
			pickups.append([coin,false])

func route_tick(p,d):
	peak=maxf(peak,-v.z*3.6)
	for item in pickups:
		var n=item[0]
		var gap=n.global_position.z-p.z
		if item[1] or gap>6 or gap< -85:
			continue
		n.rotation.y=time*4.2+n.position.z*.15
		n.position.y=1+.18*sin(time*5+n.position.z)
		if absf(n.position.x-p.x)>2.6:
			continue
		if absf(gap)<1.2 and p.y<1.6:
			item[1]=true
			var gold_coin=n.duplicate()
			trail.add_child(gold_coin)
			gold_coin.global_transform=n.global_transform
			coin_flights.append([gold_coin,gold_coin.global_position,0.0])
			n.hide()
			chain+=1
			fx("confirmation_001",1.32+.12*(chain%3))
			loot+=3+roundi(rank_effect(9)*2)
			coin_pulse=.24
			if chain%3==0:
				loot+=roundi(rank_effect(10)*6)
				refill_nitro(.25+rank_effect(11)*.05)
				timer=.75
				note="COIN STREAK   /   NITRO REFILL"









var sound_on=true
var motor=AudioStreamPlayer.new()
var effects={}
var slick=0.0
var feedback:Label
var close_calls=0
var clean=0
var clean_label:Label
var was_boosting=false

func init_audio():
	add_child(motor)
	for name in ["click_001","confirmation_001","error_001","launch","boost","impact"]:
		var player=AudioStreamPlayer.new()
		add_child(player)
		player.stream=load("res://audio/"+name+".wav")
		player.volume_db=-10
		player.max_polyphony=3
		effects[name]=player
	motor.stream=load("res://audio/motor.wav")
	motor.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	motor.stream.loop_end=11025
	motor.volume_db=-60
	motor.play()
	AudioServer.set_bus_mute(0,not sound_on)
	init_polish_audio()
	effects["launch"].stream=enhanced_launch_sound()

func fx(key,rate=1.0):
	if sound_on:
		effects[key].pitch_scale=rate
		effects[key].play()

func settings():
	mode="settings"
	wipe(ui)
	bubble(300,60,680,590,OUT)
	pop("SETTINGS",300,78,680,34)
	option("Sound    "+("ON" if sound_on else "OFF"),356,139,568,switch_audio)
	option("Controls    "+("Wheel" if profile.wheel else "Buttons"),356,215,568,change.bind("wheel",2),Color("286268"))
	bubble(356,291,568,64,BLUE)
	var readout=pop("Steering    %d%%"%profile.sensitivity,356,292,568,17)
	var slider=HSlider.new()
	ui.add_child(slider)
	slider.position=Vector2(390,326)
	slider.size=Vector2(500,24)
	slider.min_value=50
	slider.max_value=150
	slider.step=5
	slider.value=profile.sensitivity
	slider.value_changed.connect(func(value): 
		profile.sensitivity=int(value)
		readout.text="Steering    %d%%"%int(value)
		save())
	option("Graphics    "+["Battery","Balanced","High"][profile.quality],356,367,568,change.bind("quality",3))
	option("Haptics    "+("ON" if profile.buzz else "OFF"),356,443,568,change.bind("buzz",2))
	option("BACK",356,535,270,menu,ACCENT)
	option("QUIT",654,535,270,get_tree().quit)

func switch_audio():
	sound_on=not sound_on
	AudioServer.set_bus_mute(0,not sound_on)
	save()
	fx("click_001")
	settings()

func _process(_dt):
	if not is_instance_valid(motor) or not motor.is_inside_tree():
		return
	var moving=mode=="run"
	var speed=clampf(-v.z/65.0,0,1)
	motor.volume_db=(-24+speed*8) if moving else -70
	var rpm=.55+speed*1.34+.16*sin(speed*TAU*2.7)+(0.18 if flare>0 else 0.)
	var ease=1.-exp(-_dt*10.)
	motor.pitch_scale=lerpf(motor.pitch_scale,rpm*(.94+.012*tier),ease)
	engine_layer.pitch_scale=lerpf(engine_layer.pitch_scale,rpm,ease)
	engine_layer.volume_db=lerpf(engine_layer.volume_db,-22+speed*9 if moving else -70,ease)
	wind_audio.volume_db=lerpf(wind_audio.volume_db,-43+speed*23 if moving else -70,ease)
	wind_audio.pitch_scale=.72+speed*.65
	var charge=launch_power(pull) if mode=="aim" else 0.0
	tension_audio.volume_db=lerpf(tension_audio.volume_db,-36+charge*20 if charge>.01 else -70,ease)
	tension_audio.pitch_scale=.55+charge*1.65
	var boosting=moving and flare>0
	if boosting and not was_boosting:
		fx("boost")
	was_boosting=boosting
	if moving and is_instance_valid(feedback):
		clean_label.text="CLEAN   %d / 3"%[clean%3]
		feedback.text=note if timer>0 else ""
		feedback.modulate.a=clampf(timer*4,0,1)
		if is_instance_valid(run_credits):
			coin_pulse=maxf(0,coin_pulse-_dt)
			run_credits.text="+%d CR"%loot
			run_credits.pivot_offset=run_credits.size*.5
			run_credits.scale=Vector2.ONE*(1.+coin_pulse*.65)
		if is_instance_valid(biome_label):
			biome_label.text=ZONES[posmod(zone,5)]
			biome_label.modulate.a=.72+.28*zone_fade
		if is_instance_valid(speed_overlay):
			speed_overlay.queue_redraw()

func trim_car(c,roof):
	var truck=tier in [2,5,9,13]
	var racer=tier in [4,6,10,14,15]
	var accent="f3d9a6" if tier%2 else "cedce1"
	for s in [-1,1]:
		for z in [-1.36,1.36]:
			for j in 9:
				var a=(j+.5)*PI/9
				var r=radius+.075
				box(body,Vector3(1.04*s,.39+sin(a)*r,z+cos(a)*r),Vector3(.25,.088,r*.38),"2b3038" if truck else c).rotation.x=a-PI/2
		box(body,Vector3(s*.727,roof-.045,.02),Vector3(.062,.065,.87),accent)
		box(body,Vector3(s*.793,(roof+.91)*.5,-.69),Vector3(.067,.07,sqrt(.49+pow(roof-.91,2))),c).rotation.x=-atan2(roof-.91,.7)
		box(body,Vector3(.865*s,.73,-1.61),Vector3(.19,.035,.47),"202735").rotation.x=-.14
		box(body,Vector3(.96*s,.53,-.42),Vector3(.032,.39,.035),"292c30")
		box(body,Vector3(.982*s,.41,0),Vector3(.04,.053,1.82),accent)
		for j in 3:
			var lamp=box(body,Vector3(s*(.55+j*.151),.66,2.205),Vector3(.1,.127,.02),"ff3822")
			lamp.material_override.emission_enabled=true
			lamp.material_override.emission=Color("df2011")
		for j in 2:
			piece(body,Vector3(s*(.55+j*.165),.32,2.23),Vector3(.15,.21,.15),"b5bec1",4,Vector3(PI/2,0,0))
			piece(body,Vector3(s*(.55+j*.165),.32,2.34),Vector3(.11,.02,.11),"101117",4,Vector3(PI/2,0,0))
		if truck:
			box(body,Vector3(s*.884,1,1.42),Vector3(.13,.35,1.37),c)
			box(body,Vector3(s*.89,1.2,1.42),Vector3(.16,.065,1.37),"232829")
			box(body,Vector3(s*1.1,.195,0),Vector3(.24,.09,1.62),"595f62")
		elif racer:
			if s==1:
				shell([[.39,.72,.83,roof,.6],[1.08,.83,.8,1.04,.69],[1.96,.89,.73,.94,.71]],c)
			box(body,Vector3(s*.94,.81,1.22),Vector3(.12,.21,1.17),"222730")
		else:
			box(body,Vector3(s*.18,roof+.039,0),Vector3(.136,.015,.805),accent)
	if truck:
		box(body,Vector3(0,.97,2.05),Vector3(1.75,.34,.12),c)
		for i in 9:
			box(body,Vector3((i-4)*.17,.92,1.41),Vector3(.155,.06,1.19),"30363d")
	elif racer:
		for i in 5:
			box(body,Vector3(0,1.055-.014*i,1.16+i*.12),Vector3(1.07,.037,.064),"141a23")

func _exit_tree():
	motor.stop()
	for player in effects.values():
		player.stop()


# Tour profile and garage
var dial
var profile={"wheel":0,"paint":0,"rim":0,"feel":1,"quality":1,"buzz":1,"wins":[],"miles":0,"day":"","tasks":[0,0,0],"receipt":[0,0,0,0],"career":0}
const LACQUER=["","d73b39","ffc04a","227982","4162b6","eee9d9","313438","c4719b"]
const ALLOY=["cbd5db","eeb75f","3a414c","edeeef","cf6646"]
const GOALS=["Travel 200 m","Collect 15 coins","Reach 180 km/h","Drift for 1 second","Make 2 close passes"]
const BADGES=["First launch","Speedster  /  200 km/h","Collector  /  30 coins","Explorer  /  1 km","Engineer  /  20 upgrades"]
var clock=0.0
var slide=0.0
var slide_time=0.0
var damage=0
var trim=[]
var springs=[0.,0.,0.,0.]
var rates=[0.,0.,0.,0.]
var shake=0.
var trail=Node3D.new()
var sparks=[]
var tracks=[]
var last_track=Vector3.ZERO
var light_source
var rain=CPUParticles3D.new()
var wet=0.
var weather_time=0.
var engine_layer=AudioStreamPlayer.new()

func option(txt,x,y,w,action,color=BLUE):
	bubble(x,y,w,64,color,action)
	pop(txt,x,y+16,w,21)

func change(key,count):
	profile[key]=(profile[key]+1)%count
	save()
	if mode=="garage":
		build()
		garage()
	else:
		apply_quality()
		settings()

func apply_quality():
	get_viewport().scaling_3d_scale=[.68,.88,1.0][profile.quality]
	light_source.shadow_enabled=profile.quality==2
	rain.amount=[60,180,360][profile.quality]

func garage():
	cam.h_offset=0
	mode="garage"
	wipe(ui)
	pop("CUSTOM SHOP",340,42,600,36)
	option("PAINT   /   "+["Factory","Chili","Honey","Lagoon","Cobalt","Ivory","Carbon","Rose"][profile.paint],120,563,350,change.bind("paint",8),Color("36535c"))
	option("RIMS   /   "+["Silver","Gold","Black","White","Copper"][profile.rim],485,563,310,change.bind("rim",5))
	option("DONE",810,563,350,menu,ACCENT)
	pop("Tap to cycle finishes    /    Saved automatically",240,648,800,18)

const GOLD=Color("ffc34c")
const DARK=Color("171b20")
const CARD=Color("2b3137")
const DONE=Color("8ad5ae")
const DAILY_TARGET=[600,40,3]

func day_reset():
	var today=Time.get_date_string_from_system()
	if profile.day!=today:
		profile.day=today
		profile.tasks=[0,0,0]

func coin(x,y):
	for r in [19,15,12]:
		var disk=Polygon2D.new()
		var points=PackedVector2Array()
		for i in 32:
			points.append(Vector2(x,y)+Vector2.RIGHT.rotated(TAU*i/32.)*r)
		disk.polygon=points
		disk.color=Color("c27a1b") if r==15 else GOLD
		ui.add_child(disk)
	slant(x-2,y-7,7,14,4,Color("9d5a12"))

func caption(txt,x,y,w,size,tint=PAPER):
	pop(txt,x,y,w,size,tint).horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT

func page(title):
	wipe(ui)
	bubble(0,0,1280,720,Color("101419e5"),Callable(),0)
	bubble(68,36,1144,648,DARK)
	for i in 3:
		slant(120+17*i,84,11,26,8,ACCENT)
	caption(title,188,68,580,40)
	option("BACK",1004,64,164,menu,ACCENT)

func progress(x,y,w,value,target,color):
	bubble(x,y,w,10,Color("454b50"),Callable(),5)
	if value>0:
		bubble(x,y,maxf(10.,w*minf(1.,float(value)/target)),10,color,Callable(),5)

func journal():
	mode="journal"
	day_reset()
	page("DAILY MISSIONS")
	var count=0
	for i in 3:
		var y=176+134*i
		var value=profile.tasks[i]
		var complete=value>=DAILY_TARGET[i]
		count+=int(complete)
		bubble(110,y,616,118,CARD)
		caption(["Drive 600 metres","Collect 40 coins","Finish 3 runs"][i],134,y+15,340,24)
		pop("PAID" if complete else "+50 CR",566,y+14,138,22,DONE if complete else GOLD)
		progress(136,y+74,394,value,DAILY_TARGET[i],DONE if complete else ACCENT)
		pop("%d / %d"%[value,DAILY_TARGET[i]],542,y+60,162,20)
	caption("%d / 3 complete    •    Paid automatically at run end"%count,120,586,608,19)
	caption("Resets at midnight",120,621,550,16,Color("bbc2c8"))
	bubble(752,176,416,476,CARD)
	caption("NEXT MISSION     +80 CR",780,201,370,19,GOLD)
	caption(GOALS[profile.career%5],780,237,366,24)
	caption("Next milestone    %d m"%((profile.miles+1)*500),780,292,366,19)
	progress(780,334,355,best-profile.miles*500,500,GOLD)
	caption("BADGES     %d / 5"%profile.wins.size(),780,370,340,20,GOLD)
	for i in 5:
		caption(BADGES[i],780,415+i*42,370,18,DONE if i in profile.wins else Color("adb4bb"))

func wallet():
	mode="wallet"
	page("COIN WALLET")
	bubble(110,166,455,486,CARD)
	caption("AVAILABLE",142,192,370,17,GOLD)
	coin(164,270)
	caption("%d CR"%cash,200,234,352,46)
	caption("LAST RUN",142,335,360,18,GOLD)
	for i in 4:
		var y=382+53*i
		caption(["Distance & income","Coins & driving","Tour bonuses","Total earned"][i],142,y,242,19)
		pop("+%d CR"%profile.receipt[i],370,y,172,20,GOLD if i==3 else PAPER)
	caption("UPGRADES",604,172,525,24)
	for i in 5:
		var y=226+84*i
		var cost=price(i)
		var ready=lv[i]<15 and cash>=cost
		bubble(600,y,568,73,CARD)
		caption(PARTS[i],620,y+10,226,21)
		caption("Level %d / 15"%lv[i],621,y+39,218,16,Color("c4cbd0"))
		if ready:
			bubble(918,y+9,230,54,ACCENT,buy.bind(i))
			pop("BUY    %d CR"%cost,918,y+23,230,18)
		else:
			pop("MAX LEVEL" if lv[i]==15 else "Need %d more CR"%(cost-cash),874,y+22,278,18,GOLD)


func rewards(d):
	day_reset()
	var bonus=0
	for i in 3:
		if profile.tasks[i]<DAILY_TARGET[i]:
			profile.tasks[i]=mini(DAILY_TARGET[i],profile.tasks[i]+[d,chain,1][i])
			if profile.tasks[i]==DAILY_TARGET[i]:
				bonus+=50
	if [d>=200,chain>=15,peak>=180,slide_time>=1,close_calls>=2][profile.career%5]:
		profile.career+=1
		bonus+=80
	for i in 5:
		if i not in profile.wins and [true,peak>=200,chain>=30,d>=1000,total()>=20][i]:
			profile.wins.append(i)
			bonus+=50
	var steps=floori(d/500.)
	if steps>profile.miles:
		bonus+=100*(steps-profile.miles)
		profile.miles=steps
	return bonus

func setup_tour():
	add_child(engine_layer)
	add_child(trail)
	add_child(rain)
	rain.emitting=false
	rain.local_coords=true
	rain.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents=Vector3(11,2,16)
	rain.gravity=Vector3(1,-64,12)
	rain.mesh=BoxMesh.new()
	rain.mesh.size=Vector3(.022,.55,.022)
	apply_quality()

func tune():
	var data=PackedByteArray()
	data.resize(22050)
	var base=24+2*tier
	for i in 11025:
		var t=TAU*i/11025.
		var phase=base*t+.12*sin(3*t)
		var pulse=.50*sin(phase)+.22*sin(phase*2)+.14*sin(phase*(3+tier%4))+.08*sin(phase*5+tier)+.06*sin(phase*8)*(.5+.5*sin(phase*2))
		data.encode_s16(i*2,int(30000*pulse))
	var sound=AudioStreamWAV.new()
	sound.format=AudioStreamWAV.FORMAT_16_BITS
	sound.mix_rate=22050
	sound.data=data
	sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
	sound.loop_end=11025
	engine_layer.stream=sound
	engine_layer.volume_db=-70
	engine_layer.play()

func reset_run():
	car.rotation.x=0
	if damage:
		build()
	damage=0
	body.rotation.y=0
	perfect_launch=false
	launch_multiplier=1.0
	coin_flights.clear()
	coin_pulse=0.0
	crash_flash=0.0
	zone_fade=0.0
	last_zone=-1
	weather_time=0.0
	springs.fill(0.)
	rates.fill(0.)
	for wheel in wheels:
		wheel.get_parent().position.y=radius
	slide=0
	slide_time=0
	shake=0
	clock=0
	rain.emitting=false
	wet=0
	cam.v_offset=0
	cam.h_offset=0
	traffic.clear()
	wipe(trail)
	sparks.clear()
	tracks.clear()
	last_track=Vector3.ZERO
	light_source.light_energy=.72
	env.ambient_light_energy=.32

func rumble(ms):
	if profile.buzz and OS.has_feature("android"):
		Input.vibrate_handheld(ms)

func fragment(pos,velocity,col,size,life,smoke=false):
	if sparks.size()>=[42,64,92][profile.quality]:
		return
	var m=box(trail,pos,size,col,geometry(1) if smoke else null)
	if smoke:
		m.scale=size
		m.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	sparks.append([m,velocity,life,smoke])

func crash(obj,kind):
	clean=0
	shake=.28
	crash_flash=.30
	rumble(65)
	if kind in [2,7]:
		return
	if damage<trim.size():
		var part=trim[damage]
		part.hide()
		fragment(part.global_position,Vector3(randf_range(-4,4),5,-6),part.material_override.albedo_color,part.mesh.size,1.3)
		damage+=1
		body.rotation.y=.025*damage
		var side=signf(obj.global_position.x-car.position.x)
		if side==0:
			side=1.
		for i in 3:
			var scuff=box(body,Vector3(side*.982,.46+i*.077,1.05-.23*i),Vector3(.026,.043,.48),"302d2d")
			scuff.rotation.x=.25
		var dent=box(body,Vector3(side*.93,.48,1.60),Vector3(.14,.20,.64),"45404a")
		dent.rotation.z=side*.16
		for i in 6:
			fragment(obj.global_position+Vector3.UP*.65,Vector3(randf_range(-6,6),randf_range(2,7),randf_range(-8,6)),["ffd079","ff6025"][i%2],Vector3(.075,.08,.28),.36+randf()*.18)
		for i in 3:
			fragment(obj.global_position+Vector3.UP*.42,Vector3(randf_range(-1,1),2,0),"716b65",Vector3.ONE*.45,.68,true)
	if kind in [1,3,4,6,9]:
		for i in 9:
			fragment(obj.global_position+Vector3.UP,Vector3(randf_range(-7,7),randf_range(2,8),randf_range(-13,-3)),["d49254","ff6b25","f4dfbb"][i%3],Vector3(.21,.22,.59),1.1)

func suspension(dt,p,acc,lateral):
	var heave=0.
	var roll=0.
	var pitch=0.
	for i in 4:
		var pivot=wheels[i].get_parent()
		var x=signf(pivot.position.x)
		var z=signf(pivot.position.z)
		var road=.014*sin((origin_m-p.z-pivot.position.z)*1.4+x)
		var contact=clampf(road-p.y,-.115,.08)
		pivot.position.y=radius+contact
		var target=contact+clampf(lateral*x*.002+acc.z*z*.0016,-.085,.085)
		rates[i]+=((target-springs[i])*192.-rates[i]*19.)*dt
		springs[i]+=rates[i]*dt
		heave+=springs[i]
		roll+=springs[i]*x
		pitch-=springs[i]*z
	body.position.y=radius-.39+rebound+heave*.25
	body.rotation.z=roll*.25
	body.rotation.x=pitch*.184+clampf(v.y*.016,-.12,.12)

func effects_tick(dt,p):
	for a in sparks.duplicate():
		a[2]-=dt
		var m=a[0]
		if a[2]<=0:
			m.queue_free()
			sparks.erase(a)
			continue
		m.position+=a[1]*dt
		if a[3]:
			m.scale+=Vector3.ONE*dt*1.4
			m.material_override.albedo_color.a=clampf(a[2]*.58,0,.62)
		else:
			a[1].y-=15*dt
			m.rotate_x(9*dt)
	for a in coin_flights.duplicate():
		a[2]+=dt
		var t=clampf(a[2]/.25,0,1)
		a[0].global_position=a[1].lerp(p+Vector3.UP*.95,smoothstep(0.,1.,t))+Vector3.UP*sin(t*PI)*.9
		a[0].rotation.y+=dt*14.
		a[0].scale=Vector3.ONE*(1.-t*.82)
		if t>=1:
			a[0].queue_free()
			coin_flights.erase(a)
	crash_flash=maxf(0,crash_flash-dt)
	if last_zone!=zone:
		last_zone=zone
		zone_fade=1.0
	zone_fade=maxf(0,zone_fade-dt*.42)
	if slide>.22 and p.y-altitude(origin_m-p.z)<.1:
		slide_time+=dt
		if last_track.distance_to(p)>.9:
			for s in [-1,1]:
				var pos=p+Vector3(s,.031,1.36)
				var mark=box(trail,pos,Vector3(.28,.008,1.26),"212836")
				mark.rotation.y=car.rotation.y
				tracks.append(mark)
				if tracks.size()>86:
					tracks.pop_front().queue_free()
				if profile.quality>0 or s==1:
					fragment(pos+Vector3.UP*.12,Vector3(s*.7,1.0,1.2),"d5d8da",Vector3.ONE*.38,.76,true)
					if profile.quality>0:
						fragment(pos+Vector3.UP*.22,Vector3(-v.x*.2,1.4,1.1),"a9b0b7",Vector3.ONE*.30,.52,true)
			last_track=p
	shake=move_toward(shake,0,dt*.72)
	var buffeting=shake+.018*smoothstep(35.,75.,-v.z)
	cam.h_offset=sin(clock*86)*buffeting
	cam.v_offset=sin(clock*113)*shake*.63
	clock+=dt

func altitude(d):
	var segment=floori(d/100.)
	var heights=[0.,0.,0.,0.,0.,0.,0.,5.,12.,16.,12.,5.,0.,0.,0.]
	var j=posmod(segment,15)
	return lerpf(heights[j],heights[(j+1)%15],fposmod(d,100.)*.01)

func motif(id):
	return posmod(id,15)

func architecture(id,s,z,i):
	match motif(id):
		1,10:
			prop(Vector3(s*8.6,4,z),Vector3(1,8,10),"3a4451")
			prop(Vector3(s*4.5,8,z),Vector3(9,.5,10),"252e39")
			prop(Vector3(s*7.9,6.6,z),Vector3(.34,.32,9),"ffce82")
			prop(Vector3(s*8,2,z),Vector3(.26,.26,10),"f56b34")
		2,12:
			prop(Vector3(s*8.45,1,z),Vector3(.28,.29,10),"c04a38")
			prop(Vector3(s*8.45,1,z),Vector3(.37,2,.4),"e97548")
			if i%5==2:
				prop(Vector3(s*8.55,7,z),Vector3(.92,15,1.3),"a43626")
				prop(Vector3(s*4.3,13,z),Vector3(8.7,1,1),"d34f34")
			var h=13.-absf(i%5-2)*4.
			prop(Vector3(s*8.56,h,z),Vector3(.21,.21,10.8),"fff2d6",0,Vector3(.38*signf(i%5-2),0,0))
			prop(Vector3(s*8.56,h*.5,z),Vector3(.09,h,.09),"dddcd3")
		7,8:
			prop(Vector3(s*29,-.5,z),Vector3(35,1,10),"a0def4")
			prop(Vector3(s*17,.22,z),Vector3(6,.65,4),"ebfcff",1)
			prop(Vector3(s*46,1,z),Vector3(26,35,19),"697a93",2)
			prop(Vector3(s*46,15,z),Vector3(7,9,6),"ffffff",2)
		9:
			prop(Vector3(s*15,.01,z),Vector3(10,.2,10),"ff651e")
			if i%4==1:
				prop(Vector3(s*39,0,z),Vector3(48,50,45),"483436",2)
				prop(Vector3(s*39,22,z),Vector3(9,8,9),"ff752e",2)
				for k in 4:
					prop(Vector3(s*39+k,28+k*4,z),Vector3.ONE*(3+k),"685860",1)
		_:
			if motif(id) in [6,11]:
				prop(Vector3(s*24,0,z),Vector3(30,34,17),"69747b",2)

func climate(dt,d,p):
	weather_time+=dt
	var night=smoothstep(.15,.95,-cos(weather_time*.118))
	wet=smoothstep(.22,.74,sin(weather_time*.29-.85))
	var cover=clampf(night*.84+wet*.26,0,.92)
	env.background_color=env.background_color.lerp(Color("162442"),cover)
	env.fog_light_color=env.fog_light_color.lerp(Color("30415d"),cover)
	light_source.light_energy=.72-.48*night
	env.ambient_light_energy=.32+.12*night
	rain.position=p+Vector3(0,10,-7)
	rain.emitting=wet>.24 and motif(floori(d/100.)) not in [1,10]

var traffic=[]
func traffic_tick(dt,p,d):
	if traffic.is_empty() or traffic.back()[1]<d+125:
		var n=Node3D.new()
		trail.add_child(n)
		var dist=maxf(240,d+randf_range(148,185))
		var lane=[-5,5].pick_random()
		n.position.x=lane
		box(n,Vector3(0,.61,0),Vector3(1.86,.7,3.98),["b63630","417789","dbb474"].pick_random())
		box(n,Vector3(0,1.15,.18),Vector3(1.61,.62,2.1),"212c3a")
		for s in [-1,1]:
			box(n,Vector3(.65*s,.68,2),Vector3(.46,.19,.06),"ff3232")
			for z in [-1.25,1.25]:
				piece(n,Vector3(.91*s,.35,z),Vector3(.69,.24,.69),"181a22",4,Vector3(0,0,PI/2))
		traffic.append([n,dist,randf_range(7,13),false,false,999.0])
	for a in traffic.duplicate():
		a[1]+=a[2]*dt
		var n=a[0]
		n.position.z=origin_m-a[1]
		n.position.y=altitude(a[1])
		if a[1]<d-20:
			n.queue_free()
			traffic.erase(a)
		elif not a[3] and not a[4] and absf(a[1]-d)<4 and absf(n.position.x-p.x)<2 and p.y<1.6:
			a[3]=true
			v.z*=.68
			crash(n,8)
			fx("impact")
			note="TRAFFIC"
			timer=.8
		elif not a[3] and not a[4]:
			if absf(a[1]-d)<4 and -v.z>a[2]+5 and p.y<.5:
				a[5]=minf(a[5],absf(n.position.x-p.x)-2.)
			elif d-a[1]>=4:
				a[4]=true
				if a[5]>=0 and a[5]<.85:
					award_near_miss()

func band_energy(extension):
	return .5*extension*extension+.0009*pow(extension,4)


func clean_pass():
	clean+=1
	if clean%3==0:
		loot+=20
		refill_nitro(.4)
		timer=1.15
		note="NEAR MISS +12 CR   /   CLEAN +20 CR" if note.begins_with("NEAR MISS") else "CLEAN RUN   /   +20 CR   NITRO REFILL"
		fx("confirmation_001",1.65)


# Handling and feedback polish.
const PERFECT_MIN=.89
const PERFECT_MAX=.96
var perfect_launch=false
var launch_multiplier=1.0
var launch_marker:ColorRect
var nitro_label:Label
var run_credits:Label
var biome_label:Label
var speed_overlay:Node2D
var menu_tween:Tween
var coin_flights=[]
var coin_pulse=0.0
var crash_flash=0.0
var last_zone=-1
var zone_fade=0.0
var wind_audio=AudioStreamPlayer.new()
var tension_audio=AudioStreamPlayer.new()

func launch_power(extension):
	var rest=Vector2(2.92,.47).length()
	var travel=Vector2(rest,extension).length()-2.86
	var full=Vector2(rest,12.).length()-2.86
	var initial_stretch=rest-2.86
	return sqrt(clampf((band_energy(travel)-band_energy(initial_stretch))/(band_energy(full)-band_energy(initial_stretch)),0,1))

func perfect_power(power):
	return power>=PERFECT_MIN and power<=PERFECT_MAX

func steer_sensitivity():
	return float(profile.sensitivity)/100.0

func nitro_capacity():
	return 1.5+rank_effect(1)*.45

func refill_nitro(amount):
	fuel=minf(nitro_capacity(),fuel+amount)

func hazard_rows(k):
	if k==0:
		return [66,98,130,162,194,226,258,290]
	var count=10
	if lv[0]>=8:
		count=7
	# Reach maximum density gradually, never block all lanes.
	count+=mini(2,floori(k/3.))
	var result=[]
	for i in count:
		result.append(roundi((float(i)+.5)*300./count))
	return result

func reset_route():
	wipe(world)
	sections.clear()
	hazards.clear()
	pickups.clear()
	cursor=-1
	origin_m=0

func animate_menu():
	if mode in ["run","aim"] or not is_inside_tree():
		return
	if is_instance_valid(menu_tween):
		menu_tween.kill()
	ui.offset=Vector2(0,12)
	menu_tween=create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var colors=[]
	for item in ui.get_children():
		if item is CanvasItem:
			colors.append([item,item.modulate])
	menu_tween.set_parallel(true)
	menu_tween.tween_property(ui,"offset",Vector2.ZERO,.20)
	menu_tween.tween_method(func(alpha):
		for item in colors:
			if is_instance_valid(item[0]):
				var tint:Color=item[1]
				tint.a*=alpha
				item[0].modulate=tint,.82,1.,.16)

func draw_speed_effects():
	if not is_instance_valid(speed_overlay) or mode!="run":
		return
	var strength=smoothstep(32.,58.,-v.z)
	if flare>0:
		strength=maxf(.6,strength)
	if strength>.01:
		var tint=Color("80eaff") if flare>0 else Color("ffffff")
		for i in (12 if profile.quality==0 else 24):
			var a=i*2.39996
			var f=fposmod(i*.618+time*(1.4+strength),1.)
			var ray=Vector2(cos(a)*662,sin(a)*386)
			var from=Vector2(640,350)+ray*(.60+.56*f)
			var to=from+ray.normalized()*(24+strength*64)*(.55+f*.7)
			tint.a=strength*.36*sin(f*PI)
			speed_overlay.draw_line(from,to,tint,1.5 if i%3 else 2.5,true)
	if crash_flash>0:
		var tint=Color(1,.19,.09,crash_flash*.45)
		for i in 4:
			speed_overlay.draw_rect(Rect2(i*5,i*5,1280-i*10,720-i*10),tint,false,5.)

func init_polish_audio():
	# Two short seamless synthesized loops. No new external assets.
	var rng=RandomNumberGenerator.new()
	rng.seed=712
	for kind in 2:
		var samples=PackedByteArray()
		var count=11025
		samples.resize(count*2)
		var filtered=0.0
		for i in count:
			var t=float(i)/count
			filtered=lerpf(filtered,rng.randf_range(-1,1),.23)
			var envelope=smoothstep(0.,.04,t)*smoothstep(1.,.96,t)
			var sample=filtered*.55 if kind==0 else sin(TAU*48*t+sin(TAU*5*t)*.32)*.18+sin(TAU*73*t)*.08+filtered*.07
			samples.encode_s16(i*2,roundi(sample*envelope*30000))
		var stream=AudioStreamWAV.new()
		stream.format=AudioStreamWAV.FORMAT_16_BITS
		stream.mix_rate=22050
		stream.data=samples
		stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
		stream.loop_end=count
		var player=wind_audio if kind==0 else tension_audio
		add_child(player)
		player.stream=stream
		player.volume_db=-70
		player.play()

func award_near_miss():
	loot+=12
	close_calls+=1
	timer=1.1
	note="NEAR MISS   +12 CR"
	fx("confirmation_001",1.62)

func enhanced_launch_sound():
	var rng=RandomNumberGenerator.new()
	rng.seed=177
	var samples=PackedByteArray()
	var count=10584
	samples.resize(count*2)
	var filtered=0.0
	for i in count:
		var t=float(i)/22050.
		filtered=lerpf(filtered,rng.randf_range(-1,1),.35)
		var pluck=sin(TAU*(110.*t+7.*(1.-exp(-t*18.))))*exp(-t*12.)*.48
		var crack=filtered*exp(-t*36.)*.70
		var thump=sin(TAU*48.*t)*exp(-t*14.)*.28
		var rush=filtered*exp(-t*7.)*.15
		var gain=smoothstep(0.,.002,t)*smoothstep(.48,.43,t)
		samples.encode_s16(i*2,roundi(clampf((pluck+crack+thump+rush)*gain,-1,1)*30000))
	var steam=AudioStreamWAV.new()
	steam.format=AudioStreamWAV.FORMAT_16_BITS
	steam.mix_rate=22050
	steam.data=samples
	return steam
