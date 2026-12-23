extends AudioStreamPlayer
## Short, quiet answers after the reader has finished. Notes are struck
## individually, so the sound belongs to the gesture (two coins, a flight of
## wings, a single seed). A valley close-up can recall the same sound.
## They are kept ready, as working one out stopped the story at the child's
## touch: run tools/bake_sounds.tscn after changing a cue.
const READY := "res://assets/soundscapes/story/%s.ogg"

# Each event is [start, pitch in Hz, duration, optional pitch at end].
# Zero pitch is a breath of filtered noise. The storm has its own river mix.
const CUES := {
	"still_water": [],
	"first_light": [[0, 220, 1.8], [0.32, 659, 1.3]],
	"fruit_trees": [[0, 0, 0.56], [0.41, 0, 0.88]],
	"stars_appear": [[0, 880, 1.2], [0.32, 1319, 0.9], [0.82, 988, 1.1]],
	"sea_and_sky": [[0, 0, 1.4], [0.6, 912, 0.21, 1560]],
	"sabbath_rest": [[0, 165, 2.1], [0.12, 247, 2], [0.32, 330, 1.8]],
	"close_ark": [[0.12, 138, 0.36], [0.18, 0, 0.12], [0.38, 97, 0.4]],
	"dove_returns": [[0, 0, 0.2], [0.23, 0, 0.19], [0.46, 0, 0.21], [0.76, 0, 0.24]],
	"olive_leaf": [[0, 0, 0.32], [0.35, 0, 0.16], [0.75, 0, 0.28]],
	"rainbow": [[0, 330, 1.8], [0.22, 494, 1.5], [0.56, 659, 1.3], [0.94, 831, 1.1]],
	"manger_glow": [[0, 330, 1.5], [0.46, 247, 1.5]],
	"angel_wings": [[0, 0, 0.52], [0.21, 494, 1.65], [0.43, 740, 1.4]],
	"heavenly_host": [], # The string and bell response is already rendered for tablets.
	"mary_remembers": [[0, 247, 1.7], [0.52, 165, 1.5]],
	"dawn": [[0.08, 1190, 0.32, 1720], [0.55, 1730, 0.38, 1070]],
	"roll_stone": [[0.08, 0, 1.37], [0.26, 112, 0.6, 63], [1.34, 91, 0.54]],
	"he_is_risen": [[0, 220, 1.9], [0.16, 440, 1.8], [0.46, 554, 1.5], [0.61, 659, 1.4]],
	"greetings": [[0, 440, 1.4], [0.29, 330, 1.4]],
	"cast_net": [[0.25, 0, 0.8], [0.67, 308, 0.23, 590], [0.81, 474, 0.17, 800]],
	"leave_nets": [[0, 0, 0.82], [0.47, 0, 0.8]],
	"count_gifts": [[0.17, 385, 0.19], [0.47, 303, 0.22], [0.83, 279, 0.18]],
	"sit_on_grass": [[0.1, 0, 0.9]],
	"twelve_baskets": [[0.33, 237, 0.17], [0.64, 294, 0.18], [0.95, 248, 0.2], [1.24, 207, 0.22]],
	"open_arms": [[0.18, 0, 1.08]],
	"bless_children": [[0, 392, 1.54], [0.54, 494, 1.4]],
	"rustling_figs": [[0.08, 0, 0.43], [0.42, 0, 0.5], [0.88, 0, 0.37]],
	"give_back": [[0.2, 1080, 0.42], [0.35, 1360, 0.37], [0.65, 1090, 0.46]],
	"open_door": [[0, 218, 0.18], [0.12, 0, 0.6], [0.67, 135, 0.3]],
	"shepherd_dawn": [[0.05, 1020, 0.3, 1480], [0.42, 1320, 0.18, 1180], [0.84, 890, 0.26, 1380]],
	"fold_opens": [[0.1, 179, 0.26], [0.16, 0, 0.58], [0.74, 784, 1.2]],
	"lamb_lifted": [], # Recorded lamb.
	"sheep_rejoicing": [[0, 660, 1.2], [0.32, 494, 1.34], [0.66, 740, 1.25]],
	"samaritan_kneels": [[0.22, 0, 0.47], [0.67, 0, 0.55]],
	"inn_lamplight": [[0.12, 165, 1.8], [0.5, 330, 1.3]],
	"two_denarii": [[0.34, 1245, 0.44], [0.99, 1319, 0.53]],
	"father_embraces": [[0.21, 0, 0.61], [0.61, 220, 1.34]],
	"feast_lanterns": [[0, 330, 1], [0.24, 415, 1], [0.48, 494, 1], [0.98, 415, 1.1]],
	"father_invites": [[0, 330, 1.59], [0.48, 247, 1.5]],
	"flour_falls": [[0.15, 0, 1.29]],
	"dough_rises": [[0.27, 185, 0.26, 362], [0.96, 255, 0.18, 489], [1.35, 216, 0.23, 396]],
	"seed_scatter": [[0.17, 0, 0.21], [0.46, 0, 0.14], [0.69, 0, 0.17], [1.03, 0, 0.14]],
	"birds_peck": [[0, 1370, 0.22, 1870], [0.27, 1740, 0.29, 1240], [0.72, 1250, 0.18, 1800]],
	"heavy_grain": [[0, 0, 0.72], [0.45, 0, 1.2]],
	"seed_sprouts": [[0.19, 0, 0.42], [0.46, 440, 1.4]],
	"mustard_spreads": [[0.08, 0, 0.85], [0.61, 0, 0.86]],
	"birds_nest": [[0.05, 1110, 0.29, 1630], [0.45, 1500, 0.22, 1160], [1.04, 1220, 0.28, 1730]],
}

static var _cache := {}


func answer(cue: String) -> void:
	if not CUES.has(cue) or cue == "still_water":
		return
	bus = "Effects"
	volume_db = -12 if cue == "lamb_lifted" else -5
	if cue == "heavenly_host":
		stream = load("res://assets/soundscapes/glory.ogg")
	elif cue == "lamb_lifted":
		stream = AudioService.world_stream("sheep")
	else:
		if not _cache.has(cue):
			_cache[cue] = load(READY % cue)
		stream = _cache[cue]
	if stream:
		play()


static func _phrase(events: Array) -> AudioStreamWAV:
	var samples := PackedFloat32Array()
	for event: Array in events:
		var start := int(event[0] * AudioService.MIX_RATE)
		var hz := float(event[1])
		var duration := float(event[2])
		var sound: PackedFloat32Array
		if hz == 0:
			sound = AudioService._noise_burst(duration, 0.135)
		elif event.size() == 3:
			sound = AudioService._tone([hz], duration, 0.128)
		else:
			# A bird's whistle or a bubble, with a continuous change of pitch.
			sound.resize(int(duration * AudioService.MIX_RATE))
			for i in sound.size():
				var t := float(i) / AudioService.MIX_RATE
				var pitch := lerpf(hz, float(event[3]), 0.5 * t / duration)
				sound[i] = 0.067 * sin(PI * t / duration) * sin(TAU * t * pitch)
		samples.resize(maxi(samples.size(), start + sound.size()))
		for i in sound.size():
			samples[start + i] += sound[i]
	return AudioService._wav(samples, false)
