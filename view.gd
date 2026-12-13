extends Camera3D

var yaw := 0.55
var pitch := 0.65
var focus := Vector3.ZERO
var sun := DirectionalLight3D.new()
var env := Environment.new()
var offset_px := 200.0

func _ready():
	projection = PROJECTION_ORTHOGONAL
	size = 18.0
	current = true
	get_parent().add_child.call_deferred(sun)
	sun.rotation_degrees = Vector3(-53,-35,0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 55
	sun.light_color = Color("fff0d2")
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("f4f5ff")
	environment = env
	get_viewport().size_changed.connect(position_view)
	position_view()

func lighting(hour: float, rain: bool):
	var light := smoothstep(5.0, 8.0, hour) * (1.0 - smoothstep(17.0, 21.0, hour))
	sun.light_energy = (0.13 + 0.47 * light) * (0.68 if rain else 1.0)
	sun.rotation_degrees.y = -65 + 5 * (hour - 8)
	env.ambient_light_energy = 0.40 + light * 0.10
	env.ambient_light_color = Color("93ade8").lerp(Color("fff9ea"), light)
	env.background_color = Color("243c53").lerp(Color("aac7cd" if rain else "aedbd9"), light)

func position_view():
	var offset := Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
	look_at_from_position(focus + offset * 30.0, focus)
	position += basis.x * offset_px * size / get_viewport().get_visible_rect().size.y
	position += basis.y * 0.65

func motion(event):
	if event is InputEventMouseMotion:
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			yaw -= event.relative.x * 0.007
			pitch = clampf(pitch + event.relative.y * 0.005, 0.36, 1.47)
		elif event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
			var forward := Vector3(sin(yaw), 0, cos(yaw))
			focus -= (basis.x * event.relative.x + forward * event.relative.y) * size / 800
			focus = focus.limit_length(6.0)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			size = maxf(6.0,size - 1.0)
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			size = minf(25.0,size + 1.0)
	position_view()

func cell_at(point: Vector2) -> Vector2i:
	var hit = Plane(Vector3.UP,0).intersects_ray(project_ray_origin(point),project_ray_normal(point))
	if hit == null:
		return Vector2i(-1,-1)
	return Vector2i(floori(hit.x + 5),floori(hit.z + 4))
