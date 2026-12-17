extends SceneTree
func _initialize():
	call_deferred("test")
func test():
	var g=load("res://Main.tscn").instantiate()
	root.add_child(g)
	g.set_physics_process(false)
	g.profile.day="yesterday"
	g.journal()
	assert(g.profile.tasks==[0,0,0])
	g.profile.wins=[0,1,2,3,4]
	g.profile.career=3
	g.profile.miles=2
	g.chain=40
	assert(g.rewards(600)==100)
	assert(g.rewards(600)==0)
	assert(g.rewards(600)==50)
	assert(g.rewards(600)==0)
	g.journal()
	g.cash=100
	g.lv=[0,0,0,0,0]
	g.wallet()
	g.buy(0)
	assert(g.mode=="wallet" and g.cash==50 and g.lv[0]==1)
	g.buy(0)
	assert(g.cash==50)
	g.loot=17
	g.finish(20)
	assert(g.profile.receipt[3]==g.cash-50)
	g.wallet()
	print("WALLET_PASS")
	g.queue_free()
	await create_timer(.5).timeout
	quit()
