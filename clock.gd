extends RefCounted

# The simulation advances in 10-minute blocks regardless of rendering speed.
const RATES := [0.0, 1.0, 5.0, 30.0, 240.0]
var speed := 1
var carry := 0.0
var until_event := false

func advance(delta: float, sim) -> int:
	if sim.s.lost or speed == 0:
		return 0
	carry += minf(delta,0.25) * RATES[speed]
	var steps := 0
	while carry >= 1.0:
		carry -= 1.0
		steps += 1
		var milestone = sim.tick()
		if sim.s.lost or sim.pause_requested or (until_event and milestone):
			change(0)
			break
	return steps

func change(value: int):
	speed = value
	carry = 0.0
	until_event = speed == 4
