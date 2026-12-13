extends "res://world/model.gd"

const SKIN := [Color("f4b37d"), Color("a45c3d"), Color("e09461"), Color("824b38")]
const SHIRTS := [TEAL, STRAW, TOMATO, VIOLET, GLASS, JADE]
const HAIR := [WALNUT, INK, Color("e39343"), Color("422c33")]

func equipment(kind: String) -> void:
	if kind == "table":
		for x in [-0.39, 0.39]:
			box(V(x,0.16,0), V(0.12,0.32,0.32), WALNUT)
			box(V(x,0.33,0), V(0.19,0.09,0.66), TEAL, 0.04)
			box(V(x*1.18,0.48,0), V(0.052,0.29,0.60), TEAL, 0.01)
		drum(UP*0.06, 0.22, 0.08, INK)
		drum(UP*0.32, 0.07, 0.55, IRON)
		box(UP*0.583, V(0.60,0.10,0.86), WOOD, 0.06)
		box(UP*0.644, V(0.60,0.055,0.86), PINE, 0.06)
		box(UP*0.68, V(0.61,0.02,0.27), TOMATO)
		drum(V(0,0.70,0.10), 0.18, 0.033, MILK, 12)
		burger(V(0,0.72,0.10), 0.115)
		drum(V(0.1,0.77,-0.22), 0.067, 0.19, TOMATO, 9, 0.088)
		drum(V(0.1,0.87,-0.22), 0.094, 0.03, MILK)
		rod(V(0.1,0.88,-0.22), V(0.13,0.99,-0.22), 0.012, TOMATO)
		return

	var accent: Color = {"till":TEAL, "prep":STRAW, "grill":TOMATO}.get(kind, WOOD)
	box(UP*0.08, V(0.79,0.16,0.66), INK, 0.04)
	box(UP*0.37, V(0.89,0.50,0.77), accent, 0.05)
	box(UP*0.62, V(0.95,0.09,0.84), STEEL, 0.05)
	box(UP*0.675, V(0.97,0.06,0.88), LIGHT, 0.04)
	for x in [-0.2, 0.2]:
		box(V(x,0.34,0.39), V(0.36,0.33,0.028), accent.darkened(0.14), 0.01)
		box(V(x,0.45,0.42), V(0.20,0.036,0.038), MILK)
	match kind:
		"grill":
			box(UP*0.71, V(0.86,0.05,0.71), INK, 0.04)
			box(V(0,0.83,-0.40), V(0.92,0.29,0.07), IRON)
			box(V(0,0.98,-0.40), V(0.93,0.04,0.09), STEEL)
			for i in 9:
				box(V((i-4)*0.09,0.747,0), V(0.044,0.025,0.64), IRON)
			for x in [-0.27,0,0.27]:
				rod(V(x,0.603,0.42), V(x,0.603,0.47), 0.061, INK)
				rod(V(x,0.603,0.47), V(x,0.603,0.48), 0.039, STRAW)
			for p in [V(-0.19,0.79,0.12), V(0.16,0.79,-0.13)]:
				drum(p, 0.16, 0.061, WALNUT)
				for x in [-0.07,0,0.07]:
					box(p+V(x,0.033,0), V(0.021,0.01,0.22), Color("492e2b"))
		"till":
			box(V(-0.10,0.77,-0.01), V(0.53,0.12,0.47), IRON, 0.04)
			box(V(-0.10,0.85,0.04), V(0.43,0.05,0.31), MILK)
			for i in 4:
				for j in 3:
					box(V(i*0.095-0.24,0.89,0.12-j*0.08), V(0.072,0.042,0.055), TOMATO if i == 3 else STEEL)
			push(V(-0.10,1.03,-0.14), RIGHT*-0.17)
			box(Vector3.ZERO, V(0.55,0.33,0.10), INK, 0.03)
			box(FWD*0.052, V(0.48,0.25,0.012), JADE)
			for i in 3:
				box(V(-0.16+i*0.12,0,0.062), V(0.074,0.13,0.01), MILK)
			pop()
			drum(V(0.305,0.75,0.08), 0.116, 0.069, WALNUT)
			oval(V(0.305,0.79,0.08), V(0.095,0.085,0.095), STRAW)
			drum(V(0.305,0.89,0.08), 0.033, 0.05, STRAW)
		"prep":
			box(V(0,0.78,-0.27), V(0.90,0.20,0.30), STEEL)
			for i in 3:
				var x := (i-1)*0.29
				box(V(x,0.89,-0.27), V(0.24,0.04,0.235), INK)
				for j in 3:
					oval(V(x+(j-1)*0.057,0.929,-0.27), V(0.06,0.078,0.098), [LEAF,TOMATO,BUTTER][i], 6, 3)
			box(V(0,0.735,0.14), V(0.73,0.065,0.37), PINE, 0.04)
			for i in 3:
				drum(V(-0.23+i*0.09,0.79+i*0.012,0.14), 0.117, 0.03, TOMATO)
			box(V(0.14,0.786,0.14), V(0.16,0.025,0.15), LIGHT)
			box(V(0.30,0.79,0.19), V(0.17,0.042,0.05), INK)

