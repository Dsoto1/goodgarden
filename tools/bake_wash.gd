extends SceneTree
## Offline data for the storybook shaders. Run with Godot 4.3 --headless
## --script res://tools/bake_wash.gd. No runtime painting or generated noise.
## R carries pigment pools, G follows the brush tip, B has short leaf strokes.

const SIZE := 256
var rng := RandomNumberGenerator.new()
var sheet := Image.create(SIZE, SIZE, false, Image.FORMAT_RGB8)


func _init() -> void:
	rng.seed = 31032
	sheet.fill(Color(.5,.5,.5))
	for i in 480:
		stroke(0, rng.randf_range(12, 38), rng.randf_range(6, 19), rng.randf_range(-.92,.62))
	for i in 4800:
		stroke(1, rng.randf_range(4, 13), rng.randf_range(1.1, 3.0), rng.randf_range(-.66,.03))
	for i in 880:
		stroke(2, rng.randf_range(2, 6), rng.randf_range(.82, 1.45), rng.randf_range(-1.5,.72))
	var result := sheet.save_png("res://assets/pigment.png")
	quit(result)


func stroke(channel: int, length: float, width: float, angle: float) -> void:
	var center := Vector2i(rng.randi_range(0, SIZE-1), rng.randi_range(0, SIZE-1))
	var across := Vector2.from_angle(angle)
	var along := across.orthogonal()
	var shade := rng.randf_range(0.04,0.96)
	var extent := ceili(length+width)
	var bend := rng.randf_range(-0.28,0.28)
	for y in range(-extent, extent+1):
		for x in range(-extent, extent+1):
			var d := Vector2(x,y)
			var t := d.dot(across)/length
			var h := d.dot(along)/width + bend*t*t
			var r := t*t+h*h
			if r >= 1.0:
				continue
			var p := Vector2i(posmod(center.x+x, SIZE), posmod(center.y+y, SIZE))
			var colour := sheet.get_pixelv(p)
			var coverage := (1.0-smoothstep(.55,1.0,r)) * (.75 if channel != 2 else .97)
			colour[channel] = lerpf(colour[channel],shade,coverage)
			sheet.set_pixelv(p, colour)
