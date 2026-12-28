extends Control

signal recolor(recolor_info)
signal apply_bucket(ball_no, properties)
signal apply_batch_bucket(changes, write_to_overrides)
signal apply_eye_colors(eye_colors_info)
signal select_balls_by_ids(ids)
signal unselect_all
signal select_recolor_body_part(part)

onready var swap_scroll = find_node("SwapScrollContainer")
onready var swap_lines_container = find_node("RecolorLines")
onready var bucket_container = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer
onready var bucket_palette_grid: GridContainer = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/PaletteScroll/PaletteGrid

onready var color_swap_check_container = find_node("CheckContainer")

onready var bucket_color_edit = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/ColorEdit
onready var bucket_outline_edit = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/OutlineEdit
onready var bucket_type_edit = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/TypeEdit
onready var bucket_fuzz_edit = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/FuzzEdit
onready var bucket_texture_edit = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/TextureEdit
onready var bucket_group_edit = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/GroupEdit
onready var bucket_no_texture_rotate_check: CheckBox = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/NoTextureRotateCheck
onready var bucket_apply_button = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/ApplyButton
onready var bucket_clear_button = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/ClearButton
onready var bucket_write_overrides_check: CheckBox = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/WriteToOverridesCheck

onready var bucket_color_icon: TextureRect = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/ColorIcon
onready var bucket_outline_icon: TextureRect = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/OutlineIcon
onready var bucket_texture_icon: TextureRect = $VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/GridContainer/TextureIcon

onready var eye_preview_canvas: Control = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyePreviewCanvas
onready var eye_outline_left_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeOutlineRow/EyeOutlineLeftEdit
onready var eye_outline_right_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeOutlineRow/EyeOutlineRightEdit
onready var eyelid_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyelidRow/EyelidEdit
onready var iris_outline_left_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/IrisOutlineRow/IrisOutlineLeftEdit
onready var iris_outline_right_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/IrisOutlineRow/IrisOutlineRightEdit
onready var iris_col_left_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/IrisColRow/IrisColLeftEdit
onready var iris_col_right_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/IrisColRow/IrisColRightEdit
onready var eye_col_left_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeColRow/EyeColLeftEdit
onready var eye_col_right_edit: LineEdit = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeColRow/EyeColRightEdit

onready var all_check: CheckBox = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeButtonRow/AllCheckBox
onready var lid_check: CheckBox = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeButtonRow/LidCheckBox
onready var odd_check: CheckBox = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeButtonRow/OddCheckBox
onready var firefly_check: CheckBox = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeButtonRow/FireflyCheckBox
onready var randomize_eye_btn: Button = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeButtonRow2/RandomizeEyeButton
onready var apply_eye_colors_btn: Button = $VBoxContainer/ScrollContainer/VBoxContainer/EyeColorsContainer/EyeButtonRow2/ApplyEyeColorsButton

onready var header_container = find_node("Header")
onready var advanced_toggle: CheckBox = find_node("AdvancedToggle")
onready var advanced_section: VBoxContainer = find_node("AdvancedSection")

onready var top_row = find_node("TopRow")
onready var freq_edit: LineEdit = header_container.get_node("FreqRow").get_node_or_null("FreqEdit")
onready var after_to_before_btn: Button = find_node("AfterToBeforeButton")

onready var rand_after_btn: Button = find_node("RandomizeAfterButton")
onready var color_theory_select: OptionButton = find_node("ColorTheorySelect")
onready var theory_seed_picker: ColorPickerButton = find_node("TheorySeedColor")

onready var bottom_row = find_node("BottomRow")
onready var natural_colors_check: CheckBox = bottom_row.get_node_or_null("NaturalColorsOnly")
onready var texturable_only_check: CheckBox = bottom_row.get_node_or_null("TexturableOnly")
onready var tex_list_check: CheckBox = bottom_row.get_node_or_null("TexListCheck")
onready var nose_ballz_check: CheckBox = bottom_row.get_node_or_null("NoseBallz")

var recolor_line_scene: PackedScene = preload("res://scenes/editor/RecolorLine.tscn")
var queued_bucket_changes: Dictionary = {} # ball_no -> properties
var _saved_visual_states: Dictionary = {} # ball_no -> {tile_texture: bool, _no_texture_rotate: bool}
var _pending_bucket_count: int = 0
var _affected_ballz = null

var dog_generator: Node = null
var cached_palette_colors: Array = []

var _eye_all: bool = false
var _eye_lid: bool = false
var _eye_odd: bool = false
var _eye_firefly: bool = false

onready var lnz_text_edit: TextEdit = get_tree().root.get_node_or_null(LnzLiveUtils.PATH_TEXTEDIT)

var is_docked: bool = false

var _is_loading_settings: bool = false

const RECOLOR_SECTION: String = "RecolorSettings"

const NATURAL_COLORS: Array = [10, 20, 30, 40, 50, 60, 90, 100, 110, 120]
const TEXTURABLE_COLORS: Array = [10, 20, 30, 40, 50, 60, 70, 80, 90, 100, 110, 120, 130, 140]

func _ready() -> void:
	dog_generator = LnzLiveUtils.get_pet_node(get_tree().root)
	if dog_generator:
		dog_generator.connect("palette_changed", self, "_on_palette_changed")
	
	var scene_root: Node = get_tree().root.find_node("SceneRoot", true, false)
	if is_instance_valid(scene_root) and scene_root.has_signal("global_font_updated"):
		if not scene_root.is_connected("global_font_updated", self, "_on_global_font_updated"):
			scene_root.connect("global_font_updated", self, "_on_global_font_updated")
	
	_setup_swap_lines()
	_setup_ballz_list_ui()

	_setup_grid_preview(bucket_color_edit, bucket_color_icon, "BucketColor")
	_setup_grid_preview(bucket_outline_edit, bucket_outline_icon, "BucketOutline")

	bucket_texture_edit.connect("text_changed", self, "_on_bucket_property_changed")
	bucket_group_edit.connect("text_changed", self, "_on_bucket_property_changed")

	$VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/ApplyButton.connect("pressed", self, "_on_ApplyBucket_pressed")
	$VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/ClearButton.connect("pressed", self, "_on_ClearBucket_pressed")

	find_node("RecolorButton").connect("pressed", self, "_on_RecolorButton_pressed")

	top_row.get_node("AddButton").connect("pressed", self, "_on_AddSwap_pressed")
	top_row.get_node("ClearButton").connect("pressed", self, "_on_ClearSwap_pressed")
	top_row.get_node("AutofillButton").connect("pressed", self, "_on_AutofillSwap_pressed")
	top_row.get_node("RandomizeButton").connect("pressed", self, "_on_RandomizeSwap_pressed")

	find_node("ExportButton").connect("pressed", self, "export_recolor_json")
	find_node("ImportButton").connect("pressed", self, "_on_ImportPresetButton_pressed")

	if is_instance_valid(advanced_toggle):
		advanced_toggle.connect("toggled", self, "_on_advanced_toggle_toggled")
		if is_instance_valid(advanced_section):
			advanced_section.visible = advanced_toggle.pressed

	if is_instance_valid(rand_after_btn):
		rand_after_btn.connect("pressed", self, "_on_RandomizeAfter_pressed")
	
	if is_instance_valid(after_to_before_btn):
		after_to_before_btn.connect("pressed", self, "_on_AfterToBefore_pressed")
	
	if is_instance_valid(theory_seed_picker):
		theory_seed_picker.connect("color_changed", self, "_on_theory_seed_changed")
	
	if is_instance_valid(nose_ballz_check):
		nose_ballz_check.connect("toggled", self, "_on_nose_ballz_toggled")
	
	if is_instance_valid(tex_list_check):
		tex_list_check.connect("toggled", self, "_on_tex_list_toggled")
	
	for child in color_swap_check_container.get_children():
		if child is HBoxContainer:
			for cb in child.get_children():
				if cb is CheckBox and not cb.is_connected("toggled", self, "_on_recolor_toggle_changed"):
					cb.connect("toggled", self, "_on_recolor_toggle_changed")
	
	_populate_color_theory_options()
		
	$VBoxContainer/ScrollContainer/VBoxContainer/BucketContainer/PaletteScroll.connect("resized", self, "_on_bucket_scroll_resized")
	
	_on_palette_changed()
	_setup_eye_colors()
	load_settings()

