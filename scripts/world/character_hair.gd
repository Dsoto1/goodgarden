extends RefCounted
## All static hair is baked into the head with its hat and accessories.

const Child := preload("res://scripts/world/child_hair.gd")
const Villager := preload("res://scripts/world/villager_hair.gd")


static func style(head: Node3D, look: Dictionary) -> void:
	if look.has("gender") or look.get("height", 1.0) < 0.92:
		Child.new().style(head, look)
	else:
		Villager.new().style(head, look)
