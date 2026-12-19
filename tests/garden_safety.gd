extends RefCounted

const Pin := preload("res://scripts/parent_pin.gd")
const Backup := preload("res://scripts/garden_backup.gd")


static func run(suite: Node) -> void:
	var code := "fa50a01d0123de45"
	var pin := "013579"
	var lock := Pin.record(pin, code)
	suite.check(not Pin.valid("12345") and not Pin.valid("1234567") and not Pin.valid("+13579"), "PIN requires six decimal digits")
	suite.check(not lock.is_empty() and lock != Pin.record(pin, code), "fresh random salt for each PIN")
	suite.check(Pin.check(lock, pin) and not Pin.check(lock, "13579"), "leading zero preserved")
	suite.check(Pin.check(lock, "FA50-A01D-0123-DE45"), "recovery code works as displayed")
	for i in 5:
		Pin.check(lock, "000000")
	suite.check(not Pin.check(lock, pin), "failed guesses trigger cooldown")
	Pin.wait_until = 0
	suite.check(Pin.check(lock, pin), "access after cooldown")
	var a := SaveService.snapshot()
	a.world["player.name"] = "Fern"
	a.world["family.letters.queue"] = ["Check the peas together"]
	var b := a.duplicate(true)
	b.world["player.name"] = "Robin"
	b.days.current_day = 12
	var text := Backup.pack([a, b])
	var restored := Backup.unpack(text)
	suite.check(restored.size() == 2 and restored[1].days.current_day == 12, "two gardens preserved")
	suite.check(restored[0].world["family.letters.queue"][0] == "Check the peas together", "pending family letter preserved")
	suite.check(Backup.unpack(text.left(-3)).is_empty(), "truncation rejected")
	suite.check(Backup.unpack(text.replace("Fern", "Edit")).is_empty(), "checksum mismatch rejected")
	suite.check(Backup.unpack(JSON.stringify(a)).is_empty(), "unwrapped save rejected")
	b.schema_version = 999
	suite.check(Backup.unpack(Backup.pack([a, b])).is_empty(), "reject entire bundle if newer")
	b.schema_version = SaveService.SCHEMA_VERSION
	b.days.current_day = -1
	suite.check(Backup.unpack(Backup.pack([b])).is_empty(), "invalid day rejected")
	suite.check(not Backup.install(0, a) and not Backup.install(7, a), "invalid destinations rejected")
	var was_active := Settings.garden_active
	Settings.garden_active = true
	suite.check(not Backup.install(1, a), "no restore during play")
	Settings.garden_active = was_active