func _populate_color_theory_options() -> void:
	if not is_instance_valid(color_theory_select):
		return
	
	color_theory_select.clear()
	
	color_theory_select.add_item("Off")
	
	color_theory_select.add_item("Monochromatic")
	color_theory_select.add_item("Analogous")
	color_theory_select.add_item("Complementary")
	color_theory_select.add_item("Triadic")
	color_theory_select.add_item("Split Complementary")
	
	color_theory_select.selected = 0

func _on_theory_seed_changed(color: Color) -> void:
	pass

func _on_global_font_updated() -> void:
	if is_instance_valid(freq_edit):
		LnzLiveUtils.setup_relative_width(freq_edit, 3)

	var header_buttons: Array = [
		top_row.get_node_or_null("AddButton"),
		top_row.get_node_or_null("ClearButton"),
		top_row.get_node_or_null("AutofillButton"),
		theory_seed_picker,
		color_theory_select,
		rand_after_btn
	]
	for btn in header_buttons:
		if is_instance_valid(btn):
			btn.clip_text = false

	if is_instance_valid(theory_seed_picker):
		theory_seed_picker.rect_min_size.x = 80.0

	var compact_edits: Array = [
		bucket_color_edit, bucket_outline_edit, bucket_type_edit,
		bucket_fuzz_edit, bucket_texture_edit,
		eye_outline_left_edit, eye_outline_right_edit, eyelid_edit,
		iris_outline_left_edit, iris_outline_right_edit,
		iris_col_left_edit, iris_col_right_edit,
		eye_col_left_edit, eye_col_right_edit
	]
	for le in compact_edits:
		if is_instance_valid(le):
			le.add_constant_override("minimum_spaces", 1)
			le.rect_min_size.x = 36.0
	for line in swap_lines_container.get_children():
		if line.is_queued_for_deletion():
			continue
		for field_name in ["BeforeColor", "BeforeTexture", "AfterColor", "AfterTexture"]:
			var le: Control = line.find_node(field_name, true, false)
			if is_instance_valid(le):
				LnzLiveUtils.setup_relative_width(le, 3)
	_on_bucket_scroll_resized()

func _on_advanced_toggle_toggled(is_on: bool) -> void:
	if is_instance_valid(advanced_section):
		advanced_section.visible = is_on


func _on_random_seed_toggled(is_on: bool) -> void:
	pass

func _on_nose_ballz_toggled(is_on: bool) -> void:
	if _is_loading_settings: return
	save_settings()

func _on_tex_list_toggled(is_on: bool) -> void:
	if _is_loading_settings: return
	save_settings()

func _on_recolor_toggle_changed(is_on: bool) -> void:
	if _is_loading_settings: return
	save_settings()

func set_docked(docked: bool) -> void:
	is_docked = docked

func _setup_swap_lines() -> void:
	for i in range(3):
		_add_swap_line()

func _add_swap_line() -> Control:
	var line: Control = recolor_line_scene.instance()
	swap_lines_container.add_child(line)
	var id: int = line.get_instance_id()
	line.name = "Line_" + str(id)
	
	var before_color = line.get_node("BeforeColor")
	var after_color = line.get_node("AfterColor")
	
	LnzLiveUtils.setup_preview_wrapper(self, before_color, "BeforeColor_" + str(id))
	LnzLiveUtils.setup_preview_wrapper(self, after_color, "AfterColor_" + str(id))
	
	LnzLiveUtils.setup_relative_width(before_color, 5)
	LnzLiveUtils.setup_relative_width(after_color, 5)
	
	var before_texture = line.get_node("BeforeTexture")
	var after_texture = line.get_node("AfterTexture")
	LnzLiveUtils.setup_relative_width(before_texture, 5)
	LnzLiveUtils.setup_relative_width(after_texture, 5)
	
	var remove_btn: Button = line.get_node_or_null("RemoveButton")
	if remove_btn:
		remove_btn.connect("pressed", self, "_on_remove_line_pressed", [line])

	return line

func _on_AddSwap_pressed() -> void:
	_add_swap_line()

func _on_remove_line_pressed(line: Control) -> void:
	if swap_lines_container.get_child_count() > 1:
		line.queue_free()
	else:
		line.find_node("BeforeColor", true, false).text = ""
		line.find_node("BeforeTexture", true, false).text = ""
		line.find_node("AfterColor", true, false).text = ""
		line.find_node("AfterTexture", true, false).text = ""
		line.find_node("ColorRampCheck", true, false).pressed = false
		_refresh_all_previews()

func _on_bucket_property_changed(new_text: String) -> void:
	var pet_node: Node = LnzLiveUtils.get_pet_node(get_tree().root)
	if pet_node and bucket_texture_edit.text != "":
		var tex_idx: int = int(bucket_texture_edit.text)
		if pet_node.lnz and pet_node.lnz.texture_list:
			var tex: Texture = pet_node.load_texture_from_list(tex_idx, pet_node.lnz.texture_list, get_tree().root.get_node_or_null("Root/ResourcePreloader"), LnzLiveUtils.get_custom_palette_array(pet_node, pet_node.is_babyz_mode), pet_node.is_babyz_mode)
			bucket_texture_icon.texture = tex
	else:
		bucket_texture_icon.texture = null

func _setup_grid_preview(le, icon_node: TextureRect, le_name: String) -> void:
	if not is_instance_valid(icon_node): return
	var parent: Node = icon_node.get_parent()
	var pos: int = icon_node.get_index()
	var orig_owner: Node = icon_node.owner
	
	var preview_container = HBoxContainer.new()
	preview_container.name = le_name + "_Preview"
	preview_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	parent.add_child(preview_container)
	parent.move_child(preview_container, pos)
	
	if orig_owner != null:
		preview_container.owner = orig_owner
		
	icon_node.queue_free() 
	
	if not le.is_connected("text_changed", self, "_on_color_list_text_changed"):
		le.connect("text_changed", self, "_on_color_list_text_changed", [preview_container])

func _on_color_list_text_changed(new_text: String, container: Container) -> void:
	LnzLiveUtils.update_color_list_previews(container, new_text, cached_palette_colors)

func _refresh_all_previews() -> void:
	var grid: Node = bucket_color_edit.get_parent()
	
	var bucket_c_prev: Node = grid.get_node_or_null("BucketColor_Preview")
	if bucket_c_prev: _on_color_list_text_changed(bucket_color_edit.text, bucket_c_prev)
	
	var bucket_o_prev: Node = grid.get_node_or_null("BucketOutline_Preview")
	if bucket_o_prev: _on_color_list_text_changed(bucket_outline_edit.text, bucket_o_prev)
	
	for i in range(swap_lines_container.get_child_count()):
		var line: Control = swap_lines_container.get_child(i)
		if line.is_queued_for_deletion(): continue
		var id: String = line.name.replace("Line_", "")
		
		var bc = line.get_node_or_null("BeforeColor_" + str(id) + "Wrapper/BeforeColor")
		var bc_prev: Node = line.get_node_or_null("BeforeColor_" + str(id) + "Wrapper/BeforeColor_" + str(id) + "_Preview")
		if bc and bc_prev: _on_color_list_text_changed(bc.text, bc_prev)

		var ac = line.get_node_or_null("AfterColor_" + str(id) + "Wrapper/AfterColor")
		var ac_prev: Node = line.get_node_or_null("AfterColor_" + str(id) + "Wrapper/AfterColor_" + str(id) + "_Preview")
		if ac and ac_prev: _on_color_list_text_changed(ac.text, ac_prev)


func _on_palette_changed(palette_name = "") -> void:
	if not dog_generator or not dog_generator.current_palette_texture:
		return
		
	var img: Image = dog_generator.current_palette_texture.get_data()
	if img == null:
		return
		
	img.lock()
	var img_width: int = img.get_width()
	var img_height: int = img.get_height()
	
	cached_palette_colors.clear()
	for i in range(256):
		var x: int = i % img_width
		var y: int = i / img_width
		if x < img_width and y < img_height:
			cached_palette_colors.append(img.get_pixel(x, y))
		else:
			cached_palette_colors.append(Color.black)
			
	img.unlock()
	_refresh_all_previews()
	populate_bucket_palette()

