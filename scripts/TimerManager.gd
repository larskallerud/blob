class_name TimerManager
extends Node
## Precise run timer.
##
## Time is accumulated in fixed physics steps (120 Hz), so it is unaffected by
## frame-rate hiccups and automatically stops while the game is paused. When
## the finish line is crossed, the exact sub-step crossing moment is
## interpolated, giving millisecond accuracy.

signal started
signal stopped(final_time: float)

var running := false
var finished := false
var elapsed := 0.0


func _physics_process(delta: float) -> void:
	if running:
		elapsed += delta


func start() -> void:
	if running or finished:
		return
	running = true
	elapsed = 0.0
	started.emit()


## Stops the clock. `overshoot` is how many seconds ago the line was actually
## crossed within the current physics step (0 .. one step).
func stop(overshoot: float = 0.0) -> float:
	if not running:
		return elapsed
	running = false
	finished = true
	elapsed = maxf(0.0, elapsed - overshoot)
	stopped.emit(elapsed)
	return elapsed


func get_time() -> float:
	return elapsed
