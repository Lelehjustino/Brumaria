extends Node2D

# Small playable movement and interaction prototype. World coordinates are also screen coordinates.
const FLOOR_Y := 458.0
const GRAVITY := 1450.0
const JUMP_SPEED := -540.0
const WALK_SPEED := 245.0
const PLATFORMS := [Rect2(210, 365, 150, 20), Rect2(488, 300, 165, 20), Rect2(720, 365, 150, 20)]
const PODS := [Vector2(278, 330), Vector2(558, 265), Vector2(790, 330)]
const KEY_POS := Vector2(842, 337)
const DOOR_POS := Vector2(913, 427)

var player := Vector2(110, FLOOR_Y)
var velocity := Vector2.ZERO
var grounded := true
var facing := 1.0
var collected := [false, false, false]
var interaction_text := ""
var notice_time := 0.0
var time := 0.0
var jump_was_down := false
var interact_was_down := false
var evolved := false
var next_path_open := false
var key_collected := false
var door_open := false

func _ready() -> void:
	queue_redraw()

func _physics_process(delta: float) -> void:
	time += delta
	var axis := float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
	velocity.x = axis * WALK_SPEED
	if axis != 0:
		facing = sign(axis)
	var jump_down := Input.is_key_pressed(KEY_SPACE) or Input.is_action_pressed("ui_accept")
	if grounded and jump_down and not jump_was_down:
		velocity.y = JUMP_SPEED
		grounded = false
	velocity.y += GRAVITY * delta
	var old_y := player.y
	player += velocity * delta
	player.x = clampf(player.x, 24.0, 936.0)
	grounded = false
	if player.y >= FLOOR_Y:
		player.y = FLOOR_Y
		velocity.y = 0
		grounded = true
	for platform in PLATFORMS:
		if velocity.y >= 0 and old_y <= platform.position.y and player.y >= platform.position.y and player.x >= platform.position.x - 13 and player.x <= platform.end.x + 13:
			player.y = platform.position.y
			velocity.y = 0
			grounded = true
	var interact_down := Input.is_key_pressed(KEY_E) or Input.is_action_pressed("ui_select")
	if interact_down and not interact_was_down:
		_interact()
	jump_was_down = jump_down
	interact_was_down = interact_down
	if notice_time > 0:
		notice_time -= delta
	queue_redraw()

func _interact() -> void:
	if collected.count(true) == PODS.size():
		if not key_collected:
			if player.distance_to(KEY_POS) <= 62:
				key_collected = true
				evolved = true
				interaction_text = "Chave obtida! Seu poder despertou. Agora abra a porta."
			else:
				interaction_text = "A chave dourada esta no alto da ultima plataforma."
		else:
			if player.distance_to(DOOR_POS) <= 76:
				door_open = true
				next_path_open = true
				interaction_text = "Porta aberta! A proxima trilha esta liberada."
			else:
				interaction_text = "Chave em maos. Chegue perto da porta e pressione E."
		notice_time = 3.5
		return
	var nearest := -1
	var distance := 100000.0
	for i in range(PODS.size()):
		if collected[i]:
			continue
		var d := player.distance_to(PODS[i])
		if d < distance:
			distance = d
			nearest = i
	if nearest >= 0 and distance < 92:
		collected[nearest] = true
		interaction_text = "Semente-luz recolhida!  A trilha ganhou brilho."
	else:
		interaction_text = "Chegue perto de uma semente brilhante para interagir."
	notice_time = 2.5

func _draw() -> void:
	_draw_background()
	_draw_terrain()
	for i in range(PODS.size()):
		if not collected[i]:
			_draw_pod(PODS[i], time + i * 1.7)
	if collected.count(true) == PODS.size() and not key_collected:
		_draw_key()
	_draw_exit()
	_draw_player()
	_draw_ui()

