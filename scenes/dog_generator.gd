extends Node

## dog_generator.gd
## - Generates and manages 3D model based on LNZ data (ballz, paintballz, linez, polygonz)
## - Controls animations, textures, palettes, and geometry
## NOTE: Could really use a rename and refactor, script is huge...

## SECTIONS:
##	SETUP & INITIALIZATION
##	SIGNALS
##	MODEL GENERATION
##	TEXTURES, PALETTES & SHADERS
##	RENDERING & GEOMETRY
##	TRANSFORMATIONS & MATH HELPERS
##	ANIMATIONS
##	VISIBILITY & RENDERING
##	PAINTBALLZ & LAYER MANAGEMENT
##	ADD BALLZ

export var pixel_world_size = 0.002

var balls = []
var lines = []
var polygons = []

var ball_map = {}
var paintball_map = {}
var lines_map = {}
var polygons_map = {}

var _hidden_balls = []
var _hidden_lines = []
var _hidden_polygons = []
var _hidden_paintballs = []
var _negative_balls = {}

var _ball_to_lines_map = {}
var _ball_to_polygons_map = {}

export var draw_balls = true
export var draw_special_balls = false
export var draw_addballs = true
export var draw_lines = true
export var draw_paintballs = true
export var use_grouped_paintballs = true
export var draw_polygons = true
export var draw_omitted_balls = false
export var draw_negative_balls = false

var ball_scene = preload("res://Ball.tscn")
var paintball_scene = preload("res://Paintball.tscn")
var paintball_group_scene = preload("res://PaintballGroup.tscn")
var line_scene = preload("res://Line.tscn")
var polygon_scene = preload("res://Polygon.tscn")

var PaintBallEntry = preload("res://data_classes/paintball_entry.gd")

var bhd: BhdParser
var lnz: LnzParser
var current_animation = 0
var current_frame = 0
var current_bdt: BdtParser

var t_pose_checkbox = null
var t_pose_active = false
var is_setting_tpose = false
var _saved_anim_index = 0
var _saved_frame_index = 0

var _pending_paintballs_data = []
var _pending_paintball_nodes = []
var _auto_paintballs_data = []
var _auto_paintball_nodes = []

var render_flat_colors_global = false
var petza_noses_global = true
var petzx_features_global = false

var _shader_rotation_mode = 1
var _shader_rotation_input = Vector2.ZERO
var _shader_affected_by_size = true
var _shader_affected_by_rotation = false

var _tex_mgr = preload("res://data_classes/texture_cache.gd").new()
var _vis_mgr = preload("res://data_classes/visibility_manager.gd").new()
var _pb_mgr = preload("res://data_classes/paintball_manager.gd").new()

var _orig_lnz_pos := {}
var _orig_world_pos := {}

var eyelid_dir_map := {}
var eyelid_mode := 0

var bhd_file_list = []
var current_bdt_prefix = "CAT"

var _skip_next_rebuild = false

var current_variation_config = {}
var last_loaded_filepath = ""

onready var pet_view = LnzLiveUtils.get_pet_view_container(get_tree().root)
onready var console_log = pet_view.find_node("ConsoleLog", true, false)
# if console_log:
# 	console_log.log_message("")

onready var eyelid_button := get_tree().get_root().get_node(
	"Root/SceneRoot/HSplitContainer/HSplitContainer/PetViewContainer"
	+ "/VBoxContainer/DropDownMenu/EyeLidButton"
) as Button

const EYELID_LABELS = ["neutral", "none", "angry", "scared"]
const EYELID_TILTS  = [  0.0,      0.0,     -30.0,      30.0 ]
const EYELID_ICONS  = [
	LnzLiveUtils.ICON_EYE_NEUTRAL,
	LnzLiveUtils.ICON_EYE_NOLID,
	LnzLiveUtils.ICON_EYE_ANGRY,
	LnzLiveUtils.ICON_EYE_SCARED
]

onready var preloader = get_tree().root.get_node("Root/ResourcePreloader") as ResourcePreloader

onready var bhd_option_button = get_tree().root.get_node("Root/SceneRoot/HSplitContainer/HSplitContainer/TextPanelContainer/VBoxContainer/ModelSwitcher/ModelOptionButton") as OptionButton
onready var bhd_prompt_dialog = get_tree().root.get_node("Root/SceneRoot/BhdPromptDialog") as ConfirmationDialog
onready var bhd_prompt_option = get_tree().root.get_node("Root/SceneRoot/BhdPromptDialog/VBoxContainer/ModelOptionButton") as OptionButton

onready var game_option_button = get_tree().root.get_node("Root/SceneRoot/HSplitContainer/HSplitContainer/TextPanelContainer/VBoxContainer/ModelSwitcher/GameOptionButton") as OptionButton

var is_babyz_mode = false
var _animation_container = null

var current_palette_texture = null
var _cached_custom_palette: Array = []
var _last_palette_cache_key: String = ""

signal animation_loaded(num_of_frames)
signal bhd_loaded(num_of_animations)
signal ball_mouse_enter(ball_info)
signal ball_mouse_exit(ball_no)
signal ball_selected(ball_no, is_addball)

signal ball_moved(ball_no, new_position)
signal ball_resized(ball_no, size_dif)

signal line_created(start_ball, end_ball)
signal delete_ball(ball_no)
signal omit_ball(ball_no)
signal hidden_balls_changed(count)

signal palette_changed(palette_name)

func _log_error(print_text: String, log_text = null) -> void:
	print(print_text)
	if console_log:
		console_log.log_message(log_text if log_text != null else print_text)

### SETUP & INITIALIZATION ###
# _ready
# get_root
# populate_bhd_list
# _select_option_item


func _ready():
	var t_start = OS.get_ticks_msec()
	var atlas_manifest_data = {}
	var f = File.new()
	if f.open("res://resources/texture_atlas/atlas_manifest.json", File.READ) == OK:
		var result = JSON.parse(f.get_as_text())
		if result.error == OK:
			atlas_manifest_data = result.result
			print("[STATUS] dog_generator: read texture atlas manifest with " + str(result.result.size()) + " entries in " + str(OS.get_ticks_msec() - t_start) + "ms")
		else:
			print("[ERROR] dog_generator: failed to parse texture atlas manifest")
		f.close()
	else:
		print("[ERROR] dog_generator: failed to open texture atlas manifest")

	_tex_mgr.init(atlas_manifest_data)
	_vis_mgr.init(self)
	_pb_mgr.init(self)

	var editor = LnzLiveUtils.get_lnz_text_edit(get_tree().root)
	editor.connect("find_line", self, "_on_LnzTextEdit_find_line")
	editor.connect("find_paintball", self, "_on_LnzTextEdit_find_paintball")
	editor.connect("find_polygon", self, "_on_LnzTextEdit_find_polygon")
	editor.connect("find_move", self, "_on_LnzTextEdit_find_move")
	editor.connect("find_project_ball", self, "_on_LnzTextEdit_find_project_ball")
	eyelid_button.icon         = EYELID_ICONS[eyelid_mode]
	_animation_container = pet_view.get_node("VBoxContainer/AnimationContainer")
	t_pose_checkbox = _animation_container.get_node("TPoseCheckBox")

	populate_bhd_list()

	if bhd_option_button:
		bhd_option_button.connect("item_selected", self, "_on_BhdSwitcher_item_selected")
	if bhd_prompt_dialog:
		bhd_prompt_dialog.connect("confirmed", self, "_on_BhdPrompt_confirmed")

	if game_option_button:
		game_option_button.clear()
		game_option_button.add_item("Petz")
		game_option_button.add_item("Babyz")
		game_option_button.connect("item_selected", self, "_on_GameSwitcher_item_selected")

	connect("palette_changed", self, "_on_dog_generator_palette_changed")

	if is_instance_valid(editor) and editor.has_signal("palettes_rescanned"):
		editor.connect("palettes_rescanned", self, "_on_palettes_rescanned")

func get_root():
	if Engine.is_editor_hint():
		return get_tree().get_edited_scene_root().get_node("PetRoot")
	else:
		return get_tree().root.get_node("Root/PetRoot")

func populate_bhd_list():
	bhd_file_list.clear()
	var dir = Directory.new()
	if dir.open("res://resources/animations") == OK:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if !dir.current_is_dir() and file_name.ends_with(".bhd"):
				bhd_file_list.append(file_name)
			file_name = dir.get_next()

	bhd_file_list.sort()

	bhd_option_button.clear()
	bhd_prompt_option.clear()
	for file in bhd_file_list:
		bhd_option_button.add_item(file)
		bhd_prompt_option.add_item(file)

	bhd_option_button.select(-1)
	bhd_prompt_option.select(-1)

func _select_option_item(option_button: OptionButton, name: String):
	for i in range(option_button.get_item_count()):
		if option_button.get_item_text(i) == name:
			option_button.select(i)
			break


### BHD VALIDATION ###
# _validate_bhd
# _get_default_bhd_for_species


func _validate_bhd(path: String) -> bool:
	var test_bhd = BhdParser.new(path)
	if test_bhd == null or test_bhd.animation_ranges.empty():
		_log_error("[ERROR] dog_generator: _validate_bhd: BHD validation failed: " + path, "BHD validation failed: " + path)
		return false
	return true


func _get_default_bhd_for_species(species) -> String:
	if species == KeyBallsData.Species.DOG:
		return "res://resources/animations/DOG.bhd"
	elif species == KeyBallsData.Species.CAT:
		return "res://resources/animations/CAT.bhd"
	elif species == KeyBallsData.Species.BABY:
		return "res://resources/animations/BABY.bhd"
	else:
		return "res://resources/animations/CAT.bhd"


### SIGNALS ###
# _on_BhdSwitcher_item_selected
# _on_BhdPrompt_confirmed
# _on_GameSwitcher_item_selected
# emit_ball_move
# emit_ball_resize
# signal_ball_mouse_enter
# signal_ball_mouse_exit
# signal_paintball_mouse_enter
# signal_paintball_mouse_exit
# signal_ball_selected
# _on_LnzTextEdit_find_ball
# _on_LnzTextEdit_find_line
# _on_LnzTextEdit_find_paintball
# _on_LnzTextEdit_find_polygon
# _on_LnzTextEdit_find_move
# _on_LnzTextEdit_find_project_ball
# _on_ToolsMenu_print_ball_colors
# _on_OptionButton_file_selected
# _on_OptionButton_file_saved


func _on_BhdSwitcher_item_selected(index):
	var bhd_name = bhd_option_button.get_item_text(index)
	var bhd_path = "res://resources/animations/" + bhd_name
	
	if not _validate_bhd(bhd_path):
		return

	init_ball_data(0, false, bhd_path)

	if lnz:
		init_visual_balls(lnz, true)

func _on_BhdPrompt_confirmed():
	var selected_idx = bhd_prompt_option.selected
	if selected_idx != -1:
		var bhd_name = bhd_prompt_option.get_item_text(selected_idx)
		_select_option_item(bhd_option_button, bhd_name)

		var bhd_path = "res://resources/animations/" + bhd_name
		if not _validate_bhd(bhd_path):
			return

		init_ball_data(0, false, bhd_path)
		init_visual_balls(lnz, true)
		emit_signal("palette_changed", lnz.palette)

func _on_GameSwitcher_item_selected(index):
	if !lnz:
		return
	if lnz.species == 0:
		var selected_idx = bhd_option_button.selected
		if selected_idx != -1:
			var bhd_name = bhd_option_button.get_item_text(selected_idx)
			var bhd_path = "res://resources/animations/" + bhd_name
			if not _validate_bhd(bhd_path):
				return
			init_ball_data(0, false, bhd_path)
	else:
		var default_bhd = _get_default_bhd_for_species(lnz.species)
		if not _validate_bhd(default_bhd):
			return
		init_ball_data(lnz.species)

	init_visual_balls(lnz, true)
	emit_signal("palette_changed", lnz.palette)

func _on_dog_generator_palette_changed(_palette_name = "") -> void:
	_last_palette_cache_key = ""

func _on_palettes_rescanned() -> void:
	_last_palette_cache_key = ""

func emit_ball_move(ball_no: int, new_position: Vector3):
	_skip_next_rebuild = true
	emit_signal("ball_moved", ball_no, new_position)

func emit_ball_resize(ball_no: int, size_dif: int):
	_skip_next_rebuild = true
	emit_signal("ball_resized", ball_no, size_dif)

func signal_ball_mouse_enter(ball_info):
	emit_signal("ball_mouse_enter", ball_info)

func signal_ball_mouse_exit(ball_no):
	emit_signal("ball_mouse_exit", ball_no)

func signal_paintball_mouse_enter(ball_info):
	emit_signal("ball_mouse_enter", {ball_no = "Paintball on " + str(ball_info.base_ball_no)})

func signal_paintball_mouse_exit():
	emit_signal("ball_mouse_exit", 0)

func signal_ball_selected(ball_no, section):
	print("[STATUS] Node: signal_ball_selected: ball_no %d, section %s" % [ball_no, section])
	var ball = ball_map[ball_no]
	var is_addball = false
	if ball.base_ball_no != -1 and !("override_ball_no" in ball):
		is_addball = true
	emit_signal("ball_selected", section, ball_no, is_addball, lnz.balls.keys().max() + 1)

func _on_Node_ball_deleted(ball_no):
	print("[STATUS] Node: _on_Node_ball_deleted: ball_no %d" % ball_no)
	if ball_no >= KeyBallsData.max_base_ball_num:
		emit_signal("delete_ball", ball_no)
	else:
		emit_signal("omit_ball", ball_no)

func _on_LnzTextEdit_find_ball(ball_no):
	print("[STATUS] Node: _on_LnzTextEdit_find_ball: flashing ball %d" % ball_no)
	if ball_map.has(ball_no):
		ball_map[ball_no].flash()
	else:
		print("[WARNING] Node: _on_LnzTextEdit_find_ball: ball %d not found in ball_map" % ball_no)

func _on_LnzTextEdit_find_line(line_no):
	print("[STATUS] Node: _on_LnzTextEdit_find_line: flashing line %d" % line_no)
	if lines_map.has(line_no):
		var line = lines_map[line_no]
		line.flash()
		var line_data = lnz.lines[line_no]
		if ball_map.has(line_data.start):
			ball_map[line_data.start].flash()
		if ball_map.has(line_data.end):
			ball_map[line_data.end].flash()
	else:
		print("[WARNING] Node: _on_LnzTextEdit_find_line: line %d not found in lines_map" % line_no)

func _on_LnzTextEdit_find_paintball(line_no):
	print("[STATUS] Node: _on_LnzTextEdit_find_paintball: flashing paintball line %d" % line_no)
	var all_paintballs = []
	for ball_no in lnz.paintballs:
		for paintball in lnz.paintballs[ball_no]:
			all_paintballs.append(paintball)
	if line_no < all_paintballs.size():
		var paintball_data = all_paintballs[line_no]
		var base_ball_no = paintball_data.base
		if paintball_map.has(base_ball_no):
			var paintball_visuals = paintball_map[base_ball_no]
			# This is tricky because the visual paintballs might not be in the same order
			# For now, let's just flash the base ball
			if ball_map.has(base_ball_no):
				ball_map[base_ball_no].flash()
		else:
			print("[WARNING] Node: _on_LnzTextEdit_find_paintball: base ball %d has no visual paintballs" % base_ball_no)
	else:
		print("[WARNING] Node: _on_LnzTextEdit_find_paintball: line_no %d out of bounds" % line_no)

func _on_LnzTextEdit_find_polygon(line_no):
	print("[STATUS] Node: _on_LnzTextEdit_find_polygon: flashing polygon %d" % line_no)
	if polygons_map.has(line_no):
		var polygon = polygons_map[line_no]
		polygon.flash()
		var polygon_data = lnz.polygons[line_no]
		if ball_map.has(polygon_data.ball1):
			ball_map[polygon_data.ball1].flash()
		if ball_map.has(polygon_data.ball2):
			ball_map[polygon_data.ball2].flash()
		if ball_map.has(polygon_data.ball3):
			ball_map[polygon_data.ball3].flash()
		if ball_map.has(polygon_data.ball4):
			ball_map[polygon_data.ball4].flash()
	else:
		print("[WARNING] Node: _on_LnzTextEdit_find_polygon: polygon %d not found in polygons_map" % line_no)

func _on_LnzTextEdit_find_move(line_no):
	print("[STATUS] Node: _on_LnzTextEdit_find_move: flashing move %d" % line_no)
	if line_no < lnz.moves.size():
		var move_data = lnz.moves[line_no]
		if ball_map.has(move_data.ball_no):
			ball_map[move_data.ball_no].flash()
		else:
			print("[WARNING] Node: _on_LnzTextEdit_find_move: ball %d from move not found" % move_data.ball_no)
	else:
		print("[WARNING] Node: _on_LnzTextEdit_find_move: move index %d out of bounds" % line_no)

func _on_LnzTextEdit_find_project_ball(line_no):
	print("[STATUS] Node: _on_LnzTextEdit_find_project_ball: flashing project ball %d" % line_no)
	if line_no < lnz.project_ball.size():
		var project_data = lnz.project_ball[line_no]
		if ball_map.has(project_data.fixed_ball):
			ball_map[project_data.fixed_ball].flash()
		if ball_map.has(project_data.project_ball):
			ball_map[project_data.project_ball].flash()
	else:
		print("[WARNING] Node: _on_LnzTextEdit_find_project_ball: index %d out of bounds" % line_no)

