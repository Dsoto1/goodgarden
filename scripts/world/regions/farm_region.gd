class_name FarmRegion
extends FarRegion
## The farmlands south of the valley: golden wheat fields in strips, a
## windmill, a farmhouse and barn, and three animal pastures.
## Mrs. Hannah welcomes children in spring, long before the harvest.


const Snack := preload("res://scripts/world/farm_snack.gd")
const Young := preload("res://scripts/world/pasture_young.gd")
const FarmArt := preload("res://scripts/world/farm_art.gd")
const Fronts := preload("res://scripts/world/doorfronts.gd")


func build() -> void:
	area = Rect2(-26, -24, 52, 48)
	lay_ground(Vector3(0, 0, -21.0), PI)
	# Arrive from the valley side (north) looking south over the fields. The
	# farm lane runs south; a cross track leads to the meadow and the fields.
	add_clearing(Vector3(.53, 0, -22), Vector2(4.1, 4.6))
	# Meet the road head-on at the yard sill instead of poking a round
	# spur of path out into the grass on the inside of the last bend.
	path([Vector3(0, 0, -19.76), Vector3(0.5, 0, -14.0), Vector3(-0.5, 0, -2.0), Vector3(0, 0, 9.2), Vector3(1.7, 0, 11.6), Vector3(5.6, 0, 12.6), Vector3(8, 0, 13.0), Vector3(9.6, 0, 14.4)], 2.4, "path")
	path([Vector3(-18.0, 0, -2.6), Vector3(-11.0, 0, 0.0), Vector3(0, 0, 0), Vector3(12.5, 0, 0.0), Vector3(17.7, 0, -1.1), Vector3(17.4, 0, -7.2)], 2.0, "path")
	# The branches end at a doorstep or an open gate. The broad central
	# lane still carries the parade straight to the pastures.
	path([Vector3(0, 0, -19), Vector3(-1.8, 0, -17.2), Vector3(-3.5, 0, -16.9)], 1.34)
	path([Vector3(-.38, 0, -5.7), Vector3(-4.3, 0, -6.1), Vector3(-5.38, 0, -6.89)], 1.32)
	path([Vector3(0, 0, 7.14), Vector3(3.9, 0, 8.34), Vector3(5.32, 0, 8.02), Vector3(6.28, 0, 7.4)], 1.33)
	path([Vector3(-10, 0, 0), Vector3(-10.7, 0, 1.7), Vector3(-11, 0, 3.75)], 1.74)
	path([Vector3(12.5, 0, 0), Vector3(13, 0, 1.4), Vector3(13, 0, 3.35)], 1.66)
	# Leave the centre and the sunny meadows for animals. The old grain
	# strips at the mill and beyond the horse paddock keep their sheaves.
	for f: Array in [[Vector3(-14.0, 0, -9.0), 0.0], [Vector3(-13.0, 0, 17.2), 0.0]]:
		CraftedProps.grain_field(self, f[0], Vector2(12, 7), f[1], int(f[0].x * 3 + f[0].z))
		add_clearing(f[0], Vector2(12.5, 7.5))
	Props.place(self, "grain_field", Vector3(-2.0, 0, 18.0), 0.2)
	Fronts.place(self, 12, "windmill")
	# Mrs. Hannah's farmhouse by the lane, its door facing the farmyard.
	var house := Vector3(-6.5, 0, -17.8)
	var cottage := CraftedProps.cottage(self, house, PI / 2.0, 41, Vector2(5.0, 4.4), "roof_red")
	FarmArt.welcome(self, cottage)
	FarmArt.fork(self, Vector3(-2.45, 0, 1.92))
	add_clearing(house, Vector2(6.0, 7.0))
	RoomRegion.cottage_door(self, house, PI / 2.0, Vector2(5.0, 4.4), "Go into the farmhouse", "farmhouse", "farmlands_house_door")
	# The farmyard north-east of the lane: the big barn and silo, the hen
	# house, the well and the farm cart.
	Fronts.place(self, 13, "barn_big")
	for wing: float in [-1.1, 1.1]:
		doorways.append(Vector3(12.0 + wing, 0, -21.1)) # its door is wide
	Fronts.place(self, 14, "silo")
	Props.place(self, "barn_small", Vector3(20.5, 0, -9.0), -PI / 2.0, 0.8)
	Fronts.hen_loft(Props.place(self, "chicken_coop", Vector3(6.0, 0, -7.0), PI))
	Props.place(self, "farm_well", Vector3(4.0, 0, -12.0), 0.4)
	for c: Array in [["apple_crate", Vector3(3.4, 0, -4.4)], ["carrot_crate", Vector3(4.6, 0, -4.2)], ["apple_barrel", Vector3(2.4, 0, -4.8)], ["town_cart_high", Vector3(9.0, 0, -11.0)], ["firewood", Vector3(16.0, 0, -12.0)]]:
		Props.place(self, str(c[0]), c[1], c[1].x)
	# The autumn's pumpkins and cabbages, piled by the farmyard path.
	for p: Array in [["food_pumpkin", Vector3(11.0, 0, -5.0)], ["food_pumpkin", Vector3(11.7, 0, -4.4)], ["food_pumpkin", Vector3(11.3, 0.62, -4.7)],
			["food_cabbage", Vector3(10.2, 0, -4.2)], ["food_cabbage", Vector3(12.4, 0, -5.3)]]:
		Props.place(self, str(p[0]), p[1], (p[1] as Vector3).x * 2.0, 1.6)
	Props.fence(self, "fence_wood", Vector3(3.0, 0, -9.5), Vector3(3.0, 0, -5.4))
	Props.fence(self, "fence_wood", Vector3(3.0, 0, -9.5), Vector3(9.0, 0, -9.5))
	for h: Vector3 in [Vector3(-19.5, 0, 5.0), Vector3(-20.1, 0, 7.5), Vector3(21.0, 0, 8.0)]:
		CraftedProps.haystack(self, h)
	for b: Array in [[Vector3(14.6, 0, -12.6), 0.4], [Vector3(15.8, 0, -13.2), -0.3], [Vector3(-7.0, 0, -4.0), 0.2]]:
		CraftedProps.hay_bale(self, b[0], b[1])
	CraftedProps.scarecrow(self, Vector3(-14.0, 0, -9.0), 0.4)
	CraftedProps.scarecrow(self, Vector3(-10.0, 0, 16.0), PI - 0.3)
	_cows()
	_horse()
	_pigs()
	for i in 4:
		var hen := Wanderer.new().setup(AnimalModel.make("chicken"), 920 + i)
		hen.position = Vector3(5.0 + i * 0.6, 0, -6.4)
		hen.radius = 1.6
		hen.set_meta(&"animal_kind", "hen")
		add_child(hen)
		AnimalMoments.pettable(hen, "Pet the hen", ["A little cluck. She fluffs up her feathers."], "hens", -7.0)
	PenSign.make(self, "farm_hens", Vector3(7.45, 0, -9.95), 0.0, Vector3(7.9, 0, -8.6))
	var worker := {"person": "fieldhand", "sleeves": "rolled", "hat_band": "cloth_red", "eyes": "iris_hazel", "vest": "cloth_brown", "skin": "skin_4", "hair": "hair_black", "hair_style": "short", "shirt": "cloth_cream", "pants": "cloth_blue", "hat": "straw", "height": 1.0}
	passerby(worker, Vector3(-13.0, 0, -3.2), 901, 1.2)
	neighbour("hannah", Vector3(2.0, 0, -6.0), 0.8)
	add_anchor("farm_hannah", Vector3(2.0, 0, -6.0), PI)
	ring_of_trees(["tree_a", "grove_a_small", "tree_b"], 18, 0.6, 71)
	# The south windbreak stands beyond the last rails. Keep the skyline
	# low in the gap between the wheat and the pigs.
	for t: Array in [["grove_a_medium", -20.6, 22.5, 1.55], ["tree_b", -11.5, 23.0, 2.05],
			["grove_b_medium", -4.9, 22.7, 1.38], ["tree_a", 7.7, 23.45, 1.86],
			["grove_a_medium", 16.7, 22.9, 1.52], ["tree_b", 19.9, 21.75, 1.37]]:
		Props.place(self, t[0], Vector3(t[1], 0, t[2]), t[1], t[3])
	add_activity_focus(Vector3(0, 0.8, -4.0))


