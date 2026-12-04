extends Node3D

# Simple demo: spin the player capsule so you can see the scene is alive.
func _process(delta: float) -> void:
	$Player.rotate_y(delta * 0.5)
