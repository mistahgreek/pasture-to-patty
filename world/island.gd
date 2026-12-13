extends "res://world/model.gd"

const SEA := Color("4aaab7")
const SURF := Color("83d4ca")
const SLATE := Color("69777c")
const ROCK := Color("c98b64")
const SAND := Color("eed19d")
const GRASS := Color("98bd56")
const SAGE := Color("739f4c")
const SOIL := Color("975538")
const BRANCH := [TOMATO, TEAL, Color("5363ad")]

var dice := RandomNumberGenerator.new()

func ocean() -> void:
	dice.seed = 617
	box(V(0,-1.12,0), V(170,0.20,170), SEA)
	box(V(0,-1.017,0), V(18.5,0.027,16.8), Color("55bcbf"), 3.3)
	box(V(0,-1.005,0), V(16.8,0.03,15.3), SURF, 2.8)
	box(V(0,-0.986,0), V(16,0.035,14.58), Color("c0e8d0"), 2.33)
	for i in 86:
		var a := dice.randf()*TAU
		var ray := V(cos(a),0,sin(a))
		var p := ray * minf(7.81/maxf(0.01,absf(ray.x)), 7.06/maxf(0.01,absf(ray.z)))
		if absf(p.x)+absf(p.z) < 12.9:
			var s := dice.randf_range(0.15,0.56)
			oval(p-UP*1.01, V(s,0.65*s,s*0.74), ROCK if i%2 else PINE, 6, 3)
	for i in 230:
		var x := dice.randf_range(-27,27)
		var z := dice.randf_range(-24,24)
		if absf(x) > 8.3 or absf(z) > 7.6:
			box(V(x,-0.989,z), V(dice.randf_range(0.34,2.9),0.01,dice.randf_range(0.14,0.55)),
				Color("50b1bd") if i%3 else Color("43a5b3"), 0.07)

func ripples() -> void:
	dice.seed = 541
	for i in 160:
		var x := dice.randf_range(-20,20)
		var z := dice.randf_range(-19,19)
		if absf(x) > 8.23 or absf(z) > 7.46:
			box(V(x,0,z), V(dice.randf_range(0.19,1.07),0.012,0.052), SURF if i%3 else LIGHT, 0.02)

# The truck and the painted lane share a closed, rounded route.
static func route() -> Curve3D:
	var path := Curve3D.new()
	path.bake_interval = 0.08
	for i in 4:
		var centre := [V(5.44,0,4.72),V(5.44,0,-4.72),V(-5.44,0,-4.72),V(-5.44,0,4.72)][i] as Vector3
		for j in 9:
			path.add_point(centre + FWD.rotated(UP,PI*0.5*(i+j/8.0))*1.49)
	path.add_point(path.get_point_position(0))
	return path

func coast() -> void:
	box(V(0,-0.695,0), V(15.65,0.68,14.23), ROCK, 2.18)
	box(V(0,-0.518,0), V(15.75,0.16,14.33), Color("e1a874"), 2.23)
	box(V(0,-0.285,0), V(15.83,0.19,14.38), SAND, 1.94)
	box(V(0,-0.16,0), V(15.49,0.09,14.05), SLATE, 1.73)
	box(V(0,-0.096,0), V(12.29,0.084,10.86), PLASTER, 0.79)
	var path := route()
	for i in 42:
		var s := path.get_baked_length()*i/42
		var pos := path.sample_baked(s)
		var dir := path.sample_baked(s+0.1) - pos
		push(pos - UP*0.108, UP*atan2(dir.x,dir.z))
		box(RIGHT*0.57, V(0.058,0.012,0.54), SAND)
		pop()
	for i in 7:
		box(V((i-3)*0.235,-0.104,6.2), V(0.135,0.014,1.11), MILK)
	for side in [-1,1]:
		for i in 9:
			box(V(side*6.065,-0.015,i-4), V(0.14,0.126,0.953), LIGHT, 0.034)
		for i in 10:
			box(V(i-4.5,-0.015,side*5.35), V(0.953,0.126,0.14), LIGHT, 0.034)

