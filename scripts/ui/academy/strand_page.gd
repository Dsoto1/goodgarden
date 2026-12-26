extends "res://scripts/ui/academy/academy_page.gd"
## One strand of a subject ("Number"): its skills from the first steps on, and
## what this child's garden can say about each. args: subject, strand.

func build() -> void:
	var map := Registry.map() as Curriculum
	var learner: RefCounted = desk.learner()
	var reach := map.extent(args.subject)
	small(self, "In a suggested order. A child can start anywhere.")
	var box := list()
	for strand: Dictionary in reach.strands:
		if strand.id != args.strand:
			continue
		title = "%s: %s" % [Registry.subject_name(Curriculum.SHELVES.get(args.subject, "")), strand.label]
		for s: Dictionary in strand.skills:
			var under := tr(skill_words(learner, s.id)) if s.status == "existing" or learner.worked_on(s.id) else tr("No lesson in the game yet")
			row(box, s.label, "%s  ·  %s" % [Registry.level_short(s.level), under], func() -> void: desk.go("skill", {"skill": s.id})).set_meta(&"skill", s.id)
