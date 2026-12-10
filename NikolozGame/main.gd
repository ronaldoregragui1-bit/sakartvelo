extends Node2D

const W := 960.0
const H := 540.0
const BOX := Rect2(260, 250, 440, 220)
const WHITE := Color(0.94, 0.93, 0.88)
const RED := Color(0.92, 0.22, 0.25)
const GOLD := Color(1.0, 0.78, 0.28)

enum Mode { TITLE, STORY, BATTLE, END }
var mode: Mode = Mode.TITLE
var story_index := 0
var hp := 20
var max_hp := 20
var enemy_hp := 30
var enemy_max_hp := 30
var soul := Vector2(480, 360)
var bullets: Array[Dictionary] = []
var attack_timer := 0.0
var wave_timer := 0.0
var invuln := 0.0
var selected := 0
var message := ""
var victory := false
var time_alive := 0.0
var ending_text := ""

var story := [
	"Nikoloz was twelve when the road home disappeared.",
	"The mountains were quiet. Then the distant sky turned orange.",
	"His mother pressed a small red scarf into his hands.",
	"'Find your uncle in the next village. Keep moving, Niko.'",
	"He promised he would return. He did not know when.",
	"At the old stone bridge, a frightened soldier blocked the road.",
	""Nobody passes," the soldier said. "Turn back."",
	"Nikoloz took a breath. He would not abandon the people waiting ahead."
]

func _ready() -> void:
	get_window().size = Vector2i(960, 540)
	queue_redraw()

func _process(delta: float) -> void:
	time_alive += delta
	invuln = maxf(0.0, invuln - delta)
	if mode == Mode.BATTLE:
		_process_battle(delta)
	queue_redraw()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_accept") or (event is InputEventJoypadButton and event.pressed and event.button_index in [0, 2]):
		_confirm()
	elif event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == 1):
		if mode == Mode.BATTLE:
			selected = (selected + 1) % 2
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_confirm()
		elif event.keycode == KEY_LEFT or event.keycode == KEY_A:
			selected = 0
		elif event.keycode == KEY_RIGHT or event.keycode == KEY_D:
			selected = 1

func _confirm() -> void:
	match mode:
		Mode.TITLE:
			mode = Mode.STORY
		Mode.STORY:
			story_index += 1
			if story_index >= story.size():
				mode = Mode.BATTLE
				message = "The soldier raises his weapon. Stay alive!"
		Mode.BATTLE:
			if selected == 0:
				enemy_hp -= 10
				message = "NIKOLOZ strikes with courage!"
				if enemy_hp <= 0:
					_win()
				else:
					_start_wave()
			else:
				if enemy_hp <= 10:
					_win()
				else:
					message = "Nikoloz lowers his hands. The soldier hesitates..."
					_start_wave()
		Mode.END:
			get_tree().reload_current_scene()

func _start_wave() -> void:
	bullets.clear()
	soul = Vector2(480, 360)
	wave_timer = 0.0
	attack_timer = 0.0

func _process_battle(delta: float) -> void:
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A): move.x -= 1
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D): move.x += 1
	if Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_W): move.y -= 1
	if Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S): move.y += 1
	for device in Input.get_connected_joypads():
		var axis := Vector2(Input.get_joy_axis(device, JOY_AXIS_LEFT_X), Input.get_joy_axis(device, JOY_AXIS_LEFT_Y))
		if axis.length() > 0.18: move = axis
	soul += move.normalized() * 245.0 * delta
	soul.x = clampf(soul.x, BOX.position.x + 14, BOX.end.x - 14)
	soul.y = clampf(soul.y, BOX.position.y + 14, BOX.end.y - 14)
	wave_timer += delta
	attack_timer += delta
	if attack_timer > 0.62:
		attack_timer = 0
		var side := randi_range(0, 3)
		var pos := Vector2(BOX.position.x + randf_range(0, BOX.size.x), BOX.position.y + randf_range(0, BOX.size.y))
		var target := (soul - pos).normalized()
		var speed := randf_range(125, 185)
		bullets.append({"p": pos, "v": target * speed, "r": 7.0})
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b.p += b.v * delta
		if not BOX.grow(24).has_point(b.p):
			bullets.remove_at(i)
			continue
		if b.p.distance_to(soul) < 17 and invuln <= 0:
			hp -= 2
			invuln = 0.7
			if hp <= 0:
				hp = 0
				ending_text = "The road goes quiet. But your story is not over."
				mode = Mode.END
		bullets[i] = b
	if wave_timer > 5.2:
		_start_wave()
		message = "Your turn! Choose FIGHT or MERCY."

func _win() -> void:
	victory = true
	mode = Mode.END
	ending_text = "The soldier steps aside. The road is open.\nNikoloz runs toward the lights of the village.\nTO BE CONTINUED..."

