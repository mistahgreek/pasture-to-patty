extends RefCounted
## Flat-shaded miniature builder. One indexed surface per rigid assembly,
## with paint baked into vertices instead of a material per colour.

const INK := Color("273543")
const IRON := Color("485262")
const STEEL := Color("95b0b7")
const LIGHT := Color("d5e4df")
const MILK := Color("fff5d9")
const PLASTER := Color("f9ddac")
const STRAW := Color("f6b745")
const BUTTER := Color("ffdf76")
const TOMATO := Color("db4935")
const WINE := Color("963938")
const TILE := Color("c3593a")
const CLAY := Color("ed8350")
const WALNUT := Color("713e32")
const WOOD := Color("ac6541")
const PINE := Color("e7a566")
const SPRUCE := Color("165b54")
const TEAL := Color("208f85")
const JADE := Color("59c8ac")
const GLASS := Color("509baa")
const BUSH := Color("36804c")
const LEAF := Color("80b840")
const LIME := Color("b9d953")
const VIOLET := Color("a263ab")
const UP := Vector3.UP
const FWD := Vector3.BACK
const RIGHT := Vector3.RIGHT

var _points := PackedVector3Array()
var _normals := PackedVector3Array()
var _paint := PackedColorArray()
var _indices := PackedInt32Array()
var _frame := Transform3D.IDENTITY
var _stack: Array[Transform3D] = []

static func V(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z)

func finish(material: Material) -> ArrayMesh:
	assert(_stack.is_empty())
	var result := ArrayMesh.new()
	if _points.is_empty():
		return result
	var data := []
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX] = _points
	data[Mesh.ARRAY_NORMAL] = _normals
	data[Mesh.ARRAY_COLOR] = _paint
	data[Mesh.ARRAY_INDEX] = _indices
	result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data)
	result.surface_set_material(0, material)
	return result

func push(at: Vector3, rotation := Vector3.ZERO) -> void:
	_stack.append(_frame)
	_frame = _frame * Transform3D(Basis.from_euler(rotation), at)

func pop() -> void:
	_frame = _stack.pop_back()

# Construct faces in right-handed order; reverse the indices for Godot.
func _face(a: Vector3, b: Vector3, c: Vector3, color: Color, d := Vector3.INF) -> void:
	var i := _points.size()
	var normal := (b - a).cross(c - a).normalized()
	_points.append(a)
	_points.append(b)
	_points.append(c)
	_normals.append(normal)
	_normals.append(normal)
	_normals.append(normal)
	_paint.append(color)
	_paint.append(color)
	_paint.append(color)
	_indices.append(i)
	_indices.append(i + 2)
	_indices.append(i + 1)
	if d != Vector3.INF:
		_points.append(d)
		_normals.append(normal)
		_paint.append(color)
		_indices.append(i)
		_indices.append(i + 3)
		_indices.append(i + 2)

func _band(lo: PackedVector3Array, hi: PackedVector3Array, color: Color, caps: bool) -> void:
	var n := lo.size()
	for i in n:
		var j := (i + 1) % n
		_face(lo[i], hi[i], hi[j], color, lo[j])
		if caps and i > 0 and j > 0:
			_face(lo[0], lo[i], lo[j], color)
			_face(hi[0], hi[j], hi[i], color)

func box(at: Vector3, size: Vector3, color: Color, cut := 0.0) -> void:
	var x := size.x * 0.5
	var z := size.z * 0.5
	var k := minf(cut, minf(x, z) * 0.98)
	var contour: PackedVector3Array
	if k > 0:
		contour = PackedVector3Array([
			V(x-k,0,-z), V(x,0,-z+k), V(x,0,z-k), V(x-k,0,z),
			V(-x+k,0,z), V(-x,0,z-k), V(-x,0,-z+k), V(-x+k,0,-z)])
	else:
		contour = PackedVector3Array([V(x,0,-z), V(x,0,z), V(-x,0,z), V(-x,0,-z)])
	var hi := PackedVector3Array()
	var half := UP * size.y * 0.5
	for i in contour.size():
		var p := at + contour[i]
		hi.append(_frame * (p + half))
		contour[i] = _frame * (p - half)
	_band(contour, hi, color, true)

func _ring(at: Vector3, x: float, z: float, n: int) -> PackedVector3Array:
	var ring := PackedVector3Array()
	for i in n:
		var angle := TAU * i / n
		ring.append(_frame * (at + V(x * cos(angle), 0, z * sin(angle))))
	return ring

func drum(at: Vector3, radius: float, height: float, color: Color, n := 10, top := -1.0) -> void:
	var r := radius if top < 0 else maxf(0.001, top)
	var half := UP * height * 0.5
	_band(_ring(at - half, radius, radius, n), _ring(at + half, r, r, n), color, true)

func oval(at: Vector3, radii: Vector3, color: Color, n := 8, bands := 4) -> void:
	var last: PackedVector3Array
	for row in range(1, bands):
		var a := PI * (float(row) / bands - 0.5)
		var ring := _ring(at + UP * radii.y * sin(a), radii.x*cos(a), radii.z*cos(a), n)
		if row > 1:
			_band(last, ring, color, false)
		for i in n:
			var j := (i+1) % n
			if row == 1:
				_face(_frame * (at - UP*radii.y), ring[i], ring[j], color)
			if row == bands - 1:
				_face(_frame * (at + UP*radii.y), ring[j], ring[i], color)
		last = ring

func rod(a: Vector3, b: Vector3, r: float, color: Color, n := 7, tip := -1.0) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(FWD if absf(axis.z) < 0.98 else RIGHT).normalized()
	_stack.append(_frame)
	_frame = _frame * Transform3D(Basis(x, axis, x.cross(axis)), (a+b)*0.5)
	drum(Vector3.ZERO, r, a.distance_to(b), color, n, tip)
	pop()

func plank(a: Vector3, b: Vector3, width: float, color: Color) -> void:
	var axis := (b-a).normalized()
	var x := axis.cross(FWD if absf(axis.z) < 0.98 else RIGHT).normalized()
	_stack.append(_frame)
	_frame = _frame * Transform3D(Basis(x, axis, x.cross(axis)), (a+b)*0.5)
	box(Vector3.ZERO, V(width, a.distance_to(b), width), color)
	pop()

func burger(at: Vector3, s: float) -> void:
	push(at)
	drum(UP*s*0.12, s*0.87, s*0.24, PINE, 12, s)
	drum(UP*s*0.29, s*1.05, s*0.10, LEAF, 9)
	drum(UP*s*0.44, s*0.96, s*0.23, WALNUT, 12)
	push(UP*s*0.59, UP*0.32)
	box(Vector3.ZERO, V(1.64,0.08,1.64)*s, BUTTER, s*0.04)
	pop()
	drum(UP*s*0.68, s*0.9, s*0.12, TOMATO, 12)
	drum(UP*s*0.84, s, s*0.20, STRAW, 12, s*0.98)
	oval(UP*s*0.91, V(1,0.42,1)*s, STRAW, 12, 6)
	for i in 9:
		var dir := RIGHT.rotated(UP, i*2.4)
		var outer := i % 2 == 0
		oval((dir*(0.71 if outer else 0.32) + UP*(1.20 if outer else 1.31))*s,
			V(0.09,0.037,0.05)*s, MILK, 5, 2)
	pop()