func _draw_background() -> void:
	draw_rect(Rect2(0, 0, 960, 540), Color("101a2c"))
	# Distant layered hills and a soft moon.
	draw_circle(Vector2(792, 104), 42, Color("f3d99b", 0.13))
	draw_circle(Vector2(792, 104), 25, Color("f3d99b", 0.8))
	var hill := PackedVector2Array([Vector2(0, 365), Vector2(160, 240), Vector2(300, 354), Vector2(460, 220), Vector2(650, 355), Vector2(820, 250), Vector2(960, 335), Vector2(960, 540), Vector2(0, 540)])
	draw_colored_polygon(hill, Color("1b2b3c"))
	var far := PackedVector2Array([Vector2(0, 405), Vector2(130, 320), Vector2(280, 405), Vector2(430, 300), Vector2(620, 410), Vector2(790, 310), Vector2(960, 410), Vector2(960, 540), Vector2(0, 540)])
	draw_colored_polygon(far, Color("223747"))
	for i in range(48):
		var x := float((i * 173 + 41) % 950 + 5)
		var y := float((i * 97 + 23) % 275 + 24)
		draw_circle(Vector2(x, y), 1.2 + float(i % 3) * 0.35, Color(0.83, 0.9, 0.84, 0.35 + float(i % 4) * 0.12))

func _draw_terrain() -> void:
	draw_rect(Rect2(0, FLOOR_Y, 960, 82), Color("344b45"))
	draw_rect(Rect2(0, FLOOR_Y, 960, 9), Color("8ba47a"))
	for i in range(32):
		var x := float(i * 31)
		draw_line(Vector2(x, 477), Vector2(x + 9, 484), Color("526457"), 2.0)
	for r in PLATFORMS:
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, r.size.y), Color("405c54"))
		draw_rect(Rect2(r.position.x, r.position.y, r.size.x, 5), Color("b4c58b"))
		for x in range(int(r.position.x) + 12, int(r.end.x), 28):
			draw_line(Vector2(x, r.position.y + 9), Vector2(x + 7, r.position.y + 16), Color("637764"), 2.0)

func _draw_pod(pos: Vector2, phase: float) -> void:
	var bob := sin(phase * 2.2) * 4.0
	var p := pos + Vector2(0, bob)
	draw_circle(p, 21, Color(0.56, 0.92, 0.71, 0.11))
	draw_circle(p, 12, Color("a8f0b8"))
	draw_circle(p + Vector2(-2, -2), 5, Color("efffc5"))
	draw_line(p + Vector2(0, 9), p + Vector2(0, 18), Color("b8d88e"), 2.0)

func _draw_key() -> void:
	var bob := sin(time * 2.7) * 3.0
	var p := KEY_POS + Vector2(0, bob)
	draw_circle(p, 26, Color(0.96, 0.78, 0.33, 0.17))
	draw_circle(p, 17, Color(0.96, 0.78, 0.33, 0.12))
	draw_circle(p + Vector2(-7, -3), 6, Color("ffe18a"), false, 4.0)
	draw_line(p + Vector2(-2, 1), p + Vector2(12, 13), Color("ffe18a"), 5.0)
	draw_line(p + Vector2(7, 9), p + Vector2(11, 5), Color("ffe18a"), 3.0)
	draw_line(p + Vector2(10, 12), p + Vector2(14, 8), Color("ffe18a"), 3.0)
	draw_rect(Rect2(805, 290, 74, 25), Color(0.035, 0.06, 0.075, 0.88), true, 2)
	draw_string(ThemeDB.fallback_font, Vector2(814, 308), "CHAVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffe18a"))

func _draw_exit() -> void:
	var portal_color := Color("a8f0b8") if door_open else Color("c97862")
	draw_rect(Rect2(894, 397, 38, 61), Color("273b38"))
	if door_open:
		draw_rect(Rect2(899, 402, 28, 56), Color(0.66, 0.94, 0.72, 0.22), true)
		draw_rect(Rect2(899, 402, 28, 56), portal_color, false, 3.0)
		draw_circle(Vector2(913, 429), 11 + sin(time * 3.0) * 2.0, Color(0.66, 0.94, 0.72, 0.3))
	else:
		draw_rect(Rect2(899, 402, 28, 56), portal_color, false, 3.0)
		draw_circle(DOOR_POS, 5, Color("f3d99b") if key_collected else Color("d89b7b"))
	draw_rect(Rect2(872, 372, 82, 20), Color(0.035, 0.06, 0.075, 0.88), true, 2)
	draw_string(ThemeDB.fallback_font, Vector2(879, 387), "PORTA ABERTA" if door_open else "PORTA FECHADA", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color("a8f0b8") if door_open else Color("f0b19a"))