func _draw() -> void:
	draw_rect(Rect2(0, 0, W, H), Color("#101323"))
	_draw_mountains()
	match mode:
		Mode.TITLE: _draw_title()
		Mode.STORY: _draw_story()
		Mode.BATTLE: _draw_battle()
		Mode.END: _draw_ending()

func _draw_mountains() -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(0,205),Vector2(170,65),Vector2(310,205)]), Color("#29364c"))
	draw_colored_polygon(PackedVector2Array([Vector2(180,205),Vector2(390,35),Vector2(610,205)]), Color("#35445a"))
	draw_colored_polygon(PackedVector2Array([Vector2(520,205),Vector2(760,55),Vector2(960,205)]), Color("#26374b"))
	draw_rect(Rect2(0, 205, W, 335), Color("#171d2b"))

func _txt(s: String, x: float, y: float, size: int = 22, color: Color = WHITE) -> void:
	draw_string(ThemeDB.fallback_font, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_title() -> void:
	_txt("A STORY FROM GEORGIA", 330, 95, 20, GOLD)
	_txt("N I K O L O Z", 260, 205, 64, WHITE)
	_txt("THE LAST ROAD HOME", 345, 250, 24, GOLD)
	_draw_boy(Vector2(480, 330), 1.4)
	_txt("PRESS A / ENTER TO BEGIN", 340, 465, 22)
	_txt("Move: joystick / WASD     Confirm: A     Back: B", 210, 510, 16, Color("#aab2c5"))

func _draw_boy(at: Vector2, scale: float = 1.0) -> void:
	draw_rect(Rect2(at.x-10*scale, at.y-24*scale, 20*scale, 26*scale), Color("#d9a06e"))
	draw_rect(Rect2(at.x-12*scale, at.y-2*scale, 24*scale, 23*scale), Color("#b83d43"))
	draw_rect(Rect2(at.x-11*scale, at.y+19*scale, 9*scale, 15*scale), Color("#252b3b"))
	draw_rect(Rect2(at.x+2*scale, at.y+19*scale, 9*scale, 15*scale), Color("#252b3b"))
	draw_rect(Rect2(at.x-11*scale, at.y-29*scale, 22*scale, 8*scale), Color("#392b28"))

func _draw_story() -> void:
	_draw_boy(Vector2(480, 300), 1.5)
	draw_rect(Rect2(55, 365, 850, 130), Color("#090b14"))
	draw_rect(Rect2(55, 365, 850, 130), WHITE, false, 3)
	_txt("NIKOLOZ", 85, 405, 20, GOLD)
	if story_index < story.size():
		_txt(story[story_index], 85, 445, 21)
	_txt("A / ENTER  NEXT", 700, 475, 15, Color("#b9c3d6"))

func _draw_battle() -> void:
	_txt("THE OLD BRIDGE", 385, 55, 25, GOLD)
	_txt("THE SOLDIER", 405, 100, 20)
	draw_rect(Rect2(370, 118, 220, 15), Color("#4b2930"))
	draw_rect(Rect2(370, 118, 220 * maxf(0.0, float(enemy_hp) / enemy_max_hp), 15), RED)
	draw_rect(BOX, WHITE, false, 4)
	for b in bullets:
		draw_circle(b.p, b.r, GOLD)
	if invuln <= 0 or int(time_alive * 14) % 2 == 0:
		draw_colored_polygon(PackedVector2Array([soul+Vector2(0,-12),soul+Vector2(12,0),soul+Vector2(0,12),soul+Vector2(-12,0)]), RED)
	_txt(message, 150, 225, 17, GOLD)
	_txt("NIKOLOZ", 110, 510, 20)
	draw_rect(Rect2(235, 490, 180, 17), Color("#492b35"))
	draw_rect(Rect2(235, 490, 180 * float(hp) / max_hp, 17), Color("#df4c52"))
	_txt("HP %d / %d" % [hp, max_hp], 430, 506, 17)
	var fight_color := GOLD if selected == 0 else WHITE
	var mercy_color := GOLD if selected == 1 else WHITE
	_txt("[ FIGHT ]", 650, 505, 19, fight_color)
	_txt("[ MERCY ]", 790, 505, 19, mercy_color)
	_txt("DODGE WITH JOYSTICK / ARROWS", 335, 535, 14, Color("#aab2c5"))

func _draw_ending() -> void:
	_txt("NIKOLOZ", 390, 180, 48, GOLD)
	for i in ending_text.split("\n").size():
		_txt(ending_text.split("\n")[i], 220, 260 + i * 38, 22)
	_txt("PRESS A TO PLAY AGAIN", 350, 465, 20)