func queue_bucket_change(ball_node: Node) -> void:
	if not is_instance_valid(ball_node): return
	var ball_no: int = ball_node.ball_no

	var props: Dictionary = {
		"apply_ballz": true,
		"apply_paintballz": false
	}

	if bucket_color_edit.text != "": props["color_index"] = int(bucket_color_edit.text)
	if bucket_outline_edit.text != "": props["outline_color_index"] = int(bucket_outline_edit.text)
	if bucket_type_edit.text != "": props["outline"] = int(bucket_type_edit.text)
	if bucket_fuzz_edit.text != "": props["fuzz"] = int(bucket_fuzz_edit.text)
	if bucket_texture_edit.text != "": props["texture_id"] = int(bucket_texture_edit.text)

	var pet_node: Node = LnzLiveUtils.get_pet_node(get_tree().root)
	if bucket_group_edit.text != "" and bucket_group_edit.text.is_valid_integer():
		props["group"] = int(bucket_group_edit.text)
	else:
		if pet_node and pet_node.lnz:
			var lnz_group: int = -1
			if pet_node.lnz.balls.has(ball_no):
				lnz_group = pet_node.lnz.balls[ball_no].group
			elif pet_node.lnz.addballs.has(ball_no):
				lnz_group = pet_node.lnz.addballs[ball_no].group
			if lnz_group != -1:
				props["_lnz_group"] = lnz_group

	var checkbox_on = false
	if is_instance_valid(bucket_no_texture_rotate_check):
		checkbox_on = bucket_no_texture_rotate_check.pressed
	
	var original_tile_texture = false
	if pet_node and pet_node.lnz:
		original_tile_texture = not pet_node.lnz.no_texture_rotate.has(ball_no)
	
	if not _saved_visual_states.has(ball_no):
		_saved_visual_states[ball_no] = {
			"tile_texture": original_tile_texture,
			"_no_texture_rotate": checkbox_on
		}
	else:
		_saved_visual_states[ball_no]["_no_texture_rotate"] = checkbox_on
	
	var final_tile_texture = not checkbox_on
	if ball_node.has_method("set_tile_texture"):
		ball_node.tile_texture = final_tile_texture
	
	queued_bucket_changes[ball_no] = props

	_pending_bucket_count = queued_bucket_changes.size()
	_update_bucket_buttons()

	if props.has("color_index"): ball_node.color_index = props.color_index
	if props.has("outline_color_index"): ball_node.outline_color_index = props.outline_color_index
	if props.has("outline"): ball_node.outline = props.outline
	if props.has("fuzz"): ball_node.fuzz_amount = props.fuzz
	if props.has("texture_id"):
		if pet_node and pet_node.lnz and pet_node.lnz.texture_list:
			var tex_id = props.texture_id
			if tex_id >= 0 and tex_id < pet_node.lnz.texture_list.size():
				var tex: Texture = pet_node.load_texture_from_list(tex_id, pet_node.lnz.texture_list, get_tree().root.get_node_or_null("Root/ResourcePreloader"), LnzLiveUtils.get_custom_palette_array(pet_node, pet_node.is_babyz_mode), pet_node.is_babyz_mode)
				if tex: 
					ball_node.texture = tex
					var tex_info = pet_node.lnz.texture_list[tex_id]
					ball_node.transparent_color = tex_info.transparent_color
					if tex_info.has("texture_size") and tex_info.texture_size != null:
						ball_node.texture_size = tex_info.texture_size
			else:
				ball_node.texture = null

func _on_ClearBucket_pressed() -> void:
	clear_buckets()

func clear_buckets() -> void:
	var pet_node: Node = LnzLiveUtils.get_pet_node(get_tree().root)
	if pet_node and pet_node.has_method("restore_ball_visual_states"):
		pet_node.restore_ball_visual_states(queued_bucket_changes.keys())
	
	for ball_no in _saved_visual_states:
		if pet_node and pet_node.has_method("find_visual_ball_by_no"):
			var ball = pet_node.find_visual_ball_by_no(ball_no)
			if ball and is_instance_valid(ball) and ball.has_method("set_tile_texture"):
				ball.tile_texture = _saved_visual_states[ball_no].get("tile_texture", ball.tile_texture)
	
	queued_bucket_changes.clear()
	_saved_visual_states.clear()
	_pending_bucket_count = 0
	_update_bucket_buttons()
	var pet_view = LnzLiveUtils.get_pet_view_container(get_tree().root)
	if is_instance_valid(pet_view) and pet_view.has_method("_update_unapplied_changes_label"):
		pet_view._update_unapplied_changes_label()
	emit_signal("unselect_all")

func _update_bucket_buttons() -> void:
	if _pending_bucket_count > 0:
		bucket_apply_button.text = "Apply Bucket (%d)" % _pending_bucket_count
	else:
		bucket_apply_button.text = "Apply Bucket"
	
	if bucket_clear_button:
		bucket_clear_button.disabled = _pending_bucket_count == 0

func _on_ApplyBucket_pressed() -> void:
	var pet_view = LnzLiveUtils.get_pet_view_container(get_tree().root)
	if is_instance_valid(pet_view) and not pet_view.selected_balls.empty():
		print("[STATUS] RecolorSettings: bulk-queueing ", pet_view.selected_balls.size(), " selected ballz")
		for ball_node in pet_view.selected_balls:
			if is_instance_valid(ball_node):
				queue_bucket_change(ball_node)

	if not queued_bucket_changes.empty():
		var to_add: Array = []
		var to_remove: Array = []
		for ball_no in queued_bucket_changes:
			if _saved_visual_states.has(ball_no):
				var no_texture_rotate = _saved_visual_states[ball_no].get("_no_texture_rotate", false)
				if no_texture_rotate:
					to_add.append(ball_no)
				else:
					to_remove.append(ball_no)
		
		if not to_add.empty() or not to_remove.empty():
			if is_instance_valid(lnz_text_edit):
				lnz_text_edit.save_backup()
				if not to_add.empty():
					lnz_text_edit.write_no_texture_rotate_batch(to_add)
				if not to_remove.empty():
					lnz_text_edit.remove_no_texture_rotate_batch(to_remove)
				lnz_text_edit.save_file(true)
				lnz_text_edit.commit_full_snapshot("Updated No Texture Rotate entries")
		
		var changes = queued_bucket_changes.duplicate()
		queued_bucket_changes.clear()
		_saved_visual_states.clear()
		var write_to_overrides = false
		if is_instance_valid(bucket_write_overrides_check):
			write_to_overrides = bucket_write_overrides_check.pressed
		emit_signal("apply_batch_bucket", changes, write_to_overrides)
		emit_signal("unselect_all")

	_pending_bucket_count = 0
	_update_bucket_buttons()

func _on_RecolorButton_pressed() -> void:
	if not queued_bucket_changes.empty():
		_on_ApplyBucket_pressed()

	var lines: Array = swap_lines_container.get_children()
	var recolor_info: Dictionary = {recolors = []}
	for l in lines:
		if l.is_queued_for_deletion(): continue
		var before_color: String = l.find_node("BeforeColor", true, false).text
		var before_texture: String = l.find_node("BeforeTexture", true, false).text
		var after_color: String = l.find_node("AfterColor", true, false).text
		var after_texture: String = l.find_node("AfterTexture", true, false).text
		var is_ramp: bool = l.find_node("ColorRampCheck", true, false).pressed

		if before_color.empty() and before_texture.empty():
			continue
		if after_color.empty() and after_texture.empty():
			continue

		recolor_info.recolors.append({
			"before_color": before_color,
			"before_texture": before_texture,
			"after_color": after_color,
			"after_texture": after_texture,
			"is_ramp": is_ramp
		})

	recolor_info.balls_fill = _get_checkbox_pressed("BallzFill")
	recolor_info.balls_outline = _get_checkbox_pressed("BallzOutline")
	recolor_info.paintballs_fill = _get_checkbox_pressed("PaintballzFill")
	recolor_info.paintballs_outline = _get_checkbox_pressed("PaintballzOutline")
	recolor_info.lines_fill = _get_checkbox_pressed("LinezFill")
	recolor_info.lines_outline = _get_checkbox_pressed("LinezOutline")
	recolor_info.polygons_fill = _get_checkbox_pressed("PolygonsFill")
	recolor_info.polygons_outline = _get_checkbox_pressed("PolygonsOutline")
	recolor_info.nose_ballz_on = is_instance_valid(nose_ballz_check) and nose_ballz_check.pressed

	emit_signal("recolor", recolor_info)

