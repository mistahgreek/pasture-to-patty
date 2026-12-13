extends Node3D

var sim = preload("res://sim.gd").new()
var clock = preload("res://clock.gd").new()
var saves = preload("res://save.gd").new()
var camera = preload("res://view.gd").new()
var ui = preload("res://ui/panels.gd").new()
var audio = preload("res://audio/sound.gd").new()
var world = preload("res://world/world.gd").new()
var message_time := 0.0
var cash_cooldown := 0.0
var dirty := false
var testing := false

func _ready():
	testing = "--smoke" in OS.get_cmdline_user_args()
	sim.start()
	ui.sim = sim
	ui.clock = clock
	add_child(camera)
	add_child(world)
	add_child(audio)
	add_child(ui)
	if not testing:
		settings(false)
	audio.levels(ui.music/100.0,ui.effects/100.0)
	ui.command.connect(handle)
	sim.notice.connect(event)
	sim.midnight.connect(night)
	sim.sale.connect(register)
	location(0)
	ui.redraw()
	if testing:
		smoke.call_deferred()

func settings(write: bool):
	if testing:
		return
	var cfg := ConfigFile.new()
	if write:
		cfg.set_value("game","greek",ui.lang.greek)
		cfg.set_value("game","music",ui.music)
		cfg.set_value("game","effects",ui.effects)
		cfg.save("user://options.cfg")
	elif cfg.load("user://options.cfg")==OK:
		ui.lang.greek = cfg.get_value("game","greek",false)
		ui.music = cfg.get_value("game","music",40)
		ui.effects = cfg.get_value("game","effects",65)

func location(i: int):
	ui.place = i
	ui.tool = ""
	ui.page = ""
	camera.focus = Vector3.ZERO
	camera.position_view()
	world.rebuild(i,sim.s)
	audio.location(i)

func announce(en: String,el: String):
	ui.message = ui.t(en,el)
	message_time = 6.0
	if is_instance_valid(ui.toast):
		ui.toast.text = ui.message
		if not ui.menu:
			ui.toast.show()
			ui.hint.hide()

func event(code: String):
	match code:
		"truck": announce("Chilled beef delivered.","Παραδόθηκε το βοδινό.")
		"ready": announce("The herd has reached 500 kg.","Το κοπάδι έφτασε τα 500 kg.")
		"harvest": announce("A field is ready to harvest.","Ένας αγρός είναι έτοιμος για συγκομιδή.")
		"month": announce("Month closed. Review your books.","Έκλεισε ο μήνας. Δες τα βιβλία σου.")
		"low": announce("Low cash reserve!","Χαμηλά διαθέσιμα!")
	dirty = true
	audio.play("goal" if code=="won" else "alert")

func night():
	dirty = true
	if not testing and not saves.write(sim.s):
		announce("Autosave failed.","Αποτυχία αυτόματης αποθήκευσης.")

func register():
	if ui.place==0 and cash_cooldown<=0 and clock.speed<=2:
		audio.play("cash")
		cash_cooldown = 3.2

func _process(delta: float):
	cash_cooldown -= delta
	if message_time>0:
		message_time -= delta
		if message_time<=0:
			ui.message = ""
			ui.toast.text = ""
			if not ui.menu:
				ui.toast.hide()
				ui.hint.show()
	if not ui.menu and clock.advance(delta,sim)>0:
		if dirty:
			dirty = false
			ui.redraw(true)
		else:
			ui.refresh()
	camera.lighting(sim.s.hour,sim.s.rain)
	world.sync(sim.s,delta if ui.menu or clock.speed>0 else 0.0)
	if ui.place==0:
		var tile = camera.cell_at(get_viewport().get_mouse_position())
		var kind = ui.tool if not ui.menu and not get_viewport().gui_get_hovered_control() else ""
		world.preview(tile,kind,ui.rot,sim.valid(tile,kind))

func _unhandled_input(input):
	if input is InputEventKey and input.pressed and not input.echo:
		if input.keycode==KEY_ESCAPE:
			if ui.menu and ui.page!="":
				handle("menu")
			elif ui.menu:
				if ui.started:
					handle("resume")
			else:
				handle("menu" if ui.page=="" else "back")
			return
		if ui.menu:
			return
		match input.keycode:
			KEY_SPACE: handle("speed0" if clock.speed else "speed1")
			KEY_1,KEY_2,KEY_3,KEY_4: handle("place%d"%(input.keycode-KEY_1))
			KEY_R: handle("rotate")
			KEY_F5: handle("save")
			KEY_HOME:
				camera.yaw = 0.55
				camera.pitch = 0.65
				camera.focus = Vector3.ZERO
				camera.size = 18
				camera.position_view()
	if ui.menu or sim.s.lost or sim.pause_requested:
		return
	camera.motion(input)
	if input is InputEventMouseButton and input.pressed and input.button_index==MOUSE_BUTTON_LEFT:
		var tile = camera.cell_at(input.position)
		if not Rect2i(0,0,10,8).has_point(tile):
			return
		if ui.place==0 and ui.tool!="":
			if sim.build(tile,ui.tool,ui.rot):
				world.rebuild(0,sim.s)
				audio.play("build")
				ui.redraw(true)
			else:
				reject()
		elif ui.place==1:
			handle("field%d"%(int(tile.x>=5)+2*int(tile.y>=4)))

