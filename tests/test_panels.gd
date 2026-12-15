extends RefCounted
## Panel population data (mcr/panels/panel_data.gd): structure and consistency with the photo and FSAR sources.


func test_every_panel_has_id_and_source(t: Object) -> void:
	for p: Dictionary in PanelData.PANELS:
		t.check(String(p["id"]).begins_with("H13-P") or String(p["id"]).begins_with("UNASSIGNED-"), "panel id format for %s" % p["id"])
		t.check(String(p["source"]).length() > 0, "panel %s has a source" % p["id"])


func test_no_duplicate_components_within_a_panel(t: Object) -> void:
	for p: Dictionary in PanelData.PANELS:
		var seen: Dictionary = {}
		for c: Dictionary in p["components"]:
			t.check(not seen.has(c["tag"]), "no duplicate tag %s on %s" % [c["tag"], p["id"]])
			seen[c["tag"]] = true


func test_component_kinds_are_known(t: Object) -> void:
	var kinds: PackedStringArray = PackedStringArray(["meter", "switch", "lamp", "pushbutton", "annunciator", "recorder", "rod_matrix", "screen", "key_switch"])
	for p: Dictionary in PanelData.PANELS:
		for c: Dictionary in p["components"]:
			t.check(kinds.has(c["kind"]), "kind %s known for %s" % [c["kind"], c["tag"]])


func test_p601_matches_user_confirmed_inventory(t: Object) -> void:
	var p601: Dictionary = PanelData.find("H13-P601")
	t.check(p601["confidence"] == "confirmed", "P601 confirmed by user")
	t.check(p601["components"].size() >= 15, "P601 has its photographed components")
	t.check(PanelData.find("NOT-A-PANEL").is_empty(), "unknown panel not invented")


func test_unassigned_groups_are_not_placed_as_h13_panels(t: Object) -> void:
	for p: Dictionary in PanelData.PANELS:
		if String(p["id"]).begins_with("UNASSIGNED-"):
			t.check(p["confidence"] == "photo-only", "%s marked photo-only" % p["id"])


func test_every_panel_has_a_shell_position(t: Object) -> void:
	var room: ControlRoomShell = ControlRoomShell.new()
	room.build()
	for panel: Dictionary in PanelData.PANELS:
		t.check(room.find_child("Title_%s" % String(panel["id"]).replace("-", "_"), true, false) != null, "title label for %s" % panel["id"])
	room.free()


func test_p835_has_confirmed_level_controllers(t: Object) -> void:
	var p: Dictionary = PanelData.find("H13-P835")
	t.check(not p.is_empty() and p["confidence"] == "confirmed", "P835 present and confirmed")
	t.check(p["components"].size() >= 7, "P835 lists its level controllers")