func landscape(place: int, branch: int) -> void:
	dice.seed = 7465
	box(V(0,-0.032,0), V(11.98,0.064,10.53), SAND if place in [0,3] else GRASS, 0.71)
	if place == 0:
		restaurant(branch)
	elif place == 3:
		estate()
	else:
		for i in 88:
			var x := dice.randf_range(-5.64,5.64)
			var z := dice.randf_range(-4.91,4.91)
			if place == 1 and absf(x)<5.1 and absf(z)<4.1:
				continue
			oval(V(x,0.001,z), V(dice.randf_range(0.17,0.56),0.009,0.165), SAGE if i%4 == 0 else Color("a3c85f"), 6, 2)
			if i%4 == 0:
				for j in 3:
					rod(V(x,0,z), V(x+0.083*(j-1),0.15+j*0.024,z+0.056), 0.036, LEAF, 4, 0.004)
		barn()
		if place == 1:
			garden()
			mill()
		else:
			silo()
			for x in [-5.09,5.09]:
				fence(V(x,0,-4),V(x,0,4),7)
			for z in [-4,4]:
				fence(V(-5.09,0,z),V(-0.8,0,z),4)
				fence(V(0.8,0,z),V(5.09,0,z),4)
			hay(V(2.19,0,-4.58))
		for side in [-1,1]:
			cypress(V(side*5.46,0,-3.23),1.74)
			cypress(V(side*5.61,0,-2.41),1.27)
			tree(V(side*5.45,0,2.73),0.89)
			flowers(V(side*5.36,0,3.12))
		for x in [-4.63,4.67]:
			hay(V(x,0,4.57))
	for x in [-5.01,5.01]:
		lamp(V(x,0,4.87))
		lamp(V(x,0,-4.65))

func lamp(p: Vector3) -> void:
	drum(p+UP*0.17,0.122,0.34,INK,8,0.083)
	drum(p+UP*0.886,0.045,1.36,INK,7)
	drum(p+UP*1.494,0.186,0.092,INK,6)
	drum(p+UP*1.692,0.139,0.313,BUTTER,6,0.178)
	drum(p+UP*1.922,0.226,0.154,INK,6,0.042)
	drum(p+UP*2.041,0.047,0.109,STRAW,6)

func cypress(p: Vector3, h: float) -> void:
	drum(p+UP*h*0.19,0.097,h*0.38,WALNUT,6)
	oval(p+UP*h*0.63,V(0.195,0.51,0.195)*h,SPRUCE,7,5)
	oval(p+UP*h*0.83,V(0.146,0.39,0.146)*h,BUSH,7,4)

func tree(p: Vector3, s: float) -> void:
	rod(p,p+UP*1.39*s,0.135*s,WALNUT,7,0.077*s)
	for i in 5:
		var d := RIGHT.rotated(UP,i*TAU/5)
		var tip := p + (UP*(1.26+0.11*(i%3))+d*0.353)*s
		rod(p+UP*0.658*s,tip,0.074*s,WOOD,6,0.049*s)
		oval(tip,V(0.501,0.56,0.481)*s,BUSH if i%2 else LEAF,7,4)
		oval(tip+d*0.411*s,V(0.119,0.126,0.119)*s,CLAY,7,3)
		oval(tip+(d*0.22+UP*0.41)*s,V(0.127,0.136,0.127)*s,STRAW,7,3)
	oval(p+UP*1.82*s,V(0.627,0.556,0.628)*s,LEAF,7,4)

func flowers(p: Vector3) -> void:
	drum(p+UP*0.154,0.204,0.308,TILE,8,0.283)
	drum(p+UP*0.312,0.301,0.087,CLAY,8)
	oval(p+UP*0.435,V(0.362,0.184,0.33),BUSH)
	for i in 6:
		oval(p+UP*(0.565+0.073*(i%2))+RIGHT.rotated(UP,i)*0.198,
			V(0.097,0.10,0.098),TOMATO if i%2 else BUTTER,6,3)

func fence(a: Vector3, b: Vector3, spans: int) -> void:
	for i in spans+1:
		var p := a.lerp(b, float(i)/spans)
		box(p+UP*0.352,V(0.127,0.719,0.127),WOOD,0.019)
		box(p+UP*0.724,V(0.144,0.054,0.144),PINE,0.02)
	for h in [0.23,0.522]:
		plank(a+UP*h,b+UP*h,0.081,PINE)

