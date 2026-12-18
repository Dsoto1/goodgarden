shader_type canvas_item;
#include "res://shaders/rose_pattern.gdshaderinc"

void fragment() {
	COLOR = rose(2.0 * UV - 1.0, false);
}