# Body origin at the soles. Limb origins at the hip / shoulder joint.
func person(style: int, role: String) -> void:
	var skin: Color = SKIN[style%4]
	var hair: Color = HAIR[(style+1)%4]
	var shirt: Color = SHIRTS[style%6]
	if role == "chef":
		shirt = MILK
	elif role == "grower":
		shirt = TOMATO
	box(UP*0.496, V(0.36,0.39,0.245), shirt, 0.054)
	box(UP*0.34, V(0.335,0.09,0.234), INK, 0.035)
	if role != "guest":
		var apron := TEAL if role == "chef" else GLASS
		box(V(0,0.48,0.13), V(0.27,0.36,0.025), apron)
		box(V(0,0.46,0.147), V(0.155,0.077,0.02), SPRUCE)
		for x in [-0.11,0.11]:
			box(V(x,0.66,0.039), V(0.05,0.10,0.20), apron)
	else:
		box(UP*0.51, V(0.363,0.064,0.25), MILK, 0.053)
	box(UP*0.851, V(0.425,0.381,0.395), skin, 0.085)
	box(V(0,1.014,-0.025), V(0.46,0.14,0.445), hair, 0.071)
	box(V(0,0.893,-0.145), V(0.427,0.21,0.156), hair, 0.046)
	for side in [-1,1]:
		oval(V(side*0.211,0.835,0), V(0.044,0.057,0.046), skin, 6, 3)
		box(V(side*0.091,0.85,0.203), V(0.039,0.067,0.02), INK, 0.006)
	box(V(0,0.755,0.20), V(0.072,0.019,0.013), WALNUT)
	if role == "chef":
		drum(UP*1.081, 0.235, 0.159, MILK)
		for i in 5:
			oval(UP*1.177 + RIGHT.rotated(UP, TAU*i/5)*0.141, V(0.153,0.126,0.15), MILK)
		oval(UP*1.197, V(0.16,0.16,0.16), MILK)
		box(V(0,0.691,0.117), V(0.34,0.056,0.096), TOMATO)
	elif role == "grower":
		drum(UP*1.06, 0.38, 0.046, STRAW, 12)
		drum(UP*1.145, 0.223, 0.15, BUTTER, 12, 0.168)
		drum(UP*1.11, 0.224, 0.048, WINE, 12)
	elif style%3 == 0:
		oval(UP*1.065, V(0.261,0.15,0.25), shirt)
		box(V(0,1.038,0.23), V(0.337,0.045,0.22), shirt, 0.06)
	elif style%3 == 1:
		oval(V(0,1.085,-0.155), V(0.15,0.15,0.15), hair)
	else:
		box(V(-0.086,0.981,0.178), V(0.207,0.104,0.079), hair, 0.034)

func arm(style: int, role: String) -> void:
	var cloth: Color = SHIRTS[style%6]
	if role != "guest":
		cloth = MILK if role == "chef" else TOMATO
	box(V(0,-0.066,0), V(0.118,0.179,0.167), cloth, 0.028)
	box(V(0,-0.22,0.014), V(0.103,0.164,0.127), SKIN[style%4], 0.022)

func leg() -> void:
	box(V(0,-0.113,0), V(0.125,0.24,0.142), IRON, 0.023)
	box(V(0,-0.248,0.036), V(0.145,0.103,0.217), INK, 0.026)

