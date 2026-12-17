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
	for child in n.get_children():
		n.remove_child(child)
		child.queue_free()

func _ready():
	var cfg=ConfigFile.new()
	if cfg.load("user://tour.cfg")==OK:
		sound_on=cfg.get_value("game","audio",true)
		cash=cfg.get_value("game","cash",100)
		best=cfg.get_value("game","best",0)
		lv=cfg.get_value("game","levels",lv)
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
	add_child(launcher)
	for s in [-1,1]:
		box(launcher,Vector3(s*4,1.3,0),Vector3(.4,2.6,.4),"593843")
		box(launcher,Vector3(s*4,2.45,0),Vector3(.6,.4,.6),"ffad17")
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
	var c=PAINT[tier]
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
		box(body,Vector3(s*.94,.98,-.53),Vector3(.28,.11,.17),c)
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
				box(wheel,Vector3(s*.205,0,0),Vector3(.024,.043,radius*1.39),"cbd5db").rotation.x=i*PI/5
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
	return Vector2(edge-1,smoothstep(-85.0,85.0,d-edge*300.0))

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
	var start_m=id*100 if id>0 else -50
	var end_m=(id+1)*100
	var k=floori(id/3.0)
	var base=k*300
	var strip=SurfaceTool.new()
	strip.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for m in range(start_m,end_m+1,5):
		strip.set_color(shade(SOIL,blend(m)))
		strip.set_normal(Vector3.UP)
		for x in [400,-400]:
			strip.add_vertex(Vector3(x,-.07,origin_m-m))
	var floor_mesh=box(section,Vector3.ZERO,null,"ffffff",strip.commit())
	floor_mesh.material_override.vertex_color_use_as_albedo=true
	floor_mesh.material_override.cull_mode=BaseMaterial3D.CULL_DISABLED
	box(section,Vector3(0,-.1,origin_m-(start_m+end_m)*.5),Vector3(16,.2,end_m-start_m),"384256")
	var decor=RandomNumberGenerator.new()
	decor.seed=452+id
	for m in range(start_m,end_m,10):
		var i=int(m/10.0)
		var z=origin_m-m-5
		var mix=blend(-z)
		for s in [-1,1]:
			prop(Vector3(s*7.7,.01,z),Vector3(.3,.02,10),"fff8cd" if i%2 else "fa573b")
			prop(Vector3(s*2.6,.01,z),Vector3(.12,.02,4),"eee5cd")
			var ratio=fposmod(i*.618+s*.25,1.0)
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
	for i in 10:
		var x=[0,-4,3,0,4,-3][rng.randi_range(0,5)]
		var distance=base+25+i*29+rng.randi_range(-4,4)
		var kind=rng.randi_range(0,9)
		if distance<start_m or distance>=end_m:
			continue
		var n=Node3D.new()
		sections[id].add_child(n)
		n.position=Vector3(x,0,origin_m-distance)
		hazards.append([n,kind,x,false,false])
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
	b.pressed.connect(action)

func menu(shop=false):
	reset_touch()
	launcher.hide()
	world.show()
	
	env.fog_enabled=true
	for jet in jets:
		jet.hide()
	mode="shop" if shop else "home"
	wipe(ui)
	origin_m=0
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
	cam.h_offset=0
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
		b.pressed.connect(action)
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

