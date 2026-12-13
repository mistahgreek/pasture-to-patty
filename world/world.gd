extends Node3D
## Visual projection of the simulation. Motion uses its own real-time clock;
## neither placement nor animation consumes the simulation's random stream.

const Island := preload("res://world/island.gd")
const Mini := preload("res://world/miniatures.gd")
const KINDS := ["grill", "prep", "till", "table"]
const GRID := Rect2i(0,0,10,8)
const SOUTH := Vector3.BACK
const UP := Vector3.UP

var _place := -1
var _time := 0.0
var _paint := StandardMaterial3D.new()
var _lamp_paint := StandardMaterial3D.new()
var _cache: Dictionary = {}
var _road := Island.route()
var _van: Node3D
var _waves: Node3D
var _sails: Node3D
var _shower: CPUParticles3D
var _steam: Array[CPUParticles3D] = []
var _effects: Array[CPUParticles3D] = []
var _people: Array[Dictionary] = []
var _team: Node3D
var _team_size := Vector2i(-1,-1)
var _ghost: Node3D
var _tile: MeshInstance3D
var _item: MeshInstance3D
var _tint: StandardMaterial3D
var _crop_rows: Array[Node3D] = []
var _crop_stage: Array[String] = []
var _cows: Array[Node3D] = []
var _pasture: Node3D
var _stock := Vector2i(-1,-1)

func _init() -> void:
	_paint.vertex_color_use_as_albedo = true
	_paint.vertex_color_is_srgb = true
	_paint.roughness = 0.88
	_lamp_paint.albedo_color = Color("ffdd7c")
	_lamp_paint.emission_enabled = true
	_lamp_paint.emission = Color("ffb443")