func _get_checkbox_pressed(name: String) -> bool:
	for child in color_swap_check_container.get_children():
		if child is HBoxContainer:
			var cb = child.get_node_or_null(name)
			if is_instance_valid(cb) and cb is CheckBox:
				return cb.pressed
	return false

func _on_ClearSwap_pressed() -> void:
	var lines: Array = swap_lines_container.get_children()
	for l in lines:
		if l.is_queued_for_deletion(): continue
		l.find_node("BeforeColor", true, false).text = ""
		l.find_node("BeforeTexture", true, false).text = ""
		l.find_node("AfterColor", true, false).text = ""
		l.find_node("AfterTexture", true, false).text = ""
		l.find_node("ColorRampCheck", true, false).pressed = false

	# Reset all fill toggles to on, outline toggles to off
	var fill_names = ["BallzFill", "PaintballzFill", "LinezFill", "PolygonsFill"]
	var outline_names = ["BallzOutline", "PaintballzOutline", "LinezOutline", "PolygonsOutline"]
	for name in fill_names:
		var cb = color_swap_check_container.get_node_or_null(name)
		if is_instance_valid(cb):
			cb.pressed = true
	for name in outline_names:
		var cb = color_swap_check_container.get_node_or_null(name)
		if is_instance_valid(cb):
			cb.pressed = false

	_refresh_all_previews()
	populate_bucket_palette()


func _on_AfterToBefore_pressed() -> void:
	var lines: Array = swap_lines_container.get_children()
	for l in lines:
		if l.is_queued_for_deletion():
			continue
		var before_color: LineEdit = l.find_node("BeforeColor", true, false)
		var before_texture: LineEdit = l.find_node("BeforeTexture", true, false)
		var after_color: LineEdit = l.find_node("AfterColor", true, false)
		var after_texture: LineEdit = l.find_node("AfterTexture", true, false)

		if is_instance_valid(after_color) and is_instance_valid(before_color):
			var after_col_text: String = after_color.text.strip_edges()
			var before_col_text: String = before_color.text.strip_edges()
			if not after_col_text.empty():
				var temp: String = before_col_text
				before_color.text = after_col_text
				after_color.text = temp
			elif not before_col_text.empty():
				after_color.text = before_col_text
				before_color.text = ""

		if is_instance_valid(after_texture) and is_instance_valid(before_texture):
			var after_tex_text: String = after_texture.text.strip_edges()
			var before_tex_text: String = before_texture.text.strip_edges()
			if not after_tex_text.empty():
				var temp: String = before_tex_text
				before_texture.text = after_tex_text
				after_texture.text = temp
			elif not before_tex_text.empty():
				after_texture.text = before_tex_text
				before_texture.text = ""

	_refresh_all_previews()
	save_settings()


func populate_bucket_palette() -> void:
	if not is_instance_valid(bucket_palette_grid):
		return

	PaletteGrid.populate_grid(
		bucket_palette_grid,
		cached_palette_colors,
		PaletteGrid.CellType.BUTTON,
		24.0,
		0,
		0,
		"_on_bucket_palette_color_selected",
		"",
		self
	)
 
	_on_bucket_scroll_resized()


func _on_bucket_scroll_resized() -> void:
	if is_instance_valid(bucket_container) and is_instance_valid(bucket_palette_grid):
		var avail_w: float = bucket_container.rect_size.x
		if avail_w <= 0.0:
			var scroll: Control = bucket_palette_grid.get_parent()
			if is_instance_valid(scroll):
				avail_w = scroll.rect_size.x
		PaletteGrid.recalculate_columns(bucket_palette_grid, avail_w, 24.0, 0, 16)

func _on_bucket_palette_color_selected(index: int) -> void:
	if bucket_color_edit:
		bucket_color_edit.text = str(index)
	_refresh_all_previews()

func _setup_ballz_list_ui() -> void:
	var apply_idx: int = bucket_container.get_children().find(bucket_apply_button)
	var row: HBoxContainer = HBoxContainer.new()
	bucket_container.add_child(row)
	bucket_container.move_child(row, apply_idx)
	_affected_ballz = LineEdit.new()
	_affected_ballz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_affected_ballz.placeholder_text = "Ballz range, e.g. 1-10,25"
	_affected_ballz.connect("text_entered", self, "_on_AffectedBallz_text_entered")
	_affected_ballz.connect("text_changed", self, "_on_AffectedBallz_text_changed")
	row.add_child(_affected_ballz)
	var unselect_btn: Button = _make_bucket_button("Unselect All")
	unselect_btn.connect("pressed", self, "_on_UnselectAll_pressed")
	row.add_child(unselect_btn)

	var body_row: HBoxContainer = HBoxContainer.new()
	body_row.alignment = BoxContainer.ALIGN_CENTER
	bucket_container.add_child(body_row)
	bucket_container.move_child(body_row, apply_idx + 1)
	for part in ["Legs", "Tail", "Head", "Snout", "Ears", "Paws", "Nose", "Tongue"]:
		var btn: Button = _make_bucket_button(part, true)
		btn.connect("pressed", self, "_on_body_part_pressed", [part])
		body_row.add_child(btn)

func _make_bucket_button(text: String, small_font: bool = false) -> Button:
	var btn: Button = Button.new()
	btn.text = text
	if small_font and is_instance_valid(bucket_no_texture_rotate_check):
		btn.add_font_override("font", bucket_no_texture_rotate_check.get_font("font"))
	else:
		btn.add_font_override("font", bucket_apply_button.get_font("font"))
	for s in ["normal", "hover", "pressed", "focus", "disabled"]:
		btn.add_stylebox_override(s, bucket_apply_button.get_stylebox(s))
	return btn

func _on_AffectedBallz_text_entered(new_text: String) -> void:
	var ids: Array = LnzLiveUtils.parse_number_list(new_text)
	emit_signal("select_balls_by_ids", ids)
	if _affected_ballz:
		_affected_ballz.release_focus()

func _on_AffectedBallz_text_changed(_new_text: String) -> void:
	if _affected_ballz and _affected_ballz.has_focus():
		return
	var ids: Array = LnzLiveUtils.parse_number_list(_affected_ballz.text)
	emit_signal("select_balls_by_ids", ids)

func update_selected_balls_text(ball_ids: Array) -> void:
	if _affected_ballz:
		LnzLiveUtils.update_ball_text(_affected_ballz, ball_ids)

func _on_UnselectAll_pressed() -> void:
	emit_signal("unselect_all")

func _on_body_part_pressed(part: String) -> void:
	emit_signal("select_recolor_body_part", part)

func _gather_swap_data() -> Array:
	var swaps: Array = []
	var lines: Array = swap_lines_container.get_children()
	for l in lines:
		if l.is_queued_for_deletion(): continue
		var before_color: String = l.find_node("BeforeColor", true, false).text
		var before_texture: String = l.find_node("BeforeTexture", true, false).text
		var after_color: String = l.find_node("AfterColor", true, false).text
		var after_texture: String = l.find_node("AfterTexture", true, false).text
		var is_ramp: bool = l.find_node("ColorRampCheck", true, false).pressed
		if before_color.empty() and before_texture.empty():
			continue
		if after_color.empty() and after_texture.empty():
			continue
		swaps.append({
			"before_color": before_color,
			"before_texture": before_texture,
			"after_color": after_color,
			"after_texture": after_texture,
			"is_ramp": is_ramp
		})
	return swaps

func _get_check_states() -> Dictionary:
	var states: Dictionary = {}
	for child in color_swap_check_container.get_children():
		if child is HBoxContainer:
			for cb in child.get_children():
				if cb is CheckBox:
					states[cb.name] = cb.pressed
	return states