func draw_lobby(shop):
	bubble(26,24,235,65,OUT)
	pop("%d CR"%cash,26,38,235,26,SUN)
	bubble(920,24,176,65,OUT)
	pop("BEST   %d m"%best,920,42,176,19)
	bubble(1106,24,151,65,Color("3c5460"),settings)
	pop("SETTINGS",1106,42,151,19)
	bubble(407,18,466,103,OUT)
	pop(("NEW   " if evolved else "")+NAMES[tier].to_upper(),407,25,466,32)
	pop("FINAL EVOLUTION" if tier==15 else "%d MORE TO UNLOCK %s"%[5-total()%5,NAMES[tier+1].to_upper()],407,70,466,14,SUN)
	for j in 5:
		bubble(453+j*76,102,70,5,ACCENT if tier==15 or j<total()%5 else BLUE,Callable(),2)
	for i in 5:
		var x=24+i*175
		bubble(x,521,164,168,Color("22292e"),buy.bind(i))
		var stripe=Color(["ff7951","efc269","72bcd6","9fba92","df8c76"][i])
		bubble(x+14,523,136,5,stripe,Callable(),2)
		pop(PARTS[i].to_upper(),x,535,164,20)
		pop(HINT[i],x,568,164,14,PAPER)
		pop("LV %d / 15"%lv[i],x,594,164,13,stripe)
		price_tag(i,x+9,620,146)
	bubble(908,521,348,168,ACCENT,start)
	pop("DRIVE",908,560,348,43)
	pop("HOLD TO LAUNCH",908,628,348,14)

func price_tag(i,x,y,w):
	var cost=price(i)
	bubble(x,y,w,56,PAPER if cash>=cost and lv[i]<15 else BLUE,Callable(),8)
	pop("MAX" if lv[i]==15 else "%d CR"%cost,x,y+13,w,21,OUT if cash>=cost and lv[i]<15 else PAPER)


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
		menu(mode=="shop")


func rank_effect(index):
	return lv[[0,2,4,1,2,3,3,4,1,1,1,2,0,0,3][index]]/3.0

func start():
	close_calls=0
	slick=0
	launcher.show()
	
	world.show()
	env.fog_enabled=true
	evolved=false
	run_seed=randi()
	for a in hazards:
		a[0].queue_free()
	hazards.clear()
	for id in sections:
		spawn_hazards(id)
	loot=0
	chain=0
	peak=0
	flare=0
	for item in pickups:
		item[0].show()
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
	fuel=1.5+rank_effect(1)*.45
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
	"left":Rect2(24,510,190,172),
	"right":Rect2(226,510,190,172),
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
			if zones[action].has_point(e.position):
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
	reset_touch()
	wipe(ui)
	if mode=="aim":
		bubble(404,596,472,94,OUT)
		status=pop("POWER    0%",404,605,472,28)
		panel(432,658,416,10)
		ui.get_child(-1).color=BLUE
		panel(432,658,0,10)
		meter=ui.get_child(-1)
		meter.color=ACCENT
	else:
		bubble(1008,24,248,134,OUT)
		hud=pop("",1008,34,248,36)
		status=pop("",1008,87,248,23,SUN)
		panel(1032,133,200,6)
		ui.get_child(-1).color=BLUE
		panel(1032,133,200,6)
		meter=ui.get_child(-1)
		meter.color=ACCENT


	if mode=="aim":
		bubble(28,26,155,83,OUT,menu)
		pop("HOME",28,49,155,24)
	else:
		bubble(28,26,155,83,OUT,toggle_pause)
		pop("PAUSE",28,49,155,24)
		for action in zones:
			var r=zones[action]
			var key=bubble(r.position.x,r.position.y,r.size.x,r.size.y,ACCENT if action=="boost" else OUT)
			key.modulate=Color(1,1,1,.69)
			touch_keys[action]=key
			pop({"left":"<","right":">","brake":"BRAKE","boost":"BOOST"}[action],r.position.x,560 if r.position.x<500 else 574,r.size.x,52 if r.position.x<500 else 27)

	if mode=="run":
		feedback=pop("",338,45,604,24,SUN)

func resume_run():
	mode="run"
	display()

func _input(e):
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
	cash+=reward
	best=maxi(best,d)
	save()
	wipe(ui)
	bubble(370,56,540,600,OUT)
	pop("NEW RECORD!" if record else "RUN COMPLETE",370,81,540,40,SUN)
	pop("%d m"%d,370,145,540,53)
	pop("%d km/h    /    %d coins    /    %d close passes"%[peak,chain,close_calls],370,231,540,20)
	
	pop("+%d CR"%reward,370,276,540,39,SUN)
	big_action("PLAY AGAIN",359,GREEN,start)
	big_action("UPGRADES",455,BLUE,menu)
	big_action("QUIT",551,BERRY,get_tree().quit)

