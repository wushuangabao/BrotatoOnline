extends Node

const MOD_DIR = "wushuangabao-BrotatoOnlineFriends"
const LOG_NAME = "wushuangabao-BrotatoOnlineFriends"

var mod_dir_path = ""
var capybara_active = false
var fantasy_active = false
var _capybara_counter_scene: PackedScene


func _init() -> void:
	mod_dir_path = ModLoaderMod.get_unpacked_dir().plus_file(MOD_DIR)
	var fantasy = ModLoaderStore.mod_data.get("YokoAndCave-Fantasy")
	fantasy_active = fantasy != null and fantasy.is_active and fantasy.is_loadable
	var capybara = ModLoaderStore.mod_data.get("Dbear-Capybara")
	capybara_active = capybara != null and capybara.is_active and capybara.is_loadable
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/character_selection_online.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/item_service_session_content.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/gpe_layout.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/dig_sites.gd"))
	if not capybara_active and not fantasy_active:
		ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/enemy_evolution.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/long_description_input.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/wave_mutations.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/movement_rewards.gd"))
	_install_player_local_outline_extension()
	_install_main_safe_pool_exit_extension()
	_install_entity_spawner_online_player_count_guard_extension()
	if capybara_active:
		ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/capybara_pet_spawner.gd"))
	_install_follow_target_safe_parent_extension()
	_install_player_safe_room_cleanup_extension()
	_install_player_projectile_safe_speed_extension()
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/jellyshield_safe_owner.gd"))
	_install_stats_manager_safe_queues_extension()
	_install_focus_emulator_safe_disconnect_extension()
	_install_shop_item_lock_event_extension()
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/coop_upgrade_focus.gd"))
	_install_pause_menu_focus_safe_extension()
	_install_utils_online_manual_aim_extension()
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/progress_data_removed_players.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/brachiosaurus_foot_safe_parent.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/enemy_laser_safe_source.gd"))
	ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/enemy_laser_follow_safe_source.gd"))




func _install_main_safe_pool_exit_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/main_safe_pool_exit.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_entity_spawner_online_player_count_guard_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/entity_spawner_online_player_count_guard.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_follow_target_safe_parent_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/follow_target_movement_safe_parent.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_player_safe_room_cleanup_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/player_safe_room_cleanup.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_player_projectile_safe_speed_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/player_projectile_safe_speed.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_stats_manager_safe_queues_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/stats_manager_safe_queues.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_focus_emulator_safe_disconnect_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/focus_emulator_safe_disconnect.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_shop_item_lock_event_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/shop_item_lock_event.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass


func _install_pause_menu_focus_safe_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/pause_menu_focus_safe.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)



func _install_utils_online_manual_aim_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/utils_online_manual_aim.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)


func _install_player_local_outline_extension() -> void:
	var extension_path = mod_dir_path.plus_file("extensions/player_local_outline.gd")
	var file = File.new()
	if file.file_exists(extension_path):
		ModLoaderMod.install_script_extension(extension_path)
	else:
		pass

