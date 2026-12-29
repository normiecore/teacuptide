class_name Bite
extends RefCounted
## Somebody at the other end of a line. They come near, nudge it a few times, and pull. A pull is over in a moment, and
## then they come back, for as long as the line is left there. Whoever owns the line shows it: `near`, `dip`, and `felt`
## for each nudge, which is where a phone is given a small tap. Missing one costs nothing.

enum { AWAY, COMING, NUDGING, PULLING, LEAVING }

const COMES := 1.8  ## Seconds from being seen to the first nudge.
const PULLS := 1.5  ## How long a pull lasts,
const LATE := 0.25  ## and how much later a thumb still counts, since nobody taps what they haven't felt yet.
const LEAVES := 1.6

var follows := false  ## Somebody else's phone says when: told().
var stage := AWAY
var near := 0.0  ## 0 nowhere to be seen, 1 right at the line.
var dip := 0.0  ## How far the line is drawn down, 0 to 1.
var round := 0.0  ## Where on its circle it is, in radians.
var _t := 0.0
var _wait := 1.0
var _left := 0
var _missed := 0
var _knock := 0.0
var _since := 9.0  ## Seconds since the last pull began.
var _felt: Callable


## `felt` is given how strong each nudge is, 0 to 1. A pull is 1.
func _init(felt: Callable) -> void:
	_felt = felt


## The line has just been let down.
func begin(first := 1.4) -> void:
	stop()
	_wait = first
	_missed = 0
	round = randf() * TAU


func stop() -> void:
	stage = AWAY
	near = 0.0
	dip = 0.0
	_t = 0.0
	_knock = 0.0
	_since = 9.0


## Whether a touch just now would be a quick one.
func in_time() -> bool:
	return _since < PULLS + LATE


func step(dt: float) -> void:
	_t += dt
	_since += dt
	_knock = move_toward(_knock, 0.0, dt / 0.45)
	round += dt * lerpf(0.9, 1.7, near) * (0.25 if stage == PULLING else 1.0)
	var to := 0.0
	match stage if not follows else -1:
		AWAY:
			if _t >= _wait:
				_go(COMING)
		COMING:
			to = 0.75
			if _t >= COMES:
				_left = randi_range(2, 4)
				_wait = 0.0
				_go(NUDGING)
		NUDGING:
			to = 0.85
			if _t >= _wait:
				_t = 0.0
				_left -= 1
				if _left < 0:
					_go(PULLING)
					_since = 0.0
					_felt.call(1.0)
				else:
					_wait = randf_range(0.65, 1.5)
					_knock = 1.0
					_felt.call(randf_range(0.25, 0.5))
		PULLING:
			to = 1.0
			if _t >= PULLS:
				_go(LEAVING)
		LEAVING:
			if _t >= LEAVES:
				_missed += 1
				_wait = randf_range(3.0, 6.0) * minf(_missed, 4.0)  # Whoever lets it be is left in peace more and more.
				_go(AWAY)
	if follows:
		to = [0.0, 0.75, 0.85, 1.0, 0.0][stage]
	near = move_toward(near, to, dt / (0.35 if stage == PULLING else 1.6))
	var want := 0.30 * sin(_knock * PI)
	if stage == PULLING:
		want = 0.86 + 0.14 * sin(_t * 17.0)
	dip = lerpf(dip, want, 1.0 - exp(-dt * (16.0 if stage == PULLING else 11.0)))


func _go(where: int) -> void:
	stage = where
	_t = 0.0


## What it does on the phone that settles it. With `hard`, a nudge.
func told(what: int, hard: float) -> void:
	if what != stage:
		_go(what)
		if what == PULLING:
			_since = 0.0
			_felt.call(1.0)
	if what == NUDGING and hard > 0.0:
		_knock = 1.0
		_felt.call(hard)