func big_action(txt,y,tint,action):
	bubble(422,y,436,76,tint,action)
	pop(txt,422,y+15,436,30)

func _physics_process(dt):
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
	var axis=float(held("right") or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT))-float(held("left") or Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	steering=move_toward(steering,axis,dt*(19.0 if axis*steering<=0 else 9.0)*(1+.08*rank_effect(6)))
	if mode=="aim":
		if held("pull") or Input.is_key_pressed(KEY_SPACE) or (not OS.has_feature("android") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)):
			pull=minf(12,pull+dt*9.5*(1+rank_effect(13)*.1)/(1+.075*pull))
		elif pull>=1.6:
			mode="run"
			fx("launch")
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
		var anchor=Vector3(side*4,2.45,0)
		var hook=p+Vector3(side*1.08,.65,.0)
		var delta=anchor-hook
		var b=bands[i]
		b.visible=attached or mode=="aim"
		if b.visible:
			b.position=(anchor+hook)*.5
			b.look_at(anchor)
			var stretch=maxf(0,delta.length()-3.43)
			var width=1.0/sqrt(1+stretch*.29)
			b.scale=Vector3(width,width,delta.length())
			var rate=-v.dot(delta.normalized())
			var k=11150+rank_effect(0)*2380
			if stretch>0:
				force+=delta.normalized()*maxf(0,k*stretch*(1+.004*stretch*stretch)+210*rate)
	if mode=="aim":
		var power=clampf(pull/12.0,0,1)
		meter.size.x=416*power
		status.text="POWER    %d%%"%floori(power*100)
	var speed=maxf(0,-v.z)
	var angle=steering*minf(.58,8.7/(speed+4))
	for wheel in wheels:
		wheel.get_parent().rotation.y=-angle if wheel.get_parent().position.z<0 else 0
	if mode=="run":
		var mass=1060.0-mini(4,tier)*35-maxi(0,tier-4)*6-rank_effect(12)*22
		var acc=force/mass+Vector3.DOWN*9.81-v*v.length()*.00072
		var grounded=p.y<=.001
		var lateral=0.0
		if not attached and grounded:
			var grip=58.0 if axis==0 else (45.0 if axis*v.x<0 else 29.0)
			var response=23.0 if axis==0 else 14.0
			lateral=clampf(((0.0 if axis==0 else speed*tan(angle))-v.x)*response,-grip*(1+.06*rank_effect(5)),grip*(1+.06*rank_effect(5)))
			acc.x+=lateral*(.36 if slick>0 else 1.0)
			acc.z+=2.35-rank_effect(2)*.26+absf(lateral)*.024
			if held("brake") or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
				acc.z+=8
		if not attached and not grounded:
			acc.x+=steering*(12.0+rank_effect(14)*2.0)-v.x*2.6
		if not attached and fuel>0 and (held("boost") or Input.is_key_pressed(KEY_W)):
			acc.z-=10.7+rank_effect(4)*1.2
			fuel=maxf(0,fuel-dt)
			flare=.09
		flare-=dt
		for jet in jets:
			jet.visible=flare>0
			jet.scale.z=(1+rank_effect(1)*.16)*(.96+.19*sin(time*51))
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
			v.x*= -.25
			v.z*=.96
			p.x=clampf(p.x,-6.7,6.7)
		for wheel in wheels:
			wheel.rotate_x(v.z*dt/radius)
		car.rotation.y=lerp_angle(car.rotation.y,atan2(-v.x,maxf(7,-v.z)),dt*12)
		body.rotation.z=lerpf(body.rotation.z,clampf(lateral*.0045,-.075,.075),dt*8)
		body.rotation.x=lerpf(body.rotation.x,clampf(v.y*.025-acc.z*.003,-.15,.16),dt*8)

	if p.z< -4000:
		origin_m+=3000
		p.z+=3000
		for chunk in sections.values():
			chunk.position.z+=3000
	var d=maxi(0,int(origin_m-p.z))
	stream(maxf(0,origin_m-p.z))
	for a in hazards:
		var obj=a[0]
		if a[1]==2:
			obj.position.x=a[2]+sin(time*1.6+a[2])*2
			obj.rotation.z=.24*sin(time*4)
		var kind=a[1]
		if kind==5:
			obj.position.y=.81
			obj.position.x=a[2]+2.25*sin(time*1.35+a[2])
			obj.rotation.z=-obj.position.x/.82
		var gap=obj.global_position.z-p.z
		var reach=3.82 if kind==8 else 2.35
		var width=[1.9,3.5,1.42,2.05,1.95,1.82,2.12,2.32,2.11,2.4][kind]
		var clearance=absf(obj.position.x-p.x)-width
		if not a[3] and not a[4] and gap>reach and gap<reach+2:
			a[4]=true
			if kind!=2 and clearance>=0 and clearance<.68 and speed>=25 and p.y<.5:
				loot+=12
				close_calls+=1
				timer=.85
				note="CLOSE PASS   +12 CR"
				fx("click_001",1.7)
		if a[3] or absf(gap)>reach:
			continue
		if clearance<0 and p.y<1.6:
			a[3]=true
			timer=.95
			note=["ROCK","FALLEN TREE","EMERGENCY BRAKE","BARRIER","DRUMS","LOOSE TIRE","CARGO","OIL   /   LOW GRIP","VAN","CONES"][kind]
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
	car.position=p
	cam.fov=lerpf(cam.fov,63+minf(13,speed*.26)+(4 if flare>0 else 0)+pull*.42,dt*4)
	cam.position=Vector3(p.x*.82-v.x*.075,3.45+p.y*.87,p.z+7.6+speed*.023)
	cam.look_at(p+Vector3(v.x*.14,.38,-5))
	if mode=="run":
		hud.text="%d km/h"%roundi(maxf(0,-v.z)*3.6)
		status.text="%d m"%d
		meter.size.x=200*clampf(fuel/(1.5+rank_effect(1)*.45),0,1)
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
		if not n.visible or gap>4 or gap< -85:
			continue
		n.rotation.y=time*2.8+n.position.z*.15
		n.position.y=1+.14*sin(time*4+n.position.z)
		if absf(n.position.x-p.x)>1.4+1.2:
			continue
		if absf(gap)<1 and p.y<1.6:
			n.hide()
			chain+=1
			fx("confirmation_001",1.32+.12*(chain%3))
			loot+=3+roundi(rank_effect(9)*2)
			if chain%3==0:
				loot+=roundi(rank_effect(10)*6)
				fuel+=.25+rank_effect(11)*.05
				timer=.75
				note="COIN STREAK    +%.2f s BOOST"%(.25+rank_effect(11)*.05)








var sound_on=true
var motor=AudioStreamPlayer.new()
var effects={}
var slick=0.0
var feedback:Label
var close_calls=0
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

func fx(key,rate=1.0):
	if sound_on:
		effects[key].pitch_scale=rate
		effects[key].play()

func settings():
	mode="settings"
	wipe(ui)
	bubble(370,114,540,484,OUT)
	pop("SETTINGS",370,148,540,36)
	big_action("SOUND     "+("ON" if sound_on else "OFF"),232,ACCENT if sound_on else BLUE,switch_audio)
	big_action("BACK",342,BLUE,menu)
	big_action("QUIT",452,BERRY,get_tree().quit)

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
	motor.pitch_scale=.73+speed*1.45
	var boosting=moving and flare>0
	if boosting and not was_boosting:
		fx("boost")
	was_boosting=boosting
	if moving and is_instance_valid(feedback):
		feedback.text=note if timer>0 else ""
		feedback.modulate.a=clampf(timer*4,0,1)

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