func _on_ToolsMenu_print_ball_colors():
	print("[STATUS] Node: _on_ToolsMenu_print_ball_colors: compiling and copying ball colors to clipboard")
	var ball_map_string = ""
	for b in ball_map:
		var ball = ball_map[b]
		var d
		if b < KeyBallsData.max_base_ball_num:
			d = lnz.balls[b]
		else:
			d = lnz.addballs[b]
		if "ball_no" in ball:
			var this_ball_string = (
				str(ball.ball_no)
				+ ",\t\t"
				+ str(ball.color_index)
				+ ",\t\t"
				+ str(d.group)
				+ ",\t\t"
				+ str(d.texture_id).replace("0", "3")
			)
			if ball_map_string != "":
				ball_map_string += "\n"
			ball_map_string += this_ball_string
			#print("[INFO] dog_generator: _on_ToolsMenu_print_ball_colors: " + this_ball_string)
	OS.set_clipboard(ball_map_string)
	print("[STATUS] Node: _on_ToolsMenu_print_ball_colors: successfully populated clipboard")

func _on_OptionButton_file_selected(file_name):
	generate_pet(file_name)

func _on_OptionButton_file_saved(file_name):
	print("[DEBUG] dog_generator: _on_OptionButton_file_saved called with: " + str(file_name))
	generate_pet(file_name)


func unload_lnz_model() -> void:
	if is_instance_valid(pet_view) and pet_view.has_node("variation_tree"):
		var vt = pet_view.get_node("variation_tree")
		if is_instance_valid(vt):
			if "lnz_parser" in vt:
				vt.lnz_parser = null
			if "_sections_map" in vt:
				vt._sections_map = null

	if lnz != null:
		lnz.paintballs.clear()
		lnz.balls.clear()
		lnz.addballs.clear()
		lnz.lines.clear()
		lnz.polygons.clear()
		lnz.sections_map.clear()
		lnz.addball_raw_to_ball_map.clear()
		lnz = null

	ball_map.clear()
	paintball_map.clear()
	polygons_map.clear()
	lines_map.clear()


### MODEL GENERATION ###
# generate_pet
# set_skip_next_rebuild
# init_ball_data
# clear_lnz_data
# recompose_model
# init_visual_balls
# _validate_lnz_file
# _validate_parsed_lnz_data
# _find_lowest_variation_id_in_data


func generate_pet(file_path):
	var t_start = OS.get_ticks_msec()

	var full_rebuild = not _skip_next_rebuild
	_skip_next_rebuild = false

	var is_switching_files = (file_path != last_loaded_filepath)
	if is_switching_files:
		unload_lnz_model()

	var lnz_info = LnzParser.new(file_path)
	if not _validate_lnz_file(lnz_info):
		_log_error("[ERROR] dog_generator: generate_pet: LNZ file validation failed, aborting load of: " + file_path,
				"LNZ file validation failed: " + file_path)
		return

	lnz = lnz_info
	lnz.get_species()

	if is_switching_files or file_path != last_loaded_filepath:
		clear_texture_cache()

		last_loaded_filepath = file_path
		_clear_hidden_state_lists()
		current_variation_config = {}
		for section_name in lnz.sections_map:
			current_variation_config[section_name] = _build_variation_config(lnz.sections_map[section_name])
	else:
		var old_config = current_variation_config.duplicate()
		current_variation_config = {}
		for section_name in lnz.sections_map:
			current_variation_config[section_name] = _build_variation_config(lnz.sections_map[section_name], old_config)

	var pet_view = LnzLiveUtils.get_pet_view_container(get_tree().root)
	if pet_view and pet_view.has_node("variation_tree"):
		var variation_tree = pet_view.get_node("variation_tree")
		if is_instance_valid(variation_tree):
			var text_edit = LnzLiveUtils.get_lnz_text_edit(get_tree().root)
			variation_tree.setup(self, lnz, text_edit)

	KeyBallsData.species = lnz_info.species
	KeyBallsData.build_bodyarea_map()

	var comment_model = ""
	var comment_game = ""

	if lnz_info.species == 0:
		var f = File.new()
		if f.open(file_path, File.READ) == OK:
			for i in range(10):
				if f.eof_reached():
					break
				var line = f.get_line()
				if line.begins_with("; MODEL: "):
					comment_model = line.substr(9).strip_edges()
					_log_error("[STATUS] dog_generator: Auto-detected model: " + comment_model,
							"Auto-detected %s as game model from LNZ comment!" % comment_model)
				elif line.begins_with("; GAME: "):
					comment_game = line.substr(8).strip_edges()
					_log_error("[STATUS] dog_generator: Auto-detected game: " + comment_game,
							"Auto-detected %s as game palette from LNZ comment!" % comment_game)
			f.close()

	if game_option_button:
		if lnz_info.species == KeyBallsData.Species.BABY or comment_game == "BABYZ":
			game_option_button.select(1)  # Babyz
		else:
			game_option_button.select(0)  # Petz

	if lnz_info.species == 0:
		var selected_idx = bhd_option_button.selected
		if comment_model != "":
			var candidate_bhd = "res://resources/animations/" + comment_model + ".bhd"
			if not _validate_bhd(candidate_bhd):
				return
			init_ball_data(0, !full_rebuild, candidate_bhd)
		elif selected_idx != -1:
			var bhd_name = bhd_option_button.get_item_text(selected_idx)
			var candidate_bhd_path = "res://resources/animations/" + bhd_name
			if not _validate_bhd(candidate_bhd_path):
				return
			init_ball_data(0, !full_rebuild, candidate_bhd_path)
		else:
			bhd_prompt_dialog.popup_centered()
			return
	else:
		var default_bhd = _get_default_bhd_for_species(lnz_info.species)
		if not _validate_bhd(default_bhd):
			return
		init_ball_data(lnz_info.species, !full_rebuild)

	recompose_model()

	print("[TIME] dog_generator: generate_pet: model generation from BHD+LNZ completed in " + str(OS.get_ticks_msec() - t_start) + "ms")
	print("[TIME] dog_generator: generate_pet: texture loading completed in " + str(_tex_mgr._perf_texture_load_time) + "ms")

func set_skip_next_rebuild(val: bool):
	_skip_next_rebuild = val

func init_ball_data(species, keep_visuals: bool = false, custom_bhd_path: String = ""):
	if t_pose_checkbox:
		t_pose_active = t_pose_checkbox.pressed

	var bhd_file = ""
	var bdt_prefix = ""

	if custom_bhd_path != "":
		bhd_file = custom_bhd_path
		bdt_prefix = custom_bhd_path.get_file().get_basename()
	elif species == KeyBallsData.Species.DOG:
		bhd_file = "res://resources/animations/DOG.bhd"
		bdt_prefix = "DOG"
	elif species == KeyBallsData.Species.CAT:
		bhd_file = "res://resources/animations/CAT.bhd"
		bdt_prefix = "CAT"
	elif species == KeyBallsData.Species.BABY:
		bhd_file = "res://resources/animations/BABY.bhd"
		bdt_prefix = "BABY"
	else:
		bhd_file = "res://resources/animations/CAT.bhd"
		bdt_prefix = "CAT"

	bhd = BhdParser.new(bhd_file)
	if bhd == null or bhd.animation_ranges.empty():
		print("[ERROR] dog_generator: init_ball_data: failed to load animations for BHD: ", bhd_file)
		return

	clear_lnz_data(keep_visuals)

	current_bdt_prefix = bdt_prefix

	if current_animation >= bhd.animation_ranges.size():
		current_animation = 0
		var anim_picker = _animation_container.get_node("AnimPicker")
		if anim_picker:
			anim_picker.text = "0"

	var anim_to_load = 0 if t_pose_active else current_animation

	var filename = bhd_file.get_file()
	_select_option_item(bhd_option_button, filename)

	emit_signal("bhd_loaded", bhd.animation_ranges.size())

	var first_anim_frames = bhd.get_frame_offsets_for(anim_to_load)

	if current_frame >= first_anim_frames.size():
		current_frame = 0

	var frame_to_use = 0 if t_pose_active else current_frame

	var bdt_filename = bdt_prefix + str(anim_to_load) + ".bdt"
	var new_bdt = BdtParser.new(bdt_filename, first_anim_frames, bhd.num_balls)

	if new_bdt == null or new_bdt.frames.empty():
		print("[ERROR] dog_generator: init_ball_data: failed to load BDT frames for: ", bdt_filename)
		return

	emit_signal("animation_loaded", first_anim_frames.size())

	var temp_balls = []
	var frame_data = new_bdt.frames[frame_to_use]
	var frame_balls = frame_data["balls"] if typeof(frame_data) == TYPE_DICTIONARY else frame_data
	for n in bhd.num_balls:
		var x = frame_balls[n]
		temp_balls.append(BallData.new(bhd.ball_sizes[n], x.position, n, x.rotation))

	current_bdt = new_bdt
	balls = temp_balls
	KeyBallsData.max_base_ball_num = bhd.num_balls

	if t_pose_active:
		symmetrize_skeleton()

func clear_lnz_data(keep_visuals: bool = false):
	# for ball in balls:
	# 	if ball != null:
	# 		ball.queue_free()
	balls.clear()
	_orig_lnz_pos.clear()

	if not keep_visuals:
		ball_map.clear()
		paintball_map.clear()
		polygons_map.clear()
		lines_map.clear()

func recompose_model():
	lnz.reset_parsed_data()
	lnz.get_species()

	var ordered_sections = [
		"Texture List",
		"Palette",
		"No Texture Rotate",
		"Default Scales",
		"Draw Small Balls",
		"Leg Extension",
		"Body Extension",
		"Face Extension",
		"Ear Extension",
		"Head Enlargement",
		"Feet Enlargement",
		"Z Shade Slope",
		"256 Eyelid Color",
		"Eyelash Info",
		"Eyes",
		"Whiskers",
		"Ballz Info",
		"Add Ball",
		"Linez",
		"Polygons",
		"Ball Size Override",
		"Fuzz Override",
		"Add Ball Override",
		"Color Info Override",
		"Outline Color Override",
		"Omissions"
	]

	var section_methods = {
		"Texture List": "get_texture_list",
		"Palette": "get_palette",
		"No Texture Rotate": "get_no_texture_rotate",
		"Default Scales": "get_default_scales",
		"Draw Small Balls": "get_draw_small_balls",
		"Leg Extension": "get_leg_extensions",
		"Body Extension": "get_body_extension",
		"Face Extension": "get_face_extension",
		"Ear Extension": "get_ear_extension",
		"Head Enlargement": "get_head_enlargement",
		"Feet Enlargement": "get_feet_enlargement",
		"Omissions": "get_omissions",
		"Linez": "get_lines",
		"Polygons": "get_polygons",
		"Ballz Info": "get_balls",
		"Add Ball": "get_addballs",
		"256 Eyelid Color": "get_eyelid_color",
		"Eyelash Info": "get_eyelash_info",
		"Eyes": "get_eyes",
		"Whiskers": "get_whiskers",
		"Z Shade Slope": "get_z_shade_slope",
		"Ball Size Override": "get_ball_size_override",
		"Fuzz Override": "get_fuzz_override",
		"Add Ball Override": "get_add_ball_override",
		"Color Info Override": "get_color_info_override",
		"Outline Color Override": "get_outline_color_override"
	}

	for section in ordered_sections:
		if current_variation_config.has(section):
			var method = section_methods[section]
			var sec_cfg = current_variation_config[section]
			var reader = lnz.compile_section(section, sec_cfg)
			lnz.call(method, reader)

	if current_variation_config.has("Paint Ballz"):
		var pb_cfg = current_variation_config["Paint Ballz"]
		lnz.parse_paintballs(lnz.compile_section("Paint Ballz", pb_cfg))

	if current_variation_config.has("Move"):
		var move_cfg = current_variation_config["Move"]
		lnz.parse_moves(lnz.compile_section("Move", move_cfg))

	if current_variation_config.has("Project Ball"):
		var pball_cfg = current_variation_config["Project Ball"]
		lnz.get_project_balls(lnz.compile_section("Project Ball", pball_cfg))

	# Cat without [Whiskers] section: apply default whisker connections
	if lnz.species == KeyBallsData.Species.CAT and not current_variation_config.has("Whiskers"):
		var defaults = KeyBallsData.get_default_whisker_connections(lnz.species)
		for conn in defaults:
			lnz.whisker_connections.append(conn)

	if not _validate_parsed_lnz_data(lnz):
		_log_error("[ERROR] dog_generator: recompose_model: LNZ validation failed, old model preserved",
				"Model recomposition failed: LNZ validation failed")
		return

	init_visual_balls(lnz, true)
	emit_signal("palette_changed", lnz.palette)

func init_visual_balls(lnz_info: LnzParser, new_create: bool = false):
	_negative_balls.clear()
	
	if new_create || lnz_info.species != KeyBallsData.species:
		_ball_to_lines_map.clear()
		_ball_to_polygons_map.clear()
		
		if KeyBallsData.species != lnz_info.species:
			KeyBallsData.species = lnz_info.species
			KeyBallsData.build_bodyarea_map()

	is_babyz_mode = false

	if (lnz_info.species == KeyBallsData.Species.BABY):
		is_babyz_mode = true
	elif (game_option_button and game_option_button.selected == 1):
		is_babyz_mode = true

	var pal_texture = null
	var default_palette = LnzLiveUtils.DEFAULT_PALETTE

	if is_babyz_mode:
		default_palette = LnzLiveUtils.BABYZ_PALETTE

	if lnz_info.palette != null and lnz_info.palette != "":
		pal_texture = load_palette_resource(lnz_info.palette, is_babyz_mode)

	if pal_texture == null:
		pal_texture = default_palette

	current_palette_texture = pal_texture

	_update_cached_palette(lnz_info)

	var base_balls_temp = {}
	for b in balls:
		# Create a fresh copy of the BallData so apply_sizes doesn't ruin the original animation data
		base_balls_temp[b.ball_no] = BallData.new(b.size, b.position, b.ball_no, b.rotation)
	var collated_data = base_balls_temp

	# dumb code - duplicate the lnz info to prevent movements being applied multiple times
	var addballs = {}
	for k in lnz_info.addballs:
		var a = lnz_info.addballs[k]
		addballs[k] = AddBallData.new(
			a.base,
			a.ball_no,
			a.size,
			a.position,
			a.color_index,
			a.outline_color_index,
			a.outline,
			a.fuzz,
			a.z_add,
			a.group,
			a.body_area,
			a.texture_id,
			a.add_group,
			a.anchor_ball
		)

	var paintballs = lnz_info.paintballs

	collated_data = {balls = collated_data, addballs = addballs, paintballs = paintballs}

	# 1. Raw BHD size scaling for head/feet body areas
	_first_time_ball_mods(collated_data.balls, lnz_info)
	# 2. Merge [Ballz Info] visual/size offsets
	collated_data = munge_balls_no_move(collated_data, lnz_info)
	# 3. Anatomy extensions (positions only) in order: Body Legs Face Head Ears Feet
	collated_data = apply_extensions(collated_data, lnz_info)
	# 4. [Move] offsets rotated via s_rotate_point
	collated_data = apply_move(collated_data, lnz_info)
	# 5. [Project Ball] on only base ballz
	collated_data = apply_projections_int(collated_data, lnz_info)
	# 6. Addball assembly
	collated_data = _assemble_addballs(collated_data, lnz_info)
	# 7. [Project Ball] on add ballz
	collated_data = apply_projections_int_addball(collated_data, lnz_info)
	# 8. Anchored addball sizing + scaling
	collated_data = _apply_sizes_final(collated_data, lnz_info)
	collated_data.omissions = lnz_info.omissions

	generate_balls(
		collated_data,
		lnz_info.species,
		lnz_info.texture_list,
		current_palette_texture,
		new_create,
		lnz_info.no_texture_rotate
	)

	if new_create:
		_finish_dependent_geometry(new_create)
	else:
		for key in ball_map:
			var node = ball_map[key]
			if is_instance_valid(node) and node is Spatial and node.is_inside_tree():
				node.force_update_transform()
				
		_update_paintball_transforms()
		generate_polygons(
			lnz_info.polygons,
			lnz_info.species,
			current_palette_texture,
			new_create,
			lnz_info.texture_list
		)
		generate_lines(lnz_info.lines, lnz_info.species, current_palette_texture, new_create, lnz_info.texture_list)
		generate_whiskers(new_create)
		_restore_hidden_states()

func _validate_lnz_file(lnz_data) -> bool:
	if lnz_data == null:
		_log_error("[ERROR] dog_generator: _validate_lnz_file: parser is null", "LNZ validation failed: parser is null")
		return false

	if lnz_data.sections_map.empty():
		_log_error("[ERROR] dog_generator: _validate_lnz_file: no sections parsed from LNZ data",
				"LNZ validation failed: no sections parsed from file")
		return false
		
	if not lnz_data.sections_map.has("Ballz Info"):
		_log_error("[ERROR] dog_generator: _validate_lnz_file: no [Ballz Info] section in LNZ data",
				"LNZ validation failed: no [Ballz Info] section found")
		return false
	return true

