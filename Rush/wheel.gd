extends Node2D

const CENTER=Vector2(184,551)
const LOCK=PI*.5
var owner_id=-1
var last=Vector2.ZERO
var horizontal=false
var logged=false

func _ready():
	position=CENTER

func _draw():
	var dark=Color("111b25")
	var metal=Color("bac6cc")
	var orange=Color("ff682e")
	draw_circle(Vector2.ZERO,143,Color(0.04,.08,.12,.38))
	for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
		var tip=dir*119
		draw_line(Vector2.ZERO,tip,dark,38,true)
		draw_line(Vector2.ZERO,tip,metal,22,true)
		draw_line(dir*53,dir*92,Color("3d5060"),9,true)
	draw_arc(Vector2.ZERO,118,0,TAU,112,dark,38,true)
	draw_arc(Vector2.ZERO,118,0,TAU,112,Color("364652"),25,true)
	draw_arc(Vector2.ZERO,136,0,TAU,112,metal,3,true)
	for angle in [0,PI]:
		draw_arc(Vector2.ZERO,118,angle-.43,angle+.43,32,dark,30,true)
		for i in range(-2,3):
			var n=Vector2.RIGHT.rotated(angle+i*.12)
			draw_line(n*108,n*128,Color("46535c"),3,true)
	draw_arc(Vector2.ZERO,118,-PI/2-.105,-PI/2+.105,12,orange,38,true)
	draw_circle(Vector2.ZERO,45,metal)
	draw_circle(Vector2.ZERO,41,dark)
	for x in [-12,0,12]:
		draw_line(Vector2(x-5,13),Vector2(x+5,-13),orange,7,true)

func capture(e):
	var id=0
	var down=false
	var up=false
	if e is InputEventScreenTouch or e is InputEventScreenDrag:
		id=e.index
		if e is InputEventScreenTouch:
			up=not e.pressed or e.canceled
			down=not up
	elif (e is InputEventMouseButton or e is InputEventMouseMotion) and e.device!=-1:
		id=-2
		if e is InputEventMouseButton:
			if e.button_index!=MOUSE_BUTTON_LEFT:
				return false
			down=e.pressed
			up=not down
	else:
		return false
	var offset=e.position-CENTER
	if down and owner_id==-1 and offset.length()<160:
		owner_id=id
		last=offset
		horizontal=offset.length()<50
		return true
	if owner_id!=id:
		return false
	if up:
		owner_id=-1
		return true
	# Track angular deltas across the seam. A grab on the hub uses horizontal drag.
	var delta_angle=0.
	if horizontal:
		delta_angle=(offset.x-last.x)*LOCK/110.
	elif offset.length()>36 and last.length()>36:
		delta_angle=last.angle_to(offset)
	last=offset
	rotation=clampf(rotation+delta_angle,-LOCK,LOCK)
	if absf(rotation)>.15 and not logged:
		print("SR_WHEEL_TURN")
		logged=true
	return true

func axis(dt):
	if owner_id==-1:
		rotation*=exp(-31.*dt)
		if absf(rotation)<.022:
			rotation=0.
	return signf(rotation)*maxf(0.,absf(rotation)-.018)/(LOCK-.018)