func _node(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var child := Node3D.new()
	parent.add_child(child)
	child.position = at
	return child

func _instance(parent: Node3D, mesh: Mesh, at := Vector3.ZERO) -> MeshInstance3D:
	var child := MeshInstance3D.new()
	child.mesh = mesh
	parent.add_child(child)
	child.position = at
	return child

# Each different rigid asset is generated only once, including across rebuilds.
func _mesh(method: String, args := [], scenery := false) -> ArrayMesh:
	var key := method + str(args)
	if not _cache.has(key):
		var model = Island.new() if scenery else Mini.new()
		model.callv(method,args)
		_cache[key] = model.finish(_paint)
	return _cache[key]

func _clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func rebuild(place: int, state: Dictionary) -> void:
	_clear(self)
	_place = place
	_people.clear()
	_steam.clear()
	_effects.clear()
	_crop_rows.clear()
	_crop_stage.clear()
	_cows.clear()
	_team_size = Vector2i(-1,-1)
	_stock = Vector2i(-1,-1)
	_ghost = null
	_instance(self,_mesh("ocean",[],true)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_waves = _instance(self,_mesh("ripples",[],true))
	_waves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_instance(self,_mesh("coast",[],true))
	_instance(self,_mesh("landscape",[place, int(state.branch) if place == 0 else 0],true))
	_van = _instance(self,_mesh("van"))
	_weather()
	match place:
		0:
			_shop(state.shops[state.branch])
		1:
			_sails = _instance(self,_mesh("sails",[],true),Vector3(3.385,2.424,-3.544))
			for i in 4:
				_crop_stage.append("")
				for row in 5:
					var row_pos := Vector3(-2.5 if i%2 == 0 else 2.5,0.144,
						(-2.0 if i<2 else 2.0) + (row-2)*0.677)
					_crop_rows.append(_node(self,row_pos))
			_walker(1,"grower",0.0,3.41)
		2:
			_pasture = _node(self)
			_walker(3,"grower",4.31,3.51)
		3:
			_fountain()
			_walker(4,"guest",1.38,3.37)
			_walker(3,"guest",4.756,4.31)
	sync(state,0.0)

func sync(state: Dictionary, delta: float) -> void:
	if _place < 0:
		return
	_time += delta
	for effect in _effects:
		effect.speed_scale = 1.0 if delta > 0.0 else 0.0
	var night := 1.0 - smoothstep(5.0,8.0,state.hour)*(1.0-smoothstep(17.5,20.5,state.hour))
	_lamp_paint.emission_energy_multiplier = night*1.47
	if _shower.emitting != state.rain:
		_shower.emitting = state.rain
	_waves.position = Vector3(sin(_time*0.46)*0.32,-0.947,cos(_time*0.42)*0.11)
	var length := _road.get_baked_length()
	var along := fposmod(2.15*_time+2.7,length)
	var point := _road.sample_baked(along)
	var dir := _road.sample_baked(fposmod(along+0.25,length))-point
	_van.position = point + UP*(-0.103+0.009*sin(_time*7))
	_van.rotation = Vector3(0,atan2(dir.x,dir.z),0.015*sin(_time*5))
	match _place:
		0:
			var shop: Dictionary = state.shops[state.branch]
			var size := Vector2i(clampi(shop.staff,0,15),clampi(shop.queue,0,8))
			if size != _team_size:
				_assign(shop,size)
			for plume in _steam:
				var cooking: bool = state.hour >= 10 and state.hour < 23
				if plume.emitting != cooking:
					plume.emitting = cooking
		1:
			_sails.rotate_z(-delta*(0.692 if state.rain else 0.372))
			_grow(state.fields)
		2:
			var stock := Vector2i(clampi(state.pens,1,4),clampi(state.herd,0,32))
			if stock != _stock:
				_herd(stock)
			_graze()
	for person in _people:
		_animate_person(person)

func _cell(x: int, z: int) -> Vector3:
	return Vector3(x-4.5,0.028,z-3.5)

func _shop(shop: Dictionary) -> void:
	for e in shop.layout:
		var prop := _instance(self,_mesh("equipment",[e.kind]),_cell(e.x,e.z))
		prop.rotation.y = e.rot*PI*0.5
		if e.kind == "grill":
			var steam := _particles(prop,Vector3(0,0.844,0),9,1.36,Color("f9f1df"),0.45)
			steam.direction = UP
			steam.spread = 20
			steam.gravity = Vector3(0.116,0.293,0)
			steam.initial_velocity_min = 0.36
			steam.initial_velocity_max = 0.58
			steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			steam.emission_box_extents = Vector3(0.211,0.005,0.13)
			_steam.append(steam)
	_team = _node(self)
	_ghost = _node(self)
	_ghost.visible = false
	_tint = StandardMaterial3D.new()
	_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pad := BoxMesh.new()
	pad.size = Vector3(0.982,0.016,0.982)
	pad.material = _tint
	_tile = _instance(_ghost,pad)
	_item = _instance(_ghost,null,UP*0.011)
	_item.material_override = _tint
	_item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var marker := BoxMesh.new()
	marker.material = _tint
	marker.size = Vector3(0.547,0.066,0.077)
	_instance(_ghost,marker,SOUTH*0.456+UP*0.03).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func preview(cell: Vector2i, kind: String, rotation_index: int, valid: bool) -> void:
	if _place != 0 or not _ghost:
		return
	_ghost.visible = not kind.is_empty() and GRID.has_point(cell)
	if not _ghost.visible:
		return
	_ghost.position = _cell(cell.x,cell.y)+UP*0.015
	_ghost.rotation.y = rotation_index*PI*0.5
	_tint.albedo_color = Color("49efadb0") if valid else Color("ff554fb0")
	_item.visible = kind in KINDS
	if _item.visible:
		_item.mesh = _mesh("equipment",[kind])

# Reserve empty cells around appliances and then snake the queue out from
# the first till. No invisible navigation map or physics bodies are needed.
func _assign(shop: Dictionary, size: Vector2i) -> void:
	_team_size = size
	_clear(_team)
	_people.clear()
	var occupied := {}
	var work: Array[Dictionary] = []
	var till := Vector2i(4,2)
	var front := Vector2i.DOWN
	var found_till := false
	var diners := 0
	for e in shop.layout:
		var p := Vector2i(e.x,e.z)
		occupied[p] = true
		if e.kind == "table":
			if diners < 2:
				var angle: float = e.rot*PI*0.5 + PI*0.5
				var seat := _cell(e.x,e.z) - SOUTH.rotated(UP,angle)*0.392 + UP*0.083
				var diner := _person(_team,diners+1,"guest",seat,angle,true)
				diner.root.scale = Vector3.ONE*0.89
				diners += 1
			continue
		var facing := [Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP,Vector2i.LEFT][posmod(e.rot,4)] as Vector2i
		work.append({"pos":p,"facing":facing})
		if e.kind == "till" and not found_till:
			till = p
			front = facing
			found_till = true
	var staff := 0
	for station in work:
		if staff >= size.x:
			break
		var facing: Vector2i = station.facing
		for d in [facing,Vector2i(-facing.y,facing.x),Vector2i(facing.y,-facing.x),-facing]:
			var at: Vector2i = station.pos - d
			if GRID.has_point(at) and not occupied.has(at):
				var spot := _cell(at.x,at.y) + Vector3(d.x,0,d.y)*0.242
				_person(_team,staff%6,"chef",spot,atan2(d.x,d.y),true)
				occupied[at] = true
				staff += 1
				break
	var prev := till
	for i in size.y:
		for d in [front,Vector2i(front.y,-front.x),Vector2i(-front.y,front.x),-front]:
			var at: Vector2i = prev + d
			if GRID.has_point(at) and not occupied.has(at):
				_person(_team,i,"guest",_cell(at.x,at.y),atan2(-d.x,-d.y))
				occupied[at] = true
				prev = at
				break
	# Give spare hands clear runs of counter space to patrol.
	for z in [2,4,1,6,3,5,7,0]:
		if staff >= size.x:
			break
		var start := 0
		for x in 11:
			if x < 10 and not occupied.has(Vector2i(x,z)):
				continue
			if x-start >= 3:
				var from_x := x-3 if staff%2 else start
				var worker := _person(_team,staff%6,"chef",_cell(from_x+1,z),0)
				worker.radius = 1.0
				for index in 3:
					occupied[Vector2i(from_x+index,z)] = true
				staff += 1
				break
			start = x+1
	for i in 80:
		if staff >= size.x:
			break
		var at := Vector2i((i*3+1)%10, (i*7+1+i/40)%8)
		if not occupied.has(at):
			_person(_team,staff%6,"chef",_cell(at.x,at.y),atan2(4.5-at.x,3.5-at.y))
			occupied[at] = true
			staff += 1
	_walker(0,"guest",4.932,4.25)

func _person(parent: Node3D, style: int, role: String, at: Vector3, angle: float, working := false) -> Dictionary:
	var root := _node(parent,at)
	root.rotation.y = angle
	var body := _instance(root,_mesh("person",[style,role]))
	var arms: Array[Node3D] = []
	var legs: Array[Node3D] = []
	for side in [-1,1]:
		arms.append(_instance(body,_mesh("arm",[style,role]),Vector3(side*0.218,0.617,0)))
		legs.append(_instance(root,_mesh("leg"),Vector3(side*0.098,0.304,0)))
	var actor := {"root":root,"body":body,"arms":arms,"legs":legs,"phase":style*2.17,
		"working":working,"radius":0.0,"yaw":angle,"centre":at.x}
	_people.append(actor)
	return actor

func _walker(style: int, role: String, z: float, radius: float) -> void:
	var actor := _person(_team if _place == 0 else self,style,role,Vector3(0,0.05,z),0)
	actor.radius = radius

func _animate_person(person: Dictionary) -> void:
	var t: float = _time + person.phase
	var stride := 0.0
	var root: Node3D = person.root
	var body: Node3D = person.body
	if person.radius > 0:
		var progress: float = _time*1.29/person.radius + person.phase
		var speed := cos(progress)
		root.position.x = person.centre + sin(progress)*person.radius
		root.rotation.y = atan2(speed,0.121)
		stride = sin(t*7.8)*absf(speed)
	else:
		root.rotation.y = person.yaw+sin(t*1.61)*0.123
	body.position.y = sin(t*2.748)*0.013 + absf(stride)*0.057
	for i in 2:
		var swing := stride*(1 if i == 0 else -1)
		person.legs[i].rotation.x = swing*0.642
		person.arms[i].rotation.x = -1.42+sin(t*4.817+i*PI)*0.411 if person.working else -swing*0.657-0.135+0.108*sin(t*2.0+i)

func _grow(fields: Array) -> void:
	for i in 4:
		var field: Dictionary = fields[i]
		var crop: String = field.crop
		var growth := clampf(field.growth,0,1)
		var mature := growth >= 0.75
		var stage := crop + ("+" if mature else "")
		for j in 5:
			var row := _crop_rows[i*5+j]
			if _crop_stage[i] != stage:
				_clear(row)
				if not crop.is_empty():
					_instance(row,_mesh("crop",[crop,mature]))
			if not crop.is_empty():
				row.scale.y = 0.204+growth*0.88
				row.rotation.x = sin(_time*1.93+i+j*0.811)*0.042
		_crop_stage[i] = stage

func _herd(stock: Vector2i) -> void:
	_stock = stock
	_clear(_pasture)
	_cows.clear()
	_instance(_pasture,_mesh("paddocks",[stock.x],true))
	for i in stock.y:
		var pen := i%stock.x
		var slot := floori(float(i)/stock.x)
		var split := stock.x == 4 or (stock.x == 3 and pen != 1)
		var columns := 4 if stock.x == 1 or split else 2
		var step_x := 2.135 if columns == 2 or stock.x == 1 else 1.064
		var x := (slot%columns - (columns-1)*0.5)*step_x
		if stock.x > 1:
			x += -2.37 if pen%2 == 0 else 2.37
		var z := (floorf(float(slot)/columns) + 0.5) * (4.0 if stock.x == 1 else 1.934)
		z += 0.0 if split and pen>=2 else -3.861
		var anchor := _node(_pasture,Vector3(x,0.021,z))
		var cow := _instance(anchor,_mesh("cow",[i%3]))
		cow.scale = Vector3.ONE*(0.704 if split else 0.934)
		_instance(cow,_mesh("cow_head"),Vector3(0,0.758,0.471))
		_instance(cow,_mesh("tail"),Vector3(0,0.826,-0.55))
		_cows.append(cow)

func _graze() -> void:
	for i in _cows.size():
		var cow := _cows[i]
		var t := _time+i*4.761
		var cramped := cow.scale.x < 0.8
		var angle := (PI if i%3 == 1 else 0.0) + sin(t*0.372)*(0.193 if cramped else 0.634)
		cow.rotation.y = angle
		cow.position = SOUTH.rotated(UP,angle)*sin(t*0.779)*(0.097 if cramped else 0.19)
		cow.get_child(0).rotation = Vector3(0.45+0.505*sin(t*1.242),0.17*sin(t*0.93),0)
		cow.get_child(1).rotation.z = 0.766*sin(t*2.373)

func _particles(parent: Node3D, at: Vector3, count: int, life: float, color: Color, alpha: float) -> CPUParticles3D:
	var fx := CPUParticles3D.new()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color,alpha)
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var puff := SphereMesh.new()
	puff.radial_segments = 6
	puff.rings = 3
	puff.radius = 0.094
	puff.height = 0.188
	puff.material = material
	fx.mesh = puff
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.amount = count
	fx.lifetime = life
	fx.preprocess = life
	fx.local_coords = true
	fx.position = at
	fx.color_ramp = Gradient.new()
	fx.color_ramp.colors = PackedColorArray([Color.WHITE,Color(1,1,1,0)])
	parent.add_child(fx)
	_effects.append(fx)
	return fx

func _weather() -> void:
	var glass := CylinderMesh.new()
	glass.radial_segments = 6
	glass.bottom_radius = 0.146
	glass.top_radius = 0.183
	glass.height = 0.319
	glass.material = _lamp_paint
	for x in [-5.01,5.01]:
		for z in [-4.65,4.87]:
			_instance(self,glass,Vector3(x,1.692,z))
	_shower = _particles(self,UP*8,546,1.29,Color("cdeafd"),0.61)
	_shower.emitting = false
	_shower.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_shower.emission_box_extents = Vector3(14,0.17,13)
	_shower.direction = Vector3(0.108,-1,0)
	_shower.spread = 1.0
	_shower.gravity = Vector3.ZERO
	_shower.initial_velocity_min = 7.68
	_shower.initial_velocity_max = 8.411
	_shower.particle_flag_align_y = true
	var drop := BoxMesh.new()
	drop.material = _shower.mesh.material
	drop.size = Vector3(0.019,0.278,0.019)
	_shower.mesh = drop

func _fountain() -> void:
	var spray := _particles(self,Vector3(0,1.37,2.729),37,0.97,Color("97ebef"),0.88)
	spray.direction = UP
	spray.spread = 21
	spray.gravity = -UP*9.3
	spray.initial_velocity_min = 2.81
	spray.initial_velocity_max = 3.53
	spray.scale_amount_min = 0.36
	spray.scale_amount_max = 0.682
