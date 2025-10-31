extends Node
## Utility class for common UI pulse animation effects
## Provides consistent pulsing behavior across UI elements

class_name PulseAnimation


## Calculate pulse value using sine wave
## Returns a value between 0.0 and 1.0 based on time
static func get_pulse_value(pulse_time: float, speed: float = 2.0) -> float:
	return (sin(pulse_time * speed) + 1.0) / 2.0


## Update pulse time counter (call this in _process)
## Returns the updated pulse_time value
static func update_pulse_time(current_time: float, delta: float, speed: float = 2.0) -> float:
	return current_time + delta * speed


## Get pulse value directly from delta (convenience method)
## Pass in your pulse_time variable and it will return both the new time and the pulse value
static func pulse(pulse_time: float, delta: float, speed: float = 2.0) -> Dictionary:
	var new_time := pulse_time + delta * speed
	var value := (sin(new_time) + 1.0) / 2.0
	return {"time": new_time, "value": value}