func hay(p: Vector3) -> void:
	box(p+UP*0.247,V(0.995,0.498,0.625),STRAW,0.081)
	for x in [-0.296,0.296]:
		box(p+V(x,0.257,0),V(0.052,0.527,0.641),WOOD)
	for x in [-0.37,0,0.29]:
		box(p+V(x,0.237,0.315),V(0.111,0.038,0.017),BUTTER)

func roof(p: Vector3, length: float, depth: float) -> void:
	# Repeated curved pantiles along a pitched terracotta roof.
	var rows := ceili(length/0.225)
	for side in [-1,1]:
		var drop := depth*0.232
		push(p+V(0,-drop*0.5,side*depth*0.25),RIGHT*side*atan(0.464))
		box(Vector3.ZERO,V(length,0.123,depth*0.56),TILE)
		for i in rows:
			var x := ((i+0.5)/rows - 0.5)*length
			rod(V(x,0.061,-depth*0.281),V(x,0.061,depth*0.281),0.053,
				CLAY if i%3 else Color("d76c47"),6)
		pop()
	rod(p+V(-length*0.5,0.077,0),p+V(length*0.5,0.077,0),0.108,CLAY,8)

func window(p: Vector3, width: float, h: float, trim: Color) -> void:
	box(p,V(width, h,0.086),trim)
	box(p+FWD*0.051,V(width-0.142,h-0.156,0.034),GLASS)
	box(p+FWD*0.078,V(0.061,h,0.041),MILK)
	box(p+FWD*0.076,V(width,0.064,0.042),MILK)
	box(p-UP*h*0.5+FWD*0.052,V(width+0.16,0.092,0.203),MILK,0.029)

func restaurant(branch: int) -> void:
	var accent: Color = BRANCH[branch%3]
	box(V(0,0.002,0),V(10.14,0.021,8.14),WOOD,0.077)
	for x in 10:
		for z in 8:
			var paint := Color("f6deb4") if (x+z)%2 else Color("eacb9e")
			box(V(x-4.5,0.014,z-3.5),V(0.975,0.025,0.975),paint,0.028)
	box(V(0,1.016,-4.648),V(8.92,2.035,0.959),PLASTER,0.068)
	box(V(0,0.231,-4.621),V(9.14,0.462,1.125),accent,0.059)
	box(V(0,1.998,-4.64),V(9.16,0.191,1.078),WALNUT)
	roof(V(0,2.331,-4.67),9.36,1.359)
	for x in [-3.32,-1.284,1.284,3.32]:
		window(V(x,1.148,-4.137),1.549,1.174,SPRUCE)
	for x in [-4.35,-2.303,0,2.303,4.35]:
		box(V(x,1.083,-4.11),V(0.176,2.166,0.185),WOOD,0.034)
		box(V(x,0.166,-4.11),V(0.261,0.332,0.25),WALNUT,0.036)
	for i in 23:
		var stripe := accent if i%2 == 0 else MILK
		var x := (i-11)*0.39
		push(V(x,1.935,-3.924),RIGHT*0.326)
		box(Vector3.ZERO,V(0.392,0.103,0.812),stripe)
		pop()
		box(V(x,1.711,-3.549),V(0.39,0.234,0.079),stripe)
		oval(V(x,1.589,-3.55),V(0.195,0.112,0.053),stripe,8,4)
	# Oversized rooftop mascot, with an olive on a cocktail stick.
	for x in [-0.584,0.584]:
		box(V(x,2.54,-4.345),V(0.159,0.573,0.16),WALNUT)
	box(V(0,2.722,-4.345),V(2.684,0.199,1.188),SPRUCE,0.147)
	burger(V(0,2.825,-4.381),0.981)
	rod(V(0,4,-4.38),V(0.165,4.654,-4.38),0.027,PINE)
	oval(V(0.11,4.425,-4.38),V(0.194,0.196,0.173),BUSH)
	for side in [-1,1]:
		box(V(side*5.29,0.217,-0.93),V(0.398,0.432,5.81),PLASTER,0.058)
		box(V(side*5.29,0.454,-0.93),V(0.459,0.081,5.87),accent,0.065)
		for z in [-3.36,-1.61,0.131,1.685]:
			flowers(V(side*5.29,0.496,z))
		cypress(V(side*5.439,0,-4.216),2.138)
		tree(V(side*5.428,0,3.022),0.941)
		for i in 3:
			var x: float = side*(4.12-i*0.914)
			box(V(x,0.142,4.215),V(0.897,0.285,0.387),CLAY,0.04)
			oval(V(x,0.393,4.215),V(0.526,0.31,0.268),BUSH if i%2 else LEAF)
	for x in [-1.272,1.272]:
		flowers(V(x,0,4.306))
	# Pavement menu board with a hand-painted stack and chalk marks.
	push(V(-1.89,0,4.331),V(-0.144,0.214,0))
	box(UP*0.511,V(0.716,1.022,0.115),WOOD,0.027)
	box(V(0,0.541,0.064),V(0.588,0.837,0.02),SPRUCE)
	for i in 3:
		box(V(0,0.238+i*0.108,0.08),V(0.407-i*0.046,0.03,0.012),MILK)
	for i in 4:
		box(V(0,0.629+i*0.069,0.08),V(0.328,0.056,0.013),[STRAW,WOOD,LEAF,STRAW][i])
	pop()

