# SPDX-License-Identifier: MIT
extends Node

const SCORE := preload("res://audio/olive_shade.wav")
const PLACES := [
	preload("res://audio/taverna.wav"),
	preload("res://audio/grove.wav"),
	preload("res://audio/herd.wav"),
	preload("res://audio/office.wav"),
]
const CUES := {
	"click": preload("res://audio/click.wav"),
	"cash": preload("res://audio/cash.wav"),
	"build": preload("res://audio/build.wav"),
	"error": preload("res://audio/error.wav"),
	"goal": preload("res://audio/goal.wav"),
	"alert": preload("res://audio/alert.wav"),
}

var _score: AudioStreamPlayer
var _beds: Array[AudioStreamPlayer] = []
var _cues: Dictionary[String, AudioStreamPlayer] = {}
var _weights := [0.0, 0.0, 0.0, 0.0]
var _place := 0
var _music := 0.65
var _effects := 0.8


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_score = _player(SCORE, true)
	for track in PLACES:
		_beds.append(_player(track, true))
	for cue in CUES:
		_cues[cue] = _player(CUES[cue], false)
		_cues[cue].max_polyphony = 3
	_weights[_place] = 1.0
	levels(_music, _effects)
	_score.play()
	# Keep the short beds running so visits don't restart the same bird or cow.
	for bed in _beds:
		bed.play()
	set_process(false)


func _player(track: AudioStreamWAV, looped: bool) -> AudioStreamPlayer:
	if looped:
		track.loop_begin = 0
		track.loop_end = roundi(track.get_length() * track.mix_rate)
		track.loop_mode = AudioStreamWAV.LOOP_FORWARD
	var player := AudioStreamPlayer.new()
	player.stream = track
	add_child(player)
	return player


func location(place: int) -> void:
	if place == _place or place < 0 or place >= PLACES.size():
		return
	_place = place
	set_process(true)


func levels(music: float, effects: float) -> void:
	_music = clampf(music, 0.0, 1.0)
	_effects = clampf(effects, 0.0, 1.0)
	if not _score:
		return
	_score.volume_linear = _music
	for player in _cues.values():
		player.volume_linear = _effects
	_mix_beds()


func play(cue: String) -> void:
	if _effects > 0.0 and _cues.has(cue):
		_cues[cue].play()


func _process(delta: float) -> void:
	# Interpolate power, preserving the current mix even on a mid-fade switch.
	var fade := minf(1.0, delta / 0.18)
	for i in _beds.size():
		var target := 1.0 if i == _place else 0.0
		_weights[i] = lerpf(_weights[i], target, fade)
	if _weights[_place] >= 0.999:
		_weights.fill(0.0)
		_weights[_place] = 1.0
		set_process(false)
	_mix_beds()


func _mix_beds() -> void:
	for i in _beds.size():
		_beds[i].volume_linear = sqrt(_weights[i]) * _effects
