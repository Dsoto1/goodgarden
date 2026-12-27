extends RefCounted
## Whether the Learning Orchard and its first achievements are there to be
## found. Until the owner and Astra have looked at them, only in the trial
## garden that a grown-up opens (scripts/trial_garden.gd): every child's own
## garden stays as it was. Everything that leads to them asks here, so opening
## them to children is one change in this file.

const TrialGarden := preload("res://scripts/trial_garden.gd")


static func open() -> bool:
	return Settings.garden_active and TrialGarden.is_open()