func barn() -> void:
	box(V(-2.747,0.958,-4.661),V(3.676,1.916,1.072),TOMATO,0.041)
	for i in 16:
		box(V(-4.47+i*0.23,0.884,-4.119),V(0.064,1.768,0.044),WINE)
	roof(V(-2.747,2.105,-4.668),4.051,1.436)
	for x in [-4.51,-0.994]:
		box(V(x,0.915,-4.072),V(0.121,1.83,0.163),MILK)
	box(V(-2.75,1.714,-4.071),V(3.55,0.142,0.16),MILK)
	box(V(-2.75,0.785,-4.082),V(1.68,1.57,0.12),WINE)
	for x in [-3.58,-2.75,-1.92]:
		box(V(x,0.789,-4.001),V(0.083,1.578,0.078),MILK)
	for x in [-3.163,-2.337]:
		for side in [-1,1]:
			plank(V(x-0.377*side,0.092,-3.98),V(x+0.377*side,1.521,-3.98),0.074,MILK)
	for x in [-4.041,-1.466]:
		window(V(x,1.13,-4.071),0.575,0.551,MILK)
	hay(V(0.946,0,-4.61))

func garden() -> void:
	for x in [-2.5,2.5]:
		for z in [-2,2]:
			box(V(x,0.039,z),V(4.635,0.079,3.658),SOIL,0.187)
			for row in 5:
				box(V(x,0.104,z+(row-2)*0.677),V(4.407,0.091,0.525),WOOD if row%2 else Color("af6942"),0.239)
			for i in 19:
				var dx := dice.randf_range(-2.031,2.031)
				var dz := dice.randf_range(-1.514,1.514)
				oval(V(x+dx,0.148,z+dz),V(0.097,0.035,0.071),SOIL if i%2 else PINE,5,2)
			for side in [-1,1]:
				box(V(x+side*2.315,0.074,z),V(0.086,0.149,3.581),PINE)
				box(V(x,0.074,z+side*1.807),V(4.672,0.15,0.083),PINE)
			box(V(x-1.934,0.322,z+1.672),V(0.098,0.648,0.097),WALNUT)
			box(V(x-1.934,0.605,z+1.7),V(0.575,0.309,0.086),PINE,0.025)
			for i in (1 + int(x>0) + 2*int(z>0)):
				box(V(x-2.09+i*0.1,0.603,z+1.75),V(0.051,0.164,0.018),WALNUT)

func mill() -> void:
	var p := V(3.385,0,-4.536)
	drum(p+UP*1.317,0.883,2.634,MILK,12,0.599)
	drum(p+UP*2.618,0.736,0.159,WALNUT,12)
	drum(p+UP*3.059,0.82,0.819,TILE,12,0.074)
	window(p+V(0,0.81,0.791),0.497,0.568,TEAL)
	rod(p+V(0,2.424,0.411),p+V(0,2.424,0.938),0.137,WOOD)

