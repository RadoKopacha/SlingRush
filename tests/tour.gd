extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.garage()
	g.change("paint",8)
	g.change("rim",5)
	g.journal()
	g.settings()
	for key in ["feel","quality","buzz"]:
		g.change(key,2 if key=="buzz" else 3)
	g.menu()
	g.start()
	g.pull=12
	for i in 200:
		g._physics_process(1./120)
	g.crash(g.car,6)
	assert(g.damage>0 and g.sparks.size()>2)
	for d in [150,250,650,750,850,950,1050,1250,3999,4001,4900]:
		g.car.position=Vector3(0,g.altitude(d),g.origin_m-d)
		g.v=Vector3(0,0,-45)
		g._physics_process(1./120)
		assert(g.sections.size()<=6 and g.traffic.size()>0)
		assert(absf(g.car.position.y-g.altitude(g.origin_m-g.car.position.z))<.05)
		await process_frame
	g.finish(4900)
	assert(g.profile.miles>=9)
	g.menu()
	assert(g.damage==0 and g.trail.get_child_count()==0)
	print("TOUR_PASS")
	g.queue_free()
	await process_frame
	await create_timer(.5).timeout
	quit()