func _enter_tree() -> void:
	# Loading Evolution while ModLoader sorts the extensions caches the vanilla
	# Enemy/Boss scripts before Fantasy or Capybara extends Enemy in retail.
	if capybara_active or fantasy_active:
		ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/enemy_evolution.gd"))
		_update_cached_scene_script("res://effect_behaviors/scenes/evolution_scene_effect_behavior")
	if capybara_active:
		ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/capybara_blue_whale.gd"))
		_update_cached_scene_script("res://mods-unpacked/Dbear-Capybara/contents/pets/blue_whale/blue_whale")
		# ModLoader duplicates each base script without its resource path. Doing
		# that to 2.1.5's counter breaks its relative PixelCounterIcon preload.
		# Keep the real scene cached and extend its existing script in place.
		_capybara_counter_scene = load("res://mods-unpacked/Dbear-Capybara/contents/killed_enemies_counter/enemies_killed_counter.tscn")
		_replace_scene_script(_capybara_counter_scene, load(mod_dir_path.plus_file("extensions/capybara_kill_counter.gd")))
		ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/capybara_tower.gd"))
		_update_cached_scene_script("res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/enemies/demon_suppression_tower/demon_suppression_tower")
		var zone = "res://mods-unpacked/Dbear-Capybara/contents/zones/saint_world_zone/"
		ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/capybara_charge_drops.gd"))
		_update_cached_scene_script("res://items/consumables/consumable")
		var encounters = {
			"horned_demon_wolf": "enemies/horned_demon_wolf/horned_demon_wolf",
			"bamboo_hat_folk": "enemies/bamboo_hat_folk/bamboo_hat_folk",
			"sky_lantern": "enemies/sky_lantern/sky_lantern",
			"scorpion": "elites/demon_scorpion/demon_scorpion",
			"peach": "enemies/peach_blossom_spirit/peach_blossom_spirit",
			"mussel": "enemies/freshwater_mussel/freshwater_mussel",
			"ghost_tiger": "enemies/ghost_tiger/ghost_tiger",
			"bone_armored_ghost_tiger": "enemies/bone_armored_ghost_tiger/bone_armored_ghost_tiger",
			"baxia": "elites/baxia/baxia",
			# Load the derived 2.1.5 golden script before replacing its base to
			# avoid intercepting the same projectile in both extensions.
			"golden_toad": "enemies/golden_toad/golden_toad",
			"toad": "enemies/toad/toad",
			"taotie": "elites/taotie/taotie",
			"furnace": "000_all/treasure_basin/treasure_basin",
			"golden_core": "000_all/treasure_basin/treasure_basin_level_loot",
			"yinglong": "bosses/yinglong/yinglong",
			"hanba": "bosses/hanba/hanba"
		}
		# The old toad releases a volley, including on death. The new one
		# fires individual, aimed arcs and discards its belly on death.
		var arc_spit = ResourceLoader.exists(zone + "enemies/toad/capybara_toad_spit.gd")
		for kind in encounters:
			var adapter = kind + "_arc" if arc_spit and kind in ["toad", "golden_toad"] else kind
			ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/capybara_" + adapter + ".gd"))
			_update_cached_scene_script(zone + encounters[kind])
		for weapon in ["blood_sword","calorie_gatling"]:
			ModLoaderMod.install_script_extension(mod_dir_path.plus_file("extensions/capybara_" + weapon + ".gd"))
			_update_cached_scene_script("res://mods-unpacked/Dbear-Capybara/contents/weapons/" + weapon + "/" + weapon)

func _update_cached_scene_script(base_path: String) -> void:
	# EffectBehaviorData may already hold this PackedScene. Update its script
	# reference in place so existing holders retain their settings and resources.
	var path = base_path + ".tscn"
	if not ResourceLoader.has_cached(path):
		return
	_replace_scene_script(load(path), load(base_path + ".gd"))

func _replace_scene_script(packed: PackedScene, extension: Script) -> void:
	var bundled = packed.get("_bundled")
	var previous = extension.get_base_script()
	while previous != null:
		var index = bundled.variants.find(previous)
		if index >= 0:
			bundled.variants[index] = extension
			packed.set("_bundled", bundled)
			return
		previous = previous.get_base_script()

func _ready() -> void:

	# 子弹、命中、伤害跳字、死亡表现逐步改为 Host presentation event 驱动。
	_add_i18n_manager()
	_add_version_adapter()
	_add_session_manager()
	_add_steam_transport()
	_add_lan_transport()
	_add_network_heartbeat_manager()
	_add_lan_discovery()
	_add_lobby_browser()
	_add_online_player_slot_manager()
	_add_script_node("BrotatoOnlinePlayerIdentityManager", "scripts/player_identity_manager.gd", true)
	_add_upgrade_runtime_sync()
	_add_menu_sync_manager()
	_add_quick_chat_wheel_manager()
	_add_online_input_manager()
	_add_runtime_locator()
	_add_online_mod_settings_manager()
	_add_net_id_registry()
	_add_script_node("BrotatoOnlineMovementRewards", "scripts/capybara_pickup_rewards.gd" if capybara_active else "scripts/movement_rewards.gd", true)
	_add_state_snapshot()
	_add_battle_replica_manager()
	_add_brotato_online_api()
	_add_script_node("BrotatoOnlinePlayerRemovalManager", "scripts/player_removal_manager.gd", true)
	_add_player_list_overlay_manager()
	_add_pause_focus_alias_manager()


func _add_i18n_manager() -> void:
	_add_script_node(
		"BrotatoOnlineI18n",
		"scripts/brotato_online_i18n.gd",
		true
	)


func _add_version_adapter() -> void:
	_add_script_node(
		"BrotatoOnlineVersionAdapter",
		"scripts/brotato_version_adapter.gd",
		true
	)


