extends Node3D

@onready var hand: AnimatedSprite2D = $CanvasLayer/Control/AnimatedSprite2D
@onready var audio: AudioStreamPlayer = $HacPunchV1
var punch_active: bool = false

func _ready() -> void:
	hand.sprite_frames.set_animation_loop(&"Punch", false)
	hand.animation_finished.connect(_on_hand_animation_finished)
	hand.play(&"Idle")

func play_punch() -> void:
	if punch_active:
		return
	punch_active = true
	audio.play()
	hand.play(&"Punch")

func _on_hand_animation_finished() -> void:
	if hand.animation == &"Punch":
		hand.play(&"Idle")
		punch_active = false
