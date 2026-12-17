extends SceneTree
func _initialize():
	call_deferred("test")

func touch(g,id,pos,pressed):
	var e=InputEventScreenTouch.new()
	e.position=pos
	e.index=id
	e.pressed=pressed
	g._input(e)

func drag(g,pos):
	var e=InputEventScreenDrag.new()
	e.position=pos
	e.index=1
	g._input(e)

func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.profile.wheel=0
	g.settings()
	g.change("wheel",2)
	var c=ConfigFile.new()
	assert(c.load("user://tour.cfg")==OK and c.get_value("game","tour").wheel==1)
	for side in [-1,1]:
		g.menu()
		g.start()
		g.pull=12
		for i in 115:
			g._physics_process(1./120)
		assert(g.touch_keys.size()==2)
		touch(g,1,Vector2(184,433),true)
		touch(g,2,Vector2(1140,580),true)
		var fuel=g.fuel
		drag(g,Vector2(184+side*80,471))
		for i in 12:
			g._physics_process(1./120)
		assert(g.steering*side>.4 and g.steering*side<.6 and g.fuel<fuel)
		drag(g,Vector2(184+side*118,551))
		for i in 20:
			g._physics_process(1./120)
		assert(g.steering*side>.98 and g.car.position.x*side>1.)
		touch(g,1,Vector2.ZERO,false)
		for i in 22:
			g._physics_process(1./120)
		assert(g.steering==0 and g.held("boost"))
		touch(g,1,Vector2(184,551),true)
		drag(g,Vector2(260,551))
		assert(g.dial.rotation>.8)
		g.toggle_pause()
		g.resume_run()
		assert(g.dial.rotation==0 and g.dial.owner_id==-1)
	g.menu()
	g.settings()
	g.change("wheel",2)
	print("WHEEL_PASS")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