func _draw_player() -> void:
	var x := player.x
	var y := player.y
	_draw_shadow_ellipse(Vector2(x, y + 2), Vector2(19, 5), Color(0, 0, 0, 0.25))
	# Original little wanderer: teal cloak, amber face, leaf crest.
	draw_colored_polygon(PackedVector2Array([Vector2(x - 12, y - 25), Vector2(x + 12, y - 25), Vector2(x + 16, y - 5), Vector2(x, y + 1), Vector2(x - 16, y - 5)]), Color("57b9a2"))
	draw_circle(Vector2(x, y - 30), 12, Color("efbd77"))
	draw_colored_polygon(PackedVector2Array([Vector2(x - 10, y - 39), Vector2(x - 4, y - 52), Vector2(x + 2, y - 40), Vector2(x + 8, y - 50), Vector2(x + 11, y - 37)]), Color("a8d785"))
	if evolved:
		draw_colored_polygon(PackedVector2Array([Vector2(x - 13, y - 40), Vector2(x - 8, y - 59), Vector2(x, y - 44), Vector2(x + 8, y - 61), Vector2(x + 14, y - 40)]), Color("f3d99b"))
		draw_circle(Vector2(x, y - 30), 17, Color(0.66, 0.94, 0.72, 0.13))
	draw_circle(Vector2(x + facing * 4, y - 31), 1.6, Color("172a31"))
	draw_line(Vector2(x - 7, y - 5), Vector2(x - 9, y), Color("e9d6a6"), 3.0)
	draw_line(Vector2(x + 7, y - 5), Vector2(x + 9, y), Color("e9d6a6"), 3.0)

func _draw_shadow_ellipse(center: Vector2, radii: Vector2, color: Color) -> void:
	var points := PackedVector2Array()
	for i in range(20):
		var angle := TAU * float(i) / 20.0
		points.append(center + Vector2(cos(angle) * radii.x, sin(angle) * radii.y))
	draw_colored_polygon(points, color)

func _draw_ui() -> void:
	draw_rect(Rect2(20, 18, 316, 78), Color(0.045, 0.07, 0.105, 0.82), true, 12)
	draw_string(ThemeDB.fallback_font, Vector2(38, 45), "BRUMARIA  /  TRILHA DO CREPUSCULO", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e4e9cb"))
	var status := "Sementes %d/3   Chave %s   Porta %s" % [collected.count(true), "OK" if key_collected else "--", "ABERTA" if door_open else "FECHADA"]
	draw_string(ThemeDB.fallback_font, Vector2(38, 72), status, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f3d99b") if key_collected else Color("a8f0b8"))
	draw_rect(Rect2(20, 485, 495, 36), Color(0.045, 0.07, 0.105, 0.76), true, 8)
	var help_text := "A/D ou setas: mover    ESPACO: pular    E: interagir"
	if collected.count(true) == PODS.size() and not key_collected:
		help_text = "3/3 sementes! Suba a ultima plataforma e pressione E junto a chave."
	elif key_collected and not door_open:
		help_text = "Chave obtida: va ate a porta vermelha e pressione E para abrir."
	elif door_open:
		help_text = "Porta aberta! A passagem para a proxima trilha esta liberada."
	draw_string(ThemeDB.fallback_font, Vector2(34, 509), help_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e4e9cb"))
	if notice_time > 0:
		draw_rect(Rect2(552, 485, 388, 36), Color(0.045, 0.07, 0.105, 0.86), true, 8)
		draw_string(ThemeDB.fallback_font, Vector2(566, 509), interaction_text, HORIZONTAL_ALIGNMENT_LEFT, 360, 13, Color("f3d99b"))
