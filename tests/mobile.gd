extends SceneTree
func _initialize():
	call_deferred("test")

func touch(g,i,x,y,down):
	var e=InputEventScreenTouch.new()
	e.index=i
	e.position=Vector2(x,y)
	e.pressed=down
	g._input(e)

func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	for trial in 3:
		g.start()
		g.pickups.clear()
		touch(g,0,640,420,true)
		for j in 240:
			g._physics_process(1.0/120)
		assert(g.pull==12)
		touch(g,0,640,420,false)
		for j in 135:
			g._physics_process(1.0/120)
		assert(g.mode=="run" and g.v.z<0)
		touch(g,1,100,590,true)
		touch(g,2,1140,590,true)
		var prev=g.fuel
		for j in 24:
			g._physics_process(1.0/120)
		print(g.fingers,g.v,g.fuel,g.steering)
		assert(g.steering<0 and g.fuel<prev)
		var slide=InputEventScreenDrag.new()
		slide.index=1
		slide.position=Vector2(300,600)
		g._input(slide)
		print(g.fingers, g.mode, slide.position)
		assert(g.held("right") and not g.held("left") and g.held("boost"))
		touch(g,2,1140,590,false)
		touch(g,3,945,603,true)
		assert(g.held("brake") and not g.held("boost"))
		g.toggle_pause()
		assert(g.fingers.is_empty() and g.mode=="paused")
		g.resume_run()
		g.menu()
		await process_frame
	print("MOBILE_PASS")
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	quit()