func _validate_parsed_lnz_data(lnz_data) -> bool:
	if lnz_data == null:
		_log_error("[ERROR] dog_generator: _validate_parsed_lnz_data: parser is null", "LNZ validation failed: parser is null")
		return false

	if lnz_data.balls.empty() and lnz_data.addballs.empty():
		_log_error("[ERROR] dog_generator: _validate_parsed_lnz_data: no balls or addballs in parsed LNZ data",
				"LNZ validation failed: no balls or addballs parsed")
		return false
		
	if lnz_data.scales == null or lnz_data.scales.x == 0:
		_log_error("[ERROR] dog_generator: _validate_parsed_lnz_data: invalid scales in parsed LNZ data",
				"LNZ validation failed: invalid scales in parsed data")
		return false
	return true

func _find_lowest_variation_id_in_data(section_data) -> int:
	var lowest: int = 0
	for id in section_data:
		if id > 0 and (lowest == 0 or id < lowest):
			lowest = id
	return lowest


func _build_variation_config(sec_data, old_config = null):
	if typeof(sec_data) != TYPE_DICTIONARY:
		return null

	var result = null
	if sec_data.has(1):
		result = _build_from_section(sec_data[1], 1)
	elif sec_data.has(0):
		var lowest = _find_lowest_variation_id_in_data(sec_data)
		if lowest > 0:
			result = _build_from_section(sec_data[lowest], lowest)
		else:
			result = {0: 0}

	if old_config != null and sec_data in old_config:
		var preserved = _preserve_variation_from_old(old_config[sec_data], sec_data)
		if preserved != null:
			for sk in preserved:
				result[sk] = preserved[sk]

	return result


func _preserve_variation_from_old(old_val, sec_data):
	if typeof(old_val) == TYPE_DICTIONARY:
		var result = {}
		for sk in old_val:
			var v = old_val[sk]
			if typeof(v) == TYPE_INT and v != 0 and sec_data.has(v):
				result[sk] = v
			elif typeof(v) == TYPE_STRING:
				var parts = (v as String).split(".")
				if parts.size() == 2 and sec_data.has(parts[0].to_int()):
					var id_data = sec_data[parts[0].to_int()]
					if typeof(id_data) == TYPE_DICTIONARY and id_data.has(parts[1]):
						result[sk] = v
		if result.size() > 0:
			return result
	elif typeof(old_val) == TYPE_ARRAY:
		var result = {}
		for id in old_val:
			if id != 0 and sec_data.has(id):
				var sv = sec_data[id]
				if typeof(sv) == TYPE_DICTIONARY:
					for sk in sv:
						result[sk] = id
				else:
					result[0] = id
		if result.size() > 0:
			return result
	return null


func _build_from_section(val, variation_id):
	var result = {}
	if typeof(val) == TYPE_DICTIONARY:
		for sk in val:
			result[sk] = variation_id
	else:
		result[0] = variation_id
	return result


### TEXTURES & PALETTES ###
# load_texture
# load_texture_from_list
# clear_texture_cache
# generate_color_icon
# load_palette_resource
# _resolve_custom_palette_for_lnz
# _on_shader_rotation_mode_changed
# _on_shader_rotation_input_changed
# _on_shader_affected_by_size_changed
# _on_shader_affected_by_rotation_changed
# _apply_tile_texture_settings
# apply_shader_settings
# apply_visual_properties


func load_texture(texture_filename: String, preloader: ResourcePreloader, custom_lnz_palette: Array = []):
	return _tex_mgr.load_texture(texture_filename, preloader, is_babyz_mode, custom_lnz_palette, last_loaded_filepath)

func load_texture_from_list(texture_id: int, texture_list: Array, preloader: ResourcePreloader, custom_lnz_palette: Array = [], is_babyz_mode: bool = false):
	return _tex_mgr.load_texture_from_list(texture_id, texture_list, preloader, custom_lnz_palette, is_babyz_mode, last_loaded_filepath)

func clear_texture_cache():
	_tex_mgr.clear_texture_cache()

func generate_color_icon(color_index: int) -> ImageTexture:
	if not current_palette_texture:
		return null

	if color_index < 0 or color_index > 255:
		return null

	var img = current_palette_texture.get_data()
	if not img:
		return null

	img.lock()
	var color = img.get_pixel(color_index, 0)
	img.unlock()

	var icon_img = Image.new()
	icon_img.create(16, 16, false, Image.FORMAT_RGBA8)
	icon_img.fill(color)

	var tex = ImageTexture.new()
	tex.create_from_image(icon_img)
	return tex

func load_palette_resource(palette_name, is_babyz_mode: bool) -> Texture:
	var pal_texture: Texture = null
	var default_palette = LnzLiveUtils.DEFAULT_PALETTE

	if is_babyz_mode:
		default_palette = LnzLiveUtils.BABYZ_PALETTE

	if palette_name != null and palette_name != "":
		var user_res_path = "user://resources/palettes".plus_file(palette_name)
		var res_res_path = "res://resources/palettes".plus_file(palette_name)

		if ResourceLoader.exists(user_res_path):
			pal_texture = ResourceLoader.load(user_res_path)
		elif ResourceLoader.exists(res_res_path):
			pal_texture = ResourceLoader.load(res_res_path)
		else:
			var lookup_key = "palette_" + palette_name.to_lower()
			if preloader.has_resource(lookup_key):
				pal_texture = preloader.get_resource(lookup_key)

	if pal_texture == null:
		pal_texture = default_palette

	return pal_texture

func _resolve_custom_palette_for_lnz() -> Array:
	if lnz == null or lnz.palette == null or lnz.palette == "":
		return []

	var pal_texture = LnzLiveUtils.resolve_palette_resource(lnz.palette, is_babyz_mode, preloader)
	if pal_texture == null:
		return []

	return LnzLiveUtils.extract_palette_from_rampimg(pal_texture)

func _update_cached_palette(lnz_info: LnzParser) -> void:
	var cache_key: String
	if lnz_info.palette != null and lnz_info.palette != "":
		cache_key = lnz_info.palette + "_" + str(is_babyz_mode)
	else:
		cache_key = "_none_" + "_" + str(is_babyz_mode)

	if cache_key != _last_palette_cache_key:
		if lnz_info.palette != null and lnz_info.palette != "":
			_cached_custom_palette = LnzLiveUtils.extract_palette_from_rampimg(
				LnzLiveUtils.resolve_palette_resource(lnz_info.palette, is_babyz_mode, preloader))
		else:
			_cached_custom_palette = []
		_last_palette_cache_key = cache_key

func _on_shader_rotation_mode_changed(mode: int) -> void:
	_shader_rotation_mode = mode

func _on_shader_rotation_input_changed(input_vec: Vector2) -> void:
	_shader_rotation_input = input_vec

func _on_shader_affected_by_size_changed(is_affected: bool) -> void:
	_shader_affected_by_size = is_affected

func _on_shader_affected_by_rotation_changed(is_affected: bool) -> void:
	_shader_affected_by_rotation = is_affected

func _apply_tile_texture_settings(node, key, tile_when_absent: bool):
	if lnz.no_texture_rotate.has(key):
		node.set_tile_texture(false)
		if lnz.quadrant_balls.has(key):
			node.use_quadrants = true
	elif tile_when_absent:
		node.set_tile_texture(true)

func apply_shader_settings(node):
	if node.has_node("MeshInstance") and is_instance_valid(node.get_node("MeshInstance")):
		var mat = node.get_node("MeshInstance").material_override
		if mat:
			mat.set_shader_param("texture_rotation_mode", _shader_rotation_mode)
			mat.set_shader_param("texture_rotation_input", _shader_rotation_input)
			mat.set_shader_param("texture_affected_by_size", _shader_affected_by_size)
			mat.set_shader_param("texture_affected_by_rotation", _shader_affected_by_rotation)
			mat.set_shader_param("render_flat_colors", render_flat_colors_global)
			mat.set_shader_param("petza_noses", petza_noses_global)

func apply_visual_properties(node, data, texture_list, palette, fallback_texture = null, custom_lnz_palette: Array = []):
	apply_shader_settings(node)
	node.color_index = data.color_index
	node.outline_color_index = data.outline_color_index
	node.outline = data.outline
	node.ball_size = data.size
	node.fuzz_amount = fuzz_to_amount(data.fuzz)
	node.palette = palette
	if data.texture_id >= 0 and data.texture_id < texture_list.size():
		var tex = load_texture_from_list(data.texture_id, texture_list, preloader, custom_lnz_palette, is_babyz_mode)
		if tex:
			node.texture = tex
			var tex_info = texture_list[data.texture_id]
			node.transparent_color = tex_info.transparent_color
			if tex_info.has("texture_size") and tex_info.texture_size != null:
				node.texture_size = tex_info.texture_size
	elif fallback_texture != null:
		node.texture = fallback_texture


### RENDERING & GEOMETRY ###
# generate_balls
# generate_polygons
# generate_lines
# generate_whiskers
# _finish_dependent_geometry
# _update_paintball_transforms
# _update_whisker_position
# _update_eyelids
# restore_ball_visual_states
# _index_ball_to_feature


func generate_balls(all_ball_data: Dictionary, species: int, texture_list: Array, palette, new_create: bool, no_texture_rotate := []):
	var t_start = OS.get_ticks_msec()
	var active_custom_palette = _cached_custom_palette

	var ball_data = all_ball_data.balls
	var addball_data = all_ball_data.addballs
	var paintball_data = all_ball_data.paintballs
	var omissions = all_ball_data.omissions

	var root = get_root()
	var balls_parent = root.get_node("petholder/balls")
	var paintballs_parent = root.get_node("petholder/paintballs")
	var addballs_parent = root.get_node("petholder/addballs")

	# Figure out belly position
	var belly_position = Vector3.ZERO
	var belly_id = KeyBallsData.get_belly(species)
	if belly_id != -1 and ball_data.has(belly_id):
		belly_position = ball_data[belly_id].position
	elif ball_data.size() > 0:
		belly_position = ball_data[ball_data.keys()[0]].position

	if ball_data.empty() and addball_data.empty():
		print("[WARNING] dog_generator: generate_balls: no ball data to render")
		return

	belly_position.y *= -1
	belly_position *= pixel_world_size

	var eyes = {}
	if lnz != null and not lnz.custom_eyes.empty():
		eyes = lnz.custom_eyes
	else:
		eyes = KeyBallsData.get_eyes(species)

	# --- INITIALIZE ---
	if new_create:
		for c in balls_parent.get_children(): c.queue_free()
		for c in paintballs_parent.get_children(): c.queue_free()
		for c in addballs_parent.get_children(): c.queue_free()

		ball_map.clear()
		paintball_map.clear()
		eyelid_dir_map.clear()

		for key in ball_data:
			ball_map[key] = paintball_scene.instance() if key in eyes else ball_scene.instance()
		
		for key in addball_data:
			ball_map[key] = ball_scene.instance()
		
		for key in paintball_data:
			if paintball_data[key].empty():
				paintball_map[key] = []
				continue
			if use_grouped_paintballs:
				paintball_map[key] = [paintball_group_scene.instance()]
			else:
				var p_arr = []
				for i in range(paintball_data[key].size()): 
					p_arr.append(paintball_scene.instance())
				paintball_map[key] = p_arr

	# --- BASE BALLZ ---
	for key in ball_data:
		if key in eyes:
			continue # skip eye balls, handle in paintball loop
			
		var data = ball_data[key]
		var node = ball_map[key] 
		var is_omitted = omissions.has(key)
		
		if new_create:
			node.add_to_group("balls")
			node.connect("ball_mouse_enter", self, "signal_ball_mouse_enter")
			node.connect("ball_mouse_exit", self, "signal_ball_mouse_exit")
			node.connect("ball_selected", self, "signal_ball_selected")
			node.connect("delete_ball", self, "_on_Node_ball_deleted")
			node.connect("hide_ball", self, "hide_ball")
			
			balls_parent.add_child(node)
			#node.set_owner(root)
			_apply_tile_texture_settings(node, int(key), true)

			node.set_species(species, is_babyz_mode)

		node.ball_no = data.ball_no
		node.pet_center = belly_position

		var pos_n = data.position
		pos_n.y *= -1.0
		node.transform.origin = pos_n * pixel_world_size
		node.rotation_degrees = data.rotation

		if new_create:
			apply_visual_properties(node, data, texture_list, palette, null, active_custom_palette)

		if is_omitted:
			node.omitted = true
			node.visible_override = draw_omitted_balls
		else:
			if !draw_balls: 
				node.visible_override = false

	# --- ADD BALLZ ---
	for key in addball_data:
		var data = addball_data[key]
		var node = ball_map[key]
		var base_node = ball_map.get(data.base)
		
		if not base_node:
			if is_instance_valid(node):
				node.queue_free()
			ball_map.erase(key)
			continue

		if new_create:
			addballs_parent.add_child(node)
			#node.set_owner(root)
			node.add_to_group("addballs")
			node.z_add = data.size / 10.0
			node.ball_size = data.size
			node.ball_no = data.ball_no
			node.base_ball_no = data.base

			node.connect("ball_mouse_enter", self, "signal_ball_mouse_enter")
			node.connect("ball_selected", self, "signal_ball_selected")
			node.connect("delete_ball", self, "_on_Node_ball_deleted")
			node.connect("hide_ball", self, "hide_ball")

			_apply_tile_texture_settings(node, int(key), true)

			node.set_species(species, is_babyz_mode)

			if is_special_ball(species, data.ball_no):
				node.add_to_group("special_balls")

			apply_visual_properties(node, data, texture_list, palette, null, active_custom_palette)

		var add_pos = data.position
		add_pos.y *= -1.0
		node.transform.origin = add_pos * pixel_world_size

		if omissions.has(key):
			node.omitted = true
			if draw_omitted_balls: node.visible_override = true
			else: 
				node.visible_override = false
				node.call_deferred("set_visible", false)
		else:
			if !draw_addballs: node.visible_override = false
			if node.is_in_group("special_balls"):
				node.call_deferred("set_visible", draw_special_balls)

	for key in ball_map:
		var node = ball_map[key]
		if is_instance_valid(node) and node is Spatial and node.is_inside_tree():
			node.force_update_transform()

	# --- EYES ---
	for key in eyes:
		var base_key = eyes[key]
		var node = ball_map.get(key)
		var base_node = ball_map.get(base_key)
		
		var data = ball_data.get(key)
		if not data: data = addball_data.get(key)
		
		var base_data = ball_data.get(base_key) 
		if not base_data: 
			base_data = addball_data.get(base_key)
			
		if not node or not base_node or not data or not base_data:
			if is_instance_valid(node):
				node.queue_free()
			ball_map.erase(key)
			continue

		var is_omitted = omissions.has(key)
		if omissions.has(base_key): is_omitted = true 
		
		if new_create:
			node.add_to_group("balls")
			node.ball_no = data.ball_no
			
			var base_z = base_node.z_add if "z_add" in base_node else 0.0
			node.z_add = base_z_offset(base_z)
			
			node.connect("ball_mouse_enter", self, "signal_ball_mouse_enter")
			node.connect("ball_mouse_exit", self, "signal_ball_mouse_exit")
			node.connect("ball_selected", self, "signal_ball_selected")
			node.set_species(species, is_babyz_mode)

			base_node.add_child(node)
			
			node.set_surface_normal(Vector3(0, 0, -1))
			#node.set_owner(root)

			_apply_tile_texture_settings(node, int(key), false)

			var eye_dir = -1.0 if base_data.position.x < 0 else 1.0
			eyelid_dir_map[base_key] = eye_dir

			if eyelid_mode == 1:
				base_node.set_eyelid_color(-1)
			else:
				base_node.set_eyelid_color(_eyelid_color_for(eye_dir))
				base_node.set_eyelid_rotation(eye_dir * deg2rad(EYELID_TILTS[eyelid_mode]))

			if lnz.eyelash_lengths.size() > 0:
				base_node.set_eyelash_lengths(lnz.eyelash_lengths)
				base_node.set_eyelash_angle(lnz.eyelash_angle)
				base_node.set_eyelash_spacing(lnz.eyelash_spacing)
				base_node.set_eyelash_color(
					lnz.eyelash_color if lnz.eyelash_color != -1 else _eyelid_color_for(eye_dir)
				)

		node.base_ball_size = base_data.size
		node.base_ball_fuzz = base_data.fuzz
		
		var base_pos = base_data.position
		base_pos.y *= -1.0
		node.base_ball_position = base_pos * pixel_world_size

		# Lock the iris to the front of the eyeball
		var radius = (base_data.size / 2.0) * pixel_world_size
		node.transform.origin = Vector3(0, 0, -radius)
		node.rotation_degrees = data.rotation

		# Apply Visuals
		if new_create:
			apply_visual_properties(node, data, texture_list, palette, null, active_custom_palette)

		if is_omitted:
			node.omitted = true
			node.visible_override = draw_omitted_balls
		else:
			if !draw_balls: 
				node.call_deferred("set_visible", false)

	# --- PAINTBALLS ---
	for key in paintball_data:
		var base_node = ball_map.get(key)
		var base_data = ball_data.get(key)
		if not base_data: base_data = addball_data.get(key)
		
		if not base_node or not base_data: 
			for pb in paintball_map[key]:
				if is_instance_valid(pb):
					pb.queue_free()
			paintball_map[key] = []
			continue

		var paint_list = paintball_data[key].duplicate()
		paint_list.invert() 

		var is_omitted = omissions.has(key)
		var base_z = base_node.z_add if "z_add" in base_node else 0.0

		if use_grouped_paintballs:
			var group_node = paintball_map[key][0] if (paintball_map.has(key) and paintball_map[key].size() > 0) else null
			if not is_instance_valid(group_node):
				continue

			var need_mesh_build: bool = new_create or (base_data.size != group_node.base_ball_size)
			var entries: Array = []

			if need_mesh_build:
				var count = 0
				for pb_data in paint_list:
					var entry = PaintBallEntry.new()
					entry.local_origin = pb_data.normalised_position * Vector3(1, -1, 1) * (base_data.size / 2.0) * pixel_world_size
					entry.pb_normal = pb_data.normalised_position
					entry.pb_normal.y *= -1.0
					entry.ball_size = int(snap_ball_size(base_data.size * (pb_data.size / 100.0)))
					entry.color_index = pb_data.color_index
					entry.outline_color_index = pb_data.outline_color_index
					entry.outline = pb_data.outline
					entry.fuzz_amount = int(fuzz_to_amount(pb_data.fuzz))
					entry.z_add = base_z_offset(base_z) + float(count)
					entry.group = pb_data.group
					entry.has_texture = false
					entry.tile_texture = not lnz.no_texture_rotate.has(key)
					entry.transparent_color = 0
					if pb_data.texture_id >= 0 and pb_data.texture_id < texture_list.size():
						var tex = load_texture_from_list(pb_data.texture_id, texture_list, preloader, active_custom_palette, is_babyz_mode)
						if tex:
							entry.has_texture = true
							entry.texture = tex
							var tex_info = texture_list[pb_data.texture_id]
							entry.texture_size = tex_info.texture_size if (tex_info.has("texture_size") and tex_info.texture_size != null) else Vector2(256, 256)
							entry.transparent_color = int(tex_info.transparent_color)
					entries.append(entry)
					count += 1

			if new_create:
				group_node.base_ball_no = key
				base_node.add_child(group_node)
				group_node.add_to_group("paintballs")
				group_node.connect("paintball_mouse_enter", self, "signal_paintball_mouse_enter")
				group_node.connect("paintball_mouse_exit", self, "signal_paintball_mouse_exit")
				group_node.set_species(species, is_babyz_mode)
				group_node.set_palette(palette)
				group_node.set_render_flat_colors(render_flat_colors_global)
				group_node.tile_texture = not lnz.no_texture_rotate.has(key)
				group_node.set_surface_mode(true)
				group_node.base_ball_size = base_data.size
				group_node.base_ball_fuzz = base_node.fuzz_amount if "fuzz_amount" in base_node else 0
				group_node.base_ball_position = base_node.global_transform.origin
				group_node.build_mesh(entries)
			else:
				if need_mesh_build:
					group_node.update_base_ball_size_and_origins(base_data.size, entries)
				group_node.base_ball_position = base_node.global_transform.origin
				group_node.base_ball_fuzz = base_node.fuzz_amount if "fuzz_amount" in base_node else 0

			group_node.omitted = is_omitted
			if is_omitted:
				if draw_omitted_balls:
					group_node.visible_override = true
					group_node.set_visible(true)
				else:
					group_node.call_deferred("set_visible", false)
			elif not draw_paintballs:
				group_node.call_deferred("set_visible", false)

		else:
			var count = 0
			for pb_data in paint_list:
				var node = paintball_map[key][count]
				var final_size = snap_ball_size(base_data.size * (pb_data.size / 100.0))

				if new_create:
					base_node.add_child(node)
					#node.set_owner(root)
					node.add_to_group("paintballs")
					
					node.connect("paintball_mouse_enter", self, "signal_paintball_mouse_enter")
					node.connect("paintball_mouse_exit", self, "signal_paintball_mouse_exit")
					node.set_species(species, is_babyz_mode)

					var pb_normal = pb_data.normalised_position
					pb_normal.y *= -1.0
					node.set_surface_normal(pb_normal)

					apply_visual_properties(node, pb_data, texture_list, palette, null, active_custom_palette)

					if lnz.no_texture_rotate.has(key):
						node.set_tile_texture(false)

				#node.base_ball_position = base_node.transform.origin
				node.base_ball_position = base_node.global_transform.origin
				
				node.transform.origin = (pb_data.normalised_position * Vector3(1, -1, 1) * (base_data.size / 2.0) * pixel_world_size)
				node.ball_size = final_size
				node.base_ball_size = base_data.size
				node.z_add = base_z_offset(base_z) + float(count)
				node.base_ball_no = pb_data.base

				if is_omitted:
					if draw_omitted_balls: node.visible_override = true
					else:
						node.call_deferred("set_visible", false)
						node.call_deferred("set_visible", false) # TBD: Check whether this is really needed but IIRC it was... but definitely hacky
				elif !draw_paintballs:
					node.call_deferred("set_visible", false)
					
				count += 1

	# Update global positions for ballz in paintballz visual properties
	for key in ball_map.keys():
		var base_node = ball_map[key]
		if is_instance_valid(base_node) and base_node.is_inside_tree():
			base_node.force_update_transform()
			var global_pos = base_node.global_transform.origin
			_orig_world_pos[key] = global_pos
			
			for eye_key in eyes:
				if eyes[eye_key] == key:
					var eye_node = ball_map.get(eye_key)
					if is_instance_valid(eye_node):
						eye_node.base_ball_position = global_pos
			
			if paintball_map.has(key):
				for pb_node in paintball_map[key]:
					if is_instance_valid(pb_node):
						pb_node.base_ball_position = global_pos
	# print("[TIME] dog_generator: generate_balls took " + str(OS.get_ticks_msec() - t_start) + "ms")
	
	# Apply all visibility toggles to newly generated balls
	_update_all_ball_visibility()

