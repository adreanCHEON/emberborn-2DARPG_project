extends Node2D


func _ready() -> void:
	print("Emberborn main scene loaded")


## 테스트 편의용: ESC(quit 액션)를 누르면 게임 종료.
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("quit"):
		get_tree().quit()
