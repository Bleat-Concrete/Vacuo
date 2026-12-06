extends Node

## Isolated signal-tuner lab. Spaceflight is a separate feature.


func _ready() -> void:
	var tuner := $SignalTuner
	if tuner and tuner.has_method("open_tuner"):
		tuner.standalone = true
		tuner.open_tuner()