func generate_polygons(polygon_data: Array, species: int, palette, new_create: bool, texture_list: Array):
	var t_start = OS.get_ticks_msec()
	var active_custom_palette = _cached_custom_palette

	#print("[INFO] dog_generator: generate_polygons: generating polygons")
	#print("[INFO] dog_generator: generate_polygons: polygon data size:", polygon_data.size())
	var root = get_root()
	var parent = root.get_node("petholder/polygons")
	#print("[INFO] dog_generator: generate_polygons: parent node found:", parent)

	if new_create:
		for c in parent.get_children():
			# parent.remove_child(c)
			c.queue_free()
		polygons_map = {}

	var i = 0
	for polygon in polygon_data:
		var point1 = ball_map.get(polygon.ball1)
		var point2 = ball_map.get(polygon.ball2)
		var point3 = ball_map.get(polygon.ball3)
		var point4 = ball_map.get(polygon.ball4)

		# Check if the points exist
		if not is_instance_valid(point1) or not is_instance_valid(point2) or not is_instance_valid(point3) or not is_instance_valid(point4):
			print(
				(
					"Could not make a polygon between "
					+ str(polygon.ball1)
					+ ", "
					+ str(polygon.ball2)
					+ ", "
					+ str(polygon.ball3)
					+ ", "
					+ str(polygon.ball4)
				)
			)
			i += 1
			continue

		#print("[INFO] dog_generator: generate_polygons: creating polygon between points:", polygon.ball1, polygon.ball2, polygon.ball3, polygon.ball4)

		# Create or retrieve the visual polygon
		var visual_polygon
		if new_create:
			visual_polygon = polygon_scene.instance()
			visual_polygon.add_to_group("polygons")
			parent.add_child(visual_polygon)
			visual_polygon.set_owner(root)
		else:
			if not polygons_map.has(i):
				i += 1
				continue
			visual_polygon = polygons_map[i]

		# Set positions for the polygon's 4 vertices
		#print("[INFO] dog_generator: generate_polygons: positioning polygon with vertices at: ", point1.global_transform.origin, point2.global_transform.origin, point3.global_transform.origin, point4.global_transform.origin)
		visual_polygon.ball_world_pos1 = point1.global_transform.origin
		visual_polygon.ball_world_pos2 = point2.global_transform.origin
		visual_polygon.ball_world_pos3 = point3.global_transform.origin
		visual_polygon.ball_world_pos4 = point4.global_transform.origin

		if new_create:
			# Check for texture
			if (
				"texture_id" in polygon
				and polygon.texture_id != null
				and not str(polygon.texture_id).empty()
			):
				visual_polygon.texture = load_texture_from_list(polygon.texture_id, texture_list, preloader, active_custom_palette, is_babyz_mode)
			else:
				# If no texture is defined, default to first ball
				visual_polygon.texture = point1.texture
			#visual_polygon.species = species
			visual_polygon.set_species(species, is_babyz_mode)
			visual_polygon.set_render_flat_colors(render_flat_colors_global)
			visual_polygon.transparent_color = point1.transparent_color
			#print("[INFO] dog_generator: generate_polygons: polygon color and texture set")

			visual_polygon.palette = point1.palette

			if polygon.color == -1:
				visual_polygon.color_index = point1.color_index
			else:
				visual_polygon.color_index = polygon.color
			#print("[INFO] dog_generator: generate_polygons: polygon color set to: ", visual_polygon.color_index)

			# Log left and right edge colors
			#print("[INFO] dog_generator: generate_polygons: setting edge colors for polygon")
			if polygon.l_edge_color == -1:
				visual_polygon.l_edge_color = point1.color_index
			else:
				visual_polygon.l_edge_color = polygon.l_edge_color
			#print("[INFO] dog_generator: generate_polygons: Left edge color: ", visual_polygon.l_edge_color)

			if polygon.r_edge_color == -1:
				visual_polygon.r_edge_color = point1.color_index
			else:
				visual_polygon.r_edge_color = polygon.r_edge_color
			#print("[INFO] dog_generator: generate_polygons: Right edge color: ", visual_polygon.r_edge_color)

		# Set other polygon properties like fuzz
		visual_polygon.fuzz_amount = fuzz_to_amount(polygon.fuzz)
		#print("[INFO] dog_generator: generate_polygons: polygon fuzz amount set to:", visual_polygon.fuzz_amount)

		var special_poly = (
			is_special_ball(species, polygon.ball1)
			or is_special_ball(species, polygon.ball2)
			or is_special_ball(species, polygon.ball3)
			or is_special_ball(species, polygon.ball4)
		)
		if special_poly:
			visual_polygon.add_to_group("special_balls")
		visual_polygon.visible = _should_polygon_be_visible(i, visual_polygon)

		apply_shader_settings(visual_polygon)

		polygons_map[i] = visual_polygon

		var poly_balls = [polygon.ball1, polygon.ball2, polygon.ball3, polygon.ball4]
		for b_no in poly_balls:
			_index_ball_to_feature(_ball_to_polygons_map, b_no, i)

		i += 1
	# print("[TIME] dog_generator: generate_polygons took " + str(OS.get_ticks_msec() - t_start) + "ms")

func generate_lines(line_data: Array, species: int, palette, new_create: bool, texture_list: Array = []):
	var t_start = OS.get_ticks_msec()

	var root = get_root()
	var parent = root.get_node("petholder/lines")
	if new_create:
		for c in parent.get_children():
			# parent.remove_child(c)
			c.queue_free()
		lines_map = {}

	var i = 0
	for line in line_data:
		var start = ball_map.get(line.start)
		var end = ball_map.get(line.end)
		if not is_instance_valid(start) or not is_instance_valid(end):
			print("[WARNING] dog_generator: generate_lines: could not make a line between " + str(line.start) + " and " + str(line.end))
			i += 1
			continue

		var visual_line
		if new_create:
			visual_line = line_scene.instance()
			visual_line.add_to_group("lines")
		else:
			visual_line = lines_map[i]

		var start_pos = start.global_transform.origin
		var target_pos = end.global_transform.origin
		var distance = (target_pos - start_pos).length()
		var middle_point = lerp(start.global_transform.origin, end.global_transform.origin, 0.5)

		# This check handles zero-length lines (start_pos == target_pos)
		if target_pos == middle_point:
			visual_line.global_transform.origin = middle_point
			visual_line.rotation_degrees.x += 90
			visual_line.scale.y = distance
		else:
			# Check if the line is vertical to avoid error with Vector3.UP
			var look_at_direction = (target_pos - middle_point).normalized()
			var up_vector = Vector3.UP
			var dot = look_at_direction.dot(Vector3.UP)

			if abs(dot) > 0.9999:
				up_vector = Vector3.FORWARD

			visual_line.look_at_from_position(middle_point, target_pos, up_vector)

			visual_line.rotation_degrees.x += 90
			visual_line.scale.y = distance

		var annotated_texture_applied = false
		if new_create:
			annotated_texture_applied = _apply_line_texture(visual_line, line, start, texture_list)
			#visual_line.species = species
			visual_line.set_species(species, is_babyz_mode)
			visual_line.set_render_flat_colors(render_flat_colors_global)
			visual_line.palette = start.palette

			visual_line.full_outline = line.full_outline
			visual_line.draw_order = line.draw_order

			if line.color_index == -1:
				visual_line.color_index = start.color_index
			else:
				visual_line.color_index = line.color_index
			if line.r_color_index == -1:
				visual_line.r_color_index = start.color_index
			else:
				visual_line.r_color_index = line.r_color_index
			if line.l_color_index == -1:
				visual_line.l_color_index = start.color_index
			else:
				visual_line.l_color_index = line.l_color_index

		visual_line.ball_world_pos1 = start_pos
		visual_line.ball_world_pos2 = target_pos
		visual_line.fuzz_amount = fuzz_to_amount(line.fuzz)
		var final_line_width = Vector2(start.ball_size, end.ball_size)
		final_line_width = final_line_width * (Vector2(line.s_thick, line.e_thick) / 100)
		visual_line.line_widths = final_line_width

		lines_map[i] = visual_line

		for b_no in [line.start, line.end]:
			_index_ball_to_feature(_ball_to_lines_map, b_no, i)

		var special_line = (
			is_special_ball(species, line.start)
			or is_special_ball(species, line.end)
		)
		if special_line:
			visual_line.add_to_group("special_balls")
		visual_line.visible = _should_line_be_visible(i, visual_line)

		if new_create:
			parent.add_child(visual_line)
			visual_line.set_owner(root)

		apply_shader_settings(visual_line)

		i += 1
	# print("[TIME] dog_generator: generate_lines took " + str(OS.get_ticks_msec() - t_start) + "ms")

func _apply_line_texture(visual_line, line, start_node, texture_list: Array) -> bool:
	if petzx_features_global and line.texture_id >= 0:
		if line.texture_id < texture_list.size():
			var tex = load_texture_from_list(line.texture_id, texture_list, preloader, _cached_custom_palette, is_babyz_mode)
			if tex:
				visual_line.texture = tex
				visual_line.transparent_color = texture_list[line.texture_id].transparent_color
				return true
			print(
				"[WARNING] dog_generator: _apply_line_texture: could not load texture "
				+ str(line.texture_id) + " for linez " + str(line.start) + "-" + str(line.end)
			)
		else:
			print(
				"[WARNING] dog_generator: _apply_line_texture: texture " + str(line.texture_id)
				+ " is out of range ([Texture List] has " + str(texture_list.size()) + " entries)"
				+ " for linez " + str(line.start) + "-" + str(line.end)
			)
	visual_line.texture = start_node.texture
	visual_line.transparent_color = start_node.transparent_color
	return false

func _apply_line_textures() -> void:
	if lnz == null:
		return
	for i in lines_map:
		var node = lines_map[i]
		if not is_instance_valid(node) or i >= lnz.lines.size():
			continue
		var start = ball_map.get(lnz.lines[i].start)
		if not is_instance_valid(start):
			continue
		var applied = _apply_line_texture(node, lnz.lines[i], start, lnz.texture_list)

func generate_whiskers(new_create: bool):
	var defaults = KeyBallsData.get_default_whisker_connections(lnz.species)
	if defaults.size() == 0 and lnz.whisker_connections.empty():
		return

	var root = get_root()
	var parent = root.get_node("petholder/lines")

	if new_create:
		for c in get_tree().get_nodes_in_group("whisker_lines"):
			c.queue_free()

	var used_whiskers = {}
	for connection in lnz.whisker_connections:
		used_whiskers[int(connection.start)] = true

	var sym = KeyBallsData.get_symmetry_dict(lnz.species)
	var whisker_sym = sym["Head"]["Whiskers"]
	var default_whisker_indices = whisker_sym.left + whisker_sym.right

	for b_no in default_whisker_indices:
		if not used_whiskers.has(b_no):
			hide_ball(b_no)

	if lnz.whisker_connections.empty():
		return

	var whiskers = get_tree().get_nodes_in_group("whisker_lines")
	var i = 0
	for connection in lnz.whisker_connections:
		var start_node = ball_map.get(connection.start)
		var end_node = ball_map.get(connection.end)

		if not start_node or not end_node:
			continue

		var visual_line
		if new_create:
			visual_line = line_scene.instance()
			visual_line.add_to_group("lines")
			visual_line.add_to_group("whisker_lines")
			parent.add_child(visual_line)
			visual_line.set_owner(root)

			visual_line.texture = start_node.texture
			visual_line.palette = start_node.palette
			visual_line.color_index = start_node.color_index
			visual_line.l_color_index = start_node.color_index
			visual_line.r_color_index = start_node.color_index
			visual_line.line_widths = Vector2(start_node.ball_size, 1.0)
		else:
			if i < whiskers.size():
				visual_line = whiskers[i]

		if visual_line:
			apply_shader_settings(visual_line)
			_update_whisker_position(visual_line, start_node, end_node)
		i += 1

