extends RefCounted
## FSAR Chapter 15 transient catalogue (sim/malfunctions/transient_catalog.gd).


func test_catalogue_entries_point_to_existing_fsar_files(t: Object) -> void:
	var dir: DirAccess = DirAccess.open("/home/lemion/Nuclear_Docs/CGS_FSAR/chapters")
	for e: Dictionary in TransientCatalog.EVENTS:
		var exists: bool = FileAccess.file_exists("/home/lemion/Nuclear_Docs/CGS_FSAR/chapters/" + e["fsar"])
		t.check(exists, "FSAR file for %s exists" % e["id"])
	t.check(dir != null, "FSAR chapters folder is readable")


func test_plan_events_are_all_present(t: Object) -> void:
	for id: String in ["TT-BYPASS", "MSIV", "LOFW", "RPT", "CRD-DROP", "SBLOCA", "LBLOCA", "LOOP", "ATWS"]:
		t.check(not TransientCatalog.find(id).is_empty(), "plan event %s catalogued" % id)