func _apply_swap_data(data: Dictionary) -> void:
	if typeof(data) != TYPE_DICTIONARY: return
	var swaps: Array = data.get("swaps", [])
	for i in range(swaps.size()):
		var swap = swaps[i]
		if i < swap_lines_container.get_child_count():
			var line = swap_lines_container.get_child(i)
			line.find_node("BeforeColor", true, false).text = swap.get("before_color", "")
			line.find_node("BeforeTexture", true, false).text = swap.get("before_texture", "")
			line.find_node("AfterColor", true, false).text = swap.get("after_color", "")
			line.find_node("AfterTexture", true, false).text = swap.get("after_texture", "")
			line.find_node("ColorRampCheck", true, false).pressed = swap.get("is_ramp", false)
		else:
			var new_line = _add_swap_line()
			new_line.find_node("BeforeColor", true, false).text = swap.get("before_color", "")
			new_line.find_node("BeforeTexture", true, false).text = swap.get("before_texture", "")
			new_line.find_node("AfterColor", true, false).text = swap.get("after_color", "")
			new_line.find_node("AfterTexture", true, false).text = swap.get("after_texture", "")
			new_line.find_node("ColorRampCheck", true, false).pressed = swap.get("is_ramp", false)

	while swap_lines_container.get_child_count() > swaps.size():
		var extra = swap_lines_container.get_child(swap_lines_container.get_child_count() - 1)
		extra.find_node("BeforeColor", true, false).text = ""
		extra.find_node("BeforeTexture", true, false).text = ""
		extra.find_node("AfterColor", true, false).text = ""
		extra.find_node("AfterTexture", true, false).text = ""
		extra.find_node("ColorRampCheck", true, false).pressed = false
		extra.queue_free()

	var checks = data.get("checks", {})
	for key in checks:
		for child in color_swap_check_container.get_children():
			if child is HBoxContainer:
				var cb = child.get_node_or_null(key)
				if is_instance_valid(cb) and cb is CheckBox:
					cb.pressed = checks[key]
					break

	_refresh_all_previews()

func export_recolor_json() -> void:
	var swaps = _gather_swap_data()
	var checks = _get_check_states()
	var settings_dict: Dictionary = {
		"swaps": swaps,
		"checks": checks
	}
	LnzLiveUtils.export_json_preset(settings_dict, "LnzLive_recolor_preset", self, "_save_recolor_file")

func _on_ImportPresetButton_pressed() -> void:
	if OS.has_feature("HTML5"):
		var js_code: String = """
		var input = document.createElement('input');
		input.type = 'file';
		input.accept = '.json';
		input.onchange = e => { 
		   var file = e.target.files[0]; 
		   var reader = new FileReader();
		   reader.readAsText(file,'UTF-8');
		   reader.onload = readerEvent => {
			   var content = readerEvent.target.result;
			   window.godotRecolorImport(content);
		   }
		}
		input.click();
		"""
		var callback = JavaScript.create_callback(self, "_on_web_import_completed")
		JavaScript.get_interface("window").godotRecolorImport = callback
		JavaScript.eval(js_code)
	else:
		var file_dialog: FileDialog = FileDialog.new()
		file_dialog.window_title = "Import Recolor Preset"
		file_dialog.mode = FileDialog.MODE_OPEN_FILE
		file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		file_dialog.filters = ["*.json ; JSON Preset"]
		file_dialog.rect_min_size = Vector2(400, 400)
		file_dialog.connect("file_selected", self, "_load_recolor_file")
		file_dialog.connect("popup_hide", self, "_on_file_dialog_closed", [file_dialog])
		get_tree().root.add_child(file_dialog)
		file_dialog.popup_centered_ratio(0.6)

func _on_web_import_completed(args: Array) -> void:
	var content: String = args[0]
	var json_res = JSON.parse(content)
	if json_res.error == OK and typeof(json_res.result) == TYPE_DICTIONARY:
		print("[STATUS] RecolorSettings: web import parsed, applying swap data")
		_apply_swap_data(json_res.result)
	else:
		print("[ERROR] RecolorSettings: web import failed to parse JSON (Error code: %d)" % json_res.error)

func _on_file_dialog_closed(dialog: FileDialog) -> void:
	LnzLiveUtils.queue_free_safe(dialog)

func _save_recolor_file(path: String) -> void:
	var swaps = _gather_swap_data()
	var checks = _get_check_states()
	var settings_dict: Dictionary = {
		"exporter": "LnzLive",
		"swaps": swaps,
		"checks": checks
	}
	var json_string: String = JSON.print(settings_dict, "  ")
	var file: File = File.new()
	var err = file.open(path, File.WRITE)
	if err == OK:
		file.store_string(json_string)
		file.close()
		print("[STATUS] RecolorSettings: exported to ", path)

func _load_recolor_file(path: String) -> void:
	var json_res = LnzLiveUtils.load_json_preset(path)
	if typeof(json_res) == TYPE_DICTIONARY and not json_res.empty():
		print("[STATUS] RecolorSettings: loaded from ", path)
		_apply_swap_data(json_res)
	else:
		print("[ERROR] RecolorSettings: failed to parse JSON from %s" % path)

func _on_AutofillSwap_pressed() -> void:
	if not is_instance_valid(lnz_text_edit): return

	var pair_counts: Dictionary = {}
	_process_section_for_autofill(lnz_text_edit, "[Ballz Info]", 0, 7, pair_counts)
	_process_section_for_autofill(lnz_text_edit, "[Add Ball]", 4, 13, pair_counts)
	_process_section_for_autofill(lnz_text_edit, "[Paint Ballz]", 5, 10, pair_counts)

	var global_max_count: int = 0
	for key in pair_counts:
		if pair_counts[key] > global_max_count:
			global_max_count = pair_counts[key]

	var freq_percent: int = 100
	if is_instance_valid(freq_edit) and freq_edit.text.is_valid_integer():
		freq_percent = int(freq_edit.text)
	
	freq_percent = clamp(freq_percent, 0, 100)

	var threshold: int = 0
	if global_max_count > 0:
		threshold = int(global_max_count * (freq_percent / 100.0))
	else:
		threshold = 0

	var filtered_pairs: Dictionary = {}
	for key in pair_counts:
		if threshold == 0 or pair_counts[key] >= threshold:
			filtered_pairs[key] = pair_counts[key]

	var sorted_pairs: Array = []
	for key in filtered_pairs:
		sorted_pairs.append({"key": key, "count": filtered_pairs[key]})

	sorted_pairs.sort_custom(self, "_sort_by_count")

	var needed_lines: int = sorted_pairs.size()
	if needed_lines == 0:
		needed_lines = 1
		
	var lines: Array = swap_lines_container.get_children()
	
	# Add if missing
	while lines.size() < needed_lines:
		var l: Control = _add_swap_line()
		lines.append(l)
		
	# Remove if too many
	while lines.size() > needed_lines:
		var l: Control = lines.pop_back()
		l.queue_free()

	for i in range(lines.size()):
		var line_node: Control = lines[i]
		if line_node.is_queued_for_deletion(): continue
		if i < sorted_pairs.size():
			var pair: Array = sorted_pairs[i].key.split(",")
			line_node.find_node("BeforeColor", true, false).text = pair[0]
			line_node.find_node("BeforeTexture", true, false).text = pair[1]
			line_node.find_node("AfterColor", true, false).text = ""
			line_node.find_node("AfterTexture", true, false).text = ""
		else:
			line_node.find_node("BeforeColor", true, false).text = ""
			line_node.find_node("BeforeTexture", true, false).text = ""
			line_node.find_node("AfterColor", true, false).text = ""
			line_node.find_node("AfterTexture", true, false).text = ""
		
		line_node.find_node("ColorRampCheck", true, false).pressed = false
		
	_refresh_all_previews()

func _process_section_for_autofill(lnz_text_edit: TextEdit, section_name: String, color_idx: int, texture_idx: int, pair_counts: Dictionary) -> void:
	var bounds: Dictionary = lnz_text_edit.get_section_bounds(section_name)
	if bounds.empty(): return

	for i in range(bounds.start, bounds.end):
		var line: String = lnz_text_edit.get_line(i).strip_edges()
		if line.empty() or line.begins_with(";"): continue

		var parts: Array = lnz_text_edit.split_line(line)
		if parts.size() > max(color_idx, texture_idx):
			var color: String = parts[color_idx]
			var texture: String = parts[texture_idx]
			var key: String = color + "," + texture
			if not pair_counts.has(key): pair_counts[key] = 0
			pair_counts[key] += 1

func _sort_by_count(a: Dictionary, b: Dictionary) -> bool:
	return a.count > b.count