func sails() -> void:
	for i in 6:
		push(Vector3.ZERO,FWD*TAU*i/6)
		box(UP*0.884,V(0.07,1.765,0.068),WALNUT)
		for j in 4:
			var width := 0.177+j*0.073
			box(V(width*0.5,0.713+j*0.279,0),V(width,0.283,0.039),MILK if j<3 else PLASTER)
		pop()
	rod(-FWD*0.085,FWD*0.125,0.194,STRAW,8)

func silo() -> void:
	var p := V(3.851,0,-4.475)
	drum(p+UP*1.193,0.792,2.386,LIGHT,12)
	for i in 5:
		drum(p+UP*(0.175+i*0.533),0.831,0.103,TEAL,12)
	oval(p+UP*2.357,V(0.807,0.569,0.807),TOMATO,12,6)
	drum(p+UP*2.977,0.192,0.159,INK)

func paddocks(count: int) -> void:
	if count >= 2:
		fence(V(0,0,-4),V(0,0,4),6)
	if count >= 3:
		fence(V(-5.08,0,0),Vector3.ZERO,4)
	if count >= 4:
		fence(Vector3.ZERO,V(5.08,0,0),4)
	for i in count:
		var p := V(-4.748 if i%2 == 0 else 4.748,0,-2 if i<2 else 2)
		box(p+UP*0.177,V(0.471,0.35,1.606),WOOD,0.053)
		box(p+UP*0.354,V(0.377,0.028,1.482),GLASS,0.031)
		for z in [-0.54,0.54]:
			box(p+V(0,0.176,z),V(0.489,0.358,0.064),IRON)

func estate() -> void:
	box(V(0,0.024,1.454),V(8.83,0.049,5.739),PLASTER,0.441)
	box(V(0,1.51,-2.852),V(8.515,3.02,3.378),MILK,0.114)
	box(V(0,1.594,-2.825),V(8.731,0.142,3.586),TEAL,0.078)
	roof(V(0,3.858,-2.841),8.987,3.951)
	for x in [-3.254,-1.929,0,1.929,3.254]:
		window(V(x,2.314,-1.13),1.063,1.017,TEAL)
		if x != 0:
			window(V(x,0.844,-1.13),1.122,1.116,TEAL)
	box(V(0,0.826,-1.133),V(1.311,1.652,0.137),SPRUCE)
	for x in [-0.295,0.295]:
		box(V(x,0.89,-1.044),V(0.489,1.238,0.061),GLASS)
		box(V(x*0.394,0.759,-1.003),V(0.054,0.318,0.049),BUTTER)
	box(V(0,0.137,-0.709),V(3.064,0.273,1.057),SAND,0.099)
	box(V(0,0.067,-0.159),V(3.227,0.134,0.619),MILK,0.091)
	for x in [-1.231,1.231]:
		drum(V(x,1.139,-0.457),0.153,1.742,MILK,10)
		for h in [0.339,1.949]:
			box(V(x,h,-0.457),V(0.464,0.161,0.457),PLASTER)
	box(V(0,2.1,-0.769),V(3.259,0.197,1.505),SPRUCE,0.132)
	burger(V(0,2.204,-0.709),0.768)
	for side in [-1,1]:
		tree(V(side*4.814,0,2.46),1.169)
		cypress(V(side*4.962,0,-1.445),2.505)
		cypress(V(side*5.323,0,-2.981),2.038)
		for i in 5:
			oval(V(side*(2.47+i*0.632),0.305,4.15),V(0.479,0.463,0.354),BUSH if i%2 else LEAF)
		flowers(V(side*1.811,0.05,-0.346))
		for i in 4:
			box(V(side*3.273,0.536,i*0.123+0.424),V(1.637,0.077,0.115),WOOD)
		for x in [-0.628,0.628]:
			box(V(side*3.273+x,0.274,0.616),V(0.089,0.453,0.379),INK)
	var fountain := V(0,0,2.729)
	drum(fountain+UP*0.203,1.188,0.404,PINE,12)
	drum(fountain+UP*0.408,1.244,0.127,MILK,12)
	drum(fountain+UP*0.472,1.051,0.041,GLASS,12)
	drum(fountain+UP*0.844,0.271,0.743,MILK,10,0.135)
	drum(fountain+UP*1.197,0.266,0.199,PLASTER,10,0.586)
	drum(fountain+UP*1.324,0.518,0.069,SURF,10)