func _finish_dependent_geometry(new_create: bool):
	_update_paintball_transforms()
	generate_polygons(lnz.polygons, lnz.species, lnz.palette, new_create, lnz.texture_list)
	generate_lines(lnz.lines, lnz.species, lnz.palette, new_create, lnz.texture_list)
	generate_whiskers(new_create)
	_restore_hidden_states()

func _update_paintball_transforms():
	var eyes = {}
	if lnz != null and not lnz.custom_eyes.empty():
		eyes = lnz.custom_eyes
	else:
		eyes = KeyBallsData.get_eyes(lnz.species)
	for eye_key in eyes:
		var eye_node = ball_map.get(eye_key)
		var base_node = ball_map.get(eyes[eye_key])
		if is_instance_valid(eye_node) and is_instance_valid(base_node):
			eye_node.base_ball_position = base_node.global_transform.origin

	for key in paintball_map:
		var base_node = ball_map.get(key)
		if not is_instance_valid(base_node): continue
		
		var new_global_pos = base_node.global_transform.origin
		
		for pb_node in paintball_map[key]:
			if is_instance_valid(pb_node):
				pb_node.base_ball_position = new_global_pos
				if pb_node.has_method("set_base_ball_fuzz"):
					pb_node.base_ball_fuzz = base_node.fuzz_amount

func _update_whisker_position(visual_line: Spatial, start_node: Spatial, end_node: Spatial):
	var start_pos = start_node.global_transform.origin
	var target_pos = end_node.global_transform.origin
	var middle_point = lerp(start_pos, target_pos, 0.5)

	visual_line.ball_world_pos1 = start_pos
	visual_line.ball_world_pos2 = target_pos

	visual_line.look_at_from_position(middle_point, target_pos, Vector3.UP)
	visual_line.rotation_degrees.x += 90
	visual_line.scale.y = (target_pos - start_pos).length()

func _eyelid_color_for(eye_dir: float) -> int:
	if lnz == null:
		return 244
	if petzx_features_global and eye_dir < 0.0 and lnz.eyelid_color_right >= 0:
		return lnz.eyelid_color_right
	return lnz.eyelid_color

func _apply_eyelid_params(node, eye_dir: float, tilt_rad: float) -> void:
	if eyelid_mode == 1:
		node.set_eyelid_color(-1)
		node.set_eyelash_lengths([])
	else:
		var lid_col = _eyelid_color_for(eye_dir)
		node.set_eyelid_color(lid_col)

		if lnz.eyelash_lengths.size() > 0:
			node.set_eyelash_lengths(lnz.eyelash_lengths)
			node.set_eyelash_angle(lnz.eyelash_angle)
			node.set_eyelash_spacing(lnz.eyelash_spacing)

			var lash_col = (
				lnz.eyelash_color
				if lnz.eyelash_color != -1
				else lid_col
			)
			node.set_eyelash_color(lash_col)

	node.set_eyelid_rotation(eye_dir * tilt_rad)

func _update_eyelids(tilt_deg: float):
	var tilt = deg2rad(tilt_deg)
	for base_no in eyelid_dir_map.keys():
		var node = ball_map.get(base_no)
		if is_instance_valid(node) and node.has_method("set_eyelid_color"):
			_apply_eyelid_params(node, eyelid_dir_map[base_no], tilt)
func _get_eye_base_no(side: String) -> int:
	if lnz == null:
		return -1
	if side == "R":
		if lnz.eye_right_base >= 0:
			return lnz.eye_right_base
	elif lnz.eye_left_base >= 0:
		return lnz.eye_left_base
	var sides: Dictionary = KeyBallsData.get_eye_sides(lnz.species)
	return int(sides.get(side, -1))


func restore_ball_visual_states(ball_nos: Array):
	if lnz == null:
		return

	var active_custom_palette = _cached_custom_palette

	for b_no in ball_nos:
		var visual_node = ball_map.get(b_no)
		if not is_instance_valid(visual_node):
			continue

		var data = lnz.balls.get(b_no)
		if data == null:
			data = lnz.addballs.get(b_no)
		if data == null:
			continue

		visual_node.color_index = data.color_index
		visual_node.outline_color_index = data.outline_color_index
		visual_node.outline = data.outline
		visual_node.fuzz_amount = data.fuzz

		if data.texture_id >= 0 and lnz.texture_list.size() > data.texture_id:
			visual_node.texture = load_texture_from_list(data.texture_id, lnz.texture_list, preloader, active_custom_palette, is_babyz_mode)
			var tex_info = lnz.texture_list[data.texture_id]
			visual_node.transparent_color = tex_info.transparent_color
			if tex_info.has("texture_size") and tex_info.texture_size != null:
				visual_node.texture_size = tex_info.texture_size
		else:
			visual_node.texture = null
			visual_node.transparent_color = 0
			visual_node.texture_size = Vector2(256, 256)

func _index_ball_to_feature(map: Dictionary, ball_no: int, index: int):
	if not map.has(ball_no):
		map[ball_no] = []
	map[ball_no].append(index)

### TRANSFORMATIONS ###
# munge_balls
# apply_extensions
# apply_movement_with_rotation
# apply_projections
# apply_sizes
# fuzz_to_amount
# snap_ball_size
# base_z_offset
# normalize_ball_size


func _first_time_ball_mods(base_balls: Dictionary, lnz_info: LnzParser) -> void:
	if not KeyBallsData.is_known_species(lnz_info.species):
		return

	var head_pct: int = lnz_info.head_enlargement.x + lnz_info.head_enlargement.y
	var foot_pct: int = lnz_info.foot_enlargement.x + lnz_info.foot_enlargement.y

	if head_pct != 100:
		for ball_no in base_balls:
			var ball: BallData = base_balls[ball_no]
			var ba: int = KeyBallsData.get_native_body_area(lnz_info.species, ball_no)
			if ba in KeyBallsData.NATIVE_HEAD_AREAS:
				ball.size = LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(ball.size) * head_pct), 100)

	var foot_areas: Array = KeyBallsData.NATIVE_FEET_AREAS
	if lnz_info.species == KeyBallsData.Species.BABY:
		foot_areas = KeyBallsData.NATIVE_HANDS_AREAS

	if foot_pct != 100:
		for ball_no in base_balls:
			var ball: BallData = base_balls[ball_no]
			var ba: int = KeyBallsData.get_native_body_area(lnz_info.species, ball_no)
			if ba in foot_areas:
				ball.size = LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(ball.size) * foot_pct), 100)


func apply_extensions(all_ball_dict: Dictionary, lnz: LnzParser):
	if KeyBallsData.is_known_species(lnz.species):
		return _apply_extensions_native(all_ball_dict, lnz)
	return _apply_extensions_legacy(all_ball_dict, lnz)


func _apply_extensions_native(all_ball_dict: Dictionary, lnz: LnzParser):
	var balls: Dictionary = all_ball_dict.balls
	var species: int = lnz.species
	var belly_no: int = KeyBallsData.get_belly(species)
	var rear_balls: Array = KeyBallsData.get_body_ext(species)
	var face_balls: Array = KeyBallsData.get_face_ext(species)
	# Front-leg translation region = native head-area balls + chest, derived
	# from the ball definition dictionary (NOT the legacy `head_ext` movement
	# group, which omits the neck). This matches the native pipeline and keeps
	# the neck (cat 36 / dog 54) moving with the shoulders.
	var front_region_balls: Array = KeyBallsData.get_balls_with_body_areas(species, KeyBallsData.NATIVE_HEAD_AREAS)

	if species != KeyBallsData.Species.BABY:
		_apply_native_body_extension(balls, lnz, species, belly_no, rear_balls)
		_apply_native_leg_extension(balls, lnz, species, belly_no, rear_balls, front_region_balls)
		_apply_native_face_extension(balls, lnz, species, face_balls)
	_apply_native_head_enlargement(balls, lnz, species)
	if species != KeyBallsData.Species.BABY:
		_apply_native_ear_extension(balls, lnz, species)
	_apply_native_feet_extension(balls, lnz, species)

	return {balls = balls, addballs = all_ball_dict.addballs, paintballs = all_ball_dict.paintballs}


func _apply_native_body_extension(balls: Dictionary, lnz: LnzParser, species: int, belly_no: int, rear_balls: Array) -> void:
	if lnz.body_extension == 0:
		return
	var from_no: int = KeyBallsData.get_chest(species)
	var to_no: int = 3 if species == KeyBallsData.Species.CAT else 49
	var offset: Vector3 = _directional_offset(balls, from_no, to_no, int(lnz.body_extension))
	for ball_no in rear_balls:
		if ball_no == belly_no:
			continue
		if not balls.has(ball_no):
			continue
		_add_ball_offset(balls[ball_no], offset)
	if belly_no >= 0 and balls.has(belly_no):
		var belly: BallData = balls[belly_no]
		belly.position = Vector3(
			float(LnzLiveUtils.s16(int(belly.position.x) + LnzLiveUtils.trunc_div(int(offset.x), 2))),
			float(LnzLiveUtils.s16(int(belly.position.y) + LnzLiveUtils.trunc_div(int(offset.y), 2))),
			float(LnzLiveUtils.s16(int(belly.position.z) + LnzLiveUtils.trunc_div(int(offset.z), 2)))
		)


func _apply_native_leg_extension(balls: Dictionary, lnz: LnzParser, species: int, belly_no: int, rear_balls: Array, front_region_balls: Array) -> void:
	var front_ext: int = int(lnz.leg_extensions.x)
	var hind_ext: int = int(lnz.leg_extensions.y)
	if front_ext == 0 and hind_ext == 0:
		return
	var chains: Dictionary
	var hind_hips: Array
	var front_shoulders: Array
	if species == KeyBallsData.Species.CAT:
		chains = KeyBallsData.NATIVE_LEG_CHAINS_CAT
		hind_hips = [26, 25]
		front_shoulders = [39, 38]
	else:
		chains = KeyBallsData.NATIVE_LEG_CHAINS_DOG
		hind_hips = [43, 19]
		front_shoulders = [42, 18]
	var hind_disp: Vector3 = Vector3.ZERO
	var front_disp: Vector3 = Vector3.ZERO

	if hind_ext != 0:
		var old_hip_mid: Vector3 = _int_mid(_ball_pos(balls, hind_hips[0]), _ball_pos(balls, hind_hips[1]))
		for chain in chains["hind"]:
			_extend_leg_chain(balls, chain, hind_ext)
		var new_hip_mid: Vector3 = _int_mid(_ball_pos(balls, hind_hips[0]), _ball_pos(balls, hind_hips[1]))
		hind_disp = _int_disp(old_hip_mid, new_hip_mid)
		for ball_no in rear_balls:
			if ball_no == belly_no:
				continue
			if _is_hind_leg_ball(ball_no, chains["hind"], species):
				continue
			if not balls.has(ball_no):
				continue
			_add_ball_offset(balls[ball_no], hind_disp)

	if front_ext != 0:
		var old_sh_mid: Vector3 = _int_mid(_ball_pos(balls, front_shoulders[0]), _ball_pos(balls, front_shoulders[1]))
		for chain in chains["front"]:
			_extend_leg_chain(balls, chain, front_ext)
		var new_sh_mid: Vector3 = _int_mid(_ball_pos(balls, front_shoulders[0]), _ball_pos(balls, front_shoulders[1]))
		front_disp = _int_disp(old_sh_mid, new_sh_mid)
		for ball_no in front_region_balls:
			if not balls.has(ball_no):
				continue
			_add_ball_offset(balls[ball_no], front_disp)
			
		var chest_no: int = KeyBallsData.get_chest(species)
		if chest_no >= 0 and balls.has(chest_no):
			_add_ball_offset(balls[chest_no], front_disp)

	if belly_no >= 0 and balls.has(belly_no):
		var belly: BallData = balls[belly_no]
		belly.position = Vector3(
			float(LnzLiveUtils.s16(int(belly.position.x) + LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(hind_disp.x) + int(front_disp.x)), 2))),
			float(LnzLiveUtils.s16(int(belly.position.y) + LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(hind_disp.y) + int(front_disp.y)), 2))),
			float(LnzLiveUtils.s16(int(belly.position.z) + LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(hind_disp.z) + int(front_disp.z)), 2)))
		)


func _extend_leg_chain(balls: Dictionary, chain: Array, ext: int) -> void:
	var ref_no: int = chain[0]
	var j1_no: int = chain[1]
	var j2_no: int = chain[2]
	var j3_no: int = chain[3]
	if not balls.has(ref_no) or not balls.has(j1_no) or not balls.has(j2_no) or not balls.has(j3_no):
		return
	var ref_pos: Vector3 = balls[ref_no].position
	var v0: Vector3 = _s16_sub(balls[j1_no].position, ref_pos)
	var v1: Vector3 = _s16_sub(balls[j2_no].position, balls[j1_no].position)
	var v2: Vector3 = _s16_sub(balls[j3_no].position, balls[j2_no].position)
	var extras: Array = [LnzLiveUtils.trunc_div(ext, 5), ext, ext]
	var segments: Array = [v0, v1, v2]
	var scaled: Array = []
	for i in range(3):
		var seg: Vector3 = segments[i]
		var length: int = _int_len(int(seg.x), int(seg.y), int(seg.z))
		if length == 0:
			scaled.append(Vector3.ZERO)
			continue
		var new_length: int = LnzLiveUtils.s32(length + int(extras[i]))
		scaled.append(Vector3(
			float(LnzLiveUtils.s16(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(seg.x) * new_length), length))),
			float(LnzLiveUtils.s16(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(seg.y) * new_length), length))),
			float(LnzLiveUtils.s16(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(seg.z) * new_length), length)))
		))
	balls[j1_no].position = _s16_add(ref_pos, scaled[0])
	balls[j2_no].position = _s16_add(balls[j1_no].position, scaled[1])
	balls[j3_no].position = _s16_add(balls[j2_no].position, scaled[2])


func _is_hind_leg_ball(ball_no: int, hind_chains: Array, species: int) -> bool:
	if KeyBallsData.get_native_body_area(species, ball_no) in KeyBallsData.NATIVE_FEET_AREAS:
		return true
	for chain in hind_chains:
		if ball_no in chain:
			return true
	return false


func _apply_native_face_extension(balls: Dictionary, lnz: LnzParser, species: int, face_balls: Array) -> void:
	if lnz.face_extension == 0:
		return
	var from_no: int = 29 if species == KeyBallsData.Species.CAT else 53
	var to_no: int = 37 if species == KeyBallsData.Species.CAT else 55
	var offset: Vector3 = _directional_offset(balls, from_no, to_no, int(lnz.face_extension))
	for ball_no in face_balls:
		if not balls.has(ball_no):
			continue
		_add_ball_offset(balls[ball_no], offset)


func _apply_native_head_enlargement(balls: Dictionary, lnz: LnzParser, species: int) -> void:
	if int(lnz.head_enlargement.x) == 100:
		return
	var pct: int = LnzLiveUtils.s32(int(lnz.head_enlargement.x) - int(lnz.head_enlargement.y))
	var pivot_no: int = 24 if species == KeyBallsData.Species.CAT else 52
	if species == KeyBallsData.Species.BABY:
		pivot_no = KeyBallsData.NATIVE_HEAD_PIVOT_BAB
	if not balls.has(pivot_no):
		return
	var pivot_pos: Vector3 = balls[pivot_no].position
	for ball_no in balls:
		if ball_no == pivot_no:
			continue
		var ba: int = KeyBallsData.get_native_body_area(species, ball_no)
		if ba in KeyBallsData.NATIVE_HEAD_AREAS:
			balls[ball_no].position = _project_point(pivot_pos, balls[ball_no].position, pct)


func _apply_native_ear_extension(balls: Dictionary, lnz: LnzParser, species: int) -> void:
	if int(lnz.ear_extension) == 100:
		return
	var pct: int = int(lnz.ear_extension)
	if species == KeyBallsData.Species.CAT:
		_project_around(balls, 24, 9, pct)
		_project_around(balls, 24, 11, pct)
	else:
		_project_around(balls, 52, 5, pct)
		_project_around(balls, 52, 29, pct)
		_project_around(balls, 5, 6, pct)
		_project_around(balls, 29, 30, pct)


func _project_around(balls: Dictionary, pivot_no: int, target_no: int, pct: int) -> void:
	if not balls.has(pivot_no) or not balls.has(target_no):
		return
	balls[target_no].position = _project_point(balls[pivot_no].position, balls[target_no].position, pct)


func _apply_native_feet_extension(balls: Dictionary, lnz: LnzParser, species: int) -> void:
	if int(lnz.foot_enlargement.x) == 100:
		return
	var pct: int = LnzLiveUtils.s32(int(lnz.foot_enlargement.x) - int(lnz.foot_enlargement.y))
	var pairs: Array
	match species:
		KeyBallsData.Species.CAT:
			pairs = KeyBallsData.NATIVE_FEET_PAIRS_CAT
		KeyBallsData.Species.DOG:
			pairs = KeyBallsData.NATIVE_FEET_PAIRS_DOG
		_:
			pairs = KeyBallsData.NATIVE_FEET_PAIRS_BAB
	for pair in pairs:
		if not balls.has(pair[0]):
			continue
		var pivot_pos: Vector3 = balls[pair[0]].position
		for i in range(1, pair.size()):
			if not balls.has(pair[i]):
				continue
			balls[pair[i]].position = _project_point(pivot_pos, balls[pair[i]].position, pct)


