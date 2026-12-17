extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	assert(g.effects.size()==6 and g.motor.stream.get_length()>.45)
	for e in g.effects.values():
		assert(e.stream.get_length()>0)
	g.settings()
	g.switch_audio()
	assert(AudioServer.is_bus_mute(0)==(not g.sound_on))
	g.switch_audio()
	g.menu()
	for tier in 16:
		g.lv=[0,0,0,0,0]
		for i in tier*5:
			g.lv[i%5]+=1
		g.build()
		assert(g.tier==tier and g.wheels.size()==4)
		await process_frame
	for i in 10:
		var obj=Node3D.new()
		g.add_child(obj)
		g.obstacle(obj,i)
		assert(obj.get_child_count()>0)
		obj.queue_free()
	g.start()
	g.pull=12
	for i in 220:
		g._physics_process(1.0/120)
	assert(g.peak>60)
	print("GARAGE_PASS")
	g.queue_free()
	await process_frame
	await create_timer(.4).timeout
	quit()