func _on_RandomizeSwap_pressed() -> void:
	randomize()
	if not is_instance_valid(lnz_text_edit): return

	var max_texture_id: int = -1
	max_texture_id = _find_max_texture_for_randomize(lnz_text_edit, "[Ballz Info]", 7, max_texture_id)
	max_texture_id = _find_max_texture_for_randomize(lnz_text_edit, "[Add Ball]", 13, max_texture_id)
	max_texture_id = _find_max_texture_for_randomize(lnz_text_edit, "[Paint Ballz]", 10, max_texture_id)

	if max_texture_id == -1: max_texture_id = 0

	var lines: Array = swap_lines_container.get_children()

	for l in lines:
		if l.is_queued_for_deletion(): continue
		var before_color_edit = l.find_node("BeforeColor", true, false)
		var before_texture_edit = l.find_node("BeforeTexture", true, false)
		
		var random_color: int = randi() % 255 + 1
		before_color_edit.text = str(random_color)
		
		var random_texture: int = randi() % (max_texture_id + 1)
		before_texture_edit.text = str(random_texture)

	_refresh_all_previews()

func _on_RandomizeAfter_pressed() -> void:
	randomize()
	if not is_instance_valid(lnz_text_edit): return

	var max_texture_id: int = -1
	if is_instance_valid(tex_list_check) and tex_list_check.pressed:
		var pet_node = LnzLiveUtils.get_pet_node(get_tree().root)
		if pet_node and pet_node.lnz and pet_node.lnz.texture_list and not pet_node.lnz.texture_list.empty():
			max_texture_id = pet_node.lnz.texture_list.size() - 1
	else:
		max_texture_id = _find_max_texture_for_randomize(lnz_text_edit, "[Ballz Info]", 7, max_texture_id)
		max_texture_id = _find_max_texture_for_randomize(lnz_text_edit, "[Add Ball]", 13, max_texture_id)
		max_texture_id = _find_max_texture_for_randomize(lnz_text_edit, "[Paint Ballz]", 10, max_texture_id)

	if max_texture_id == -1: max_texture_id = 0

	var lines: Array = swap_lines_container.get_children()
	
	var theory_idx: int = 0
	if is_instance_valid(color_theory_select):
		theory_idx = color_theory_select.selected
		
	var seed_color: Color = Color.white # Default to White
	var use_random_seed: bool = false
		
	if is_instance_valid(theory_seed_picker):
		# If using random seed, we ignore the picker
		if not use_random_seed:
			seed_color = theory_seed_picker.color
		else:
			var rand_idx: int = randi() % 255 + 1
			seed_color = LnzLiveUtils.color_from_index(rand_idx, cached_palette_colors)
		
	var use_natural: bool = false
	if is_instance_valid(natural_colors_check):
		use_natural = natural_colors_check.pressed
		
	var use_texturable: bool = false
	if is_instance_valid(texturable_only_check):
		use_texturable = texturable_only_check.pressed

	for l in lines:
		if l.is_queued_for_deletion(): continue
		
		var after_color_edit = l.find_node("AfterColor", true, false)
		var after_texture_edit = l.find_node("AfterTexture", true, false)
		var is_ramp: bool = l.find_node("ColorRampCheck", true, false).pressed

		var random_color: int
		var base_color: Color = Color.white
		var target_color: Color = Color.white

		if use_natural:
			var idx: int = randi() % NATURAL_COLORS.size()
			random_color = NATURAL_COLORS[idx]
			
		elif use_texturable:
			var idx: int = randi() % TEXTURABLE_COLORS.size()
			random_color = TEXTURABLE_COLORS[idx]
			
		elif theory_idx > 0:
			base_color = seed_color
			
			var new_colors: Array = LnzLiveUtils.generate_theory_colors(base_color, theory_idx, 3) # Use 3 steps for theory
			
			if new_colors.size() > 0:
				var chosen_color: Color = new_colors[randi() % new_colors.size()]
				random_color = get_closest_palette_index(chosen_color)
			else:
				random_color = randi() % 255 + 1
				
		else:
			if is_ramp:
				var ramp_base: int = (randi() % 12) * 10 # 0 to 110
				ramp_base = max(ramp_base, 10) # Ensure at least 10
				random_color = ramp_base + (randi() % 10)
			else:
				random_color = randi() % 255 + 1

		if random_color >= cached_palette_colors.size():
			random_color = cached_palette_colors.size() - 1
		if random_color < 0:
			random_color = 0

		after_color_edit.text = str(random_color)

		var random_texture: int = randi() % (max_texture_id + 1)
		after_texture_edit.text = str(random_texture)

	_refresh_all_previews()

func get_closest_palette_index(target_color: Color) -> int:
	return PaletteCache.get_palette_index_fast(cached_palette_colors, target_color)

func _find_max_texture_for_randomize(lnz_text_edit: TextEdit, section_name: String, texture_idx: int, current_max: int) -> int:
	var bounds: Dictionary = lnz_text_edit.get_section_bounds(section_name)
	if bounds.empty(): return current_max

	var new_max: int = current_max
	for i in range(bounds.start, bounds.end):
		var line: String = lnz_text_edit.get_line(i).strip_edges()
		if line.empty() or line.begins_with(";"): continue

		var parts: Array = lnz_text_edit.split_line(line)
		if parts.size() > texture_idx:
			var texture_str: String = parts[texture_idx]
			if texture_str.is_valid_integer():
				var texture_id: int = int(texture_str)
				if texture_id > new_max:
						new_max = texture_id
	return new_max

func save_settings() -> void:
	var values: Dictionary = {}
	if is_instance_valid(nose_ballz_check):
		values["nose_ballz"] = nose_ballz_check.pressed
	if is_instance_valid(tex_list_check):
		values["tex_list"] = tex_list_check.pressed
	var checks: Dictionary = {}
	for child in color_swap_check_container.get_children():
		if child is HBoxContainer:
			for cb in child.get_children():
				if cb is CheckBox:
					checks[cb.name] = cb.pressed
	values["checks"] = checks
	values["swaps"] = _gather_swap_data()
	save_eye_colors_settings(values)
	LnzLiveUtils.save_config(RECOLOR_SECTION, values, LnzLiveUtils.SETTINGS_PATH)

func load_settings() -> void:
	var data: Dictionary = LnzLiveUtils.load_config(RECOLOR_SECTION, LnzLiveUtils.SETTINGS_PATH)
	if data.empty():
		return
	print("[STATUS] RecolorSettings: loading settings configuration")
	_is_loading_settings = true
	load_eye_colors_settings(data)
	if is_instance_valid(nose_ballz_check):
		nose_ballz_check.pressed = data.get("nose_ballz", true)
	if is_instance_valid(tex_list_check):
		tex_list_check.pressed = data.get("tex_list", false)
	var checks = data.get("checks", {})
	for key in checks:
		for child in color_swap_check_container.get_children():
			if child is HBoxContainer:
				var cb = child.get_node_or_null(key)
				if is_instance_valid(cb) and cb is CheckBox:
					cb.pressed = checks[key]
					break
	var swaps = data.get("swaps", [])
	for i in range(swaps.size()):
		var swap = swaps[i]
		if i < swap_lines_container.get_child_count():
			var line = swap_lines_container.get_child(i)
			line.find_node("BeforeColor", true, false).text = swap.get("before_color", "")
			line.find_node("BeforeTexture", true, false).text = swap.get("before_texture", "")
			line.find_node("AfterColor", true, false).text = swap.get("after_color", "")
			line.find_node("AfterTexture", true, false).text = swap.get("after_texture", "")
			line.find_node("ColorRampCheck", true, false).pressed = swap.get("is_ramp", false)
		else:
			var new_line = _add_swap_line()
			new_line.find_node("BeforeColor", true, false).text = swap.get("before_color", "")
			new_line.find_node("BeforeTexture", true, false).text = swap.get("before_texture", "")
			new_line.find_node("AfterColor", true, false).text = swap.get("after_color", "")
			new_line.find_node("AfterTexture", true, false).text = swap.get("after_texture", "")
			new_line.find_node("ColorRampCheck", true, false).pressed = swap.get("is_ramp", false)
	_is_loading_settings = false
	_refresh_all_previews()