func _directional_offset(balls: Dictionary, from_no: int, to_no: int, ext: int) -> Vector3:
	if not balls.has(from_no) or not balls.has(to_no):
		return Vector3.ZERO
	var from_pos: Vector3 = balls[from_no].position
	var to_pos: Vector3 = balls[to_no].position
	var dx: int = LnzLiveUtils.s16(int(from_pos.x) - int(to_pos.x))
	var dy: int = LnzLiveUtils.s16(int(from_pos.y) - int(to_pos.y))
	var dz: int = LnzLiveUtils.s16(int(from_pos.z) - int(to_pos.z))
	var length: int = _int_len(dx, dy, dz)
	if length == 0:
		return Vector3.ZERO
	var neg_ext: int = LnzLiveUtils.s32(-ext)
	return Vector3(
		float(LnzLiveUtils.s16(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(dx * neg_ext), length))),
		float(LnzLiveUtils.s16(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(dy * neg_ext), length))),
		float(LnzLiveUtils.s16(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(dz * neg_ext), length)))
	)


func _ball_pos(balls: Dictionary, ball_no: int) -> Vector3:
	if balls.has(ball_no):
		return balls[ball_no].position
	return Vector3.ZERO


func _add_ball_offset(ball: BallData, offset: Vector3) -> void:
	ball.position = Vector3(
		float(LnzLiveUtils.s16(int(ball.position.x) + int(offset.x))),
		float(LnzLiveUtils.s16(int(ball.position.y) + int(offset.y))),
		float(LnzLiveUtils.s16(int(ball.position.z) + int(offset.z)))
	)


func _int_len(dx: int, dy: int, dz: int) -> int:
	return int(sqrt(float(dx * dx + dy * dy + dz * dz)))


func _int_mid(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(
		float(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(a.x) + int(b.x)), 2)),
		float(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(a.y) + int(b.y)), 2)),
		float(LnzLiveUtils.trunc_div(LnzLiveUtils.s32(int(a.z) + int(b.z)), 2))
	)


func _int_disp(old_mid: Vector3, new_mid: Vector3) -> Vector3:
	return Vector3(
		float(LnzLiveUtils.s16(int(new_mid.x) - int(old_mid.x))),
		float(LnzLiveUtils.s16(int(new_mid.y) - int(old_mid.y))),
		float(LnzLiveUtils.s16(int(new_mid.z) - int(old_mid.z)))
	)


func _s16_sub(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(
		float(LnzLiveUtils.s16(int(a.x) - int(b.x))),
		float(LnzLiveUtils.s16(int(a.y) - int(b.y))),
		float(LnzLiveUtils.s16(int(a.z) - int(b.z)))
	)


func _s16_add(a: Vector3, b: Vector3) -> Vector3:
	return Vector3(
		float(LnzLiveUtils.s16(int(a.x) + int(b.x))),
		float(LnzLiveUtils.s16(int(a.y) + int(b.y))),
		float(LnzLiveUtils.s16(int(a.z) + int(b.z)))
	)


func _project_point(anchor: Vector3, target: Vector3, pct: int) -> Vector3:
	var dx: int = LnzLiveUtils.s32(int(target.x) - int(anchor.x))
	var dy: int = LnzLiveUtils.s32(int(target.y) - int(anchor.y))
	var dz: int = LnzLiveUtils.s32(int(target.z) - int(anchor.z))
	return Vector3(
		float(LnzLiveUtils.s16(int(anchor.x) + LnzLiveUtils.trunc_div(LnzLiveUtils.s32(dx * pct), 100))),
		float(LnzLiveUtils.s16(int(anchor.y) + LnzLiveUtils.trunc_div(LnzLiveUtils.s32(dy * pct), 100))),
		float(LnzLiveUtils.s16(int(anchor.z) + LnzLiveUtils.trunc_div(LnzLiveUtils.s32(dz * pct), 100)))
	)


func _apply_extensions_legacy(all_ball_dict: Dictionary, lnz: LnzParser):
	var base_ball_dict = all_ball_dict.balls
	var addball_dict = all_ball_dict.addballs

	var legs
	var body_ext
	var face_ext
	var head_ext
	var foot_ext
	var ear_ext

	var ext = KeyBallsData.get_extensions(lnz.species)
	if ext.size() == 0:
		return all_ball_dict
	legs = ext["legs"]
	body_ext = ext["body_ext"]
	face_ext = ext["face_ext"]
	head_ext = ext["head_ext"]
	foot_ext = ext["foot_ext"]
	ear_ext = ext["ear_ext"]

	# legs
	# for ball_no in legs[0]:
	# 	var ball = base_ball_dict[ball_no]
	# 	if ball_no in [legs[0][0], legs[0][1]]:
	# 		ball.position.y += abs(ball.position.y * (lnz.leg_extensions.x / 100.0))
	# 	else:
	# 		ball.position.y += lnz.leg_extensions.x
	# for ball_no in legs[1]:
	# 	var ball = base_ball_dict[ball_no]
	# 	if ball_no in [legs[1][0], legs[1][1]]:
	# 		ball.position.y += abs(ball.position.y * abs(lnz.leg_extensions.y / 100.0))
	# 	else:
	# 		ball.position.y += lnz.leg_extensions.y

	# legs
	var front_legs = legs[0]
	var back_legs = legs[1]

	var front_legs_set = {}
	for b in front_legs:
		front_legs_set[b] = true

	var back_legs_set = {}
	for b in back_legs:
		back_legs_set[b] = true

	var ext_front = lnz.leg_extensions.x
	var ext_back = lnz.leg_extensions.y

	if lnz.species == KeyBallsData.Species.BABY:
		pass
	else:
		# tilt/raise head+body
		# var z_front = 0.0
		# var z_back = 0.0

		# if front_legs.size() > 0:
		# 	z_front = base_ball_dict[front_legs[0]].position.z
		# if back_legs.size() > 0:
		# 	z_back = base_ball_dict[back_legs[0]].position.z

		# for ball_no in base_ball_dict:
		# 	var ball = base_ball_dict[ball_no]

		# 	if front_legs_set.has(ball_no) or back_legs_set.has(ball_no):
		# 		# plant legs
		# 		pass
		# 	else:
		# 		# tilt body
		# 		var t = 0.5
		# 		if abs(z_back - z_front) > 0.001:
		# 			t = (ball.position.z - z_front) / (z_back - z_front)
		# 		# lift body
		# 		var lift = lerp(ext_front, ext_back, t)
		# 		ball.position.y -= lift

		# tilt/raise body, raise head
		var z_front = 0.0
		var z_back = 0.0

		if front_legs.size() > 0:
			z_front = base_ball_dict[front_legs[0]].position.z
		if back_legs.size() > 0:
			z_back = base_ball_dict[back_legs[0]].position.z

		var head_set = {}
		for b in head_ext:
			head_set[b] = true

		for ball_no in base_ball_dict:
			var ball = base_ball_dict[ball_no]

			if front_legs_set.has(ball_no) or back_legs_set.has(ball_no):
				# plant legs
				pass
			else:
				var t = 0.5
				if abs(z_back - z_front) > 0.001:
					t = (ball.position.z - z_front) / (z_back - z_front)

				if head_set.has(ball_no) or ball.position.z < z_front:
					t = 0.0
				else:
					t = clamp(t, 0.0, 1.0)

				var lift = lerp(ext_front, ext_back, t)
				ball.position.y -= lift

	# body
	var special_ball = body_ext[0]
	if not base_ball_dict.has(special_ball):
		return {balls = base_ball_dict, addballs = addball_dict, paintballs = all_ball_dict.paintballs}
	for ball_no in body_ext:
		if ball_no == special_ball:
			continue
		if not base_ball_dict.has(ball_no):
			continue
		var ball = base_ball_dict[ball_no]
		ball.position.z += lnz.body_extension * 2
	base_ball_dict[special_ball].position.z += lnz.body_extension

	# face
	var head_ball_key = head_ext[0]
	if not base_ball_dict.has(head_ball_key):
		return {balls = base_ball_dict, addballs = addball_dict, paintballs = all_ball_dict.paintballs}
	var head_rot = base_ball_dict[head_ball_key].rotation
	for ball_no in face_ext:
		if not base_ball_dict.has(ball_no):
			continue
		var ball = base_ball_dict[ball_no]
		ball.position.z -= lnz.face_extension

	# head enlargement
	var head_pos = base_ball_dict[head_ball_key].position
	for ball_no in head_ext:
		if not base_ball_dict.has(ball_no):
			continue
		var ball = base_ball_dict[ball_no]
		if ball_no != head_ball_key:
			var mod_v = ball.position - head_pos
			mod_v = mod_v * (lnz.head_enlargement.x / 100.0)
			mod_v += head_pos
			ball.position = Vector3(floor(mod_v.x), floor(mod_v.y), floor(mod_v.z))
		ball.size = floor(ball.size * (lnz.head_enlargement.x / 100.0))
		ball.size += lnz.head_enlargement.y

	# feet
	for foot_group in foot_ext:
		if not base_ball_dict.has(foot_group[0]):
			continue
		var foot_pos = base_ball_dict[foot_group[0]].position
		for ball_no in foot_group:
			if not base_ball_dict.has(ball_no):
				continue
			var ball = base_ball_dict[ball_no]
			if ball_no != foot_group[0]:
				var mod_v = ball.position - foot_pos
				mod_v = mod_v * (lnz.foot_enlargement.x / 100.0)
				mod_v += foot_pos
				ball.position = Vector3(
					floor(mod_v.x), floor(mod_v.y), floor(mod_v.z)
				)
			ball.size = floor(ball.size * (lnz.foot_enlargement.x / 100.0))
			ball.size += lnz.foot_enlargement.y

	# ears
	for base_ball_no in ear_ext:
		if not base_ball_dict.has(base_ball_no):
			continue
		var base_ball = base_ball_dict[base_ball_no]
		for k in ear_ext[base_ball_no]:
			if not base_ball_dict.has(k):
				continue
			var ear_ball = base_ball_dict[k]
			var vector_from_base = ear_ball.position - base_ball.position
			vector_from_base *= (lnz.ear_extension / 100.0)
			ear_ball.position = base_ball.position + vector_from_base

	return {balls = base_ball_dict, addballs = addball_dict, paintballs = all_ball_dict.paintballs}


func munge_balls_no_move(all_ball_dict: Dictionary, lnz: LnzParser):
	var base_ball_dict = all_ball_dict.balls
	var lnz_balls = lnz.balls

	for k in base_ball_dict:
		var v: BallData = lnz_balls.get(k)
		var b: BallData = base_ball_dict.get(k)
		if b == null or v == null:
			continue
		b.size += v.size
		b.outline_color_index = v.outline_color_index
		b.outline = v.outline
		b.fuzz = v.fuzz
		b.texture_id = v.texture_id
		b.color_index = v.color_index
		base_ball_dict[k] = b

	return {
		balls = base_ball_dict,
		addballs = all_ball_dict.addballs,
		paintballs = all_ball_dict.paintballs
	}

# TBD: Delete old function later
# func munge_balls(all_ball_dict: Dictionary, lnz: LnzParser):
# 	var base_ball_dict = all_ball_dict.balls
# 	var lnz_balls = lnz.balls
#
# 	for k in base_ball_dict:
# 		var v: BallData = lnz_balls.get(k)
# 		var b: BallData = base_ball_dict.get(k)
# 		if b == null or v == null:
# 			continue
# 		b.size += v.size
# 		b.outline_color_index = v.outline_color_index
# 		b.outline = v.outline
# 		b.fuzz = v.fuzz
# 		b.texture_id = v.texture_id
# 		b.color_index = v.color_index
# 		base_ball_dict[k] = b
#
# 	return {
# 		balls = base_ball_dict,
# 		addballs = all_ball_dict.addballs,
# 		paintballs = all_ball_dict.paintballs
# 	}


func apply_move(all_ball_dict: Dictionary, lnz: LnzParser):
	var base_ball_dict = all_ball_dict.balls
	for m in lnz.moves:
		if not base_ball_dict.has(m.ball_no):
			continue
		var b: BallData = base_ball_dict[m.ball_no]
		if b == null:
			continue
		_orig_lnz_pos[m.ball_no] = b.position
		var move_base = b
		var rot = move_base.rotation
		if m.relative_to != null and base_ball_dict.has(m.relative_to):
			rot = base_ball_dict[m.relative_to].rotation
		var rotated = apply_movement_with_rotation(m.position, rot)
		b.position.x = LnzLiveUtils.s16(int(move_base.position.x) + LnzLiveUtils.s16(int(rotated.x)))
		b.position.y = LnzLiveUtils.s16(int(move_base.position.y) + LnzLiveUtils.s16(int(rotated.y)))
		b.position.z = LnzLiveUtils.s16(int(move_base.position.z) + LnzLiveUtils.s16(int(rotated.z)))
		base_ball_dict[m.ball_no] = b

	return {
		balls = base_ball_dict,
		addballs = all_ball_dict.addballs,
		paintballs = all_ball_dict.paintballs
	}

func apply_movement_with_rotation(vec: Vector3, rot_bytes: Vector3) -> Vector3:
	return LnzLiveUtils.s_rotate_point(vec, rot_bytes)

func get_projection_scale(ball_no: int) -> float:
	# Summarize [Project Ball] effects on target ballz
	var weights = {}
	var moved = ball_map.get(ball_no)
	if not is_instance_valid(moved):
		return 1.0
	for id in ball_map:
		var node = ball_map[id]
		if is_instance_valid(node):
			weights[id] = 1.0 if node == moved else 0.0
	for projection in lnz.project_ball:
		var projected = ball_map.get(projection.project_ball)
		if not is_instance_valid(projected) or not weights.has(projection.fixed_ball):
			continue
		var amount: float = float(projection.amount) / 100.0
		var weight = weights[projection.project_ball]
		var change = lerp(weights[projection.fixed_ball], weight, amount) - weight
		if weights.has(projection.project_ball):
			weights[projection.project_ball] += change
	return weights.get(ball_no, 1.0)

func get_drag_position_scale(ball_no: int, is_addball: bool) -> float:
	# Track xyz delta for target ballz after [Project Ball] effects
	var scale = get_projection_scale(ball_no)
	if not is_addball:
		var extensions = KeyBallsData.get_extensions(lnz.species)
		if not extensions.empty():
			var head = extensions.head_ext
			if ball_no != head[0] and ball_no in head:
				scale *= lnz.head_enlargement.x / 100.0
			for ears in extensions.ear_ext.values():
				if ball_no in ears:
					scale *= lnz.ear_extension / 100.0
					break
	return scale

func get_ball_rotation_bytes(ball_no: int) -> Vector3:
	# Get frame rotation bytes for target ballz
	for b in balls:
		if b.ball_no == ball_no:
			return b.rotation
	return Vector3.ZERO

# TBD: Delete old function later
# func apply_projections():
# 	# Legacy float-space projections (called from non-new_create branch)
# 	# Kept for partial updates; new full builds use apply_projections_int
# 	var outputs = {}
#
# 	var eyes_keys = []
# 	if lnz != null and not lnz.custom_eyes.empty():
# 		eyes_keys = lnz.custom_eyes.keys()
# 	else:
# 		eyes_keys = KeyBallsData.get_eyes(lnz.species).keys()
#
# 	for project_ball_data in lnz.project_ball:
# 		var p_ball = project_ball_data.project_ball
# 		var f_ball = project_ball_data.fixed_ball
#
# 		if lnz.addballs.has(p_ball) or lnz.addballs.has(f_ball) or p_ball in eyes_keys:
# 			continue
#
# 		var visual_ball = ball_map.get(p_ball) as Spatial
# 		var static_ball = ball_map.get(f_ball) as Spatial
# 		
# 		if not is_instance_valid(visual_ball) or not is_instance_valid(static_ball):
# 			continue 
#
# 		var base_pos = static_ball.global_transform.origin
# 		var vec = visual_ball.global_transform.origin - base_pos
# 		var amount = project_ball_data.amount / 100.0
# 		visual_ball.global_transform.origin = base_pos + (vec * amount)
#
# 	for project_ball_data in lnz.project_ball:
# 		var p_ball = project_ball_data.project_ball
# 		var f_ball = project_ball_data.fixed_ball
#
# 		if not lnz.addballs.has(p_ball) and not lnz.addballs.has(f_ball):
# 			continue
#
# 		var visual_ball = ball_map.get(p_ball) as Spatial
# 		var static_ball = ball_map.get(f_ball) as Spatial
# 		
# 		if not is_instance_valid(visual_ball) or not is_instance_valid(static_ball):
# 			continue 
#
# 		var base_pos = static_ball.global_transform.origin
# 		var vec = visual_ball.global_transform.origin - base_pos
# 		var amount = project_ball_data.amount / 100.0
# 		visual_ball.global_transform.origin = base_pos + (vec * amount)


func apply_projections_int(all_ball_dict: Dictionary, lnz_info: LnzParser) -> Dictionary:
	var base_balls = all_ball_dict.balls
	for pb in lnz_info.project_ball:
		var fixed_ball: int = pb.fixed_ball
		var proj_ball: int = pb.project_ball
		var amount: int = pb.amount
		if lnz_info.addballs.has(proj_ball) or lnz_info.addballs.has(fixed_ball):
			continue
		if not base_balls.has(fixed_ball) or not base_balls.has(proj_ball):
			continue
		var anchor: Vector3 = base_balls[fixed_ball].position
		var target: Vector3 = base_balls[proj_ball].position
		var dx: int = int(target.x) - int(anchor.x)
		var dy: int = int(target.y) - int(anchor.y)
		var dz: int = int(target.z) - int(anchor.z)
		var dx_proj: int = LnzLiveUtils.s32(dx * amount)
		var proj_x: int = LnzLiveUtils.s16(int(anchor.x) + LnzLiveUtils.trunc_div(dx_proj, 100))
		var dy_proj: int = LnzLiveUtils.s32(dy * amount)
		var proj_y: int = LnzLiveUtils.s16(int(anchor.y) + LnzLiveUtils.trunc_div(dy_proj, 100))
		var dz_proj: int = LnzLiveUtils.s32(dz * amount)
		var proj_z: int = LnzLiveUtils.s16(int(anchor.z) + LnzLiveUtils.trunc_div(dz_proj, 100))
		base_balls[proj_ball].position.x = float(proj_x)
		base_balls[proj_ball].position.y = float(proj_y)
		base_balls[proj_ball].position.z = float(proj_z)
	return all_ball_dict

func _assemble_addballs(all_ball_dict: Dictionary, _lnz_info: LnzParser) -> Dictionary:
	var base_balls = all_ball_dict.balls
	var addballs = all_ball_dict.addballs
	for k in addballs:
		var ab = addballs[k]
		if ab.add_group != 0:
			ab.size = -16384
			continue
		var parent_ref = base_balls.get(ab.base)
		if not parent_ref:
			parent_ref = addballs.get(ab.base)
		if not parent_ref:
			continue
		# Inherit parent's raw rotation bytes
		var rot_vec: Vector3
		if parent_ref is AddBallData:
			rot_vec = parent_ref.rot_bytes
		else:
			rot_vec = Vector3(float(parent_ref.rotation.x), float(parent_ref.rotation.y), float(parent_ref.rotation.z))
		# Rotate local LNZ offset via s_rotate_point
		var local_off: Vector3 = Vector3(float(ab.position.x), float(ab.position.y), float(ab.position.z))
		var rotated: Vector3 = LnzLiveUtils.s_rotate_point(local_off, rot_vec)
		ab.position.x = LnzLiveUtils.s16(int(parent_ref.position.x) + LnzLiveUtils.s32(LnzLiveUtils.s16(int(rotated.x))))
		ab.position.y = LnzLiveUtils.s16(int(parent_ref.position.y) + LnzLiveUtils.s32(LnzLiveUtils.s16(int(rotated.y))))
		ab.position.z = LnzLiveUtils.s16(int(parent_ref.position.z) + LnzLiveUtils.s32(LnzLiveUtils.s16(int(rotated.z))))
	return all_ball_dict


func apply_projections_int_addball(all_ball_dict: Dictionary, lnz_info: LnzParser) -> Dictionary:
	var addball_dict: Dictionary = all_ball_dict.addballs
	for pb in lnz_info.project_ball:
		var fixed_ball: int = pb.fixed_ball
		var proj_ball: int = pb.project_ball
		var amount: int = pb.amount
		if not (lnz_info.addballs.has(proj_ball) or lnz_info.addballs.has(fixed_ball)):
			continue
		var anchor: Vector3
		if addball_dict.has(fixed_ball):
			anchor = addball_dict[fixed_ball].position
		elif all_ball_dict.balls.has(fixed_ball):
			anchor = all_ball_dict.balls[fixed_ball].position
		else:
			continue
		var target: Vector3
		if addball_dict.has(proj_ball):
			target = addball_dict[proj_ball].position
		elif all_ball_dict.balls.has(proj_ball):
			target = all_ball_dict.balls[proj_ball].position
		else:
			continue
		var dx: int = int(target.x) - int(anchor.x)
		var dy: int = int(target.y) - int(anchor.y)
		var dz: int = int(target.z) - int(anchor.z)
		var dx_proj2: int = LnzLiveUtils.s32(dx * amount)
		var proj_x2: int = LnzLiveUtils.s16(int(anchor.x) + LnzLiveUtils.trunc_div(dx_proj2, 100))
		var dy_proj2: int = LnzLiveUtils.s32(dy * amount)
		var proj_y2: int = LnzLiveUtils.s16(int(anchor.y) + LnzLiveUtils.trunc_div(dy_proj2, 100))
		var dz_proj2: int = LnzLiveUtils.s32(dz * amount)
		var proj_z2: int = LnzLiveUtils.s16(int(anchor.z) + LnzLiveUtils.trunc_div(dz_proj2, 100))
		if addball_dict.has(proj_ball):
			addball_dict[proj_ball].position.x = float(proj_x2)
			addball_dict[proj_ball].position.y = float(proj_y2)
			addball_dict[proj_ball].position.z = float(proj_z2)
		elif all_ball_dict.balls.has(proj_ball):
			all_ball_dict.balls[proj_ball].position.x = float(proj_x2)
			all_ball_dict.balls[proj_ball].position.y = float(proj_y2)
			all_ball_dict.balls[proj_ball].position.z = float(proj_z2)
	return all_ball_dict


func get_projection_preview_deltas(moved: Dictionary) -> Dictionary:
	# Preview displacement by [Project Ball] entries 
	var delta: Dictionary = {}
	for ball_no in moved:
		delta[ball_no] = moved[ball_no]

	for pb in lnz.project_ball:
		if lnz.addballs.has(pb.fixed_ball) or lnz.addballs.has(pb.project_ball):
			continue
		if moved.has(pb.project_ball):
			continue
		delta[pb.project_ball] = _preview_entry_delta(delta, pb)

	for ab_no in lnz.addballs:
		if moved.has(ab_no):
			continue
		var ab = lnz.addballs[ab_no]
		if ab == null or ab.add_group != 0:
			continue
		var parent_no: int = ab.base
		var guard: int = 0
		while guard < 64:
			if delta.has(parent_no):
				delta[ab_no] = delta[parent_no]
				break
			if not lnz.addballs.has(parent_no):
				break
			parent_no = lnz.addballs[parent_no].base
			guard += 1

	for pb in lnz.project_ball:
		if not (lnz.addballs.has(pb.fixed_ball) or lnz.addballs.has(pb.project_ball)):
			continue
		if moved.has(pb.project_ball):
			continue
		delta[pb.project_ball] = _preview_entry_delta(delta, pb)

	var result: Dictionary = {}
	for ball_no in delta:
		if moved.has(ball_no) or delta[ball_no] == Vector3.ZERO:
			continue
		result[ball_no] = delta[ball_no]
	return result

func _preview_entry_delta(delta: Dictionary, pb) -> Vector3:
	var amount: float = float(pb.amount) / 100.0
	var delta_fixed: Vector3 = delta.get(pb.fixed_ball, Vector3.ZERO)
	var delta_proj: Vector3 = delta.get(pb.project_ball, Vector3.ZERO)
	return delta_fixed * (1.0 - amount) + delta_proj * amount


func _apply_sizes_final(all_ball_dict: Dictionary, lnz_info: LnzParser) -> Dictionary:
	var base_balls: Dictionary = all_ball_dict.balls
	var addballs: Dictionary = all_ball_dict.addballs
	var size_scale: float = lnz_info.scales[1]
	var pos_scale: float = lnz_info.scales[0]
	var frame_data: Dictionary = {}
	if current_bdt and current_bdt.frames.size() > current_frame:
		frame_data = current_bdt.frames[current_frame]
	
	# 1. Base balls: apply BDT size deltas (last-wins on raw size)
	for k in base_balls:
		var ball: BallData = base_balls[k]
		var effective_size: int = ball.size
		if typeof(frame_data) == TYPE_DICTIONARY and frame_data.has("size_deltas"):
			var deltas: Array = frame_data["size_deltas"]
			for delta_entry in deltas:
				if delta_entry.ball == k:
					effective_size = LnzLiveUtils.s16(LnzLiveUtils.s32(effective_size + delta_entry.delta))
		if effective_size <= 0:
			_negative_balls[k] = true
		# Store effective size for anchored addball sizing
		ball.size = effective_size
	
	# 2. Anchored addball sizing (before scaling, per master branch order)
	for k in addballs:
		var ab = addballs[k]
		if ab.anchor_ball > -1 and base_balls.has(ab.anchor_ball):
			var raw_anchored_size: int = base_balls[ab.anchor_ball].size + ab.size
			if raw_anchored_size <= 0:
				_negative_balls[k] = true
			ab.size = max(1, raw_anchored_size)
	
	# 3. Scale base balls
	for k in base_balls:
		var ball: BallData = base_balls[k]
		ball.size = LnzLiveUtils.lnz_to_visual_size_snapped(ball.size, size_scale)
		ball.position = ball.position * (pos_scale / 255.0)
	
	# 4. Addballs: mark unanchored negative, then scale
	for k in addballs:
		var ab = addballs[k]
		if ab.anchor_ball == -1:
			if ab.size <= 0:
				_negative_balls[k] = true
		ab.size = LnzLiveUtils.lnz_to_visual_size_snapped(ab.size, size_scale)
		ab.position = ab.position * (pos_scale / 255.0)
	
	return all_ball_dict

func apply_sizes(all_ball_dict: Dictionary, lnz: LnzParser):
	var size_scale = lnz.scales[1]
	var pos_scale = lnz.scales[0]
	
	# Base Ballz
	for k in all_ball_dict.balls:
		var ball = all_ball_dict.balls[k]
		# Apply BDT size deltas (last-wins per ball)
		var frame_data = current_bdt.frames[current_frame] if current_bdt and current_bdt.frames.size() > current_frame else {}
		if typeof(frame_data) == TYPE_DICTIONARY and frame_data.has("size_deltas"):
			var deltas: Array = frame_data["size_deltas"]
			for delta_entry in deltas:
				if delta_entry.ball == k:
					ball.size = LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(ball.size + delta_entry.delta)))
		# negative ball size
		if ball.size <= 0:
			_negative_balls[k] = true

		# fixed-point radius >> 9
		ball.size = LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(ball.size * size_scale)) >> 9)

		# draw_small_balls: if diameter > 0 and radius <= 0, force radius = 1
		if lnz.draw_small_balls != 0 and ball.size > 0 and ball.size <= 0:
			ball.size = 1

		# fixed-point position >> 8
		ball.position.x = float(LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(int(ball.position.x * 256.0)) * pos_scale)) >> 8)
		ball.position.y = float(LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(int(ball.position.y * 256.0)) * pos_scale)) >> 8)
		ball.position.z = float(LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(int(ball.position.z * 256.0)) * pos_scale)) >> 8)

		# final radius clamp to 0..64
		ball.size = clamp(ball.size, 0, 64)
	
	# Add Ballz
	for k in all_ball_dict.addballs:
		var ball = all_ball_dict.addballs[k]
		ball.size = LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(ball.size * size_scale)) >> 9)
		ball.size = clamp(ball.size, 0, 64)
		ball.position.x = float(LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(int(ball.position.x * 256.0)) * pos_scale)) >> 8)
		ball.position.y = float(LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(int(ball.position.y * 256.0)) * pos_scale)) >> 8)
		ball.position.z = float(LnzLiveUtils.s16(LnzLiveUtils.s32(LnzLiveUtils.s16(int(ball.position.z * 256.0)) * pos_scale)) >> 8)

	return {
		balls = all_ball_dict.balls,
		addballs = all_ball_dict.addballs,
		paintballs = all_ball_dict.paintballs
	}