func reject():
	audio.play("error")
	announce("Not available. Check cash, space and requirements.","Δεν είναι διαθέσιμο. Έλεγξε τα χρήματα, τον χώρο και τις προϋποθέσεις.")

func handle(key: String):
	if not ui.menu and (sim.s.lost or sim.pause_requested) and not key in ["menu","endless","language"]:
		return
	audio.play("click")
	var keep := true
	var ok := true
	match key:
		"credits": ui.page = "credits"
		"quit":
			get_tree().quit()
			return
		"menu","resume":
			ui.menu = key=="menu"
			ui.page = ""
			ui.tool = ""
		"new":
			if ui.started:
				ui.page = "confirm"
			else:
				begin(true)
		"start": begin(true)
		"load","manual":
			var state = saves.load_latest(key=="manual")
			if state.is_empty():
				announce("No valid save found.","Δεν βρέθηκε αποθήκευση.")
			else:
				sim.restore(state)
				begin(false)
		"save":
			if not sim.s.lost and saves.write(sim.s,true):
				announce("Game saved.","Το παιχνίδι αποθηκεύτηκε.")
			else:
				reject()
		"language":
			ui.lang.greek = not ui.lang.greek
			ui.message = ""
			settings(true)
		"music+","music-","effects+","effects-":
			var change := 5 if key.ends_with("+") else -5
			if key.begins_with("music"):
				ui.music = clampi(ui.music+change,0,100)
			else:
				ui.effects = clampi(ui.effects+change,0,100)
			audio.levels(ui.music/100.0,ui.effects/100.0)
			settings(true)
		"books","build","back":
			ui.page = "" if key=="back" or key==ui.page else key
			ui.tool = "grill" if ui.page=="build" else ""
			ui.report_index = -1
			keep = false
		"older","newer":
			ui.report_index = clampi(ui.report_index+(1 if key=="older" else -1),-1,sim.s.history.size()-1)
		"rotate": ui.rot = (ui.rot+1)%4
		"skip": sim.s.guide = 5
		"endless": sim.pause_requested = false
		_:
			if key.begins_with("place"):
				location(key.right(1).to_int())
				keep = false
			elif key.begins_with("speed"):
				clock.change(key.right(1).to_int())
			elif key.begins_with("field"):
				ui.field = key.right(1).to_int()
			elif key.begins_with("tool"):
				ui.tool = key.trim_prefix("tool")
			elif key.begins_with("shop"):
				sim.s.branch = key.right(1).to_int()
				location(0)
			else:
				ok = sim.action(key,ui.field)
				if not ok:
					reject()
				elif key in ["expand","pens","calf","process","maize","potato","harvest"]:
					world.rebuild(ui.place,sim.s)
					audio.play("build")
	if ok:
		var steps := [["price-","price+"],["shift"],["maize","potato"],["ration"],["books"]]
		if sim.s.guide<steps.size() and key in steps[sim.s.guide]:
			sim.s.guide += 1
			audio.play("goal")
	ui.redraw(keep)

func begin(fresh: bool):
	if fresh:
		sim.start(randi())
	ui.started = true
	ui.menu = false
	ui.message = ""
	ui.field = 0
	clock.change(1 if fresh else 0)
	location(0)

# Replays the same commands as the UI without touching player saves or options.
func smoke():
	var graphics := DisplayServer.get_name() != "headless"
	if graphics:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("user://title.png")
	handle("credits")
	await get_tree().process_frame
	handle("menu")
	await get_tree().process_frame
	await get_tree().process_frame
	for node in ui.root.find_children("*","Button",true,false):
		if node.text=="New business":
			click_at(node.get_global_rect().get_center())
			break
	if not ui.started:
		printerr("Title button did not start game")
		get_tree().quit(1)
		return
	handle("price+")
	handle("shift")
	handle("place1")
	handle("maize")
	handle("place2")
	handle("ration")
	handle("books")
	handle("back")
	handle("speed0")
	sim.rng.seed = 718
	for step in 20:
		sim.tick()
	for lang in 2:
		for i in 4:
			handle("place%d"%i)
			for frame in 12:
				await get_tree().process_frame
			if graphics:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("user://scene%d-%d.png"%[lang,i])
				var start := Time.get_ticks_usec()
				for frame in 60:
					await get_tree().process_frame
				print("SCENE ",lang,"/",i," FPS ",roundi(60000000.0/(Time.get_ticks_usec()-start))," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
		handle("language")
	handle("place0")
	handle("build")
	handle("tooltill")
	handle("rotate")
	await get_tree().process_frame
	await get_tree().process_frame
	var target = camera.unproject_position(Vector3(1.5,0,-0.5))
	click_at(target)
	var passed: bool = sim.s.guide==5 and sim.find_tile(Vector2i(6,3))!=-1
	handle("back")
	handle("term")
	handle("contract")
	handle("cold")
	passed = passed and sim.s.contract==90 and sim.s.cold
	for i in 144*31:
		sim.tick()
	handle("books")
	handle("older")
	await get_tree().process_frame
	passed = passed and ui.report_index==0 and sim.s.history.size()==1
	for player in audio.get_children():
		player.stop()
	for frame in 10:
		await get_tree().process_frame
	print("SMOKE ", "PASS" if passed else "FAIL")
	get_tree().quit(0 if passed else 1)

func click_at(point: Vector2):
	var click := InputEventMouseButton.new()
	click.position = point
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	get_viewport().push_input(click,true)
	click.pressed = false
	get_viewport().push_input(click,true)