func _setup_eye_colors() -> void:
	if is_instance_valid(all_check):
		all_check.connect("toggled", self, "_on_all_toggled")
	if is_instance_valid(lid_check):
		lid_check.connect("toggled", self, "_on_lid_toggled")
	if is_instance_valid(odd_check):
		odd_check.connect("toggled", self, "_on_odd_toggled")
	if is_instance_valid(firefly_check):
		firefly_check.connect("toggled", self, "_on_firefly_toggled")
	if is_instance_valid(randomize_eye_btn):
		randomize_eye_btn.connect("pressed", self, "_on_RandomizeEye_pressed")
	if is_instance_valid(apply_eye_colors_btn):
		apply_eye_colors_btn.connect("pressed", self, "_on_ApplyEyeColors_pressed")
	
	var line_edits = [eye_outline_left_edit, eye_outline_right_edit, eyelid_edit, iris_outline_left_edit, iris_outline_right_edit, iris_col_left_edit, iris_col_right_edit, eye_col_left_edit, eye_col_right_edit]
	for le in line_edits:
		if is_instance_valid(le) and not le.is_connected("text_changed", self, "_on_eye_color_text_changed"):
			le.connect("text_changed", self, "_on_eye_color_text_changed")
	
	_refresh_eye_preview()


func _on_eye_color_text_changed(new_text: String) -> void:
	_refresh_eye_preview()


func _refresh_eye_preview() -> void:
	if not is_instance_valid(eye_preview_canvas):
		return
	if not is_instance_valid(eye_outline_left_edit):
		return
		
	eye_preview_canvas.eye_outline_left = _get_eye_color(eye_outline_left_edit.text) if eye_outline_left_edit.text != "" else Color(0.0, 0.0, 0.0, 1.0)
	eye_preview_canvas.eye_outline_right = _get_eye_color(eye_outline_right_edit.text) if eye_outline_right_edit.text != "" else Color(0.0, 0.0, 0.0, 1.0)
	eye_preview_canvas.eyelid_color = _get_eye_color(eyelid_edit.text) if eyelid_edit.text != "" else Color(0.0, 0.0, 0.0, 1.0)
	
	eye_preview_canvas.iris_outline_left = _get_eye_color(iris_outline_left_edit.text) if iris_outline_left_edit.text != "" else Color(1.0, 0.5, 1.0, 1.0)
	eye_preview_canvas.iris_outline_right = _get_eye_color(iris_outline_right_edit.text) if iris_outline_right_edit.text != "" else Color(1.0, 0.5, 1.0, 1.0)
	
	eye_preview_canvas.iris_color_left = _get_eye_color(iris_col_left_edit.text) if iris_col_left_edit.text != "" else Color(0.0, 0.0, 0.0, 1.0)
	eye_preview_canvas.iris_color_right = _get_eye_color(iris_col_right_edit.text) if iris_col_right_edit.text != "" else Color(0.0, 0.0, 0.0, 1.0)
	
	eye_preview_canvas.eye_color_left = _get_eye_color(eye_col_left_edit.text) if eye_col_left_edit.text != "" else Color(1.0, 1.0, 1.0, 1.0)
	eye_preview_canvas.eye_color_right = _get_eye_color(eye_col_right_edit.text) if eye_col_right_edit.text != "" else Color(1.0, 1.0, 1.0, 1.0)
	
	eye_preview_canvas.update()


func _get_eye_color(index_str: String) -> Color:
	if not index_str.is_valid_integer():
		return Color.white
	var idx: int = int(index_str)
	if idx >= 0 and idx < cached_palette_colors.size():
		return cached_palette_colors[idx]
	return Color.white

func _get_head_ball_color() -> Color:
	if not dog_generator:
		return Color.white
	var species = dog_generator.species if dog_generator.has_method("get_species") else KeyBallsData.species
	var head_balls = KeyBallsData.get_head_ext(species)
	if head_balls.empty():
		return Color.white
	var head_ball_no = head_balls[0]
	
	if not is_instance_valid(lnz_text_edit):
		return Color.white
	
	var bounds = lnz_text_edit.get_section_bounds("[Ballz Info]")
	if bounds.empty():
		return Color.white
	
	var current_ball_no = 0
	
	for i in range(bounds.start, bounds.end):
		var line = lnz_text_edit.get_line(i).strip_edges()
		if line.empty() or line.begins_with(";"):
			continue
			
		if current_ball_no == head_ball_no:
			var parts = lnz_text_edit.split_line(line)
			# parts[0] is the color index
			if parts.size() > 0 and parts[0].is_valid_integer():
				var idx = int(parts[0])
				if idx >= 0 and idx < cached_palette_colors.size():
					return cached_palette_colors[idx]
			return Color.white
			
		current_ball_no += 1
		
	return Color.white

func _on_all_toggled(is_on: bool) -> void:
	_eye_all = is_on
	save_settings()

func _on_lid_toggled(is_on: bool) -> void:
	_eye_lid = is_on
	save_settings()

func _on_odd_toggled(is_on: bool) -> void:
	_eye_odd = is_on
	save_settings()

func _on_firefly_toggled(is_on: bool) -> void:
	_eye_firefly = is_on
	save_settings()


func _on_RandomizeEye_pressed() -> void:
	randomize()
	if not dog_generator or not dog_generator.current_palette_texture:
		return
	
	var head_color = _get_head_ball_color()
	
	var iris_out_left = randi() % (cached_palette_colors.size() - 1) + 1
	var iris_out_right = iris_out_left
	
	if _eye_odd:
		iris_out_right = randi() % (cached_palette_colors.size() - 1) + 1
		
	iris_outline_left_edit.text = str(iris_out_left)
	iris_outline_right_edit.text = str(iris_out_right)
	
	eyelid_edit.text = ""
	eye_outline_left_edit.text = ""
	eye_outline_right_edit.text = ""
	eye_col_left_edit.text = ""
	eye_col_right_edit.text = ""
	iris_col_left_edit.text = ""
	iris_col_right_edit.text = ""
	
	if _eye_firefly:
		var darken_left = rand_range(0.25, 0.75)
		var target_iris_left = LnzLiveUtils.darken_color(_get_eye_color(iris_outline_left_edit.text), darken_left)
		iris_col_left_edit.text = str(get_closest_palette_index(target_iris_left))
		
		if _eye_odd:
			var darken_right = rand_range(0.25, 0.75)
			var target_iris_right = LnzLiveUtils.darken_color(_get_eye_color(iris_outline_right_edit.text), darken_right)
			iris_col_right_edit.text = str(get_closest_palette_index(target_iris_right))
		else:
			iris_col_right_edit.text = iris_col_left_edit.text

	if _eye_lid:
		var target_dark = LnzLiveUtils.darken_color(head_color, 0.75)
		var dark_idx = get_closest_palette_index(target_dark)
		
		eyelid_edit.text = str(dark_idx)
		eye_outline_left_edit.text = str(dark_idx)
		eye_outline_right_edit.text = str(dark_idx)
		
	if _eye_all:
		var theories = [1, 2, 3, 4, 5] # Exclude 0 (Off)
		
		var ref_left = _get_eye_color(iris_col_left_edit.text) if iris_col_left_edit.text != "" else _get_eye_color(iris_outline_left_edit.text)
		var theory_left = theories[randi() % theories.size()]
		var generated_left = LnzLiveUtils.generate_theory_colors(ref_left, theory_left, 3)
		var chosen_left = generated_left[randi() % generated_left.size()]
		
		var iris_out_color_left = _get_eye_color(iris_outline_left_edit.text)
		var min_v_left = min(iris_out_color_left.v + 0.25, 1.0)
		var eye_col_target_left = Color.from_hsv(chosen_left.h, chosen_left.s, rand_range(min_v_left, 1.0))
		eye_col_left_edit.text = str(get_closest_palette_index(eye_col_target_left))
		
		if _eye_odd:
			var ref_right = _get_eye_color(iris_col_right_edit.text) if iris_col_right_edit.text != "" else _get_eye_color(iris_outline_right_edit.text)
			var theory_right = theories[randi() % theories.size()]
			var generated_right = LnzLiveUtils.generate_theory_colors(ref_right, theory_right, 3)
			var chosen_right = generated_right[randi() % generated_right.size()]
			
			var iris_out_color_right = _get_eye_color(iris_outline_right_edit.text)
			var min_v_right = min(iris_out_color_right.v + 0.25, 1.0)
			var eye_col_target_right = Color.from_hsv(chosen_right.h, chosen_right.s, rand_range(min_v_right, 1.0))
			eye_col_right_edit.text = str(get_closest_palette_index(eye_col_target_right))
		else:
			eye_col_right_edit.text = eye_col_left_edit.text
			
	_refresh_eye_preview()