func fuzz_to_amount(fuzz: float) -> float:
	return clamp(int(fuzz), 0, 7)

func snap_ball_size(size: float) -> float:
	# return size - 1 - fmod(size, 2)
	return round(size)

func base_z_offset(base_z: float) -> float:
	return base_z * 20.0 + 10.0

func normalize_ball_size(size: float, scale: float) -> float:
	var s = max(1, round((size - 2) * (scale / 255.0)))
	s -= 1 - fmod(s, 2)
	return max(1, s)

func get_real_ball_size(ball_size):
	return ball_size

### ANIMATIONS ###
# set_animation
# set_frame
# symmetrize_skeleton
# disable_tpose
# _on_AnimPicker_text_entered
# _on_PrevAnim_pressed
# _on_NextAnim_pressed
# _on_TPoseCheckBox_toggled


func set_animation(anim_index: int):
	if t_pose_active and not is_setting_tpose:
		disable_tpose()

	if not bhd or bhd.animation_ranges.empty():
		print("[ERROR] dog_generator: set_animation: No valid BHD loaded.")
		return

	current_animation = clamp(anim_index, 0, bhd.animation_ranges.size() - 1)

	var anim_frames = bhd.get_frame_offsets_for(anim_index)
	if anim_frames.empty():
		print("[WARNING] dog_generator: set_animation: animation %d has no frames in BHD" % anim_index)
		anim_frames = [0]

	var bdt_filename = current_bdt_prefix + str(anim_index) + ".bdt"
	var new_bdt = BdtParser.new(bdt_filename, anim_frames, bhd.num_balls)

	if new_bdt == null or new_bdt.frames.empty():
		print("[ERROR] dog_generator: set_animation: failed to load BDT frames for: ", bdt_filename)
		return

	current_bdt = new_bdt
	set_frame(0)
	emit_signal("animation_loaded", anim_frames.size())
	
	var anim_picker = _animation_container.get_node("AnimPicker")
	anim_picker.text = str(anim_index)

func set_frame(frame: int):
	if t_pose_active and not is_setting_tpose:
		disable_tpose()

	if not current_bdt or current_bdt.frames.empty():
		return

	current_frame = clamp(frame, 0, current_bdt.frames.size() - 1)

	var frame_data = current_bdt.frames[current_frame]
	var frame_balls = frame_data["balls"] if typeof(frame_data) == TYPE_DICTIONARY else frame_data

	if balls.empty():
		for n in bhd.num_balls:
			var x = frame_balls[n]
			balls.append(BallData.new(bhd.ball_sizes[n], x.position, n, x.rotation))
	else:
		for n in bhd.num_balls:
			var x = frame_balls[n]
			var b = balls[n]
			b.position = x.position
			b.rotation = x.rotation

	if t_pose_active:
		symmetrize_skeleton()

	init_visual_balls(lnz, false)

func symmetrize_skeleton():
	var symmetry_data = KeyBallsData.get_symmetry_dict(lnz.species)
	if symmetry_data.size() == 0:
		return

	for section in symmetry_data.values():
		for part in section.values():
			if part.has("left") and part.has("right"):
				var left_indices = part["left"]
				var right_indices = part["right"]

				var pair_count = min(left_indices.size(), right_indices.size())
				for i in range(pair_count):
					var l_idx = left_indices[i]
					var r_idx = right_indices[i]

					if l_idx < balls.size() and r_idx < balls.size():
						var l_ball = balls[l_idx]
						var r_ball = balls[r_idx]

						r_ball.position.x = -l_ball.position.x
						r_ball.position.y = l_ball.position.y
						r_ball.position.z = l_ball.position.z

						r_ball.rotation.x = l_ball.rotation.x
						r_ball.rotation.y = -l_ball.rotation.y
						r_ball.rotation.z = -l_ball.rotation.z

func disable_tpose():
	if not t_pose_active: 
		return
		
	is_setting_tpose = true
	if t_pose_checkbox:
		t_pose_checkbox.pressed = false
	t_pose_active = false
	is_setting_tpose = false

func _on_AnimPicker_text_entered(new_text):
	var i = int(new_text)
	if i < bhd.animation_ranges.size():
		set_animation(int(new_text))

func _on_PrevAnim_pressed():
	if current_animation > 0:
		set_animation(current_animation - 1)
	else:
		print("[WARNING] dog_generator: _on_PrevAnim_pressed: already at first animation, cannot go back further")

func _on_NextAnim_pressed():
	set_animation(current_animation + 1)

func _on_TPoseCheckBox_toggled(button_pressed):
	if is_setting_tpose:
		return

	t_pose_active = button_pressed

	if t_pose_active:
		_saved_anim_index = current_animation
		_saved_frame_index = current_frame
		
		var play_button = _animation_container.get_node("Button")
		if play_button.pressed:
			play_button.pressed = false
		
		is_setting_tpose = true 
		
		set_animation(0) 
		set_frame(0)
		
		is_setting_tpose = false 

	else:
		is_setting_tpose = true 
		set_animation(_saved_anim_index)
		set_frame(_saved_frame_index)
		is_setting_tpose = false


### VISIBILITY ###
# is_special_ball
# is_hidden_ball
# hide_ball
# unhide_all_balls
# _apply_hidden_state_to_visuals
# _restore_hidden_states
# _clear_hidden_state_lists
# _on_EyeLidButton_pressed
# _on_ToggleSpecialBalls_toggled
# _on_TransparencyCheckBox_toggled
# set_visibility_for_group
# _on_draw_toggle_toggled
# _on_OmittedBallCheckBox_toggled


func _should_ball_be_visible(ball_no: int, node: Spatial) -> bool:
	return _vis_mgr._should_ball_be_visible(ball_no, node)

func _should_line_be_visible(line_idx: int, node: Spatial) -> bool:
	return _vis_mgr._should_line_be_visible(line_idx, node)