func cow(variant: int) -> void:
	box(V(0,0.615,0), V(0.69,0.586,1.11), MILK, 0.137)
	var spot := [INK,WOOD,INK][variant%3] as Color
	box(V(0,0.776,-0.181), V(0.708,0.297,0.339), spot, 0.047)
	box(V(0.159,0.84,0.212), V(0.352,0.172,0.234), spot, 0.046)
	for side in [-1,1]:
		box(V(side*0.345,0.575,side*0.232), V(0.027,0.219,0.254), spot, 0.012)
		for z in [-0.377,0.377]:
			box(V(side*0.216,0.214,z), V(0.16,0.37,0.165), MILK, 0.032)
			box(V(side*0.216,0.057,z), V(0.172,0.114,0.179), INK, 0.03)
	oval(V(0,0.318,-0.293), V(0.186,0.125,0.175), Color("ed9281"))
	box(V(0,0.715,0.438), V(0.614,0.49,0.078), TOMATO, 0.03)
	drum(V(0,0.432,0.575), 0.091, 0.106, STRAW, 7, 0.042)

func cow_head() -> void:
	box(FWD*0.17, V(0.548,0.466,0.427), MILK, 0.074)
	box(V(0.119,0.115,0.185), V(0.269,0.251,0.419), INK, 0.042)
	box(V(0,-0.122,0.384), V(0.493,0.213,0.223), Color("ee9d8f"), 0.064)
	for side in [-1,1]:
		box(V(side*0.127,0.065,0.398), V(0.102,0.115,0.027), MILK, 0.013)
		box(V(side*0.127,0.057,0.417), V(0.055,0.077,0.017), INK)
		box(V(side*0.104,-0.102,0.498), V(0.058,0.053,0.018), WALNUT)
		oval(V(side*0.312,0.125,0.132), V(0.138,0.075,0.082), INK, 7, 3)
		rod(V(side*0.184,0.21,0.129), V(side*0.264,0.351,0.13), 0.069, PLASTER, 6, 0.014)

func tail() -> void:
	rod(Vector3.ZERO, V(0,-0.442,-0.138), 0.028, MILK)
	oval(V(0,-0.446,-0.14), V(0.056,0.097,0.052), INK, 6, 3)

func crop(kind: String, ripe: bool) -> void:
	# One complete row; each row sways and scales around its own root.
	for i in 6:
		push(V((i-2.5)*0.704,0,0), UP*i*1.71)
		if kind == "maize":
			rod(Vector3.ZERO, UP*0.94, 0.042, LEAF, 5, 0.023)
			for j in 6:
				var y := 0.13+j*0.114
				push(UP*y, UP*j*2.45)
				var bend := V(0.21,0.23,0)
				rod(Vector3.ZERO, bend, 0.026, BUSH if j < 3 else LEAF, 4, 0.084)
				rod(bend, V(0.371,0.175,0), 0.084, LEAF, 4, 0.005)
				pop()
			if ripe:
				rod(UP*0.88, UP*1.19, 0.052, BUTTER, 5, 0.01)
				for x in [-1,1]:
					rod(V(x*0.061,0.454,0), V(x*0.204,0.801,0), 0.096, STRAW, 7, 0.047)
		else:
			for j in 5:
				var dir := RIGHT.rotated(UP,j*TAU/5)
				oval(dir*0.154 + UP*(0.18+0.028*j), V(0.19,0.15,0.182), BUSH if j%2 else LEAF, 6, 3)
				if ripe and j%2:
					oval(dir*0.126 + UP*0.404, V(0.095,0.071,0.094), MILK if j == 1 else VIOLET, 6, 3)
			if ripe:
				oval(V(0.18,0.069,0.196), V(0.108,0.094,0.146), PINE, 7, 3)
		pop()

func van() -> void:
	box(UP*0.325, V(0.882,0.292,1.762), TOMATO, 0.106)
	box(V(0,0.681,-0.317), V(0.893,0.686,1.098), MILK, 0.077)
	box(V(0,0.617,0.462), V(0.829,0.381,0.621), GLASS, 0.083)
	box(V(0,0.835,0.457), V(0.877,0.089,0.682), TOMATO, 0.08)
	box(V(0,0.24,0.892), V(0.819,0.093,0.09), STEEL, 0.04)
	box(V(0,0.357,0.886), V(0.31,0.093,0.035), INK)
	for side in [-1,1]:
		box(V(side*0.387,0.609,0.691), V(0.07,0.394,0.087), TOMATO)
		rod(V(side*0.282,0.377,0.86), V(side*0.282,0.377,0.91), 0.071, BUTTER)
		box(V(side*0.446,0.559,-0.337), V(0.019,0.098,0.918), TOMATO)
		for z in [-0.56,0.553]:
			rod(V(side*0.325,0.173,z), V(side*0.467,0.173,z), 0.175, INK, 12)
			rod(V(side*0.467,0.173,z), V(side*0.476,0.173,z), 0.087, LIGHT)
	burger(V(0,1.026,-0.315), 0.309)
