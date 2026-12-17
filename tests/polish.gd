extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	assert(g.wind_audio.stream.get_length()>.45 and g.tension_audio.stream.get_length()>.45)
	g.settings()
	var slider:HSlider
	for n in g.ui.get_children():
		if n is HSlider:
			slider=n
	assert(is_instance_valid(slider))
	slider.value=135
	assert(g.profile.sensitivity==135 and absf(g.steer_sensitivity()-1.35)<.01)
	slider.value=100
	assert(g.hazard_rows(12).size()>g.hazard_rows(1).size())
	assert(g.perfect_power(.92) and not g.perfect_power(.99))
	assert(g.launch_power(12.)>.99)
	g.start()
	for i in 120:
		var extension=2.+i*.09
		if g.perfect_power(g.launch_power(extension)):
			g.pull=extension
			break
	assert(g.pull>0)
	g._physics_process(1./120)
	assert(g.mode=="run" and g.perfect_launch and g.launch_multiplier>1.2)
	assert(g.note.begins_with("PERFECT"))
	for i in 100:
		g._physics_process(1./120)
	assert(g.peak>60.)
	g.fuel=g.nitro_capacity()*.9
	g.refill_nitro(100.0)
	assert(is_equal_approx(g.fuel,g.nitro_capacity()))
	# Freeze the natural obstacle/pickup lists for controlled near-miss tests.
	g.hazards.clear()
	g.pickups.clear()
	var h=Node3D.new()
	g.world.add_child(h)
	g.car.position=Vector3(0,0,-34)
	h.position=Vector3(2.2,0,-36)
	g.hazards.append([h,0,h.position.x,false,false,999.0])
	g.v=Vector3(0,0,-30)
	var before=g.loot
	for i in 40:
		g._physics_process(1./120)
	assert(g.close_calls==1 and g.loot==before+12)
	for i in 30:
		g._physics_process(1./120)
	assert(g.close_calls==1)
	# A collision awards no near-miss bonus.
	h=Node3D.new()
	g.world.add_child(h)
	h.position=Vector3(0,0,g.car.position.z-4)
	g.hazards.append([h,0,0.,false,false,999.0])
	g.v=Vector3(0,0,-34)
	for i in 42:
		g._physics_process(1./120)
	assert(g.close_calls==1 and g.damage>0)
	assert(g.sparks.size()>0)
	# Animated pickup increments once and visibly follows the car.
	var coin=Node3D.new()
	g.world.add_child(coin)
	coin.position=g.car.position+Vector3(0,.95,-.3)
	g.pickups.append([coin,false])
	var prior=g.chain
	var p=g.car.position
	g.route_tick(p,roundi(-p.z))
	assert(g.chain==prior+1 and not coin.visible and g.coin_flights.size()==1)
	g.route_tick(p,roundi(-p.z))
	assert(g.chain==prior+1)
	for i in 40:
		g.effects_tick(1./120,p)
	assert(g.coin_flights.is_empty())
	g.menu()
	assert(g.damage==0 and g.coin_flights.is_empty())
	g.start()
	assert(g.fuel==g.nitro_capacity() and g.close_calls==0)
	assert(g.pickups.size()>0 and g.pickups.all(func(a): return not a[1] and a[0].visible))
	print("POLISH_PASS")
	g.queue_free()
	await process_frame
	await create_timer(.2).timeout
	quit()
