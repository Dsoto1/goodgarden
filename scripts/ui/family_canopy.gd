extends Control
## Painted once when the child opens the album. Every remembered person
## adds a blossom among the leaves, with no counter or progress meter.
var blooms := 0


func _ready() -> void:
	custom_minimum_size.y = 188
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var w := size.x
	var cx := w * 0.5
	var sky := UiStyle.card(Color("c4e7df"), 22)
	sky.border_color = Color("b4d9ce")
	draw_style_box(sky, Rect2(Vector2.ZERO, size))
	draw_circle(Vector2(w*0.17, 55), 34, Color("ffefab"))
	for side in [-1, 1]:
		for i in 3:
			draw_circle(Vector2(cx + side*(w*0.35 + 22*i), 72 - [0, 11, 2][i]), 17 + i, Color("fffbec"))
		draw_colored_polygon(PackedVector2Array([Vector2(cx, 170), Vector2(cx+side*w*0.30, 93), Vector2(cx+side*(w*0.5-4), 137), Vector2(cx+side*(w*0.5-4), 166)]), Color("92bca2"))
	var hill := PackedVector2Array()
	for i in 41:
		hill.append(Vector2(6+(w-12)*i/40, 151-17*sin(i*PI/40)))
	hill.append(Vector2(w-8, 179))
	hill.append(Vector2(8, 179))
	draw_colored_polygon(hill, Color("9ac36a"))
	for i in 9:
		var t := i * PI / 8
		var pos := Vector2(cx + 135*cos(t), 90-46*sin(t))
		draw_circle(pos, 43, Color("498462"))
		draw_circle(pos+Vector2(0,-8), 34, Color("7bb25f") if i%2 else Color("96bf5e"))
	var wood := Color("825136")
	draw_colored_polygon(PackedVector2Array([Vector2(cx-31,162),Vector2(cx-12,138),Vector2(cx-7,71),Vector2(cx+6,57),Vector2(cx+11,134),Vector2(cx+33,162)]), wood)
	for side in [-1,1]:
		draw_polyline(PackedVector2Array([Vector2(cx,125),Vector2(cx+side*42,96),Vector2(cx+side*102,78)]),wood,12,true)
		draw_line(Vector2(cx+side*40,98),Vector2(cx+side*56,51),wood,8,true)
		draw_line(Vector2(cx+side*66,88),Vector2(cx+side*88,114),wood,6,true)
		for j in 5:
			var pos := Vector2(cx + side*(18+j*30), 44 + j*10)
			draw_circle(pos, 25, Color("60964a"))
			draw_circle(pos-Vector2(4,8), 19, Color("acd461"))
		for i in 5:
			draw_circle(Vector2(cx+side*(56+41*i), 150+8*cos(i*4)), 4, Color("fff1b6"))
	Icon.draw(self,"bluebird", Rect2(cx+54,30,63,63))
	for i in mini(24,blooms):
		var angle := i*2.4
		var p := Vector2(cx-95, 53) if i == 0 else Vector2(cx + 132*cos(angle), 68 + 31*sin(angle))
		for j in 5:
			draw_circle(p + Vector2.from_angle(TAU*j/5)*8, 7, Color("fff2eb"))
		draw_circle(p, 6, Color("ec9f3e"))