## All the animals can be reached on foot through the north rail, where
## the word board and a snack hang to either side. The cows also keep the
## big west gate for the hay cart. Both of their boards call the same herd.
func _rails(left: float, right: float, front: float, back: float, gate: float, hay_gate := false) -> void:
	Props.fence(self, "fence_wood", Vector3(left, 0, front), Vector3(gate - .97, 0, front))
	Props.fence(self, "fence_wood", Vector3(gate + .97, 0, front), Vector3(right, 0, front))
	Props.fence(self, "fence_wood", Vector3(left, 0, back), Vector3(right, 0, back))
	Props.fence(self, "fence_wood", Vector3(right, 0, front), Vector3(right, 0, back))
	CraftedProps.fold_gate(self, Vector3(gate, 0, front), 0, true)
	if hay_gate:
		Props.fence(self, "fence_wood", Vector3(left, 0, front), Vector3(left, 0, 5.5))
		Props.fence(self, "fence_wood", Vector3(left, 0, 8.5), Vector3(left, 0, back))
	else:
		Props.fence(self, "fence_wood", Vector3(left, 0, front), Vector3(left, 0, back))


func _cows() -> void:
	_rails(6, 23, 3, 10.8, 13, true)
	CraftedProps.water_trough(self, Vector3(20.5, 0, 5.0), PI / 2.0)
	var cows: Array[Wanderer] = []
	for i in 3:
		var cow := Wanderer.new().setup(AnimalModel.make("cow"), 910 + i)
		cow.position = Vector3(9.5 + i * 3.7, 0, 6.1 + (i % 2) * 1.7)
		cow.radius = 1.38
		cow.speed = .3
		cow.pause_range = Vector2(4, 10)
		add_child(cow)
		cows.append(cow)
		AnimalMoments.pettable(cow, "Pet the cow", ["The cow lowers her big head for a scratch.", "Moo! The cow seems to like you."], "cow")
	Young.new().place(cows[2], "calf", Rect2(12.2, 4.7, 6.65, 4.75), Vector3(1.15, 0, 1.55))
	PenSign.make(self, "farm_cows", Vector3(6.8, 0, 2.55), 0.0, Vector3(10, 0, 5.1))
	PenSign.make(self, "cow", Vector3(15.42, 0, 2.62), 0.0, Vector3(14.5, 0, 5.2))
	Snack.place(self, Vector3(10.55, 0, 2.95), "cow", cows, -PI / 2.0)
	SoundSpot.calling(self, "cow", Vector3(14, 1, 7), 18.0, Vector2(18, 40), -8.0)
	FarmArt.churns(self, Vector3(18.5, 0, 2.48))