func _add_online_player_slot_manager() -> void:
	_add_script_node(
		"BrotatoOnlineOnlinePlayerSlotManager",
		"scripts/online_player_slot_manager.gd",
		true
	)


func _add_upgrade_runtime_sync() -> void:
	_add_script_node(
		"BrotatoOnlineUpgradeRuntimeSync",
		"scripts/upgrade_runtime_sync.gd",
		true
	)


func _add_menu_sync_manager() -> void:
	_add_script_node(
		"BrotatoOnlineMenuSyncManager",
		"scripts/capybara_menu_sync.gd" if capybara_active else "scripts/menu_sync_manager.gd",
		true
	)


func _add_session_manager() -> void:
	_add_script_node(
		"BrotatoOnlineSessionManager",
		"scripts/session_manager.gd",
		true
	)


func _add_steam_transport() -> void:
	_add_script_node(
		"BrotatoOnlineSteamTransport",
		"scripts/steam_transport.gd",
		true
	)


func _add_lan_transport() -> void:
	_add_script_node(
		"BrotatoOnlineLanTransport",
		"scripts/lan_transport.gd",
		true
	)


func _add_network_heartbeat_manager() -> void:
	_add_script_node(
		"BrotatoOnlineNetworkHeartbeat",
		"scripts/network_heartbeat.gd",
		true
	)


func _add_lan_discovery() -> void:
	_add_script_node(
		"BrotatoOnlineLanDiscovery",
		"scripts/lan_discovery.gd",
		true
	)


func _add_lobby_browser() -> void:
	_add_script_node(
		"BrotatoOnlineLobbyBrowser",
		"scripts/public_lobby_browser.gd",
		true
	)


func _add_quick_chat_wheel_manager() -> void:
	_add_script_node(
		"BrotatoOnlineQuickChatWheel",
		"scripts/quick_chat_wheel.gd",
		false
	)


func _add_online_input_manager() -> void:
	_add_script_node(
		"BrotatoOnlineOnlineInputManager",
		"scripts/online_input_manager.gd",
		false
	)


func _add_runtime_locator() -> void:
	_add_script_node(
		"BrotatoOnlineRuntimeLocator",
		"scripts/runtime_locator.gd",
		false
	)



func _add_online_mod_settings_manager() -> void:
	_add_script_node(
		"BrotatoOnlineModSettingsManager",
		"scripts/online_mod_settings_manager.gd",
		false
	)


func _add_net_id_registry() -> void:
	_add_script_node(
		"BrotatoOnlineNetIdRegistry",
		"scripts/net_id_registry.gd",
		false
	)


func _add_state_snapshot() -> void:
	_add_script_node(
		"BrotatoOnlineStateSnapshot",
		"scripts/capybara_snapshot.gd" if capybara_active else "scripts/state_snapshot.gd",
		false
	)


func _add_battle_replica_manager() -> void:
	# Enemy/tree replicas are local combat targets for the owning player; Host remains authoritative for final death/drop state.
	_add_script_node(
		"BrotatoOnlineBattleReplicaManager",
		"scripts/capybara_replicas.gd" if capybara_active else "scripts/battle_replica_manager.gd",
		false
	)



func _add_brotato_online_api() -> void:
	_add_script_node(
		"BrotatoOnlineAPI",
		"scripts/brotato_online_api.gd",
		true
	)

func _add_player_list_overlay_manager() -> void:
	_add_script_node(
		"BrotatoOnlinePlayerListOverlay",
		"scripts/player_list_overlay.gd",
		false
	)


func _add_pause_focus_alias_manager() -> void:
	# Minimal compatibility shim only for battle pause/options.
	# It does not process input and does not replace vanilla navigation.
	_add_script_node(
		"BrotatoOnlinePauseFocusAliasManager",
		"scripts/pause_focus_alias_manager.gd",
		true
	)


func _add_script_node(node_name: String, script_rel_path: String, required: bool) -> void:
	var script_path = mod_dir_path.plus_file(script_rel_path)
	var file = File.new()

	if not file.file_exists(script_path):
		if required:
			ModLoaderLog.error("Missing required script: " + script_path, LOG_NAME)
		else:
			pass
		return

	var script_res = load(script_path)
	if script_res == null:
		if required:
			ModLoaderLog.error("Failed to load required script: " + script_path, LOG_NAME)
		else:
			pass
		return

	var node = Node.new()
	node.name = node_name
	node.set_script(script_res)
	add_child(node)