func _on_ApplyEyeColors_pressed() -> void:
	if not is_instance_valid(lnz_text_edit):
		return
	
	var eye_colors_info = {
		"eye_outline_left": eye_outline_left_edit.text,
		"eye_outline_right": eye_outline_right_edit.text,
		"eyelid_color_index": eyelid_edit.text,
		"iris_outline_left": iris_outline_left_edit.text,
		"iris_outline_right": iris_outline_right_edit.text,
		"iris_color_left": iris_col_left_edit.text,
		"iris_color_right": iris_col_right_edit.text,
		"eye_color_left": eye_col_left_edit.text,
		"eye_color_right": eye_col_right_edit.text
	}
	
	_write_eye_colors_to_lnz(eye_colors_info)
	
	emit_signal("apply_eye_colors", eye_colors_info)
	
	print("[STATUS] RecolorSettings: Eye colors applied: ", eye_colors_info)


func _write_eye_colors_to_lnz(info: Dictionary) -> void:
	if not is_instance_valid(lnz_text_edit):
		return
	
	if info.has("eyelid_color_index") and info.eyelid_color_index != "":
		var bounds = lnz_text_edit.get_section_bounds("[256 Eyelid Color]")
		if not bounds.empty():
			var start_line = bounds.start
			var delim = lnz_text_edit._detect_delimiter(bounds.start, bounds.end)
			var current_line = lnz_text_edit.get_line(start_line).strip_edges()
			var parts = lnz_text_edit.split_line(current_line)
			if parts.size() > 0:
				parts[0] = info.eyelid_color_index
			lnz_text_edit.set_line(start_line, PoolStringArray(parts).join(delim))
	
	var ballz_bounds = lnz_text_edit.get_section_bounds("[Ballz Info]")
	if ballz_bounds.empty():
		return
	var ballz_delim = lnz_text_edit._detect_delimiter(ballz_bounds.start, ballz_bounds.end)
	
	var eye_balls = KeyBallsData.get_eyes(KeyBallsData.species)
	if eye_balls.empty():
		return
		
	var irises = eye_balls.keys()
	irises.sort() 
	var left_iris = irises[0]
	var right_iris = irises[1]
	
	var left_eye = eye_balls[left_iris]
	var right_eye = eye_balls[right_iris]
	
	var current_ball_no = 0
	
	for i in range(ballz_bounds.start, ballz_bounds.end):
		var line = lnz_text_edit.get_line(i).strip_edges()
		if line.empty() or line.begins_with(";"):
			continue
			
		var parts = lnz_text_edit.split_line(line)
		if parts.size() < 2:
			current_ball_no += 1
			continue
		
		var changed = false
		var apply_texture = false
		
		if current_ball_no == left_eye:
			if info.has("eye_color_left") and info.eye_color_left != "":
				parts[0] = info.eye_color_left
				changed = true
			if info.has("eye_outline_left") and info.eye_outline_left != "":
				parts[1] = info.eye_outline_left
				changed = true
			apply_texture = true
				
		elif current_ball_no == right_eye:
			if info.has("eye_color_right") and info.eye_color_right != "":
				parts[0] = info.eye_color_right
				changed = true
			if info.has("eye_outline_right") and info.eye_outline_right != "":
				parts[1] = info.eye_outline_right
				changed = true
			apply_texture = true
				
		elif current_ball_no == left_iris:
			if info.has("iris_color_left") and info.iris_color_left != "":
				parts[0] = info.iris_color_left
				changed = true
			if info.has("iris_outline_left") and info.iris_outline_left != "":
				parts[1] = info.iris_outline_left
				changed = true
			apply_texture = true
				
		elif current_ball_no == right_iris:
			if info.has("iris_color_right") and info.iris_color_right != "":
				parts[0] = info.iris_color_right
				changed = true
			if info.has("iris_outline_right") and info.iris_outline_right != "":
				parts[1] = info.iris_outline_right
				changed = true
			apply_texture = true
			
		if apply_texture:
			while parts.size() <= 7:
				parts.append("0")
			if parts[7] != "-1":
				parts[7] = "-1"
				changed = true
				
		if changed:
			lnz_text_edit.set_line(i, PoolStringArray(parts).join(ballz_delim))
			
		current_ball_no += 1
	
	lnz_text_edit.save_file(true)
	lnz_text_edit.commit_full_snapshot("Eye Colors Apply")

func save_eye_colors_settings(values: Dictionary) -> void:
	values["eye_outline_left"] = int(eye_outline_left_edit.text) if eye_outline_left_edit.text.is_valid_integer() else -1
	values["eye_outline_right"] = int(eye_outline_right_edit.text) if eye_outline_right_edit.text.is_valid_integer() else -1
	values["eyelid_color_index"] = int(eyelid_edit.text) if eyelid_edit.text.is_valid_integer() else -1
	values["iris_outline_left"] = int(iris_outline_left_edit.text) if iris_outline_left_edit.text.is_valid_integer() else -1
	values["iris_outline_right"] = int(iris_outline_right_edit.text) if iris_outline_right_edit.text.is_valid_integer() else -1
	values["iris_color_left"] = int(iris_col_left_edit.text) if iris_col_left_edit.text.is_valid_integer() else -1
	values["iris_color_right"] = int(iris_col_right_edit.text) if iris_col_right_edit.text.is_valid_integer() else -1
	values["eye_color_left"] = int(eye_col_left_edit.text) if eye_col_left_edit.text.is_valid_integer() else -1
	values["eye_color_right"] = int(eye_col_right_edit.text) if eye_col_right_edit.text.is_valid_integer() else -1
	values["eye_all"] = _eye_all
	values["eye_lid"] = _eye_lid
	values["eye_odd"] = _eye_odd
	values["eye_firefly"] = _eye_firefly


func load_eye_colors_settings(data: Dictionary) -> void:
	if _is_loading_settings:
		return
	var eye_outline_left = data.get("eye_outline_left", -1)
	var eye_outline_right = data.get("eye_outline_right", -1)
	var eyelid_idx = data.get("eyelid_color_index", -1)
	var iris_outline_left = data.get("iris_outline_left", -1)
	var iris_outline_right = data.get("iris_outline_right", -1)
	var iris_left_idx = data.get("iris_color_left", -1)
	var iris_right_idx = data.get("iris_color_right", -1)
	var eye_left_idx = data.get("eye_color_left", -1)
	var eye_right_idx = data.get("eye_color_right", -1)
	
	if eye_outline_left >= 0:
		eye_outline_left_edit.text = str(eye_outline_left)
	if eye_outline_right >= 0:
		eye_outline_right_edit.text = str(eye_outline_right)
	if eyelid_idx >= 0:
		eyelid_edit.text = str(eyelid_idx)
	if iris_outline_left >= 0:
		iris_outline_left_edit.text = str(iris_outline_left)
	if iris_outline_right >= 0:
		iris_outline_right_edit.text = str(iris_outline_right)
	if iris_left_idx >= 0:
		iris_col_left_edit.text = str(iris_left_idx)
	if iris_right_idx >= 0:
		iris_col_right_edit.text = str(iris_right_idx)
	if eye_left_idx >= 0:
		eye_col_left_edit.text = str(eye_left_idx)
	if eye_right_idx >= 0:
		eye_col_right_edit.text = str(eye_right_idx)
	
	_eye_all = data.get("eye_all", false)
	_eye_lid = data.get("eye_lid", false)
	_eye_odd = data.get("eye_odd", false)
	_eye_firefly = data.get("eye_firefly", false)
	
	if is_instance_valid(all_check):
		all_check.pressed = _eye_all
	if is_instance_valid(lid_check):
		lid_check.pressed = _eye_lid
	if is_instance_valid(odd_check):
		odd_check.pressed = _eye_odd
	if is_instance_valid(firefly_check):
		firefly_check.pressed = _eye_firefly
	
	_refresh_eye_preview()