func _should_polygon_be_visible(poly_idx: int, node: Spatial) -> bool:
	return _vis_mgr._should_polygon_be_visible(poly_idx, node)

func _update_all_ball_visibility():
	_vis_mgr._update_all_ball_visibility()

func _apply_visibility_state(node_map, method_name, state):
	_vis_mgr._apply_visibility_state(node_map, method_name, state)

func is_special_ball(species: int, ball_no: int) -> bool:
	return _vis_mgr.is_special_ball(species, ball_no)

func is_hidden_ball(ball_no):
	return _vis_mgr.is_hidden_ball(ball_no)

func hide_ball(ball_no):
	_vis_mgr.hide_ball(ball_no)

func unhide_all_balls():
	_vis_mgr.unhide_all_balls()

func _apply_hidden_state_to_visuals(ball_no):
	_vis_mgr._apply_hidden_state_to_visuals(ball_no)

func _restore_hidden_states():
	_vis_mgr._restore_hidden_states()

func _on_EyeLidButton_pressed():
	eyelid_mode = (eyelid_mode + 1) % EYELID_LABELS.size()
	eyelid_button.icon = EYELID_ICONS[eyelid_mode]
	_update_eyelids(EYELID_TILTS[eyelid_mode])

func _on_ToggleSpecialBalls_toggled(button_pressed):
	draw_special_balls = button_pressed
	_update_all_ball_visibility()

func _on_ToggleNegativeBalls_toggled(button_pressed):
	print("[STATUS] Node: _on_ToggleNegativeBalls_toggled: setting negative balls visibility to %s" % button_pressed)
	draw_negative_balls = button_pressed
	_update_all_ball_visibility()

func _on_TransparencyCheckBox_toggled(button_pressed):
	var balls = get_tree().get_nodes_in_group("balls")
	for ball in balls:
		if ball is Spatial:
			ball.set_transparency(button_pressed)
	var addballs = get_tree().get_nodes_in_group("addballs")
	for addball in addballs:
		if addball is Spatial:
			addball.set_transparency(button_pressed)
	var lines = get_tree().get_nodes_in_group("lines")
	for line in lines:
		if line is Spatial:
			line.set_transparency(button_pressed)
	var polygons = get_tree().get_nodes_in_group("polygons")
	for polygon in polygons:
		if polygon is Spatial:
			polygon.set_transparency(button_pressed)
	var paintballs = get_tree().get_nodes_in_group("paintballs")
	for paintball in paintballs:
		if paintball.has_method("set_transparency"):
			paintball.set_transparency(button_pressed)
		elif paintball.get_parent().has_method("set_transparency"):
			paintball.get_parent().set_transparency(button_pressed)

func set_visibility_for_group(group_name: String, is_visible: bool):
	var nodes = get_tree().get_nodes_in_group(group_name)
	for node in nodes:
		if node is Spatial:
			if is_visible and node.get("omitted") and not draw_omitted_balls:
				node.set_visible(false)
			elif is_visible and "ball_no" in node and _negative_balls.has(node.ball_no) and not draw_negative_balls:
				node.set_visible(false)
			elif is_visible and node.is_in_group("special_balls") and not draw_special_balls:
				node.set_visible(false)
			elif is_visible and node.is_in_group("addballs") and not draw_addballs:
				node.set_visible(false)
			elif is_visible and node.is_in_group("balls") and not draw_balls:
				node.set_visible(false)
			else:
				node.set_visible(is_visible)

func _on_draw_toggle_toggled(button_pressed, group_name):
	print("[STATUS] Node: _on_draw_toggle_toggled: setting %s visibility to %s" % [group_name, button_pressed])
	set("draw_" + group_name, button_pressed)
	_update_all_ball_visibility()

func _on_OmittedBallCheckBox_toggled(button_pressed):
	print("[STATUS] Node: _on_OmittedBallCheckBox_toggled: setting omitted balls visibility to %s" % button_pressed)
	draw_omitted_balls = button_pressed
	_update_all_ball_visibility()

func _clear_hidden_state_lists():
	_vis_mgr._clear_hidden_state_lists()


### PAINTBALLZ ###
# _create_paintball_instance
# _setup_paintball_node
# add_pending_paintball
# remove_last_pending_paintball
# remove_paintball_by_uid
# remove_specific_pending_paintball
# get_pending_paintballs_data
# get_pending_paintball_nodes
# get_pending_paintball_nodes_for_layer
# get_layer_outline_color
# rebuild_pending_paintball_visuals
# clear_pending_paintballz
# _clear_paintball_state_on_model_load
# clear_auto_paintballz
# _clear_paintball_list
# auto_paintball_world_offset
# make_paintball_adapter
# _on_randomize_auto_paintballz
# _on_apply_auto_paintballz


func _create_paintball_instance(base_ball_node):
	return _pb_mgr._create_paintball_instance(base_ball_node)

func _setup_paintball_node(pb_visual_ball, pb_data, base_ball_node, pb_pos, pb_diameter, existing_count, list_size):
	return _pb_mgr._setup_paintball_node(pb_visual_ball, pb_data, base_ball_node, pb_pos, pb_diameter, existing_count, list_size)

func add_pending_paintball(paintball_info):
	_pb_mgr.add_pending_paintball(paintball_info)

func remove_last_pending_paintball():
	return _pb_mgr.remove_last_pending_paintball()

func remove_paintball_by_uid(uid: int):
	_pb_mgr.remove_paintball_by_uid(uid)

func remove_specific_pending_paintball(paintball_node):
	_pb_mgr.remove_specific_pending_paintball(paintball_node)

func get_pending_paintballs_data():
	return _pb_mgr.get_pending_paintballs_data()

func get_pending_paintball_nodes():
	return _pb_mgr.get_pending_paintball_nodes()

func clear_pending_paintballz():
	_pb_mgr.clear_pending_paintballz()

func _clear_paintball_state_on_model_load():
	_pb_mgr._clear_paintball_state_on_model_load()

func clear_auto_paintballz():
	_pb_mgr.clear_auto_paintballz()

func _on_randomize_auto_paintballz(paintballz):
	_pb_mgr._on_randomize_auto_paintballz(paintballz)

func _on_apply_auto_paintballz():
	_pb_mgr._on_apply_auto_paintballz()

func get_pending_paintball_nodes_for_layer(layer_id: int) -> Array:
	return _pb_mgr.get_pending_paintball_nodes_for_layer(layer_id)

func get_layer_outline_color(layer_id: int) -> int:
	return _pb_mgr.get_layer_outline_color(layer_id)

func rebuild_pending_paintball_visuals():
	_pb_mgr.rebuild_pending_paintball_visuals()

func _clear_paintball_list(node_list: Array, data_list: Array):
	_pb_mgr._clear_paintball_list(node_list, data_list)

func auto_paintball_world_offset(pb_data, base_node):
	return _pb_mgr.auto_paintball_world_offset(pb_data, base_node)

func make_paintball_adapter(src):
	return _pb_mgr.make_paintball_adapter(src)

### ADD BALLZ ###
# _validate_addball_props
# inject_single_addball
# apply_extensions_for_addball


func _validate_addball_props(props: Dictionary) -> bool:
	var required = [
		"target_base_ball",
		"size",
		"position",
		"color",
		"outline_color",
		"outline",
		"fuzz",
		"bodyarea",
		"texture_id"
	]

	for key in required:
		if not props.has(key):
			printerr("[ERROR] inject_single_addball: missing prop '" + str(key) + "'")
			return false

	return true

func inject_single_addball(props: Dictionary, ball_no: int, reference_ball: Spatial = null) -> bool:
	if not _validate_addball_props(props):
		return false

	var active_custom_palette = _resolve_custom_palette_for_lnz()
	var addball_data = apply_extensions_for_addball(props, ball_no)
	
	var base_node = ball_map.get(addball_data.base)
	if not base_node:
		printerr("[ERROR] inject_single_addball: base ball %d not found" % addball_data.base)
		return false
	
	var node = ball_scene.instance()
	
	node.species = lnz.species
	
	node.ball_no = ball_no
	node.base_ball_no = addball_data.base
	node.z_add = addball_data.size / 10.0
	node.ball_size = addball_data.size
	node.color_index = addball_data.color_index if addball_data.color_index != -1 else 0
	node.outline_color_index = addball_data.outline_color_index
	node.outline = addball_data.outline
	node.fuzz_amount = addball_data.fuzz
	node.palette = current_palette_texture
	
	if addball_data.texture_id >= 0:
		var tex = load_texture_from_list(addball_data.texture_id, lnz.texture_list, preloader, active_custom_palette, is_babyz_mode)
		if tex:
			node.texture = tex
	else:
		if base_node and base_node.has_method("get") and base_node.get("texture"):
			node.texture = base_node.texture
	
	_apply_tile_texture_settings(node, ball_no, true)
	
	node.set_species(lnz.species, is_babyz_mode)
	
	base_node.add_child(node)
	node.add_to_group("addballs")
	
	var source_node = reference_ball if reference_ball and reference_ball.has_node("MeshInstance") and reference_ball.get_node("MeshInstance").material_override else base_node
	if source_node and source_node.has_node("MeshInstance") and source_node.get_node("MeshInstance").material_override:
		node.get_node("MeshInstance").material_override = source_node.get_node("MeshInstance").material_override.duplicate()
		node.get_node("MeshInstance").material_override.set_shader_param("ball_size", addball_data.size)
	
	var parent_rot := get_ball_rotation_bytes(addball_data.base)
	var raw_offset := Vector3(props.position.x, props.position.y, props.position.z)
	var local_pos := LnzLiveUtils.s_rotate_point(raw_offset, parent_rot) * (lnz.scales[0] / 255.0)
	local_pos.y *= -1.0
	node.transform.origin = local_pos * pixel_world_size
	
	node.connect("ball_mouse_enter", self, "signal_ball_mouse_enter")
	node.connect("ball_mouse_exit", self, "signal_ball_mouse_exit")
	node.connect("ball_selected", self, "signal_ball_selected")
	
	_orig_world_pos[ball_no] = node.global_transform.origin
	
	if not draw_addballs:
		node.visible_override = false
	
	ball_map[ball_no] = node
	
	print("[STATUS] Node: inject_single_addball: created addball #%d on base ball %d" % [ball_no, addball_data.base])
	return true

func inject_single_line(line_props: Dictionary) -> Spatial:
	var start_ball_no: int = line_props.get("start_ball", 0)
	var end_ball_no: int = line_props.get("end_ball", 0)
	var start_node = ball_map.get(start_ball_no)
	var end_node = ball_map.get(end_ball_no)
	if not is_instance_valid(start_node) or not is_instance_valid(end_node):
		printerr("[ERROR] inject_single_line: start ball %d or end ball %d not found" % [start_ball_no, end_ball_no])
		return null

	var root = get_root()
	var parent = root.get_node("petholder/lines")
	var visual_line = line_scene.instance()
	visual_line.add_to_group("lines")

	var start_pos = start_node.global_transform.origin
	var target_pos = end_node.global_transform.origin
	var distance = (target_pos - start_pos).length()
	var middle_point = lerp(start_pos, target_pos, 0.5)

	if target_pos == middle_point:
		visual_line.global_transform.origin = middle_point
		visual_line.rotation_degrees.x += 90
		visual_line.scale.y = distance
	else:
		var look_at_direction = (target_pos - middle_point).normalized()
		var up_vector = Vector3.UP
		var dot = look_at_direction.dot(Vector3.UP)
		if abs(dot) > 0.9999:
			up_vector = Vector3.FORWARD
		visual_line.look_at_from_position(middle_point, target_pos, up_vector)
		visual_line.rotation_degrees.x += 90
		visual_line.scale.y = distance

	visual_line.texture = start_node.texture
	visual_line.set_species(lnz.species, is_babyz_mode)
	visual_line.set_render_flat_colors(render_flat_colors_global)
	visual_line.transparent_color = start_node.transparent_color
	visual_line.palette = start_node.palette
	visual_line.full_outline = line_props.get("outline_type", 0)
	visual_line.draw_order = line_props.get("draw_order", 0)

	var color_idx = line_props.get("color", -1)
	visual_line.color_index = color_idx if color_idx != -1 else start_node.color_index
	var r_color_idx = line_props.get("right_outline_color", -1)
	visual_line.r_color_index = r_color_idx if r_color_idx != -1 else start_node.color_index
	var l_color_idx = line_props.get("left_outline_color", -1)
	visual_line.l_color_index = l_color_idx if l_color_idx != -1 else start_node.color_index

	visual_line.ball_world_pos1 = start_pos
	visual_line.ball_world_pos2 = target_pos
	visual_line.fuzz_amount = fuzz_to_amount(line_props.get("fuzz", 0))
	var final_line_width = Vector2(start_node.ball_size, end_node.ball_size)
	final_line_width = final_line_width * (Vector2(line_props.get("start_thickness", 0), line_props.get("end_thickness", 0)) / 100.0)
	visual_line.line_widths = final_line_width

	var special_line = (
		is_special_ball(lnz.species, start_ball_no)
		or is_special_ball(lnz.species, end_ball_no)
	)
	if special_line:
		visual_line.add_to_group("special_balls")

	parent.add_child(visual_line)
	visual_line.set_owner(root)
	apply_shader_settings(visual_line)

	print("[STATUS] Node: inject_single_line: created line between %d and %d" % [start_ball_no, end_ball_no])
	return visual_line

func apply_extensions_for_addball(props: Dictionary, ball_no: int) -> AddBallData:
	var anchor = props.get("anchor_ball", -1)
	var addball = AddBallData.new(
		props.target_base_ball, ball_no, props.size, Vector3(props.position),
		props.color, props.outline_color, props.outline,
		props.fuzz, 0.0, -1, props.bodyarea, props.texture_id,
		0, anchor
	)
	
	var base_positions = {}
	for b in balls:
		if b.ball_no >= KeyBallsData.max_base_ball_num:
			continue
		base_positions[b.ball_no] = b.position
	
	if lnz.species != KeyBallsData.Species.BABY:
		var legs = KeyBallsData.get_legs(lnz.species)
		if legs.size() >= 2:
			var front_legs = legs[0]
			var back_legs = legs[1]
			var ext_front = lnz.leg_extensions.x
			var ext_back = lnz.leg_extensions.y

			var z_front = 0.0
			var z_back = 0.0
			if front_legs.size() > 0 and base_positions.has(front_legs[0]):
				z_front = base_positions[front_legs[0]].z
			if back_legs.size() > 0 and base_positions.has(back_legs[0]):
				z_back = base_positions[back_legs[0]].z
			
			var head_ext = KeyBallsData.get_head_ext(lnz.species)
			var head_set = {}
			for b in head_ext:
				head_set[b] = true
			
			var t = 0.5
			if abs(z_back - z_front) > 0.001:
				t = (addball.position.z - z_front) / (z_back - z_front)
			if head_set.has(addball.base) or addball.position.z < z_front:
				t = 0.0
			else:
				t = clamp(t, 0.0, 1.0)
			var lift = lerp(ext_front, ext_back, t)
			addball.position.y -= lift
	
	var body_ext = KeyBallsData.get_body_ext(lnz.species)
	if body_ext.size() > 0:
		var special_ball = body_ext[0]
		if addball.base == special_ball:
			addball.position.z += lnz.body_extension
		elif addball.base in body_ext:
			addball.position.z += lnz.body_extension * 2
	
	var face_ext = KeyBallsData.get_face_ext(lnz.species)
	if addball.base in face_ext:
		addball.position.z -= lnz.face_extension
	
	var head_ext = KeyBallsData.get_head_ext(lnz.species)
	if body_ext.size() > 0 and head_ext.size() > 0:
		var head_ball_key = head_ext[0]
		if base_positions.has(head_ball_key):
			var head_pos = base_positions[head_ball_key]
			if addball.base != head_ball_key:
				var mod_v = addball.position - head_pos
				mod_v = mod_v * (lnz.head_enlargement.x / 100.0)
				mod_v += head_pos
				addball.position = Vector3(floor(mod_v.x), floor(mod_v.y), floor(mod_v.z))
			addball.size = floor(addball.size * (lnz.head_enlargement.x / 100.0))
			addball.size += lnz.head_enlargement.y
	
	var foot_ext = KeyBallsData.get_foot_ext(lnz.species)
	for foot_group in foot_ext:
		if addball.base in foot_group:
			var foot_pos = base_positions[foot_group[0]]
			if addball.base != foot_group[0]:
				var mod_v = addball.position - foot_pos
				mod_v = mod_v * (lnz.foot_enlargement.x / 100.0)
				mod_v += foot_pos
				addball.position = Vector3(floor(mod_v.x), floor(mod_v.y), floor(mod_v.z))
			addball.size = floor(addball.size * (lnz.foot_enlargement.x / 100.0))
			addball.size += lnz.foot_enlargement.y
			break
	
	var ear_ext = KeyBallsData.get_ear_ext(lnz.species)
	if addball.base in ear_ext:
		var base_ball_pos = base_positions[addball.base]
		var vector_from_base = addball.position - base_ball_pos
		vector_from_base *= (lnz.ear_extension / 100.0)
		addball.position = base_ball_pos + vector_from_base
	
	addball.size = LnzLiveUtils.lnz_to_visual_size_snapped(addball.size, lnz.scales[1])
	addball.position = addball.position * (lnz.scales[0] / 255.0)
	
	return addball
