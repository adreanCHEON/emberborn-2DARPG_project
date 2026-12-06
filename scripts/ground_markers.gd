extends Node2D
## 땅 위에 일정 간격으로 거리 눈금과 숫자를 깐다 (이동 확인용 임시 표시).

@export var spacing: float = 200.0
@export var from_x: float = -3000.0
@export var to_x: float = 3000.0
@export var ground_y: float = 600.0
@export var tick_color: Color = Color(0.9, 0.85, 0.75, 1)


func _ready() -> void:
	var x := from_x
	while x <= to_x:
		var tick := ColorRect.new()
		tick.color = tick_color
		tick.position = Vector2(x - 1.0, ground_y)
		tick.size = Vector2(2, 14)
		add_child(tick)

		var label := Label.new()
		label.text = "%d" % x
		label.modulate = tick_color
		label.position = Vector2(x - 20.0, ground_y + 16.0)
		label.size = Vector2(40, 20)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(label)
		x += spacing