func _horse() -> void:
	_rails(-17.5, -5, 3.4, 11.9, -11)
	CraftedProps.water_trough(self, Vector3(-5.73, 0, 5.4), PI / 2.0)
	CraftedProps.hay_bale(self, Vector3(-15, 0, 10.4), .27)
	FarmArt.stable(self, Vector3(-15.2, 0, 10.4))
	var horse := Wanderer.new().setup(AnimalModel.make("horse"), 120)
	horse.position = Vector3(-10.6, 0, 7.3)
	horse.radius = 1.75
	horse.speed = .5
	horse.pause_range = Vector2(5, 12)
	add_child(horse)
	AnimalMoments.pettable(horse, "Pet the horse", ["The horse lowers its head so you can pet its soft nose."], "horse")
	Young.new().place(horse, "foal", Rect2(-12.3, 5.2, 5.1, 5.2), Vector3(1.64, 0, 1.38))
	PenSign.make(self, "horse", Vector3(-8.31, 0, 3.04), 0.0, Vector3(-9.7, 0, 5.72))
	Snack.place(self, Vector3(-13.1, 0, 3.35), "horse", [horse], -PI / 2.0)


func _pigs() -> void:
	_rails(5.1, 16, 14.65, 21.5, 9.6)
	FarmArt.wallow(self, Vector3(13.35, 0, 19.54))
	add_clearing(Vector3(13.35, 0, 19.54), Vector2(3.8, 2.55))
	CraftedProps.water_trough(self, Vector3(6.22, 0, 20.63))
	var pigs: Array[Wanderer] = []
	for i in 2:
		var pig := Wanderer.new().setup(AnimalModel.make("pig"), 130 + i)
		pig.position = Vector3(8.07 + i * 3.95, 0, 17.82 + i * .75)
		pig.radius = 1.45
		pig.speed = .37
		pig.pause_range = Vector2(3, 9)
		add_child(pig)
		pigs.append(pig)
		AnimalMoments.pettable(pig, "Pet the pig", ["The pig gives a happy grunt and leans on you."], "pig")
	Young.new().place(pigs[1], "piglet", Rect2(9.3, 16.2, 4.2, 4.05), Vector3(1.07, 0, .88))
	PenSign.make(self, "pig", Vector3(12, 0, 14.33), 0.0, Vector3(11, 0, 16.5))
	Snack.place(self, Vector3(7.5, 0, 14.6), "pig", pigs, -PI / 2.0)
	SoundSpot.calling(self, "pig", Vector3(10.6, .6, 18), 16.0, Vector2(12, 28), -8.0)
