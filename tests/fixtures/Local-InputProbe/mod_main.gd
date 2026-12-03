extends Node

func _init():
	# Only isolated regression processes should suppress Steam room creation.
	if OS.get_environment("FRIENDS_PROBE_DIR").empty() and OS.get_environment("BROTATO_TEST_DIR").empty():
		return
	ModLoaderMod.install_script_extension("res://mods-unpacked/Local-InputProbe/session_fixture.gd")
