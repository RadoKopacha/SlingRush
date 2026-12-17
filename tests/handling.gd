extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.profile.sensitivity=100
	g.profile.wheel=0
	g.lv=[0,0,0,0,0]
	g.build()
	var last=0.
	for pull in [1.6,3.,6.,9.,12.]:
		g.start()
		g.pull=pull
		for i in 300:
			g._physics_process(1./120)
			if g.car.position.z<=0:
				break
		print("RELEASE ",pull," ",-g.v.z," height ",g.car.position.y)
		assert(g.car.position.z<=0 and -g.v.z>last)
		last=-g.v.z
	for side in [-1,1]:
		g.start()
		g.hazards.clear()
		g.pull=12.
		for i in 120:
			g._physics_process(1./120)
		g.fingers[0]="left" if side<0 else "right"
		var count=0
		while side*g.car.position.x<4 and count<120:
			g._physics_process(1./120)
			count+=1
		print("LANE ",side," ",count/120.)
		assert(count<53)
		g.fingers.clear()
		for i in 30:
			g._physics_process(1./120)
		assert(absf(g.v.x)<.1)
		g.fingers[0]="right" if side<0 else "left"
		for i in 25:
			g._physics_process(1./120)
		assert(g.v.x*side< -10.)
		g.fingers[0]="left" if side<0 else "right"
		for i in 18:
			g._physics_process(1./120)
		print("REVERSE ",side," ",g.v.x)
		assert(g.v.x*side>0.)
		g.menu()
	g.generate_section(4)
	g.generate_section(5)
	for level in [0,15]:
		g.lv[0]=level
		for seed_id in 50:
			g.run_seed=seed_id
			g.hazards.clear()
			var prev=0
			for id in 6:
				g.spawn_hazards(id)
			assert(g.hazards.size()==(18 if level==0 else 15))
			for h in g.hazards:
				var dist=-h[0].position.z
				assert(dist-prev>=(21 if prev>=288 and prev<=292 else 26) and dist>=63)
				prev=dist
				h[0].queue_free()
			g.hazards.clear()
			await process_frame
	g.clean=0
	var credits=g.loot
	g.fuel=0.
	var boost=g.fuel
	for j in 3:
		g.clean_pass()
	assert(g.loot==credits+20 and is_equal_approx(g.fuel,boost+.4))
	g.crash(g.car,7)
	assert(g.clean==0)
	print("HANDLING_PASS")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
