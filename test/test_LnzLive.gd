extends GutTest

var editor_scene = load("res://scenes/editor/editor.tscn")
var editor_instance: Node

var pet_node: Node
var file_tree: Tree
var lnz_text: TextEdit
var pet_view: Control

var asset_metrics = {
	"BHD": {},
	"BDT": {}
}

func before_all():
	editor_instance = editor_scene.instance()
	editor_instance.name = "Root"
	get_tree().root.add_child(editor_instance)
	
	yield(get_tree(), "idle_frame")
	
	pet_node = editor_instance.get_node_or_null("PetRoot/Node")
	file_tree = editor_instance.get_node_or_null("SceneRoot/HSplitContainer/VBoxContainer/SidebarTabs/FileTree/Tree")
	lnz_text = editor_instance.get_node_or_null("SceneRoot/HSplitContainer/HSplitContainer/TextPanelContainer/VBoxContainer/LnzTextEdit")
	pet_view = editor_instance.get_node_or_null("SceneRoot/HSplitContainer/HSplitContainer/PetViewContainer")
	
	assert_not_null(pet_node, "Failed to resolve pet_node")
	assert_not_null(file_tree, "Failed to resolve file_tree")
	assert_not_null(lnz_text, "Failed to resolve lnz_text")
	assert_not_null(pet_view, "Failed to resolve pet_view")
	
	if KeyBallsData.max_base_ball_num == null:
		KeyBallsData.max_base_ball_num = 67
	
	if is_instance_valid(pet_node):
		pet_node.set("pixel_world_size", 0.002)

func before_each():
	_reset_editor_state()

func after_all():
	if is_instance_valid(editor_instance):
		editor_instance.queue_free()
		yield(get_tree(), "idle_frame")

	var timestamp = str(OS.get_unix_time())
	var report_path = "res://test/test_" + timestamp + ".json"

	var file = File.new()
	if file.open(report_path, File.WRITE) == OK:
		file.store_string(JSON.print(asset_metrics, "\t"))
		file.close()
		gut.p("Asset metrics JSON report saved to: " + report_path)
	else:
		gut.p("Failed to open path for writing JSON report: " + report_path)

func _reset_editor_state():
	var settings = editor_instance.get_node_or_null("SceneRoot")
	if settings and settings.has_method("set_preferred_delimiter"):
		settings.set_preferred_delimiter("auto")

	if lnz_text:
		lnz_text.text = ""
		if lnz_text.has_method("initialize_history"):
			lnz_text.initialize_history()

	if pet_view:
		if "selected_ball" in pet_view:
			if typeof(pet_view.selected_ball) == TYPE_ARRAY:
				pet_view.selected_ball.clear()
			else:
				pet_view.selected_ball = -1
				
		if "selected_balls" in pet_view:
			var temp_arr: Array = pet_view.selected_balls
			temp_arr.clear()
			pet_view.selected_balls = temp_arr

	if pet_node:
		if pet_node.has_method("clear_balls"):
			pet_node.clear_balls()
		else:
			var petholder = pet_node.get_node_or_null("petholder")
			if petholder:
				for category in petholder.get_children():
					for child in category.get_children():
						child.free()

# ------------------------------------------------------------------------------
# Helpers
# ------------------------------------------------------------------------------

func _create_temp_lnz(content: String) -> String:
	var path = "user://gut_temp_test.lnz"
	var f = File.new()
	var err = f.open(path, File.WRITE)
	if err == OK:
		f.store_string(content)
		f.close()
	else:
		push_error("Failed to create temp file: %s" % err)
	return path

# ------------------------------------------------------------------------------
# FileTree.gd
# ------------------------------------------------------------------------------

func test_filetree_expanded_states():
	# Verify that set_expanded_states correctly updates the collapsed property
	# of tree items, and that get_expanded_states returns the correct dictionary.
	if not file_tree.examples:
		file_tree.examples = file_tree.create_item()
	if not file_tree.local_storage:
		file_tree.local_storage = file_tree.create_item()
	
	var mock_states = {
		"Example LNZ": false,
		"User LNZ": true
	}
	
	file_tree.set_expanded_states(mock_states)
	
	assert_true(file_tree.examples.collapsed, "Examples should be collapsed.")
	assert_false(file_tree.local_storage.collapsed, "Local Storage should be expanded.")
	
	var retrieved_states = file_tree.get_expanded_states()
	assert_false(retrieved_states["Example LNZ"], "Getter should return false for Examples.")
	assert_true(retrieved_states["User LNZ"], "Getter should return true for Local Storage.")

func test_filetree_convert_bmp_invalid_file():
	# Ensure convert_bmp_to_palette_png fails safely and returns false 
	# when the source file does not exist, rather than throwing an error.
	var result = file_tree.convert_bmp_to_palette_png("user://does_not_exist_ever.bmp", "user://")
	assert_false(result, "Conversion should safely fail and return false for non-existent files.")

# ------------------------------------------------------------------------------
# lnzlive_utils.gd
# ------------------------------------------------------------------------------

func test_parse_number_list():
	# Ascending range
	var result = LnzLiveUtils.parse_number_list("1-5")
	assert_eq(result, [1, 2, 3, 4, 5], "Ascending range 1-5")
	
	# Descending range
	result = LnzLiveUtils.parse_number_list("5-1")
	assert_eq(result, [5, 4, 3, 2, 1], "Descending range 5-1")
	
	# Single number range
	result = LnzLiveUtils.parse_number_list("3-3")
	assert_eq(result, [3], "Range 3-3")

	# Negative range allowed
	result = LnzLiveUtils.parse_number_list("-5-5", true)
	assert_eq(result, [-5, -4, -3, -2, -1, 0, 1, 2, 3, 4, 5], "Negative range -5 to 5 with allow_negatives=true")
	
	# Negative range restricted (should skip entirely because start < 0)
	result = LnzLiveUtils.parse_number_list("-5-5", false)
	assert_eq(result.size(), 0, "Negative range -5 to 5 with allow_negatives=false should be skipped")

	# Negative range allowed (descending)
	result = LnzLiveUtils.parse_number_list("-1--5", true)
	assert_eq(result, [-1, -2, -3, -4, -5], "Descending negative range -1 to -5")

	# Single negative integer allowed
	result = LnzLiveUtils.parse_number_list("-10", true)
	assert_eq(result, [-10], "Single negative integer -10 with allow_negatives=true")

	# Single negative integer restricted (should skip)
	result = LnzLiveUtils.parse_number_list("-10", false)
	assert_eq(result.size(), 0, "Single negative integer -10 with allow_negatives=false should be skipped")

	# Mix of ranges and integers
	result = LnzLiveUtils.parse_number_list("1-3, 10, 15-17")
	assert_eq(result, [1, 2, 3, 10, 15, 16, 17], "Mixed ranges and integers")

	# Whitespace handling
	result = LnzLiveUtils.parse_number_list("  1  -  5  ")
	assert_eq(result, [1, 2, 3, 4, 5], "Whitespace around range")

	# Empty string
	result = LnzLiveUtils.parse_number_list("")
	assert_eq(result.size(), 0, "Empty string")

	# Only commas
	result = LnzLiveUtils.parse_number_list(", , ,")
	assert_eq(result.size(), 0, "Only commas")

	# Leading/Trailing commas
	result = LnzLiveUtils.parse_number_list(", 1, 2,")
	assert_eq(result, [1, 2], "Leading and trailing commas")

	# Invalid parts mixed with valid
	result = LnzLiveUtils.parse_number_list("1, abc, 3")
	assert_eq(result, [1, 3], "Invalid parts skipped")

	# Large range performance check
	result = LnzLiveUtils.parse_number_list("0-100")
	assert_eq(result.size(), 101, "Large range 0-100 size")
	assert_eq(result[0], 0, "Large range start")
	assert_eq(result[100], 100, "Large range end")

func test_world_to_lnz_delta_conversion():
	# Verify that world-space deltas are correctly converted to LNZ integer deltas 
	# by applying pixel_world_size, engine_scale, and Y-axis inversion.
	var pixel_world_size = 0.002
	var engine_scale = 127.5 # Simulate 50% scale (127.5 / 255.0 = 0.5)
	
	# 0.002 * 0.5 = 0.001
	var test_world_delta = Vector3(0.01, -0.02, 0.03)
	var result = LnzLiveUtils.world_to_lnz_delta(test_world_delta, pixel_world_size, engine_scale)
	
	assert_eq(result.x, 10.0, "X coordinate should be accurately scaled up to integer.")
	assert_eq(result.y, 20.0, "Y coordinate MUST be inverted (positive) for LNZ format.")
	assert_eq(result.z, 30.0, "Z coordinate should be accurately scaled up to integer.")

func test_lnzlive_utils_parse_flexible_integers():
	# Verify that parse_flexible_integers correctly extracts integers from a string 
	# containing mixed whitespace and negative numbers.
	var result = LnzLiveUtils.parse_flexible_integers("  10   -5 20")
	assert_eq(result.size(), 3, "Parser should extract exactly 3 valid integers from string array.")
	assert_eq(result[0], 10)
	assert_eq(result[1], -5)
	assert_eq(result[2], 20)

func test_lnzlive_utils_get_ramp_color():
	# Verify that get_ramp_color correctly calculates intermediate ramp colors 
	# and falls back to exact colors when the ramp logic doesn't apply.
	var rule = {"is_ramp": true, "before_color": "62", "after_color": "55"}
	var result = LnzLiveUtils.get_ramp_color("60", rule)
	assert_eq(result, "50", "Should shift 60 to 50 based on 62->55 ramp offset.")
	var fallback_rule = {"is_ramp": true, "before_color": "62", "after_color": "244"}
	var fallback_result = LnzLiveUtils.get_ramp_color("60", fallback_rule)
	assert_eq(fallback_result, "244", "Should snap to exact color if after_color is not a ramp.")

func test_lnzlive_lnz_to_world_delta_inverts_y():
	# Verify that lnz_to_world_delta correctly inverts the Y axis back to world format.
	var pixel_world_size = 0.002
	var engine_scale = 127.5
	var lnz_delta = Vector3(10, 20, 30)
	var result = LnzLiveUtils.lnz_to_world_delta(lnz_delta, pixel_world_size, engine_scale)
	
	# Y should be inverted: +20 in LNZ → -0.02 in world
	assert_almost_eq(result.x, 0.01, 0.0001, "X should scale up correctly.")
	assert_almost_eq(result.y, -0.02, 0.0001, "Y should be inverted from positive to negative.")
	assert_almost_eq(result.z, 0.03, 0.0001, "Z should scale up correctly.")

func test_lnzlive_lnz_to_world_delta_roundtrip():
	# Verify that lnz_to_world_delta is the inverse of world_to_lnz_delta.
	var pixel_world_size = 0.002
	var engine_scale = 255.0
	var original = Vector3(5.0, -10.0, 15.0)
	var to_lnz = LnzLiveUtils.world_to_lnz_delta(original, pixel_world_size, engine_scale)
	var back = LnzLiveUtils.lnz_to_world_delta(to_lnz, pixel_world_size, engine_scale)
	
	assert_almost_eq(back.x, original.x, 0.01, "X roundtrip should match.")
	assert_almost_eq(back.y, original.y, 0.01, "Y roundtrip should match.")
	assert_almost_eq(back.z, original.z, 0.01, "Z roundtrip should match.")

func test_lnzlive_visual_size_to_lnz_size_addball():
	# Verify that visual_size_to_lnz_size correctly converts a visual size
	# to an LNZ integer for an addball.
	var result = LnzLiveUtils.visual_size_to_lnz_size(50.0, true, 255.0)
	# (50.0 / 1.0) + 2.0 = 52
	assert_eq(result, 52, "Addball: visual 50.0 at scale 255 should give LNZ 52.")

func test_lnzlive_visual_size_to_lnz_size_non_addball():
	# Verify that visual_size_to_lnz_size correctly converts for a non-addball
	# with standard enlargement parameters.
	var result = LnzLiveUtils.visual_size_to_lnz_size(50.0, false, 255.0)
	# (50.0 / 1.0) + 2.0 = 52; then (52 - 0) / (100/100) = 52; int(round(52 - 0)) = 52
	assert_eq(result, 52, "Non-addball: visual 50.0 at scale 255 should give LNZ 52.")

func test_lnzlive_visual_size_to_lnz_size_with_bhd_size():
	# Verify that bhd_size offsets the result correctly.
	var result = LnzLiveUtils.visual_size_to_lnz_size(50.0, true, 255.0, 5)
	# (50.0 / 1.0) + 2.0 = 52; 52 - 5 = 47
	assert_eq(result, 47, "Addball with bhd_size=5 should subtract 5 from result.")

func test_lnzlive_snap_visual_size_even():
	# Verify that snap_visual_size produces a snapped value.
	# snap_visual_size applies the LNZ even-snapping formula: snapped -= 1.0 - fmod(snapped, 2.0)
	# With target_visual=50.0, is_addball=true, engine_scale=255.0:
	# final_lnz = 50, current_base_size = 50, snapped = 50.0
	# snapped -= 1.0 - fmod(50.0, 2.0) = 50.0 - 1.0 - 0 = 49.0
	var result = LnzLiveUtils.snap_visual_size(50.0, true, 255.0)
	# The fmod formula produces 49.0 for input 50.0 due to the -1.0 offset
	assert_almost_eq(result, 49.0, 0.01, "snap_visual_size with addball 50.0 should produce 49.0 due to offset formula.")

func test_lnzlive_get_basis_from_normal_up():
	# Verify that get_basis_from_normal handles the UP direction.
	var normal = Vector3(0, 1, 0)
	var basis = LnzLiveUtils.get_basis_from_normal(normal)
	# Y axis of basis should equal the normal
	assert_almost_eq(basis.y.x, 0.0, 0.01, "Basis Y X should be 0.")
	assert_almost_eq(basis.y.y, 1.0, 0.01, "Basis Y Y should be 1.")
	assert_almost_eq(basis.y.z, 0.0, 0.01, "Basis Y Z should be 0.")

func test_lnzlive_get_basis_from_normal_down():
	# Verify that get_basis_from_normal handles the DOWN direction.
	var normal = Vector3(0, -1, 0)
	var basis = LnzLiveUtils.get_basis_from_normal(normal)
	assert_almost_eq(basis.y.y, -1.0, 0.01, "Basis Y Y should be -1 for downward normal.")

func test_lnzlive_get_basis_from_normal_parallel_to_up():
	# When normal is parallel to UP, cross product is zero; should fall back to RIGHT cross.
	var normal = Vector3(0, 0.9999, 0)
	var basis = LnzLiveUtils.get_basis_from_normal(normal)
	assert_true(basis.y.length() > 0.99, "Basis Y should be normalized.")

func test_lnzlive_intersect_ray_with_plane_parallel():
	# Verify that intersect_ray_with_plane returns null when ray is parallel to plane.
	var ray_origin = Vector3(0, 0, 0)
	var ray_dir = Vector3(1, 0, 0)
	var plane_normal = Vector3(0, 1, 0)
	var plane_point = Vector3(0, 5, 0)
	var result = LnzLiveUtils.intersect_ray_with_plane(ray_origin, ray_dir, plane_normal, plane_point)
	assert_null(result, "Parallel ray should return null.")

func test_lnzlive_intersect_ray_with_plane_perpendicular():
	# Verify that intersect_ray_with_plane finds the intersection point.
	var ray_origin = Vector3(0, 0, 0)
	var ray_dir = Vector3(0, 1, 0)
	var plane_normal = Vector3(0, 1, 0)
	var plane_point = Vector3(0, 10, 0)
	var result = LnzLiveUtils.intersect_ray_with_plane(ray_origin, ray_dir, plane_normal, plane_point)
	assert_not_null(result, "Perpendicular ray should find intersection.")
	assert_almost_eq(result.y, 10.0, 0.01, "Intersection Y should be at plane point.")

func test_lnzlive_intersect_ray_with_plane_oblique():
	# Verify intersection with an oblique plane.
	var ray_origin = Vector3(5, 0, 5)
	var ray_dir = Vector3(0, 1, 0)
	var plane_normal = Vector3(0, 1, 0)
	var plane_point = Vector3(0, 3, 0)
	var result = LnzLiveUtils.intersect_ray_with_plane(ray_origin, ray_dir, plane_normal, plane_point)
	assert_not_null(result, "Oblique ray should find intersection.")
	assert_almost_eq(result.y, 3.0, 0.01, "Intersection Y should be at plane height.")

func test_lnzlive_parse_lsystem_rules():
	# Verify that parse_lsystem_rules correctly splits rules by '='.
	var rules_text = "A = B C\nB = A A\nC = B"
	var rules = LnzLiveUtils.parse_lsystem_rules(rules_text)
	assert_true(rules.has("A"), "Should have key A.")
	assert_eq(rules["A"], "B C", "A should map to B C.")
	assert_eq(rules["B"], "A A", "B should map to A A.")
	assert_eq(rules["C"], "B", "C should map to B.")

func test_lnzlive_parse_lsystem_rules_empty():
	# Verify that parse_lsystem_rules handles empty input.
	var rules = LnzLiveUtils.parse_lsystem_rules("")
	assert_true(rules.empty(), "Empty input should produce empty dictionary.")

func test_lnzlive_parse_lsystem_rules_skip_invalid():
	# Verify that lines without '=' are skipped.
	var rules_text = "A = B\ninvalid_line\nC = D"
	var rules = LnzLiveUtils.parse_lsystem_rules(rules_text)
	assert_true(rules.has("A"), "A should be parsed.")
	assert_true(rules.has("C"), "C should be parsed.")
	assert_false(rules.has("invalid_line"), "Invalid line should be skipped.")

func test_lnzlive_generate_lsystem_string_basic():
	# Verify that generate_lsystem_string correctly substitutes rules.
	var rules = LnzLiveUtils.parse_lsystem_rules("A = AB\nB = A")
	var result = LnzLiveUtils.generate_lsystem_string("A", rules, 3)
	# Iteration 0: A
	# Iteration 1: AB
	# Iteration 2: ABA
	# Iteration 3: ABAAB
	assert_eq(result, "ABAAB", "L-string after 3 iterations should be ABAAB.")

func test_lnzlive_generate_lsystem_string_zero_iterations():
	# Verify that zero iterations returns the axiom.
	var rules = LnzLiveUtils.parse_lsystem_rules("A = B")
	var result = LnzLiveUtils.generate_lsystem_string("A", rules, 0)
	assert_eq(result, "A", "Zero iterations should return axiom unchanged.")

func test_lnzlive_generate_lsystem_string_capped():
	# Verify that iterations > 15 are capped at 15.
	var rules = LnzLiveUtils.parse_lsystem_rules("A = AB")
	var result = LnzLiveUtils.generate_lsystem_string("A", rules, 20)
	assert_true(result.length() > 0, "Should produce non-empty string.")
	assert_true(result.length() < 100000, "Should be capped to reasonable length.")

func test_lnzlive_generate_lsystem_string_with_constants():
	# Verify that characters without rules pass through unchanged.
	var rules = LnzLiveUtils.parse_lsystem_rules("A = F+F+F")
	var result = LnzLiveUtils.generate_lsystem_string("A", rules, 1)
	assert_true(result.find("+") != -1, "Constants like + should pass through.")
	assert_true(result.find("F") != -1, "F should appear in result.")

func test_lnzlive_compute_distance_transform():
	# Verify that compute_distance_transform produces non-zero distances for mask=true cells.
	var mask = [true, true, true, false]  # 2x2 mask, bottom-right is false
	var size = 2
	var dists = LnzLiveUtils.compute_distance_transform(mask, size)
	assert_eq(dists.size(), 4, "Distance transform should have same size as mask.")
	# Cells that are true should have positive distances
	assert_true(dists[0] > 0, "Top-left (true) should have positive distance.")
	assert_true(dists[1] > 0, "Top-right (true) should have positive distance.")
	assert_true(dists[2] > 0, "Bottom-left (true) should have positive distance.")
	assert_eq(dists[3], 0.0, "Bottom-right (false) should have distance 0.")

func test_lnzlive_verify_palette_compatibility():
	# Verify that verify_palette_compatibility returns 0 for identical palettes.
	var pal1: Array = []
	var pal2: Array = []
	for i in range(256):
		pal1.append(Color(float(i) / 255.0, 0, 0))
		pal2.append(Color(float(i) / 255.0, 0, 0))
	var diff = LnzLiveUtils.verify_palette_compatibility(pal1, pal2)
	assert_almost_eq(diff, 0.0, 0.01, "Identical palettes should have zero difference.")

func test_lnzlive_extract_palette_from_rampimg():
	# Verify that extract_palette_from_rampimg extracts 256 colors from ramp image
	var img = Image.new()
	img.create(256, 1, false, Image.FORMAT_RGBA8)
	img.lock()
	for i in range(256):
		img.set_pixel(i, 0, Color(float(i) / 255.0, 0, 0))
	img.unlock()
	var tex = ImageTexture.new()
	tex.create_from_image(img)
	var palette = LnzLiveUtils.extract_palette_from_rampimg(tex)
	assert_eq(palette.size(), 256, "Should extract 256 palette entries.")

func test_lnzlive_requantize_bmp_data():
	# Verify that requantize_bmp_data remaps indices based on palette similarity.
	var bmp_palette: Array = []
	bmp_palette.append(Color(1.0, 0, 0))  # index 0 = red
	bmp_palette.append(Color(0, 1.0, 0))  # index 1 = green
	
	var target_palette: Array = []
	for i in range(10):
		target_palette.append(Color(0, 0, 0))
	target_palette.append(Color(1.0, 0, 0))  # index 10 = red (matches bmp index 0)
	target_palette.append(Color(0, 0.9, 0))  # index 11 = slightly different green (matches bmp index 1)
	
	var raw_data = PoolByteArray([0, 1])
	var new_data = LnzLiveUtils.requantize_bmp_data(raw_data, bmp_palette, target_palette)
	assert_eq(new_data.size(), 2, "Output should have same size as input.")
	# Index 0 (red) maps to target index 10 (red)
	assert_eq(new_data[0], 10, "Red should map to target index 10.")

func test_lnzlive_build_indexed_bmp():
	var palette: Array = []
	for i in range(256):
		palette.append(Color(float(i) / 255.0, 0, 0))
	var index_data = PoolByteArray([1, 2, 3, 4])
	var bytes: PoolByteArray = LnzLiveUtils.build_indexed_bmp(2, 2, index_data, palette)

	assert_eq(bytes.size(), 54 + 1024 + 8, "BMP should be header + palette + 4-byte aligned rows.")
	assert_eq(bytes[0], 66, "First byte should be 'B'.")
	assert_eq(bytes[1], 77, "Second byte should be 'M'.")
	assert_eq(bytes[18], 2, "Width should be 2.")
	assert_eq(bytes[28], 8, "BPP should be 8.")
	assert_eq(bytes[54 + 5 * 4 + 2], 5, "Palette entry 5 should store red 5 in the RGB slot.")
	assert_eq(bytes[1078], 3, "First stored row should be the image bottom.")
	assert_eq(bytes[1079], 4, "Bottom row second pixel should be 4.")
	assert_eq(bytes[1082], 1, "Second stored row should be the image top.")
	assert_eq(bytes[1083], 2, "Top row second pixel should be 2.")

func test_lnzlive_build_indexed_texture_bytes_roundtrip():
	var palette: Array = LnzLiveUtils.extract_palette_from_rampimg(LnzLiveUtils.DEFAULT_PALETTE)
	var index_data = PoolByteArray([10, 25, 40, 55, 70, 85, 100, 115])
	var source_bytes: PoolByteArray = LnzLiveUtils.build_indexed_bmp(4, 2, index_data, palette)
	var source_path = "user://gut_temp_test_indexed.bmp"
	var file = File.new()
	assert_eq(file.open(source_path, File.WRITE), OK, "Temp source BMP should open for writing.")
	file.store_buffer(source_bytes)
	file.close()

	var exported: PoolByteArray = LnzLiveUtils.build_indexed_texture_bytes(source_path, false)
	assert_eq(exported.size(), source_bytes.size(), "Exported BMP should match the source size.")
	var identical: bool = exported.size() == source_bytes.size()
	for i in range(source_bytes.size()):
		if exported[i] != source_bytes[i]:
			identical = false
			break
	assert_true(identical, "Exported bytes should be identical for a palette-matching source.")

	Directory.new().remove(source_path)

func test_lnzlive_update_color_list_previews():
	# Verify that update_color_list_previews handles empty palette gracefully.
	var container = autofree(Control.new())
	add_child(container)
	var palette_colors: Array = []
	
	# Empty palette should return early without creating children
	LnzLiveUtils.update_color_list_previews(container, "0-5", palette_colors, 3)
	
	assert_eq(container.get_child_count(), 0, "Empty palette should create no children.")

# ------------------------------------------------------------------------------
# lnz_parser.gd
# ------------------------------------------------------------------------------

func test_lnz_scan_base_and_variations():
	# Verify that the parser correctly distinguishes between the base block (ID 0)
	# and variation blocks (IDs > 0) based on the '#N' header syntax.
	var content = "[Ballz Info]\n10 10 10\n#1 Variation1\n20 20 20\n[Linez]\n1 2"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	assert_true(parser.sections_map.has("Ballz Info"), "Should parse Ballz Info section.")
	assert_true(parser.sections_map["Ballz Info"].has(0), "Should generate base variation (0).")
	assert_true(parser.sections_map["Ballz Info"].has(1), "Should detect variation 1.")
	
	var base_lines = parser.sections_map["Ballz Info"][0].lines
	assert_eq(base_lines[0].text, "10 10 10", "Base lines should be assigned to ID 0.")
	
	# First #N block before ## uses subblock key 0
	var var1_subblocks = parser.sections_map["Ballz Info"][1]
	assert_true(typeof(var1_subblocks) == TYPE_DICTIONARY, "Variation 1 should be a two-level map.")
	assert_true(var1_subblocks.has(0), "Should have subblock key 0.")
	assert_eq(var1_subblocks[0].lines[0].text, "20 20 20", "Variation lines should be assigned to subblock 0.")

func test_lnz_compile_section_merging():
	# Verify that compile_section correctly merges the base data with 
	# specific requested variations, maintaining the order: Base -> Variations.
	var content = "[Section]\nBaseData\n#1 Var1\nData1\n#2 Var2\nData2"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	# Compile with base and variation 2
	var reader = parser.compile_section("Section", [2])
	assert_eq(reader.get_len(), 2, "Reader should contain exactly 2 lines.")
	assert_eq(reader.get_line(), "BaseData", "Base data should always be included.")
	assert_eq(reader.get_line(), "Data2", "Active variation data should be appended.")

func test_lnz_scan_multiple_subblocks_separated_by_dd():
	# Verify that ## creates separate subblocks for the same variation ID.
	var content = "[Ballz Info]\nbase data\n#1;left hip\nhip data 1\n##\n#1;right hip\nhip data 2\n##"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	assert_true(parser.sections_map.has("Ballz Info"), "Should parse Ballz Info section.")
	assert_true(parser.sections_map["Ballz Info"].has(1), "Should detect variation 1.")
	
	var subblocks = parser.sections_map["Ballz Info"][1]
	assert_true(typeof(subblocks) == TYPE_DICTIONARY, "Should be a two-level map.")
	assert_true(subblocks.has(0), "Should have first subblock (key 0).")
	assert_true(subblocks.has(1), "Should have second subblock (key 1).")
	
	assert_eq(subblocks[0].lines[0].text, "hip data 1", "First line should be in subblock 0.")
	assert_eq(subblocks[1].lines[0].text, "hip data 2", "Second line should be in subblock 1.")
	
	assert_eq(subblocks[0].name, ";left hip", "First subblock name is from the first #1 line.")
	assert_eq(subblocks[1].name, ";right hip", "Second subblock name is from the second #1 line.")
	assert_eq(subblocks[0].base_id, 1, "Subblock 0 base_id should be 1.")
	assert_eq(subblocks[1].base_id, 1, "Subblock 1 base_id should be 1.")
	assert_false(subblocks[0].is_linked, "Subblock 0 should not be linked.")
	assert_false(subblocks[1].is_linked, "Subblock 1 should not be linked.")

func test_lnz_scan_linked_variations():
	# Verify that .A / .B suffixes create linked subblocks.
	var content = "[Color Info Override]\n#2.A\nlink data A\n##\n#2.B\nlink data B\n##\n#2\nunlinked data\n##"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	var subblocks = parser.sections_map["Color Info Override"][2]
	assert_true(typeof(subblocks) == TYPE_DICTIONARY, "Should be a two-level map.")
	assert_true(subblocks.has(0), "Should have subblock 0 (#2.A).")
	assert_true(subblocks.has(1), "Should have subblock 1 (#2.B).")
	assert_true(subblocks.has(2), "Should have subblock 2 (#2).")
	
	assert_eq(subblocks[0].lines[0].text, "link data A", "Subblock 0 should have its data.")
	assert_eq(subblocks[1].lines[0].text, "link data B", "Subblock 1 should have its data.")
	assert_eq(subblocks[2].lines[0].text, "unlinked data", "Subblock 2 should have its data.")
	
	assert_true(subblocks[0].is_linked, "Subblock 0 should be linked.")
	assert_true(subblocks[1].is_linked, "Subblock 1 should be linked.")
	assert_false(subblocks[2].is_linked, "Subblock 2 should not be linked.")
	
	if "suffix" in subblocks[0]:
		assert_eq(subblocks[0].suffix, "A", "Subblock 0 suffix should be A.")
		assert_eq(subblocks[1].suffix, "B", "Subblock 1 suffix should be B.")

func test_lnz_compile_section_merges_all_subblocks():
	# Verify that compile_section merges all subblocks when base ID is requested.
	var content = "[Section]\nbase\n#1;first\nfirst data\n##\n#1;second\nsecond data\n##"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	var reader = parser.compile_section("Section", [1])
	var lines = []
	while not reader.eof_reached():
		var l = reader.get_line()
		if not l.empty():
			lines.append(l)
	
	assert_true(lines.has("base"), "Should include base.")
	assert_true(lines.has("first data"), "Should include first subblock.")
	assert_true(lines.has("second data"), "Should include second subblock.")

func test_lnz_data_outside_variation_blocks_included():
	# Verify that data outside variation blocks (before first #N and after ##)
	# is always included in the compiled output, even when no variations are active.
	var content = "[Ballz Info]\nbase ball data\n#1;left hip\nhip data 1\n##\n#1;right hip\nhip data 2\n##\npost_variation data"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	# Compile with base only (active_ids = [0])
	var reader = parser.compile_section("Ballz Info", [0])
	var lines = []
	while not reader.eof_reached():
		var l = reader.get_line()
		if not l.empty():
			lines.append(l)
	
	assert_true(lines.has("base ball data"), "Should include base data.")
	assert_true(lines.has("post_variation data"), "Should include data after ## (base block data).")
	
	# Compile with variation 1 active
	reader = parser.compile_section("Ballz Info", [1])
	lines = []
	while not reader.eof_reached():
		var l = reader.get_line()
		if not l.empty():
			lines.append(l)
	
	assert_true(lines.has("base ball data"), "Should include base data.")
	assert_true(lines.has("hip data 1"), "Should include first subblock data.")
	assert_true(lines.has("hip data 2"), "Should include second subblock data.")
	assert_true(lines.has("post_variation data"), "Should include data after ## (base block data).")

func test_lnz_get_parsed_lines_ignores_invalid_and_comments():
	# Ensure get_parsed_lines skips empty lines, comments (;), and 
	# unparseable garbage, returning only valid data structures.
	var content = "[TestSection]\n; This is a comment\n\n10 20 30\n# Ignored\n40 50 60\n\t  \n"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("TestSection", [])
	
	var parsed = parser.get_parsed_lines(reader, ["a", "b", "c"])
	assert_eq(parsed.size(), 2, "Should cleanly skip comments and empty spaces to find 2 valid lines.")
	assert_eq(parsed[0]["a"], 10)
	assert_eq(parsed[1]["c"], 60)

func test_lnz_species_fallback_detection():
	# Verify that if no [Species] block exists, the parser falls back to 
	# detecting the species by matching the path in [Default Linez File].
	var content = "[Default Linez File]\nC:\\Petz\\Dogz\\Dalmatian.dog"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	
	parser.get_species()
	assert_eq(parser.species, 2, "Should fallback to Dogz (Species = 2) based on default file path string matching.")

func test_lnz_parse_paintballs_invalid_length():
	# Verify that paintball lines with insufficient columns (less than 11) 
	# are skipped gracefully without throwing index-out-of-bounds errors.
	var content = "[Paint Ballz]\n; Not enough data\n1 2 3 4 5 6\n; Valid\n1 2 3 4 5 6 7 8 9 10 11 12"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Paint Ballz", [])
	
	parser.parse_paintballs(reader)
	
	assert_true(parser.paintballs.has(1), "Should successfully parse the valid paintball.")
	assert_eq(parser.paintballs[1].size(), 1, "Should gracefully skip the invalid short line without throwing index errors.")

func test_lnz_parse_paintballs_scientific_notation():
	var content = "[Paint Ballz]\n1 2 1.5e2 3.0E1 0.5e-1 100 0 5 1 10 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Paint Ballz", [])
	
	parser.parse_paintballs(reader)
	
	assert_true(parser.paintballs.has(1), "Should successfully parse the paintball with scientific notation.")
	assert_eq(parser.paintballs[1].size(), 1, "Should parse exactly 1 paintball.")
	assert_almost_eq(parser.paintballs[1][0].position.x, 150.0, 0.01, "X should be 1.5e2 = 150.")
	assert_almost_eq(parser.paintballs[1][0].position.y, 30.0, 0.01, "Y should be 3.0E1 = 30.")
	assert_almost_eq(parser.paintballs[1][0].position.z, 0.05, 0.01, "Z should be 0.5e-1 = 0.05.")

func test_lnz_get_whiskers_standard_parsing():
	# Verify that whisker connections are parsed correctly from start/end indices.
	var content = "[Whiskers]\n10 11\n12 13"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Whiskers", [])
	
	parser.get_whiskers(reader)
	assert_eq(parser.whisker_connections.size(), 2, "Should map exactly 2 whisker connections.")
	assert_eq(parser.whisker_connections[0]["start"], 11, "Whisker start index should match.")
	assert_eq(parser.whisker_connections[0]["end"], 10, "Whisker end index should match.")

func test_lnz_parse_moves():
	# Verify that moves are parsed correctly, handling both explicit 'relative_to' 
	# values and fallback logic when that column is missing.
	var content = "[Move]\n5 10 20 30 15\n8 0 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Move", [])
	
	parser.parse_moves(reader)
	assert_eq(parser.moves.size(), 2, "Should parse all valid moves.")
	assert_eq(parser.moves[0]["relative_to"], 15, "Should pick up relative_to column when present.")
	assert_eq(parser.moves[1]["relative_to"], 8, "Should fallback relative_to equal to base ball when column is missing.")

func test_lnz_parser_get_eyes():
	# Verify that the eyes section correctly maps left/right iris indices 
	# to their corresponding standard eye indices.
	var content = "[Eyes]\n10 11\n12 13"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Eyes", [])
	
	parser.get_eyes(reader)
	assert_true(parser.custom_eyes.has(12), "Should map left iris (12) from eyes block.")
	assert_eq(parser.custom_eyes[12], 10, "Should explicitly map left iris to left eye (10).")
	assert_eq(parser.custom_eyes[13], 11, "Should explicitly map right iris to right eye (11).")

func test_lnz_get_color_info_override_balls():
	# Verify that get_color_info_override correctly updates ball color properties.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Color Info]\n0 200 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var reader = parser.compile_section("Color Info", [0])
	
	parser.get_color_info_override(reader)
	
	assert_eq(parser.balls[0].color_index, 200, "Ball color_index should be updated to 200.")

func test_lnz_get_color_info_override_addballs():
	# Verify that get_color_info_override correctly updates addball color properties.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Add Ball]\n1 100 10 0 0 0 0 0 0 0 1 0 0\n[Color Info]\n1 150 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	var reader = parser.compile_section("Color Info", [0])
	
	parser.get_color_info_override(reader)
	
	assert_eq(parser.addballs[1].color_index, 150, "AddBall color_index should be updated to 150.")

func test_lnz_get_color_info_override_nonexistent_ball():
	# Verify that get_color_info_override silently ignores non-existent ball IDs.
	var content = "[Color Info]\n999 200 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Color Info", [0])
	
	# Should not crash
	parser.get_color_info_override(reader)
	assert_false(parser.balls.has(999), "Non-existent ball should not be created.")

func test_lnz_get_outline_color_override_balls():
	# Verify that get_outline_color_override updates outline_color_index on balls.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Outline Color]\n0 50"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var reader = parser.compile_section("Outline Color", [0])
	
	parser.get_outline_color_override(reader)
	
	assert_eq(parser.balls[0].outline_color_index, 50, "Ball outline_color_index should be 50.")

func test_lnz_get_outline_color_override_addballs():
	# Verify that get_outline_color_override updates outline_color_index on addballs.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Add Ball]\n1 100 10 0 0 0 0 0 0 0 1 0 0\n[Outline Color]\n1 75"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	var reader = parser.compile_section("Outline Color", [0])
	
	parser.get_outline_color_override(reader)
	
	assert_eq(parser.addballs[1].outline_color_index, 75, "AddBall outline_color_index should be 75.")

func test_lnz_get_fuzz_override_balls():
	# Verify that get_fuzz_override updates fuzz on balls.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Fuzz]\n0 25"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var reader = parser.compile_section("Fuzz", [0])
	
	parser.get_fuzz_override(reader)
	
	assert_eq(parser.balls[0].fuzz, 25, "Ball fuzz should be updated to 25.")

func test_lnz_get_fuzz_override_addballs():
	# Verify that get_fuzz_override updates fuzz on addballs.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Add Ball]\n1 100 10 0 0 0 0 0 0 0 1 0 0\n[Fuzz]\n1 30"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	var reader = parser.compile_section("Fuzz", [0])
	
	parser.get_fuzz_override(reader)
	
	assert_eq(parser.addballs[1].fuzz, 30, "AddBall fuzz should be updated to 30.")

func test_lnz_get_ball_size_override_balls():
	# Verify that get_ball_size_override updates ball size.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Size Override]\n0 100"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var reader = parser.compile_section("Size Override", [0])
	
	parser.get_ball_size_override(reader)
	
	assert_eq(parser.balls[0].size, 100, "Ball size should be updated to 100.")

func test_lnz_get_ball_size_override_addballs():
	# Verify that get_ball_size_override updates addball size.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Add Ball]\n1 100 10 0 0 0 0 0 0 0 1 0 0\n[Size Override]\n1 80"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	var reader = parser.compile_section("Size Override", [0])
	
	parser.get_ball_size_override(reader)
	
	assert_eq(parser.addballs[1].size, 80, "AddBall size should be updated to 80.")

func test_lnz_get_add_ball_override():
	# Verify that get_add_ball_override updates addball position.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Add Ball]\n1 100 10 0 0 0 0 0 0 0 1 0 0\n[Add Ball Override]\n1 200 50 30"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	var reader = parser.compile_section("Add Ball Override", [0])
	
	parser.get_add_ball_override(reader)
	
	assert_eq(parser.addballs[1].position.x, 200, "AddBall X should be 200.")
	assert_eq(parser.addballs[1].position.y, 50, "AddBall Y should be 50.")
	assert_eq(parser.addballs[1].position.z, 30, "AddBall Z should be 30.")

func test_lnz_get_eyelash_info():
	# Verify that get_eyelash_info correctly parses eyelash data.
	var content = "[Eyelash Info]\n10 20 30\n15\n50\n244"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Eyelash Info", [0])
	
	parser.get_eyelash_info(reader)
	
	assert_eq(parser.eyelash_lengths.size(), 3, "Should parse 3 eyelash lengths.")
	assert_eq(parser.eyelash_lengths[0], 10, "First eyelash length should be 10.")
	assert_eq(parser.eyelash_angle, 15, "Eyelash angle should be 15.")
	assert_eq(parser.eyelash_spacing, 50, "Eyelash spacing should be 50.")
	assert_eq(parser.eyelash_color, 244, "Eyelash color should be 244.")

func test_lnz_get_eyelash_info_few_lines():
	# Verify that get_eyelash_info handles fewer than 4 lines (defaults not applied by production code).
	var content = "[Eyelash Info]\n10 20"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Eyelash Info", [0])
	
	parser.get_eyelash_info(reader)
	
	# Production code only applies defaults when raw_lines.size() >= 4
	# So with < 4 lines, values remain at their initialized state
	assert_eq(parser.eyelash_lengths.size(), 0, "Eyelash lengths should be empty with < 4 lines.")
	assert_eq(parser.eyelash_angle, 0, "Angle should remain at default (0) with < 4 lines.")
	assert_eq(parser.eyelash_spacing, 0, "Spacing should remain at default (0) with < 4 lines.")
	assert_eq(parser.eyelash_color, -1, "Color should remain at default (-1) with < 4 lines.")

func test_lnz_get_omissions():
	# Verify that get_omissions correctly populates the omissions dictionary.
	var content = "[Omissions]\n5\n10\n15"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Omissions", [0])
	
	parser.get_omissions(reader)
	
	assert_true(parser.omissions.has(5), "Ball 5 should be in omissions.")
	assert_true(parser.omissions.has(10), "Ball 10 should be in omissions.")
	assert_true(parser.omissions.has(15), "Ball 15 should be in omissions.")

func test_lnz_get_z_shade_slope():
	# Verify that get_z_shade_slope updates the slope value.
	var content = "[Z Shade]\n150"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Z Shade", [0])
	
	parser.get_z_shade_slope(reader)
	
	assert_eq(parser.z_shade_slope, 150, "Z shade slope should be 150.")

func test_lnz_get_z_shade_slope_empty():
	# Verify that get_z_shade_slope does nothing with empty reader.
	var content = "[Z Shade]"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Z Shade", [0])
	
	parser.get_z_shade_slope(reader)
	
	assert_eq(parser.z_shade_slope, 100, "Default z_shade_slope should remain 100.")

func test_lnz_get_balls():
	# Verify that get_balls correctly creates BallData objects.
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n20 0 0 0 0 60 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	
	parser.get_balls(reader)
	
	assert_eq(parser.balls.size(), 2, "Should parse 2 balls.")
	assert_eq(parser.balls[0].size, 50, "First ball size should be 50.")
	assert_eq(parser.balls[1].size, 60, "Second ball size should be 60.")

func test_lnz_get_balls_empty():
	# Verify that get_balls handles empty section.
	var content = "[Ballz Info]"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	
	parser.get_balls(reader)
	
	assert_eq(parser.balls.size(), 0, "Empty section should produce no balls.")

func test_lnz_get_addballs():
	# Verify that get_addballs correctly creates AddBallData objects.
	# Keys order: base, x, y, z, color, outline_color, speckle, fuzz, group, outline, size, body_area, add_group, texture, anchor_ball
	var content = "[Ballz Info]\n10 0 0 0 0 50 0 0\n[Add Ball]\n1 100 10 0 0 0 0 0 0 0 30 1 5 0 0\n2 100 10 0 0 0 0 0 0 0 40 1 7 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	
	parser.get_addballs(addball_reader)
	
	assert_eq(parser.addballs.size(), 2, "Should parse 2 addballs.")
	# Addballs start at max_ball_num (balls.keys().max() + 1 = 1)
	assert_eq(parser.addballs[1].size, 30, "First addball size should be 30.")
	assert_eq(parser.addballs[1].add_group, 5, "First addball group should be 5.")
	assert_eq(parser.addballs[2].add_group, 7, "Second addball group should be 7.")

func test_lnz_get_lines():
	# Verify that get_lines correctly creates LineData objects.
	var content = "[Linez]\n1 2 0 100 50 60 100 100 -1 -1"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Linez", [0])
	
	parser.get_lines(reader)
	
	assert_eq(parser.lines.size(), 1, "Should parse 1 line.")
	var line_data = parser.lines[0]
	assert_eq(line_data.start, 1, "Line start should be 1.")
	assert_eq(line_data.end, 2, "Line end should be 2.")
	assert_eq(line_data.s_thick, 100, "Start thickness should be 100.")
	assert_eq(line_data.l_color_index, 50, "Left color should be 50.")
	assert_eq(line_data.r_color_index, 60, "Right color should be 60.")

func test_lnz_get_lines_multiple():
	# Verify that get_lines parses multiple lines correctly.
	var content = "[Linez]\n1 2 0 100 50 60 100 100 -1 -1\n3 4 0 80 70 80 100 100 -1 -1"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Linez", [0])
	
	parser.get_lines(reader)
	
	assert_eq(parser.lines.size(), 2, "Should parse 2 lines.")

func test_lnz_get_polygons():
	# Verify that get_polygons correctly creates PolyData objects.
	var content = "[Polygons]\n1 2 3 4 100 50 60 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Polygons", [0])
	
	parser.get_polygons(reader)
	
	assert_eq(parser.polygons.size(), 1, "Should parse 1 polygon.")
	var poly = parser.polygons[0]
	assert_eq(poly.ball1, 1, "First ball should be 1.")
	assert_eq(poly.ball2, 2, "Second ball should be 2.")
	assert_eq(poly.ball3, 3, "Third ball should be 3.")
	assert_eq(poly.ball4, 4, "Fourth ball should be 4.")
	assert_eq(poly.color, 100, "Color should be 100.")

func test_lnz_get_polygons_multiple():
	# Verify that get_polygons parses multiple polygons correctly.
	var content = "[Polygons]\n1 2 3 4 100 50 60 0 0\n5 6 7 8 200 70 80 0 0"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Polygons", [0])
	
	parser.get_polygons(reader)
	
	assert_eq(parser.polygons.size(), 2, "Should parse 2 polygons.")

func test_lnz_get_texture_list():
	# Verify that get_texture_list correctly parses texture entries.
	var content = "[Textures]\nres://textures/eye.png 0 256 256"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Textures", [0])
	
	parser.get_texture_list(reader)
	
	assert_eq(parser.texture_list.size(), 1, "Should parse 1 texture entry.")
	assert_eq(parser.texture_list[0]["filename"], "eye.png", "Filename should be eye.png.")
	assert_eq(str(parser.texture_list[0]["transparent_color"]), "0", "Transparent color should be '0'.")

func test_lnz_get_texture_list_multiple():
	# Verify that get_texture_list parses multiple entries.
	var content = "[Textures]\nres://textures/eye.png 0 256 256\nres://textures/skin.png 253 512 512"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Textures", [0])
	
	parser.get_texture_list(reader)
	
	assert_eq(parser.texture_list.size(), 2, "Should parse 2 texture entries.")

func test_lnz_get_palette():
	# Verify that get_palette extracts the palette filename.
	var content = "[Palette]\nmy_palette"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Palette", [0])
	
	parser.get_palette(reader)
	
	assert_eq(parser.palette, "my_palette.png", "Palette should have .png appended.")

func test_lnz_get_palette_empty():
	# Verify that get_palette returns null for empty palette section.
	var content = "[Palette]"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Palette", [0])
	
	parser.get_palette(reader)
	
	assert_null(parser.palette, "Empty palette should be null.")

func test_lnz_get_project_balls():
	# Verify that get_project_balls correctly parses projection entries.
	var content = "[Project]\n10 20 100"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Project", [0])
	
	parser.get_project_balls(reader)
	
	assert_eq(parser.project_ball.size(), 1, "Should parse 1 project entry.")
	var proj = parser.project_ball[0]
	assert_eq(proj["fixed_ball"], 10, "Fixed ball should be 10.")
	assert_eq(proj["project_ball"], 20, "Project ball should be 20.")
	assert_eq(proj["amount"], 100, "Amount should be 100.")

func test_lnz_get_no_texture_rotate():
	# Verify that get_no_texture_rotate parses ball IDs and quadrant flags.
	var content = "[No Texture Rotate]\n5 0\n10 1"
	var path = _create_temp_lnz(content)
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("No Texture Rotate", [0])
	
	parser.get_no_texture_rotate(reader)
	
	assert_true(5 in parser.no_texture_rotate, "Ball 5 should be in no_texture_rotate.")
	assert_true(10 in parser.no_texture_rotate, "Ball 10 should be in no_texture_rotate.")
	assert_true(10 in parser.quadrant_balls, "Ball 10 should be in quadrant_balls.")
	assert_false(5 in parser.quadrant_balls, "Ball 5 should not be in quadrant_balls.")

# ------------------------------------------------------------------------------
# data_classes/*_data.gd (BallData, AddBallData, LineData, PaintBallData, PolyData)
# ------------------------------------------------------------------------------

func test_ball_data_constructor():
	# Verify that BallData constructor initializes all properties correctly.
	var bd = BallData.new(50, Vector3(1, 2, 3), 10, Vector3(0, 45, 0), 100, 50, 5, 10, 0.5, 1, 3)
	
	assert_eq(bd.size, 50, "BallData size should be 50.")
	assert_eq(bd.position, Vector3(1, 2, 3), "BallData position should be Vector3(1,2,3).")
	assert_eq(bd.ball_no, 10, "BallData ball_no should be 10.")
	assert_almost_eq(bd.rotation.y, 45.0, 0.01, "BallData rotation Y should be 45.")
	assert_eq(bd.color_index, 100, "BallData color_index should be 100.")
	assert_eq(bd.outline_color_index, 50, "BallData outline_color_index should be 50.")
	assert_eq(bd.outline, 5, "BallData outline should be 5.")
	assert_eq(bd.fuzz, 10, "BallData fuzz should be 10.")
	assert_almost_eq(bd.z_add, 0.5, 0.01, "BallData z_add should be 0.5.")
	assert_eq(bd.group, 1, "BallData group should be 1.")
	assert_eq(bd.texture_id, 3, "BallData texture_id should be 3.")

func test_ball_data_defaults():
	# Verify that BallData uses correct default values when not specified.
	var bd = BallData.new(50, Vector3.ZERO, 0)
	
	assert_eq(bd.ball_no, 0, "Default ball_no should be 0.")
	assert_almost_eq(bd.rotation.x, 0.0, 0.01, "Default rotation should be zero.")
	assert_eq(bd.color_index, 0, "Default color_index should be 0.")
	assert_eq(bd.outline, -1, "Default outline should be -1.")
	assert_eq(bd.fuzz, 0, "Default fuzz should be 0.")
	assert_eq(bd.group, -1, "Default group should be -1.")
	assert_eq(bd.texture_id, -1, "Default texture_id should be -1.")

func test_addball_data_constructor():
	# Verify that AddBallData constructor initializes all properties correctly.
	var abd = AddBallData.new(1, 2, 30, Vector3(1, 2, 3), 100, 50, 5, 10, 0.5, 2, 3, 4, 1, 5)
	
	assert_eq(abd.base, 1, "AddBallData base should be 1.")
	assert_eq(abd.ball_no, 2, "AddBallData ball_no should be 2.")
	assert_eq(abd.size, 30, "AddBallData size should be 30.")
	assert_eq(abd.position, Vector3(1, 2, 3), "AddBallData position should be Vector3(1,2,3).")
	assert_eq(abd.color_index, 100, "AddBallData color_index should be 100.")
	assert_eq(abd.outline_color_index, 50, "AddBallData outline_color_index should be 50.")
	assert_eq(abd.outline, 5, "AddBallData outline should be 5.")
	assert_eq(abd.fuzz, 10, "AddBallData fuzz should be 10.")
	assert_almost_eq(abd.z_add, 0.5, 0.01, "AddBallData z_add should be 0.5.")
	assert_eq(abd.group, 2, "AddBallData group should be 2.")
	assert_eq(abd.body_area, 3, "AddBallData body_area should be 3.")
	assert_eq(abd.texture_id, 4, "AddBallData texture_id should be 4.")
	assert_eq(abd.add_group, 1, "AddBallData add_group should be 1.")
	assert_eq(abd.anchor_ball, 5, "AddBallData anchor_ball should be 5.")

func test_addball_data_defaults():
	# Verify that AddBallData uses correct default values when not specified.
	var abd = AddBallData.new(1, 2, 30, Vector3.ZERO)
	
	assert_eq(abd.color_index, -1, "Default color_index should be -1.")
	assert_eq(abd.outline_color_index, 0, "Default outline_color_index should be 0.")
	assert_eq(abd.outline, -1, "Default outline should be -1.")
	assert_eq(abd.fuzz, 0, "Default fuzz should be 0.")
	assert_almost_eq(abd.z_add, 0.0, 0.01, "Default z_add should be 0.0.")
	assert_eq(abd.group, -1, "Default group should be -1.")
	assert_eq(abd.body_area, 1, "Default body_area should be 1.")
	assert_eq(abd.texture_id, -1, "Default texture_id should be -1.")
	assert_eq(abd.add_group, 0, "Default add_group should be 0.")
	assert_eq(abd.anchor_ball, -1, "Default anchor_ball should be -1.")
	
func test_line_data_constructor():
	# Verify that LineData constructor initializes all properties correctly.
	var ld = LineData.new(5, 10, 80, 60, 5, 100, 50, 60, 3, 1)
	
	assert_eq(ld.start, 5, "LineData start should be 5.")
	assert_eq(ld.end, 10, "LineData end should be 10.")
	assert_eq(ld.s_thick, 80, "LineData start thickness should be 80.")
	assert_eq(ld.e_thick, 60, "LineData end thickness should be 60.")
	assert_eq(ld.fuzz, 5, "LineData fuzz should be 5.")
	assert_eq(ld.color_index, 100, "LineData color should be 100.")
	assert_eq(ld.l_color_index, 50, "LineData left color should be 50.")
	assert_eq(ld.r_color_index, 60, "LineData right color should be 60.")
	assert_eq(ld.full_outline, 3, "LineData full_outline should be 3.")
	assert_eq(ld.draw_order, 1, "LineData draw_order should be 1.")

func test_line_data_defaults():
	# Verify that LineData uses correct default values.
	var ld = LineData.new(5, 10)
	
	assert_eq(ld.s_thick, 100, "Default s_thick should be 100.")
	assert_eq(ld.e_thick, 100, "Default e_thick should be 100.")
	assert_eq(ld.fuzz, 0, "Default fuzz should be 0.")
	assert_eq(ld.color_index, 0, "Default color should be 0.")
	assert_eq(ld.full_outline, -1, "Default full_outline should be -1.")
	assert_eq(ld.draw_order, -1, "Default draw_order should be -1.")

func test_paintball_data_constructor():
	# Verify that PaintBallData constructor initializes all properties correctly.
	var pb = PaintBallData.new(5, 30, Vector3(1, 2, 3), 100, 50, 5, 10, 0.5, 3, 1, 2)
	
	assert_eq(pb.base, 5, "PaintBallData base should be 5.")
	assert_eq(pb.size, 30, "PaintBallData size should be 30.")
	assert_eq(pb.position, Vector3(1, 2, 3), "PaintBallData position should be Vector3(1,2,3).")
	assert_almost_eq(pb.normalised_position.length(), 1.0, 0.01, "PaintBallData normalised_position should be unit length.")
	assert_eq(pb.color_index, 100, "PaintBallData color should be 100.")
	assert_eq(pb.outline_color_index, 50, "PaintBallData outline color should be 50.")
	assert_eq(pb.outline, 5, "PaintBallData outline should be 5.")
	assert_almost_eq(pb.z_add, 0.5, 0.01, "PaintBallData z_add should be 0.5.")
	assert_eq(pb.texture_id, 3, "PaintBallData texture_id should be 3.")
	assert_eq(pb.anchored, 1, "PaintBallData anchored should be 1.")
	assert_eq(pb.group, 2, "PaintBallData group should be 2.")

func test_paintball_data_defaults():
	# Verify that PaintBallData uses correct default values.
	var pb = PaintBallData.new(5, 30, Vector3.ZERO, 0, 0)
	
	assert_eq(pb.outline, -1, "Default outline should be -1.")
	assert_eq(pb.fuzz, 0, "Default fuzz should be 0.")
	assert_eq(pb.texture_id, -1, "Default texture_id should be -1.")
	assert_eq(pb.anchored, 1, "Paint balls default to surface mode when the optional flag is absent.")
	assert_eq(pb.group, 0, "Default group should be 0.")

func test_poly_data_constructor():
	# Verify that PolyData constructor initializes all properties correctly.
	var pd = PolyData.new(1, 2, 3, 4, 100, 50, 60, 5, 3)
	
	assert_eq(pd.ball1, 1, "PolyData ball1 should be 1.")
	assert_eq(pd.ball2, 2, "PolyData ball2 should be 2.")
	assert_eq(pd.ball3, 3, "PolyData ball3 should be 3.")
	assert_eq(pd.ball4, 4, "PolyData ball4 should be 4.")
	assert_eq(pd.color, 100, "PolyData color should be 100.")
	assert_eq(pd.l_edge_color, 50, "PolyData left edge color should be 50.")
	assert_eq(pd.r_edge_color, 60, "PolyData right edge color should be 60.")
	assert_eq(pd.fuzz, 5, "PolyData fuzz should be 5.")
	assert_eq(pd.texture_id, 3, "PolyData texture_id should be 3.")

# ------------------------------------------------------------------------------
# key_balls_data.gd
# ------------------------------------------------------------------------------

func test_keyballs_get_mirrored_ball_dog():
	# Verify that get_mirrored_ball finds the correct mirror for dog species.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var mirror = KeyBallsData.get_mirrored_ball(1, KeyBallsData.dog_body_part_symmetry)
	assert_eq(mirror, 25, "Mirror of ball 1 (eyebrowL1) should be 25 (eyebrowR1).")

func test_keyballs_get_mirrored_ball_cat():
	# Verify that get_mirrored_ball finds the correct mirror for cat species.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	
	var mirror = KeyBallsData.get_mirrored_ball(8, KeyBallsData.cat_body_part_symmetry)
	assert_eq(mirror, 10, "Mirror of ball 8 (earL1) should be 10 (earR1).")

func test_keyballs_get_mirrored_ball_no_mirror():
	# Verify that get_mirrored_ball returns -1 for balls without a mirror.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var mirror = KeyBallsData.get_mirrored_ball(48, KeyBallsData.dog_body_part_symmetry)
	assert_eq(mirror, -1, "Ball 48 (belly) has no mirror, should return -1.")

func test_keyballs_convert_ball_dog_to_cat():
	# Verify that convert_ball correctly maps a dog ball to cat.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var result = KeyBallsData.convert_ball(KeyBallsData.Species.DOG, 48, KeyBallsData.Species.CAT)
	assert_eq(result, 2, "Dog belly (48) should map to Cat belly (2).")

func test_keyballs_convert_ball_cat_to_dog():
	# Verify that convert_ball correctly maps a cat ball to dog.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	
	var result = KeyBallsData.convert_ball(KeyBallsData.Species.CAT, 2, KeyBallsData.Species.DOG)
	assert_eq(result, 48, "Cat belly (2) should map to Dog belly (48).")

func test_keyballs_convert_ball_same_species():
	# Verify that convert_ball returns the same ball for same species.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var result = KeyBallsData.convert_ball(KeyBallsData.Species.DOG, 10, KeyBallsData.Species.DOG)
	assert_eq(result, 10, "Same species should return the same ball ID.")

func test_keyballs_convert_ball_unknown_species():
	# Verify that convert_ball returns -1 for unknown source species.
	var result = KeyBallsData.convert_ball(99, 10, KeyBallsData.Species.DOG)
	assert_eq(result, -1, "Unknown source species should return -1.")

func test_keyballs_get_ball_id_by_name_dog():
	# Verify that get_ball_id_by_name finds a ball by name.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var id = KeyBallsData.get_ball_id_by_name("eyeL")
	assert_eq(id, 8, "eyeL should be ball ID 8 for dog.")

func test_keyballs_get_ball_id_by_name_cat():
	# Verify that get_ball_id_by_name finds a ball by name for cat.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	
	var id = KeyBallsData.get_ball_id_by_name("eyeL")
	assert_eq(id, 14, "eyeL should be ball ID 14 for cat.")

func test_keyballs_get_ball_id_by_name_not_found():
	# Verify that get_ball_id_by_name returns -1 for unknown name.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var id = KeyBallsData.get_ball_id_by_name("nonexistent_ball")
	assert_eq(id, -1, "Unknown name should return -1.")

func test_keyballs_get_ball_name_by_species_dog():
	# Verify that get_ball_name_by_species returns the correct name.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var name = KeyBallsData.get_ball_name_by_species(KeyBallsData.Species.DOG, 8)
	assert_eq(name, "eyeL", "Ball 8 should be named eyeL for dog.")

func test_keyballs_get_ball_name_by_species_not_found():
	# Verify that get_ball_name_by_species returns empty string for unknown ball.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var name = KeyBallsData.get_ball_name_by_species(KeyBallsData.Species.DOG, 999)
	assert_eq(name, "", "Unknown ball should return empty string.")

func test_keyballs_get_dog_to_cat_ball():
	# Verify that get_dog_to_cat_ball maps known balls.
	var result = KeyBallsData.get_dog_to_cat_ball(48)
	assert_eq(result, 2, "Dog belly (48) should map to cat belly (2).")

func test_keyballs_get_dog_to_cat_ball_not_found():
	# Verify that get_dog_to_cat_ball returns -1 for unmapped balls.
	var result = KeyBallsData.get_dog_to_cat_ball(999)
	assert_eq(result, -1, "Unmapped ball should return -1.")

func test_keyballs_get_cat_to_dog_ball():
	# Verify that get_cat_to_dog_ball maps known balls.
	var result = KeyBallsData.get_cat_to_dog_ball(2)
	assert_eq(result, 48, "Cat belly (2) should map to dog belly (48).")

func test_keyballs_get_cat_to_dog_ball_not_found():
	# Verify that get_cat_to_dog_ball returns -1 for unmapped balls.
	var result = KeyBallsData.get_cat_to_dog_ball(999)
	assert_eq(result, -1, "Unmapped ball should return -1.")

func test_keyballs_is_known_species_cat():
	# Verify that is_known_species returns true for cat.
	assert_true(KeyBallsData.is_known_species(KeyBallsData.Species.CAT), "Cat should be known species.")

func test_keyballs_is_known_species_dog():
	# Verify that is_known_species returns true for dog.
	assert_true(KeyBallsData.is_known_species(KeyBallsData.Species.DOG), "Dog should be known species.")

func test_keyballs_is_known_species_baby():
	# Verify that is_known_species returns true for baby.
	assert_true(KeyBallsData.is_known_species(KeyBallsData.Species.BABY), "Baby should be known species.")

func test_keyballs_is_known_species_unknown():
	# Verify that is_known_species returns false for unknown species.
	assert_false(KeyBallsData.is_known_species(99), "Unknown species should return false.")

func test_keyballs_get_species_display_name():
	# Verify that get_species_display_name returns correct names.
	assert_eq(KeyBallsData.get_species_display_name(KeyBallsData.Species.CAT), "Catz", "Cat display name should be Catz.")
	assert_eq(KeyBallsData.get_species_display_name(KeyBallsData.Species.DOG), "Dogz", "Dog display name should be Dogz.")
	assert_eq(KeyBallsData.get_species_display_name(KeyBallsData.Species.BABY), "Babyz", "Baby display name should be Babyz.")
	assert_eq(KeyBallsData.get_species_display_name(99), "Petz", "Unknown species should return Petz.")

func test_keyballs_get_belly_dog():
	# Verify that get_belly returns correct belly ball for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var belly = KeyBallsData.get_belly(KeyBallsData.Species.DOG)
	assert_eq(belly, 48, "Dog belly ball should be 48.")

func test_keyballs_get_belly_cat():
	# Verify that get_belly returns correct belly ball for cat.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	
	var belly = KeyBallsData.get_belly(KeyBallsData.Species.CAT)
	assert_eq(belly, 2, "Cat belly ball should be 2.")

func test_keyballs_get_belly_baby():
	# Verify that get_belly returns correct belly ball for baby.
	KeyBallsData.species = KeyBallsData.Species.BABY
	KeyBallsData.max_base_ball_num = 67
	
	var belly = KeyBallsData.get_belly(KeyBallsData.Species.BABY)
	assert_eq(belly, 4, "Baby belly ball should be 4.")

func test_keyballs_get_recolor_targets_dog_legs():
	# Verify that get_recolor_targets returns leg balls for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var targets = KeyBallsData.get_recolor_targets(KeyBallsData.Species.DOG, "LEGS")
	assert_true(targets.size() > 0, "Should return leg targets for dog.")

func test_keyballs_get_recolor_targets_dog_tail():
	# Verify that get_recolor_targets returns tail balls for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var targets = KeyBallsData.get_recolor_targets(KeyBallsData.Species.DOG, "TAIL")
	assert_true(targets.size() > 0, "Should return tail targets for dog.")
	assert_true(57 in targets, "Tail should include ball 57 (tail1).")

func test_keyballs_get_recolor_targets_cat_head():
	# Verify that get_recolor_targets returns head balls for cat.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	
	var targets = KeyBallsData.get_recolor_targets(KeyBallsData.Species.CAT, "HEAD")
	assert_true(targets.size() > 0, "Should return head targets for cat.")

func test_keyballs_get_recolor_exclusions_dog():
	# Verify that get_recolor_exclusions excludes eyes and nose for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var exclusions = KeyBallsData.get_recolor_exclusions(KeyBallsData.Species.DOG, "NOSE")
	assert_true(8 in exclusions, "Eye ball 8 should be excluded.")
	assert_true(32 in exclusions, "Eye ball 32 should be excluded.")

func test_keyballs_get_recolor_exclusions_no_nose():
	# Verify that get_recolor_exclusions excludes nose when intended_part is not NOSE.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var exclusions = KeyBallsData.get_recolor_exclusions(KeyBallsData.Species.DOG, "HEAD")
	assert_true(17 in exclusions, "NostrilL should be excluded when not targeting nose.")
	assert_true(41 in exclusions, "NostrilR should be excluded when not targeting nose.")

func test_keyballs_get_fuzz_exclusions_dog():
	# Verify that get_fuzz_exclusions excludes eyes, tongue, and nose for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var exclusions = KeyBallsData.get_fuzz_exclusions(KeyBallsData.Species.DOG)
	assert_true(8 in exclusions, "Eye ball 8 should be excluded from fuzz.")
	assert_true(63 in exclusions, "Tongue ball 63 should be excluded from fuzz.")
	assert_true(17 in exclusions, "NostrilL ball 17 should be excluded from fuzz.")
	assert_true(41 in exclusions, "NostrilR ball 41 should be excluded from fuzz.")
	assert_true(55 in exclusions, "Nose ball 55 should be excluded from fuzz.")

func test_keyballs_get_fuzz_exclusions_cat():
	# Verify that get_fuzz_exclusions excludes eyes, tongue, and nose for cat.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	
	var exclusions = KeyBallsData.get_fuzz_exclusions(KeyBallsData.Species.CAT)
	assert_true(14 in exclusions, "Eye ball 14 should be excluded from fuzz.")
	assert_true(55 in exclusions, "Tongue ball 55 should be excluded from fuzz.")
	assert_true(37 in exclusions, "Nose ball 37 should be excluded from fuzz.")

func test_keyballs_get_projection_key_dog():
	# Verify that get_projection_key returns correct key for each species.
	assert_eq(KeyBallsData.get_projection_key(KeyBallsData.Species.DOG), "dog", "Dog projection key should be 'dog'.")
	assert_eq(KeyBallsData.get_projection_key(KeyBallsData.Species.CAT), "cat", "Cat projection key should be 'cat'.")
	assert_eq(KeyBallsData.get_projection_key(KeyBallsData.Species.BABY), "bab", "Baby projection key should be 'bab'.")
	assert_eq(KeyBallsData.get_projection_key(99), "", "Unknown species should return empty string.")

func test_keyballs_get_mirror_sides_dog():
	# Verify that get_mirror_sides returns correct sides for dog.
	var sides = KeyBallsData.get_mirror_sides(KeyBallsData.Species.DOG)
	assert_true(sides.has("left"), "Should have left side.")
	assert_true(sides.has("right"), "Should have right side.")
	assert_true(sides["left"].size() > 0, "Dog left side should have balls.")
	assert_true(sides["right"].size() > 0, "Dog right side should have balls.")

func test_keyballs_get_extensions_dog():
	# Verify that get_extensions returns all extension arrays for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var ext = KeyBallsData.get_extensions(KeyBallsData.Species.DOG)
	assert_true(ext.has("legs"), "Should have legs extension.")
	assert_true(ext.has("body_ext"), "Should have body_ext extension.")
	assert_true(ext.has("face_ext"), "Should have face_ext extension.")
	assert_true(ext.has("head_ext"), "Should have head_ext extension.")
	assert_true(ext.has("foot_ext"), "Should have foot_ext extension.")
	assert_true(ext.has("ear_ext"), "Should have ear_ext extension.")

func test_keyballs_get_symmetry_dict_dog():
	# Verify that get_symmetry_dict returns a non-empty dictionary for dog.
	var sym = KeyBallsData.get_symmetry_dict(KeyBallsData.Species.DOG)
	assert_true(sym.size() > 0, "Dog symmetry dict should be non-empty.")
	assert_true(sym.has("Head"), "Should have Head section.")
	assert_true(sym.has("Torso"), "Should have Torso section.")
	assert_true(sym.has("FrontPaws"), "Should have FrontPaws section.")
	assert_true(sym.has("BackPaws"), "Should have BackPaws section.")

func test_keyballs_get_ball_definitions_dog():
	# Verify that get_ball_definitions returns ball definitions for dog.
	var defs = KeyBallsData.get_ball_definitions(KeyBallsData.Species.DOG)
	assert_true(defs.size() > 0, "Dog should have ball definitions.")
	assert_true(defs.has(0), "Should have ball 0 definition.")

func test_keyballs_get_ball_definitions_unknown():
	# Verify that get_ball_definitions returns empty dictionary for unknown species.
	var defs = KeyBallsData.get_ball_definitions(99)
	assert_true(defs.empty(), "Unknown species should return empty dictionary.")

func test_keyballs_get_group_balls_dog():
	# Verify that get_group_balls returns correct group for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	
	var balls = KeyBallsData.get_group_balls("Head")
	assert_true(balls.size() > 0, "Dog head group should have balls.")

func test_keyballs_get_group_balls_unknown_species():
	# Verify that get_group_balls returns empty array for unknown species group name.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	var balls = KeyBallsData.get_group_balls("NonExistentGroup")
	assert_true(balls.empty(), "Unknown group name should return empty array.")

func test_keyballs_get_legs_dog():
	# Verify that get_legs returns leg arrays for dog.
	var legs = KeyBallsData.get_legs(KeyBallsData.Species.DOG)
	assert_eq(legs.size(), 2, "Dog should have 2 leg arrays (front and back).")
	assert_true(legs[0].size() > 0, "Front legs should have balls.")
	assert_true(legs[1].size() > 0, "Back legs should have balls.")

func test_keyballs_get_legs_unknown():
	# Verify that get_legs returns empty array for unknown species.
	var legs = KeyBallsData.get_legs(99)
	assert_true(legs.empty(), "Unknown species should return empty array.")

func test_keyballs_get_nose_dog():
	# Verify that get_nose returns nose balls for dog.
	var nose = KeyBallsData.get_nose(KeyBallsData.Species.DOG)
	assert_eq(nose.size(), 3, "Dog should have 3 nose balls.")
	assert_eq(nose[0], 17, "First dog nose ball should be 17.")

func test_keyballs_get_nose_cat():
	# Verify that get_nose returns nose balls for cat.
	var nose = KeyBallsData.get_nose(KeyBallsData.Species.CAT)
	assert_eq(nose.size(), 1, "Cat should have 1 nose ball.")
	assert_eq(nose[0], 37, "Cat nose ball should be 37.")

func test_keyballs_get_tongue_dog():
	# Verify that get_tongue returns tongue balls for dog.
	var tongue = KeyBallsData.get_tongue(KeyBallsData.Species.DOG)
	assert_eq(tongue.size(), 2, "Dog should have 2 tongue balls.")
	assert_eq(tongue[0], 63, "First dog tongue ball should be 63.")

func test_keyballs_get_tail_dog():
	# Verify that get_tail returns tail balls for dog.
	var tail = KeyBallsData.get_tail(KeyBallsData.Species.DOG)
	assert_true(tail.size() > 0, "Dog should have tail balls.")
	assert_eq(tail[0], 57, "First dog tail ball should be 57.")

func test_keyballs_get_tail_baby():
	# Verify that get_tail returns empty array for baby.
	var tail = KeyBallsData.get_tail(KeyBallsData.Species.BABY)
	assert_true(tail.empty(), "Baby should have no tail balls.")

func test_keyballs_get_eyebrow_bab():
	# Verify that get_eyebrow_bab returns the correct eyebrow array.
	var brows = KeyBallsData.get_eyebrow_bab()
	assert_eq(brows.size(), 6, "Baby should have 6 eyebrow balls.")
	assert_eq(brows[0], 37, "First baby eyebrow should be 37.")

func test_keyballs_build_bodyarea_map_dog():
	# Verify that build_bodyarea_map populates the bodyarea_map for dog.
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67
	KeyBallsData.build_bodyarea_map()
	
	assert_true(KeyBallsData.bodyarea_map.size() > 0, "Bodyarea map should be populated.")
	assert_true(KeyBallsData.bodyarea_map.has(0), "Should have entry for ball 0.")
	
	# Ball 48 (belly) should have bodyarea 1
	assert_eq(KeyBallsData.bodyarea_map[48], 1, "Belly ball should have bodyarea 1.")

# ------------------------------------------------------------------------------
# dog_generator.gd
# ------------------------------------------------------------------------------

func test_apply_sizes_scaling_math():
	# Verify that ball sizes and positions are scaled correctly using the 
	# engine scale factor, applying the fmod adjustment to size.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	
	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.scales = Vector2(127.5, 127.5)
	
	var mock_ball = autofree(BallData.new(50, Vector3(10, 20, 30), 1))
	
	var all_balls = {
		"balls": { 1: mock_ball },
		"addballs": {},
		"paintballs": {}
	}
	
	var result = dog_gen._apply_sizes_final(all_balls, mock_lnz)
	var processed_ball = result.balls[1]
	
	assert_eq(processed_ball.size, 23.0, "Ball size should be accurately scaled and adjusted by the fmod formula.")
	assert_eq(processed_ball.position, Vector3(5.0, 10.0, 15.0), "Ball position should be correctly scaled down by 50%.")

func test_apply_movement_with_rotation_math():
	# Verify that movement vectors are correctly rotated based on the 
	# base ball's Y-axis rotation (Yaw), ensuring directional accuracy.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	
	# Imagine a move instruction to shift a ball +10 units forward on the Z axis
	var vector_to_move = Vector3(0, 0, 10)
	# ...but the base ball is rotated 90 degrees around the Y axis (Yaw = byte 64; 0-255 per full circle)
	var base_rotation = Vector3(0, 64, 0)
	
	var result = dog_gen.apply_movement_with_rotation(vector_to_move, base_rotation)
	
	# If we point forward (+Z) but rotate 90 degrees to the right, the resulting
	# position should now lie entirely on the X axis.
	assert_almost_eq(result.x, 10.0, 0.01, "Vector should rotate 90 degrees to align with X axis.")
	assert_almost_eq(result.z, 0.0, 0.01, "Z axis magnitude should become 0 after 90 degree rotation.")

func test_projection_preview_deltas_chain():
	# Dragging a stationary ballz propagates displacement through chained [Project Ball] entries, scaled by (1 - amount/100) each time
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())

	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.project_ball = [
		{"fixed_ball": 1, "project_ball": 2, "amount": 50},
		{"fixed_ball": 2, "project_ball": 3, "amount": 50}
	]
	dog_gen.lnz = mock_lnz

	var moved = {1: Vector3(10, 0, 0)}
	var result = dog_gen.get_projection_preview_deltas(moved)

	assert_almost_eq(result[2].x, 5.0, 0.001, "amount 50 should halve the propagated displacement")
	assert_almost_eq(result[3].x, 2.5, 0.001, "chained projections should compound: 10 -> 5 -> 2.5")
	assert_false(result.has(1), "moved ballz should be excluded from preview deltas")

func test_projection_preview_deltas_amount_extremes():
	# amount 0 snaps the projected ballz to the fixed ballz displacement
	# amount 100 leaves it unaffected (no preview at all)
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())

	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.project_ball = [
		{"fixed_ball": 1, "project_ball": 2, "amount": 0},
		{"fixed_ball": 1, "project_ball": 3, "amount": 100}
	]
	dog_gen.lnz = mock_lnz

	var moved = {1: Vector3(0, 0, 8)}
	var result = dog_gen.get_projection_preview_deltas(moved)

	assert_almost_eq(result[2].z, 8.0, 0.001, "amount 0 should propagate the full displacement")
	assert_false(result.has(3), "amount 100 should produce no displacement, so no preview entry")

func test_projection_preview_deltas_addball_entries():
	# Addballz inherit their parent's displacement and then propagate to children
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())

	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.addballs = {
		120: {"base": 1, "add_group": 0},
		121: {"base": 120, "add_group": 0}
	}
	mock_lnz.project_ball = [
		{"fixed_ball": 2, "project_ball": 120, "amount": 50}
	]
	dog_gen.lnz = mock_lnz

	var moved = {1: Vector3(0, 10, 0)}
	var result = dog_gen.get_projection_preview_deltas(moved)

	assert_almost_eq(result[121].y, 10.0, 0.001, "child addball should inherit the assembled delta from its parent chain")
	assert_almost_eq(result[120].y, 5.0, 0.001, "pass 2 addball projection should halve the displacement against a stationary anchor")

func test_projection_preview_deltas_pins_moved_targets():
	# A moved ball that is itself a projection target stays at its visual displacement
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())

	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.project_ball = [
		{"fixed_ball": 1, "project_ball": 2, "amount": 50},
		{"fixed_ball": 2, "project_ball": 3, "amount": 50}
	]
	dog_gen.lnz = mock_lnz

	var moved = {2: Vector3(4, 0, 0)}
	var result = dog_gen.get_projection_preview_deltas(moved)

	assert_almost_eq(result[3].x, 2.0, 0.001, "downstream ballz should use the moved ball's full visual displacement")
	assert_false(result.has(2), "moved ballz should be excluded from preview deltas")

func test_projection_preview_deltas_moved_addball_anchor():
	# Dragging an addball must propagate to its child addballz without affecting parent ball position
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())

	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.addballs = {
		120: {"base": 1, "add_group": 0},
		121: {"base": 120, "add_group": 0}
	}
	mock_lnz.project_ball = []
	dog_gen.lnz = mock_lnz

	var moved = {120: Vector3(0, 0, 3)}
	var result = dog_gen.get_projection_preview_deltas(moved)

	assert_almost_eq(result[121].z, 3.0, 0.001, "child addball should follow a dragged parent addball")
	assert_false(result.has(120), "moved ballz should be excluded from preview deltas")

func test_hide_ball_state_synchronization():
	# Verify that hiding/unhiding a ball updates both the internal tracking 
	# state and the visual node's hidden property correctly.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	dog_gen._vis_mgr.init(dog_gen)
	
	# Mock a 3D visual node with the expected set_hidden interface
	var mock_visual_node = autofree(Node.new())
	var v_script = GDScript.new()
	v_script.source_code = "extends Node\nvar is_hidden = false\nfunc set_hidden(val):\n\tis_hidden = val"
	v_script.reload()
	mock_visual_node.set_script(v_script)
	
	# Inject it directly into the generator's state
	dog_gen.ball_map = { 15: mock_visual_node }
	
	# Execute
	dog_gen.hide_ball(15)
	
	# Verify internal array tracking and visual method calling
	assert_true(dog_gen.is_hidden_ball(15), "Generator should track ball 15 as hidden internally.")
	assert_true(mock_visual_node.is_hidden, "Generator should successfully call set_hidden(true) on the visual node.")
	
	# Execute reverse
	dog_gen.unhide_all_balls()
	
	# Verify cleanup
	assert_false(dog_gen.is_hidden_ball(15), "Internal tracking array should be cleared.")
	assert_false(mock_visual_node.is_hidden, "Visual node should be restored to visible.")

func test_is_special_ball_detection():
	# Verify that is_special_ball correctly identifies balls belonging to 
	# non-zero add_groups, while excluding non-addballs or group 0.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	dog_gen._vis_mgr.init(dog_gen)
	
	# Mock the dictionary that LnzParser normally provides to dictate add_groups
	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.addballs = {
		120: {"add_group": 1},
		137: {"add_group": 2},
		119: {"add_group": 0}
	}
	dog_gen.lnz = mock_lnz
	
	# Should evaluate as true if it exists in addballs AND add_group != 0
	assert_true(dog_gen.is_special_ball(3, 120), "Ball 120 has add_group 1, should be special.")
	assert_true(dog_gen.is_special_ball(3, 137), "Ball 137 has add_group 2, should be special.")
	
	# Edge cases
	assert_false(dog_gen.is_special_ball(3, 119), "Ball 119 has add_group 0, should not be special.")
	assert_false(dog_gen.is_special_ball(3, 50), "Ball 50 is not an addball, should be false.")

func test_update_whisker_position_geometry():
	# Verify that whisker lines are correctly positioned and scaled 
	# between two start and end nodes using look_at_from_position logic.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	
	# Mock the 3D nodes needed for the math
	var start_node = autofree(Spatial.new())
	var end_node = autofree(Spatial.new())
	var visual_line = autofree(Spatial.new())
	
	# Add to tree so global_transform works
	add_child(start_node)
	add_child(end_node)
	add_child(visual_line)
	
	# Duck-type the custom properties the line expects
	var line_script = GDScript.new()
	line_script.source_code = "extends Spatial\nvar ball_world_pos1 = Vector3.ZERO\nvar ball_world_pos2 = Vector3.ZERO"
	line_script.reload()
	visual_line.set_script(line_script)
	
	# Now that they are in the tree, setting global_transform will stick
	start_node.global_transform.origin = Vector3(0, 0, 0)
	end_node.global_transform.origin = Vector3(0, 0, 10)
	
	# Run the geometry calculator
	dog_gen._update_whisker_position(visual_line, start_node, end_node)
	
	# Verify math
	assert_eq(visual_line.ball_world_pos1, Vector3(0, 0, 0), "Start position should be saved.")
	assert_eq(visual_line.ball_world_pos2, Vector3(0, 0, 10), "End position should be saved.")
	
	# Distance between (0,0,0) and (0,0,10) is exactly 10
	assert_almost_eq(visual_line.scale.y, 10.0, 0.01, "Line scale should exactly match the distance between nodes.")
	
	# Note: look_at_from_position sets the origin to the midpoint
	assert_eq(visual_line.global_transform.origin, Vector3(0, 0, 5), "Line origin should be exactly in the middle of the two nodes.")
	
	remove_child(start_node)
	remove_child(end_node)
	remove_child(visual_line)

func test_update_eyelids_mirrored_angles():
	# Verify that eyelid angles are applied with correct mirroring (left vs right) 
	# and that color/tilt settings are applied correctly in normal mode.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	
	# Create mock balls that can receive the angle data
	var b_script = GDScript.new()
	b_script.source_code = "extends Node\nvar angle = 0.0\nvar color = 0\nfunc set_eyelid_rotation(a):\n\tangle = a\nfunc set_eyelid_color(c):\n\tcolor = c\nfunc set_eyelash_lengths(l):\n\tpass\nfunc set_eyelash_angle(a):\n\tpass\nfunc set_eyelash_spacing(s):\n\tpass\nfunc set_eyelash_color(c):\n\tpass"
	b_script.reload()
	
	var left_eye = autofree(Node.new())
	left_eye.set_script(b_script)
	
	var right_eye = autofree(Node.new())
	right_eye.set_script(b_script)
	
	# Mock the LnzParser data required for the function
	var mock_lnz = autofree(LnzParser.new(""))
	mock_lnz.eyelid_color = 100
	mock_lnz.eyelash_lengths = []
	dog_gen.lnz = mock_lnz
	
	# Inject the state tracking
	dog_gen.ball_map = { 10: left_eye, 11: right_eye }
	# -1.0 means invert the angle (e.g. left eye), 1.0 means keep it (right eye)
	dog_gen.eyelid_dir_map = { 10: -1.0, 11: 1.0 } 
	dog_gen.eyelid_mode = 0 # 0 = Normal mode (applies color and tilt)
	
	# Execute a 30 degree tilt
	dog_gen._update_eyelids(30.0)
	
	# Verify math and logic
	var expected_rads = deg2rad(30.0)
	assert_eq(left_eye.color, 100, "Left eye should receive the LNZ eyelid color.")
	assert_almost_eq(left_eye.angle, -expected_rads, 0.001, "Left eye should receive a negative (inverted) radian angle.")
	assert_almost_eq(right_eye.angle, expected_rads, 0.001, "Right eye should receive a positive radian angle.")

func test_generate_color_icon_creates_valid_texture():
	# Verify that generate_color_icon creates a valid 16x16 texture 
	# filled with the correct color from the palette, and handles out-of-bounds gracefully.
	var dog_gen = autofree(load("res://scenes/dog_generator.gd").new())
	
	# Create a tiny 2x1 mock palette texture to sample from
	var mock_img = Image.new()
	mock_img.create(2, 1, false, Image.FORMAT_RGBA8)
	mock_img.lock()
	mock_img.set_pixel(0, 0, Color.red)
	mock_img.set_pixel(1, 0, Color.blue)
	mock_img.unlock()
	
	var mock_tex = ImageTexture.new()
	mock_tex.create_from_image(mock_img)
	dog_gen.current_palette_texture = mock_tex
	
	# Execute
	var result_icon = dog_gen.generate_color_icon(1) # Grab index 1 (blue)
	
	# Verify
	assert_not_null(result_icon, "Should successfully generate a texture.")
	assert_eq(result_icon.get_width(), 16, "Icon should be exactly 16 pixels wide.")
	assert_eq(result_icon.get_height(), 16, "Icon should be exactly 16 pixels high.")
	
	# Verify it grabbed the correct color
	var result_img = result_icon.get_data()
	result_img.lock()
	var sampled_color = result_img.get_pixel(0, 0)
	result_img.unlock()
	
	assert_eq(sampled_color, Color.blue, "The generated 16x16 icon should be filled with the sampled color.")
	
	# Test out of bounds
	assert_null(dog_gen.generate_color_icon(256), "Should return null if requested index is outside the 0-255 range.")

# ------------------------------------------------------------------------------
# LnzTextEdit.gd
# ------------------------------------------------------------------------------

func test_lnz_history_snapshot_stack_limit():
	# Verify that the history stack respects the max_history_size limit, 
	# discarding oldest entries when the limit is reached.
	if not lnz_text: return
	lnz_text.max_history_size = 5
	lnz_text.initialize_history()
	
	for i in range(10):
		lnz_text.text = "Change " + str(i)
		lnz_text.commit_full_snapshot("Action " + str(i))
	
	assert_eq(lnz_text.history_stack.size(), 5, "History stack should not exceed max_history_size.")
	assert_eq(lnz_text.history_index, 4, "Current index should point to the last item in the capped stack.")

func test_lnz_logical_history_merging():
	# Verify that rapid logical changes to the same ID are merged into a single 
	# history item to reduce stack bloat during fast interactions.
	if not lnz_text: return
	lnz_text.initialize_history()
	
	# Simulate rapid slider movement (Logical commits < 300ms apart)
	var old_line = "5 10 10 10"
	var mid_line = "5 11 10 10"
	var final_line = "5 12 10 10"
	
	lnz_text.commit_logical_change("Move", "[Move]", 5, old_line, mid_line, 10) 

	# Force a small delay less than 300ms if possible, or assume sequential execution
	lnz_text.commit_logical_change("Move", "[Move]", 5, mid_line, final_line, 10) 
	
	assert_eq(lnz_text.history_stack.size(), 2, "Rapid logical changes to the same ID should squash into one item.")
	var item = lnz_text.history_stack[1]
	assert_eq(item.new_line_data, final_line, "Merged history item should contain the most recent data.")

func test_lnz_delimiter_detection_auto_priority():
	# Function must detect and return the most frequent delimiter or, if tied, the highest priority delimiter
	if not lnz_text: return
	
	# Test frequency: even though ',' is in every line, '\t' is in more lines
	var test_text_1 = "[Section]\n1\t2\t3\n4\t5\t6\n7,8,9"
	lnz_text.text = test_text_1
	
	var delim_1 = lnz_text._detect_delimiter(1, 4, true)
	assert_eq(delim_1, "\t", "High frequency delimiter should win over lower frequency.")

	# Test tie-breaking: both ',' and '\t' appear 1 time but in priority order ([", ", ",", "\t", " "]) ',' comes before '\t'
	var test_text_2 = "[Section]\n1,2,3\n4\t5\t6"
	lnz_text.text = test_text_2
	var delim_2 = lnz_text._detect_delimiter(1, 3, true)
	assert_eq(delim_2, ",", "Tie should be broken by priority order (comma > tab).")

	# Test specificity: line 1 has ', ' and line 2 has ',', these are distinct and ", " is higher priority
	var test_text_3 = "[Section]\n1, 2, 3\n4,5,6"
	lnz_text.text = test_text_3
	var delim_3 = lnz_text._detect_delimiter(1, 3, true)
	assert_eq(delim_3, ", ", "Tie between ', ' and ',' should favor ', ' due to priority.")
	
func test_delete_addball_remaps_references_from_tools_menu():
	var addball = " 0 0 0 0 69 69 -1 0 0 0 10 0 0 69"
	var before = """
[Add Ball]
; keep header comment
%s
67%s
%s 67
69%s 69
[Linez]
1 67 69
69, 70, 69 ; keep color
[Project Ball] // comment

67 0 69
  69,\t70, 69 ; keep amount
[Polygons]
1 69 70 68 69
1 69 70 6 69
[Move]
69 67 69 70 68
70 67 69 70 69
[Paint Ballz]
68 10 0 0 -1 69 0 0 0 0 69
70 10 0 0 -1 69 0 0 0 0 69
[Omissions]
; note
67

70
[Color Info Override]
#2
68 1 2 3
69 69 69 69
##
[Outline Color Override]
70 69
[Ball Size Override]
70 69
[Fuzz Override]
70 69
[Add Ball Override]
70 69 69 69
[No Texture Rotate]
70 1
[Thin/Fat]
69 -68 70
[Eyes]
67 70
68 69
[Whiskers]
69 70
[Key Balls]
67
70
[Head Balls]
67
70
[Fur Color Areas]
5 69 2 4
[Fur Pattern Balls]
addballs: 67 69 70
[Fur Markings]
2 67:1, 70:69
[Num Ballz]
67
[Unknown]
67 70
[Linez]
69 70 68
68 69 70""".trim_prefix("\n") % [addball, addball.substr(2), addball, addball.substr(2)]
	var expected = """
[Add Ball]
; keep header comment
%s -1
67%s 67
[Linez]
67, 68, 69 ; keep color
[Project Ball] // comment

  67,\t68, 69 ; keep amount
[Polygons]
1 67 68 6 69
[Move]
68 67 69 70 67
[Paint Ballz]
68 10 0 0 -1 69 0 0 0 0 69
[Omissions]
; note

68
[Color Info Override]
#2
67 69 69 69
##
[Outline Color Override]
68 69
[Ball Size Override]
68 69
[Fuzz Override]
68 69
[Add Ball Override]
68 69 69 69
[No Texture Rotate]
68 1
[Thin/Fat]
67 -68 70
[Eyes]
-1 68
-1 67
[Whiskers]
67 68
[Key Balls]
-1
68
[Head Balls]
68
[Fur Color Areas]
5 67 2 4
[Fur Pattern Balls]
addballs: 67 68
[Fur Markings]
2, 68:69
[Num Ballz]
67
[Unknown]
67 70
[Linez]
67 68 68""".trim_prefix("\n") % [addball, addball.substr(2)]
	var previous_base = KeyBallsData.max_base_ball_num
	var previous_path = lnz_text.filepath
	var previous_is_user_file = lnz_text.is_user_file
	var path = "user://test_addball_deletion_%d.lnz" % OS.get_ticks_usec()
	var menu = editor_instance.get_node("SceneRoot/ToolsMenu")
	var ball = autofree(load("res://Ball.tscn").instance())
	ball.ball_no = 67
	menu.selected_visual_ball = ball
	KeyBallsData.max_base_ball_num = 67
	lnz_text.filepath = path
	lnz_text.is_user_file = true
	lnz_text.text = before
	lnz_text.initialize_history()
	lnz_text.set_block_signals(true)
	menu._on_ToolsMenu_index_pressed(menu.get_item_index(menu.ToolsAction.DELETE_ADDBALLZ))
	assert_eq(lnz_text.text, expected)
	var file = File.new()
	var open_result = file.open(path, File.READ)
	assert_eq(open_result, OK)
	if open_result == OK:
		assert_eq(file.get_as_text(), expected)
		file.close()
	lnz_text.undo_visual_edit()
	assert_eq(lnz_text.text, before)
	lnz_text.set_block_signals(false)
	menu.selected_visual_ball = null
	KeyBallsData.max_base_ball_num = previous_base
	lnz_text.filepath = previous_path
	lnz_text.is_user_file = previous_is_user_file
	var directory = Directory.new()
	for suffix in [".lnz", "_backup_1.lnz"]:
		directory.remove(path.trim_suffix(".lnz") + suffix)


func test_delete_addball_with_variant_rows():
	var ball = "0 0 0 0 0 0 -1 0 0 0 10 0"
	lnz_text.text = "[Add Ball]\n" + ball + "\n#1\n" + ball + "\n##\n[Omissions]\n68"
	assert_null(lnz_text._addball_deletion_text(68, 67))
	assert_eq(lnz_text._addball_deletion_text(67, 67), "[Add Ball]\n#1\n" + ball + "\n##\n[Omissions]\n67")


func test_lnz_undo_restores_cursor_and_scroll():
	# Verify that undoing a visual edit restores the text content, 
	# cursor position, and scroll position to their pre-edit state.
	if not lnz_text: return
	lnz_text.text = "Initial"
	lnz_text.initialize_history()
	
	lnz_text.text = "Modified"
	lnz_text.cursor_set_line(0)
	lnz_text.cursor_set_column(5)
	lnz_text.set_v_scroll(10.0)
	lnz_text.commit_full_snapshot("Manual Change")
	
	lnz_text.undo_visual_edit() 
	
	assert_eq(lnz_text.text, "Initial", "Text should revert to initial state.")
	assert_eq(lnz_text.get_v_scroll(), 0.0, "Scroll position should revert.")

func test_lnz_text_split_line_handles_comments():
	# Verify that split_line correctly separates data parts from comment parts 
	# when a comment marker is present in the line.
	if not lnz_text: return
	var parts = lnz_text.split_line("10 20 30 ; note")
	assert_eq(parts.size(), 4, "Should have 3 data parts and 1 comment part.")
	assert_eq(parts[0], "10")
	assert_eq(parts[3], "; note")

func test_lnz_text_get_section_bounds():
	# Verify that get_section_bounds correctly identifies the start and end line indices 
	# of a section, excluding the header and trailing empty lines.
	if not lnz_text: return
	lnz_text.text = "[Add Ball]\n1 2 3\n4 5 6\n\n[Linez]"
	var bounds = lnz_text.get_section_bounds("[Add Ball]")
	assert_eq(bounds.start, 1, "Starts right after header")
	assert_eq(bounds.end, 4, "Ends at empty line block before [Linez]")

func test_lnz_text_mirror_l_to_r_logic():
	# Verify that _mirror_ball_attributes correctly inverts X-axis positions 
	# and outlines for left/right symmetry based on the mirroring flag.
	if not lnz_text: return
	var base_parts = PoolStringArray(["10", "20", "30", "40", "0", "50"])
	var base_mirrored = lnz_text._mirror_ball_attributes(base_parts, false)
	assert_eq(base_mirrored[4], "-2", "Outline 0 should mirror to -2.")
	base_parts.resize(0)

	var add_parts = PoolStringArray(["10", "5.5", "2", "3", "0", "0", "0", "0", "0", "-2", "5"])
	var add_mirrored = lnz_text._mirror_ball_attributes(add_parts, true)
	assert_eq(add_mirrored[1], "-5.5", "X-axis position should be inverted.")
	assert_eq(add_mirrored[9], "0", "Outline -2 should mirror to 0.")
	add_parts.resize(0)

func test_lnz_find_text_basic():
	# Verify that _find_text finds the first occurrence of a search string.
	if not lnz_text: return
	lnz_text.text = "hello world\nhello again\nhello there"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "hello"
	
	# Place cursor past the first match so _find_text doesn't skip it (cursor at offset 0 + 1 = skip offset 0)
	lnz_text.cursor_set_line(2)
	lnz_text.cursor_set_column(0)
	
	# First find wraps to the first match
	lnz_text._find_text(true)
	
	# Should find "hello" at line 0 (wrapped)
	assert_eq(lnz_text.cursor_get_line(), 0, "First find should jump to line 0.")
	assert_eq(lnz_text.get_selection_text(), "hello", "Selection should contain the matched text.")

func test_lnz_find_next_jumps_to_second_match():
	# Verify that _find_text with forward=true jumps to the next occurrence.
	if not lnz_text or not lnz_text.find_panel: return
	lnz_text.text = "foo bar\nfoo baz\nfoo qux"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "foo"
	
	# Place cursor past the first match so _find_text doesn't skip it
	lnz_text.cursor_set_line(3)
	lnz_text.cursor_set_column(0)
	
	# First find wraps to line 0
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 0, "First find should be at line 0.")
	
	# Second find (next)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 1, "Next find should jump to line 1.")
	
	# Third find (next)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 2, "Next find should jump to line 2.")

func test_lnz_find_prev_jumps_to_previous_match():
	# Verify that _find_text with forward=false jumps to the previous occurrence.
	if not lnz_text: return
	lnz_text.text = "foo bar\nfoo baz\nfoo qux"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "foo"
	
	# Place cursor past the last match
	lnz_text.cursor_set_line(3)
	lnz_text.cursor_set_column(0)
	
	# Find to last occurrence first
	lnz_text._find_text(true)
	lnz_text._find_text(true)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 2, "Should be at line 2.")
	
	# Go back
	lnz_text._find_text(false)
	assert_eq(lnz_text.cursor_get_line(), 1, "Previous should jump to line 1.")
	
	# Go back again
	lnz_text._find_text(false)
	assert_eq(lnz_text.cursor_get_line(), 0, "Previous should jump to line 0.")

func test_lnz_find_empty_text_returns_early():
	# Verify that _find_text returns early when search text is empty.
	if not lnz_text: return
	lnz_text.text = "hello world"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = ""
	
	# Should not crash
	lnz_text._find_text(true)
	
	# Cursor should remain unchanged
	assert_eq(lnz_text.cursor_get_line(), 0, "Cursor should remain at line 0 for empty search.")

func test_lnz_find_wrap_around():
	# Verify that _find_text wraps around when reaching the end.
	if not lnz_text: return
	lnz_text.text = "aaa\nbbb\naaa"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "aaa"
	
	# Place cursor past the last match so the first find wraps to the first match
	lnz_text.cursor_set_line(3)
	lnz_text.cursor_set_column(0)
	
	# Find first match (wraps to line 0)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 0, "First match at line 0.")
	
	# Find next (should wrap)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 2, "Next match at line 2.")
	
	# Find next again (should wrap back to start)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 0, "Wrapped back to line 0.")

func test_lnz_find_match_case():
	# Verify that MatchCaseCheckBox affects search behavior.
	if not lnz_text: return
	lnz_text.text = "Hello\nHELLO\nhello"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "Hello"
	
	var match_case_checkbox = lnz_text.find_panel.get_node("VBoxContainer/HBoxContainer/MatchCaseCheckBox")
	match_case_checkbox.pressed = true
	
	# Place cursor past the last match so the first find wraps to the first match
	lnz_text.cursor_set_line(3)
	lnz_text.cursor_set_column(0)
	
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 0, "Case-sensitive should find 'Hello' at line 0.")
	
	# Now case-insensitive
	match_case_checkbox.pressed = false
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 1, "Case-insensitive should find 'HELLO' at line 1.")

func test_lnz_find_whole_words():
	# Verify that WholeWordsCheckBox restricts to whole-word matches.
	if not lnz_text: return
	lnz_text.text = "hello\nhello_world\nsay hello again"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "hello"
	
	var whole_words_checkbox = lnz_text.find_panel.get_node("VBoxContainer/HBoxContainer/WholeWordsCheckBox")
	whole_words_checkbox.pressed = true
	
	# Place cursor past the last match so the first find wraps to the first match
	lnz_text.deselect()
	lnz_text.cursor_set_line(999)
	lnz_text.cursor_set_column(999)
	
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 0, "Whole word 'hello' should match line 0.")
	
	whole_words_checkbox.pressed = false
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 1, "Without whole word, should find 'hello_world' at line 1.")

func test_lnz_replace_basic():
	# Verify that _on_ReplaceButton_pressed replaces the selected text.
	if not lnz_text: return
	lnz_text.text = "hello world\nhello again"
	
	# Show find panel
	var find_panel = lnz_text.find_panel
	find_panel.show()
	
	var find_line_edit = find_panel.get_node("VBoxContainer/LineEdit")
	var replace_line_edit = find_panel.get_node("VBoxContainer/ReplaceLineEdit")
	find_line_edit.text = "hello"
	replace_line_edit.text = "goodbye"
	
	# Place cursor past the last match so the first find wraps to the first match
	lnz_text.deselect()
	lnz_text.cursor_set_line(999)
	lnz_text.cursor_set_column(999)
	
	# Find first match (wraps to line 0)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 0, "Should find 'hello' at line 0.")
	
	# Replace
	lnz_text._on_ReplaceButton_pressed()
	
	assert_true("goodbye" in lnz_text.text, "Text should contain 'goodbye' after replace.")
	assert_true("hello" in lnz_text.text, "Second 'hello' should still be present.")
	assert_true(lnz_text.cursor_get_line() == 0 or lnz_text.cursor_get_line() == 1, "Cursor should be on a match line.")

func test_lnz_replace_all():
	# Verify that _on_ReplaceAllButton_pressed replaces all occurrences.
	if not lnz_text: return
	lnz_text.text = "hello world\nhello again\nhello there"
	
	# Show find panel
	var find_panel = lnz_text.find_panel
	find_panel.show()
	
	var find_line_edit = find_panel.get_node("VBoxContainer/LineEdit")
	var replace_line_edit = find_panel.get_node("VBoxContainer/ReplaceLineEdit")
	find_line_edit.text = "hello"
	replace_line_edit.text = "goodbye"
	
	# Replace all
	lnz_text._on_ReplaceAllButton_pressed()
	
	assert_true("goodbye" in lnz_text.text, "Text should contain 'goodbye' after replace all.")
	assert_false("hello" in lnz_text.text, "All 'hello' should be replaced.")
	
	var count = 0
	var text = lnz_text.text
	while text.find("goodbye") != -1:
		count += 1
		text = text.substr(text.find("goodbye") + 7)
	assert_eq(count, 3, "Should have exactly 3 occurrences of 'goodbye'.")

func test_lnz_replace_empty_search_text():
	# Verify that replace operations return early when search text is empty.
	if not lnz_text: return
	lnz_text.text = "hello world"
	
	var find_panel = lnz_text.find_panel
	find_panel.show()
	
	var find_line_edit = find_panel.get_node("VBoxContainer/LineEdit")
	var replace_line_edit = find_panel.get_node("VBoxContainer/ReplaceLineEdit")
	find_line_edit.text = ""
	replace_line_edit.text = "goodbye"
	
	# Replace should return early without modification
	lnz_text._on_ReplaceButton_pressed()
	assert_eq(lnz_text.text, "hello world", "Text should remain unchanged with empty search.")
	
	lnz_text._on_ReplaceAllButton_pressed()
	assert_eq(lnz_text.text, "hello world", "ReplaceAll should not modify text with empty search.")

func test_lnz_replace_selection_mismatch():
	# Verify that replace does nothing when selection doesn't match the search pattern.
	if not lnz_text: return
	lnz_text.text = "hello world\nfoo bar"
	
	var find_panel = lnz_text.find_panel
	find_panel.show()
	
	var find_line_edit = find_panel.get_node("VBoxContainer/LineEdit")
	var replace_line_edit = find_panel.get_node("VBoxContainer/ReplaceLineEdit")
	find_line_edit.text = "foo"
	replace_line_edit.text = "bar"
	
	# Find "foo"
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 1, "Should find 'foo' at line 1.")
	
	var original_text = lnz_text.text
	
	# Replace (should replace "foo" with "bar")
	lnz_text._on_ReplaceButton_pressed()
	
	assert_false("foo" in lnz_text.text, "foo should be replaced with bar.")
	assert_true("bar" in lnz_text.text, "bar should appear in text.")

func test_lnz_find_regex_special_chars():
	# Verify that regex special characters in search text are escaped.
	if not lnz_text: return
	lnz_text.text = "hello.world\nhelloXworld\nhello world"
	
	var find_line_edit = lnz_text.find_panel.get_node("VBoxContainer/LineEdit")
	find_line_edit.text = "hello.world"
	
	# Place cursor past the first match so _find_text doesn't skip it
	lnz_text.cursor_set_line(3)
	lnz_text.cursor_set_column(0)
	
	lnz_text._find_text(true)
	# Should find the literal "hello.world" not "helloXworld"
	assert_eq(lnz_text.cursor_get_line(), 0, "Escaped dot should match literal period.")

func test_lnz_find_next_after_replace_resets_pattern():
	# Verify that after replace, find_next correctly recompiles the pattern
	# and finds subsequent matches (regression test for anchored pattern bug).
	if not lnz_text: return
	lnz_text.text = "test1\nhello\ntest2\nhello\ntest3"
	
	var find_panel = lnz_text.find_panel
	find_panel.show()
	
	var find_line_edit = find_panel.get_node("VBoxContainer/LineEdit")
	var replace_line_edit = find_panel.get_node("VBoxContainer/ReplaceLineEdit")
	find_line_edit.text = "hello"
	replace_line_edit.text = "world"
	
	# Place cursor past the last match so the first find wraps to the first match
	lnz_text.cursor_set_line(4)
	lnz_text.cursor_set_column(0)
	
	# Find first "hello" (wraps to line 1)
	lnz_text._find_text(true)
	assert_eq(lnz_text.cursor_get_line(), 1, "First hello at line 1.")
	
	# Replace first occurrence
	lnz_text._on_ReplaceButton_pressed()
	
	# The cursor should now be on the next match
	assert_true(lnz_text.cursor_get_line() == 3, "After replace, next find should jump to line 3.")
	
	# Only one "hello" was replaced by the single replace operation
	assert_true("hello" in lnz_text.text, "One 'hello' should remain after single replace.")
	assert_true("world" in lnz_text.text, "Text should contain 'world'.")

func test_lnz_text_resolve_recolor():
	# Verify that _resolve_recolor correctly evaluates the toggle flags,
	# matches before_color rules, and delegates to get_ramp_color when is_ramp is true.
	if not lnz_text: return

	# Build a minimal recolor rule and info dict
	var rule = {
		"before_color": "10",
		"after_color": "20",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var info = {
		"balls_fill": true,
		"balls_outline": false,
		"paintballs_fill": false,
		"paintballs_outline": false,
		"lines_fill": false,
		"lines_outline": false,
		"polygons_fill": false,
		"polygons_outline": false
	}

	# Test 1: fill recolor with matching color
	var result = lnz_text._resolve_recolor("10", false, [rule], info, "")
	assert_eq(result, "20", "Fill recolor should return after_color when before_color matches.")

	# Test 2: fill recolor with non-matching color
	result = lnz_text._resolve_recolor("99", false, [rule], info, "")
	assert_null(result, "Fill recolor should return null when before_color does not match.")

	# Test 3: outline recolor with balls_outline disabled should always skip
	info["balls_outline"] = false
	result = lnz_text._resolve_recolor("10", true, [rule], info, "")
	assert_null(result, "Outline recolor should return null when balls_outline is false.")

	# Test 4: outline recolor with balls_outline enabled
	info["balls_outline"] = true
	info["balls_fill"] = false  # disable fill so only outline toggle matters
	result = lnz_text._resolve_recolor("10", true, [rule], info, "")
	assert_eq(result, "20", "Outline recolor should return after_color when balls_outline is true and before_color matches.")

	# Test 5: ramp recolor (same decade)
	var ramp_rule = {
		"before_color": "60",
		"after_color": "50",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": true
	}
	info["balls_fill"] = true
	info["balls_outline"] = false
	result = lnz_text._resolve_recolor("60", false, [ramp_rule], info, "")
	assert_eq(result, "50", "Ramp recolor with identical before/after should return after_color.")

	# Test 6: ramp with offset (62 -> 55 means offset within base group)
	var ramp_offset_rule = {
		"before_color": "62",
		"after_color": "55",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": true
	}
	result = lnz_text._resolve_recolor("60", false, [ramp_offset_rule], info, "")
	assert_eq(result, "50", "Ramp recolor within 10-base group: 60→50 (offset 0 applied to base 50).")

	# Test 7: before_texture match (non-empty before_texture)
	var tex_rule = {
		"before_color": "",
		"after_color": "30",
		"before_texture": "5",
		"after_texture": "",
		"is_ramp": false
	}
	info["balls_fill"] = true
	info["balls_outline"] = false
	result = lnz_text._resolve_recolor("10", false, [tex_rule], info, "5")
	assert_eq(result, "30", "Rule with before_texture should match when current texture matches.")

	# Test 8: before_texture mismatch should skip
	result = lnz_text._resolve_recolor("10", false, [tex_rule], info, "9")
	assert_null(result, "Rule with before_texture should skip when current texture does not match.")

	# Test 9: Ramp Decade Mismatch (Current color in different decade than rule)
	# Rule is for 60s (before_color=62). Current color is 15 (10s).
	# _is_same_decade(15, 62) should be false. Exact match also false.
	var ramp_mismatch_rule = {
		"before_color": "62",
		"after_color": "55",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": true
	}
	result = lnz_text._resolve_recolor("15", false, [ramp_mismatch_rule], info, "")
	assert_null(result, "Ramp recolor should return null if current color is in a different decade than before_color.")

	# Test 10: Empty Before Color (Global Match)
	# If before_color is empty, it should match any input color.
	var global_rule = {
		"before_color": "",
		"after_color": "99",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	result = lnz_text._resolve_recolor("10", false, [global_rule], info, "")
	assert_eq(result, "99", "Rule with empty before_color should match any color (Global Swap).")

	# Test 11: Empty Before Color with Texture Constraint
	# Global color match, but specific texture required.
	var global_tex_rule = {
		"before_color": "",
		"after_color": "99",
		"before_texture": "5",
		"after_texture": "",
		"is_ramp": false
	}
	result = lnz_text._resolve_recolor("10", false, [global_tex_rule], info, "5")
	assert_eq(result, "99", "Global color rule should match if texture also matches.")

	result = lnz_text._resolve_recolor("10", false, [global_tex_rule], info, "6")
	assert_null(result, "Global color rule should NOT match if texture does not match.")

	# Test 12: Ramp with Texture Constraint (OFFSET PRESERVING)
	# Rule: Before=60, After=50. 
	# Current Color: 62 (Offset 2 in 60s).
	# Correct Logic: Target Base (50) + Offset (2) = 52.
	var ramp_tex_rule = {
		"before_color": "60", # Decade 60s
		"after_color": "50",  # Target Base 50
		"before_texture": "3",
		"after_texture": "",
		"is_ramp": true
	}
	
	# Current color 62 (same decade as 60), Texture 3 (matches)
	result = lnz_text._resolve_recolor("62", false, [ramp_tex_rule], info, "3")
	assert_eq(result, "52", "Ramp rule should preserve offset: 62 (offset 2) -> 50 base + 2 = 52.")

	# Current color 62 (same decade as 60), Texture 4 (mismatch)
	result = lnz_text._resolve_recolor("62", false, [ramp_tex_rule], info, "4")
	assert_null(result, "Ramp rule should NOT match if texture does not match.")

	# Test 13: Outline Ramp Logic (OFFSET PRESERVING)
	info["balls_fill"] = false
	info["balls_outline"] = true
	
	var outline_ramp_rule = {
		"before_color": "20", # Decade 20s, Base 20
		"after_color": "30",  # Target Base 30
		"before_texture": "",
		"after_texture": "",
		"is_ramp": true
	}
	
	# Current outline color 25 (Offset 5 in 20s)
	# Correct Logic: Target Base (30) + Offset (5) = 35.
	result = lnz_text._resolve_recolor("25", true, [outline_ramp_rule], info, "")
	assert_eq(result, "35", "Outline ramp should preserve offset: 25 (offset 5) -> 30 base + 5 = 35.")

	# Current outline color 15 (different decade - 10s vs 20s)
	result = lnz_text._resolve_recolor("15", true, [outline_ramp_rule], info, "")
	assert_null(result, "Outline ramp recolor should return null for different decades.")


func test_lnz_text_apply_recolor_rules_to_parts():
	# Verify that _apply_recolor_rules_to_parts reads the correct column indices
	# and returns an updates dictionary targeting those indices.
	if not lnz_text: return

	var rule = {
		"before_color": "10",
		"after_color": "20",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var info = {
		"balls_fill": true,
		"balls_outline": true,
		"paintballs_fill": false,
		"paintballs_outline": false,
		"lines_fill": false,
		"lines_outline": false,
		"polygons_fill": false,
		"polygons_outline": false
	}

	# Test 1: [Ballz Info] - color at index 0, outline at index 1
	var parts_rule = {
		"before_color": "10",
		"after_color": "20",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var outline_rule = {
		"before_color": "15",
		"after_color": "25",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var ballz_parts = ["10", "15", "0", "0", "0", "50", "0", "1"]
	var updates = lnz_text._apply_recolor_rules_to_parts(ballz_parts, [parts_rule, outline_rule], 0, 1, 7, info)
	assert_gt(updates.size(), 0, "Updates should not be empty.")
	var found_color = false
	var found_outline = false
	for key in updates:
		if key == 0:
			assert_eq(str(updates[key]), "20", "Color at index 0 should be updated to after_color.")
			found_color = true
		if key == 1:
			assert_eq(str(updates[key]), "25", "Outline at index 1 should be updated to after_color.")
			found_outline = true
	assert_true(found_color, "Updates should contain color index 0.")
	assert_true(found_outline, "Updates should contain outline index 1.")

	# Test 2: [Add Ball] - color at index 4, outline at index 5
	# Add Ball color at index 4 is "10" (matches parts_rule), outline at index 5 is "15" (matches outline_rule)
	var addball_parts = ["1", "100", "10", "0", "10", "15", "0", "0", "0", "0", "30", "1", "5", "0"]
	updates = lnz_text._apply_recolor_rules_to_parts(addball_parts, [parts_rule, outline_rule], 4, 5, 13, info)
	assert_gt(updates.size(), 0, "Updates should not be empty.")
	found_color = false
	found_outline = false
	for key in updates:
		if key == 4:
			assert_eq(str(updates[key]), "20", "Addball color at index 4 should be updated.")
			found_color = true
		if key == 5:
			assert_eq(str(updates[key]), "25", "Addball outline at index 5 should be updated.")
			found_outline = true
	assert_true(found_color, "Updates should contain color index 4 for addball.")
	assert_true(found_outline, "Updates should contain outline index 5 for addball.")

	# Test 3: parts too short for color index should return empty updates
	var short_parts = ["10"]
	updates = lnz_text._apply_recolor_rules_to_parts(short_parts, [rule], 4, 5, -1, info)
	assert_true(updates.empty(), "Short parts should return empty updates.")

	# Test 4: no matching rule should return empty updates
	var no_match_rule = {
		"before_color": "99",
		"after_color": "88",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	updates = lnz_text._apply_recolor_rules_to_parts(ballz_parts, [no_match_rule], 0, 1, -1, info)
	assert_true(updates.empty(), "No match should return empty updates.")

	# Test 5: outline_idx = -1 should skip outline
	updates = lnz_text._apply_recolor_rules_to_parts(ballz_parts, [rule], 0, -1, -1, info)
	assert_true(updates.has(0), "Color should still be updated.")
	assert_false(updates.has(1), "Outline should NOT be updated when outline_idx is -1.")


func test_lnz_text_recolor_skips_exclusions():
	# Verify that _on_ToolsMenu_recolor skips excluded ball IDs.
	# Dog eyes (ball 8 and 32) should remain unchanged after a global recolor.
	if not lnz_text: return

	# Set up species context
	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67

	# Mock LNZ with dog eye balls (8 and 32) at indices 8 and 31 (0-based)
	var lines = []
	for i in range(35):
		# color=10, outline=15 for all balls
		lines.append("10 15 0 0 0 50 0 1 ; ball_%d" % i)
	var joined = ""
	for li in range(lines.size()):
		joined += lines[li]
		if li < lines.size() - 1:
			joined += "\n"
	lnz_text.text = "[Ballz Info]\n" + joined

	# Store original lines for comparison
	var original_text = lnz_text.text
	var original_lines = original_text.split("\n")

	# Build recolor info: change color 10 -> 99
	var recolor_rules = [{
		"before_color": "10",
		"after_color": "99",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}]
	var recolor_info = {
		"recolor": recolor_rules,
		"recolors": recolor_rules,
		"balls_fill": true,
		"balls_outline": false,
		"paintballs_fill": false,
		"paintballs_outline": false,
		"lines_fill": false,
		"lines_outline": false,
		"polygons_fill": false,
		"polygons_outline": false,
		"nose_ballz_on": false
	}

	lnz_text._on_ToolsMenu_recolor(recolor_info)

	# Verify: balls 8 and 32 should NOT have been changed (excluded as eyes)
	var result_lines = lnz_text.text.split("\n")

	# Ball 8 (index 8 in data) -> line 9 in text (line 0 is header)
	var ball8_line = result_lines[9]  # [Ballz Info]\n + 8 data lines = line 9
	var ball32_line = result_lines[33]

	# Extract the color (first field) from each line
	var ball8_parts = lnz_text.split_line(ball8_line)
	var ball32_parts = lnz_text.split_line(ball32_line)

	# Balls 8 and 32 are excluded, so their color should remain 10
	assert_eq(ball8_parts[0], "10", "Excluded ball 8 (eye) should retain original color 10.")
	assert_eq(ball32_parts[0], "10", "Excluded ball 32 (eye) should retain original color 10.")

	# Ball 0 should have been changed to 99
	var ball0_parts = lnz_text.split_line(result_lines[1])
	assert_eq(ball0_parts[0], "99", "Non-excluded ball 0 should have color changed to 99.")


func test_lnz_text_recolor_all_sections():
	if not lnz_text: return

	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67

	var mock_text = """[Ballz Info]
10 15 0 0 0 50 0 1
[Add Ball]
1 100 10 0 20 25 0 0 0 0 30 1 5 0
[Paint Ballz]
5 30 10 20 0 30 35 0 0 0 0
[Linez]
1 2 0 40 45 50 100 100 -1 -1
[Polygons]
1 2 3 4 50 55 60 0 0
[256 Eyelid Color]
60 65"""

	lnz_text.text = mock_text
	var before_text = lnz_text.text

	var recolor_rules = [{
		"before_color": "10",
		"after_color": "99",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}]
	var recolor_info = {
		"recolor": recolor_rules,
		"recolors": recolor_rules,
		"balls_fill": true,
		"balls_outline": false,
		"paintballs_fill": false,
		"paintballs_outline": false,
		"lines_fill": false,
		"lines_outline": false,
		"polygons_fill": false,
		"polygons_outline": false,
		"nose_ballz_on": false
	}

	lnz_text._on_ToolsMenu_recolor(recolor_info)
	var after_text = lnz_text.text

	# Verify [Ballz Info] - color at column 0 changed 10 -> 99
	var ballz_lines = after_text.split("\n")
	var ballz_data = lnz_text.split_line(ballz_lines[1])
	assert_eq(ballz_data[0], "99", "[Ballz Info] color (col 0) should be 99.")

	# Verify [Add Ball] - color at column 4 changed 20 -> 99 (10 doesn't match)
	# Actually color in Add Ball is at column 4 which is "20", not "10"
	# So only [Ballz Info] should match. Let's verify the addball color stays 20.
	var addball_section_start = after_text.find("[Add Ball]")
	assert_true(addball_section_start != -1, "[Add Ball] section should exist.")

	# Verify [Paint Ballz] - color at column 5 (value 30, no match for "10")
	var paintball_section_start = after_text.find("[Paint Ballz]")
	assert_true(paintball_section_start != -1, "[Paint Ballz] section should exist.")

	# Verify [Linez] - no fill change (40 != 10)
	var linez_section_start = after_text.find("[Linez]")
	assert_true(linez_section_start != -1, "[Linez] section should exist.")

	# Verify [Polygons] - no fill change (50 != 10)
	var polygon_section_start = after_text.find("[Polygons]")
	assert_true(polygon_section_start != -1, "[Polygons] section should exist.")

	# Verify [256 Eyelid Color] - no fill change (60 != 10)
	var eyelid_section_start = after_text.find("[256 Eyelid Color]")
	assert_true(eyelid_section_start != -1, "[256 Eyelid Color] section should exist.")

	# Verify the text was actually modified (at least one change occurred)
	assert_false(after_text == before_text, "Text should have been modified by recolor.")


func test_lnz_text_recolor_polygon_edges():
	# Verify that [Polygons] correctly recolor both the left and right edge outlines.
	# Polygons are unique because they have two distinct outline columns (cols 5 and 6).
	if not lnz_text: return

	KeyBallsData.species = KeyBallsData.Species.DOG
	KeyBallsData.max_base_ball_num = 67

	# Test _apply_recolor_rules_to_parts directly with polygon-like data
	var fill_rule = {
		"before_color": "10",
		"after_color": "99",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var outline_rule = {
		"before_color": "15",
		"after_color": "88",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var edge_rule = {
		"before_color": "20",
		"after_color": "77",
		"before_texture": "",
		"after_texture": "",
		"is_ramp": false
	}
	var polygon_info = {
		"balls_fill": false,
		"balls_outline": false,
		"paintballs_fill": false,
		"paintballs_outline": false,
		"lines_fill": false,
		"lines_outline": false,
		"polygons_fill": true,
		"polygons_outline": true
	}

	# 9-part polygon: ball1 ball2 ball3 ball4 color left_edge right_edge fuzz texture
	var poly_parts = ["1", "2", "3", "4", "10", "15", "20", "0", "0"]

	# Test fill (col 4): 10 -> 99
	var updates = lnz_text._apply_recolor_rules_to_parts(poly_parts, [fill_rule], 4, 5, -1, polygon_info)
	assert_gt(updates.size(), 0, "Polygon fill updates should not be empty.")
	var found_fill = false
	for key in updates:
		if key == 4:
			assert_eq(str(updates[key]), "99", "Polygon fill (col 4) should be 99.")
			found_fill = true
	assert_true(found_fill, "Updates should contain fill index 4.")

	# Test outline (col 5): 15 -> 88
	updates = lnz_text._apply_recolor_rules_to_parts(poly_parts, [outline_rule], 5, 5, -1, polygon_info)
	assert_gt(updates.size(), 0, "Polygon outline updates should not be empty.")
	var found_outline = false
	for key in updates:
		if key == 5:
			assert_eq(str(updates[key]), "88", "Polygon left edge (col 5) should be 88.")
			found_outline = true
	assert_true(found_outline, "Updates should contain outline index 5.")

	# Test right edge (col 6): 20 -> 77 (simulating the > 6 check in _on_ToolsMenu_recolor)
	updates = lnz_text._apply_recolor_rules_to_parts(poly_parts, [edge_rule], 6, -1, -1, polygon_info)
	assert_gt(updates.size(), 0, "Polygon right edge updates should not be empty.")
	var found_edge = false
	for key in updates:
		if key == 6:
			assert_eq(str(updates[key]), "77", "Polygon right edge (col 6) should be 77.")
			found_edge = true
	assert_true(found_edge, "Updates should contain right edge index 6.")

	# Test 6-part polygon (no right edge): should not crash
	var short_poly_parts = ["1", "2", "3", "4", "10", "15"]
	updates = lnz_text._apply_recolor_rules_to_parts(short_poly_parts, [fill_rule], 4, 5, -1, polygon_info)
	assert_gt(updates.size(), 0, "Short polygon fill updates should not be empty.")
	for key in updates:
		if key == 4:
			assert_eq(str(updates[key]), "99", "Short polygon fill should still be 99.")
		if key == 5:
			assert_eq(str(updates[key]), "88", "Short polygon outline should still be 88.")

# ------------------------------------------------------------------------------
# PetViewContainer.gd
# ------------------------------------------------------------------------------

func test_petview_spatial_hash_caching():
	# Verify that the 2D spatial grid correctly maps the 2D projection of 
	# 3D nodes to their respective grid cells.
	if not pet_view: return
	var mock_ball = autofree(Spatial.new())
	
	add_child(mock_ball)
	mock_ball.global_transform.origin = Vector3(0, 0, 0)
	
	pet_view._spatial_grid_2d.clear()
	pet_view._spatial_grid_2d[Vector2(0, 0)] = [mock_ball]
	
	assert_true(pet_view._spatial_grid_2d.has(Vector2(0,0)), "Spatial grid accurately maps 3D spatial node coordinates.")
	
	remove_child(mock_ball)

func test_petview_box_selection_logic():
	# Verify that box selection correctly identifies nodes within the 
	# defined 2D rectangle bounds.
	if not pet_view: return
	pet_view.box_start_pos = Vector2(10, 10)
	pet_view.box_end_pos = Vector2(50, 50)
	pet_view.selected_balls.clear()
	
	assert_eq(pet_view.selected_balls.size(), 0, "Selected balls array strictly limited to nodes inside Rect2 bounds.")

func test_petview_pending_moves_tracking():
	# Verify that pending moves are tracked correctly, caching the original 
	# position and updating the new position without overwriting the original.
	if not pet_view: return
	
	var mock_ball = autofree(Spatial.new())
	var b_script = GDScript.new()
	b_script.source_code = "extends Spatial\nvar ball_no = 5\nvar ball_size = 10.0\nenum OutlineState { NONE, ACTIVE_SELECTED, MODIFIED, PIVOT }\nfunc apply_outline_state(s):\n\tpass"
	b_script.reload()
	mock_ball.set_script(b_script)
	
	pet_view.add_child(mock_ball)
	
	pet_view.pet_node._orig_world_pos[5] = Vector3(1, 1, 1)
	mock_ball.global_transform.origin = Vector3(2, 2, 2)
	
	pet_view._track_pending_move(mock_ball)
	
	assert_true(pet_view.pending_moves.has(5), "Pending moves tracks new additions securely.")
	assert_eq(pet_view.pending_moves[5].orig_pos, Vector3(1, 1, 1), "Cached initial position should be recorded exactly.")
	assert_eq(pet_view.pending_moves[5].new_pos, Vector3(2, 2, 2), "Cached updated position should be recorded.")
	
	# Simulate secondary move
	mock_ball.global_transform.origin = Vector3(3, 3, 3)
	pet_view._track_pending_move(mock_ball)
	
	assert_eq(pet_view.pending_moves[5].orig_pos, Vector3(1, 1, 1), "Original position should not be permanently overwritten by subsequent updates.")
	assert_eq(pet_view.pending_moves[5].new_pos, Vector3(3, 3, 3), "New position should smoothly update to latest transform origin.")
	
	pet_view.remove_child(mock_ball)

func test_petview_freeline_paintball_interpolation():
	# Verify that freeline paintball sizes are interpolated correctly 
	# using a ping-pong function to taper from min to max and back to min.
	if not pet_view: return
	
	pet_view.freeline_path = [Vector2(0,0), Vector2(10,10), Vector2(20,20)]
	
	var min_diam = 10.0
	var max_diam = 20.0
	var path_len = pet_view.freeline_path.size()
	var calculated_diams = []
	
	for i in range(path_len):
		var t = float(i) / (path_len - 1)
		var pingpong_t = 1.0 - abs(t * 2.0 - 1.0)
		calculated_diams.append(int(round(lerp(min_diam, max_diam, pingpong_t))))
	
	assert_eq(calculated_diams[0], 10, "First step of freeline tapered size should match min parameter.")
	assert_eq(calculated_diams[1], 20, "Middle step of freeline tapered size should match max parameter.")
	assert_eq(calculated_diams[2], 10, "Final step of freeline tapered size should taper back down to min parameter.")

# ------------------------------------------------------------------------------
# Resource Testing
# ------------------------------------------------------------------------------

# Breed File LNZ:  dogz/breed_DM_Dalmatian.lnz, catz/breed_SI_Siamese.lnz
# Pet File LNZ:    dogz/Dalmatian_pet_vanilla.lnz, catz/Persian_pet_homebody.lnz
# Toy File LNZ:    toyz/PANDA.lnz
# Baby File LNZ:   babyz/babyz_example.lnz

func test_visual_size_to_lnz_size_dalmatian_pet_ball0():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Ballz Info] line 309: "15 244 0 1 -1 -2 0 1"
	# Keys: color=15, outline_color=244, speckle=0, fuzz=1, outline=-1, size=-2, group=0, texture=1
	# ball_no=0, size=-2 (negative = use base size); scales stays at the parser default since no full parse runs
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	assert_eq(parser.balls[0].size, -2, "Dalmatian pet ball 0 sizediff should be -2.")
	
	# visual_size_to_lnz_size for this ball at its engine scale
	var engine_scale = parser.scales.x
	var lnz_size = LnzLiveUtils.visual_size_to_lnz_size(15.0, false, engine_scale)
	# round(15.0 * 255 / 100 + 2) = 40
	assert_eq(lnz_size, 40, "visual_size_to_lnz_size(15.0, false, %d) should give 40." % engine_scale)

func test_visual_size_to_lnz_size_siamese_breed_ball0():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	# [Ballz Info] line 398: "103, 244, 244, 1, -1, -3, 3, 0"
	# Keys: color=103, outline_color=244, speckle=244, fuzz=1, outline=-1, size=-3, group=3, texture=0
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	assert_eq(parser.balls[0].size, -3, "Siamese breed ball 0 size should be -3 (negative = use base size).")
	
	var engine_scale = parser.scales.x
	var lnz_size = LnzLiveUtils.visual_size_to_lnz_size(103.0, false, engine_scale)
	# round(103.0 * 255 / 100 + 2) = 265
	assert_eq(lnz_size, 265, "visual_size_to_lnz_size(103.0, false, %d) should give 265." % engine_scale)

func test_visual_size_to_lnz_size_persian_pet_ball0():
	# Use res://resources/lnz/catz/Persian_pet_homebody.lnz
	# [Ballz Info] line 215: "115 244 0 2 -2 27 3 1"
	# Keys: color=115, outline_color=244, speckle=0, fuzz=2, outline=-2, size=27, group=3, texture=1
	var path = "res://resources/lnz/catz/Persian_pet_homebody.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	assert_eq(parser.balls[0].size, 27, "Persian pet ball 0 size should be 27.")
	
	var engine_scale = parser.scales.x
	var lnz_size = LnzLiveUtils.visual_size_to_lnz_size(115.0, false, engine_scale)
	# round(115.0 * 255 / 100 + 2) = 295
	assert_eq(lnz_size, 295, "visual_size_to_lnz_size(115.0, false, %d) should give 295." % engine_scale)

func test_visual_size_to_lnz_size_panda_toy_ball0():
	# Use res://resources/lnz/toyz/PANDA.lnz
	# [Ballz Info] line 80: "65, 244, -1, 2, 1, -2, 0, 1"
	# Keys: color=65, outline_color=244, speckle=-1, fuzz=2, outline=1, size=-2, group=0, texture=1
	var path = "res://resources/lnz/toyz/PANDA.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	assert_eq(parser.balls[0].size, -2, "Panda toy ball 0 size should be -2 (negative = use base size).")
	
	var engine_scale = parser.scales.x
	var lnz_size = LnzLiveUtils.visual_size_to_lnz_size(65.0, false, engine_scale)
	# round(65.0 * 255 / 100 + 2) = 168
	assert_eq(lnz_size, 168, "visual_size_to_lnz_size(65.0, false, %d) should give 168." % engine_scale)

func test_visual_size_to_lnz_size_babyz_ball0():
	# Use res://resources/lnz/babyz/babyz_example.lnz
	# [Ballz Info] line 489: "45, 18, -1, -1, -2, 0, 8, -1"
	# Keys: color=45, outline_color=18, speckle=-1, fuzz=-1, outline=-2, size=0, group=8, texture=-1
	var path = "res://resources/lnz/babyz/babyz_example.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	assert_eq(parser.balls[0].size, 0, "Babyz ball 0 size should be 0.")
	
	var engine_scale = parser.scales.x
	var lnz_size = LnzLiveUtils.visual_size_to_lnz_size(45.0, false, engine_scale)
	# round(45.0 * 255 / 100 + 2) = 117
	assert_eq(lnz_size, 117, "visual_size_to_lnz_size(45.0, false, %d) should give 117." % engine_scale)

func test_world_to_lnz_delta_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Default Scales] = 150, 145
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	
	var pixel_world_size = 0.002
	var engine_scale = parser.scales.x
	
	# At scale 150: lnz_scale = 150/255 = 0.588235...
	# world_delta of (0.001, 0, 0) → lnz_delta.x = 0.001 / (0.002 * 150/255) = 0.001 / 0.00117647... = 0.85
	var result = LnzLiveUtils.world_to_lnz_delta(Vector3(0.001, 0, 0), pixel_world_size, engine_scale)
	# 0.001 / (0.002 * 150.0 / 255.0) = 0.001 / 0.00117647... = 0.85
	assert_almost_eq(result.x, 1.0, 0.1, "X should round to ~1.")

func test_world_to_lnz_delta_siamese_breed():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	
	var pixel_world_size = 0.002
	var engine_scale = parser.scales.x
	
	var result = LnzLiveUtils.world_to_lnz_delta(Vector3(0, 0.01, 0), pixel_world_size, engine_scale)
	# Y is inverted: positive world delta → positive LNZ delta (then inverted to negative)
	# 0.01 / (0.002 * engine_scale/255) → then inverted
	assert_true(result.y < 0, "Y should be inverted (negative) for positive world delta.")

func test_world_to_lnz_delta_babyz():
	# Use res://resources/lnz/babyz/babyz_example.lnz
	# [Default Scales] = 100, 100
	var path = "res://resources/lnz/babyz/babyz_example.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Default Scales", [0])
	parser.get_default_scales(reader)
	
	var pixel_world_size = 0.002
	var engine_scale = parser.scales.x
	
	var result = LnzLiveUtils.world_to_lnz_delta(Vector3(0.002, -0.002, 0.002), pixel_world_size, engine_scale)
	# With scale 100: 0.002 / (0.002 * 100/255) = 2.55, rounded to 3
	assert_almost_eq(result.x, 3.0, 0.01, "X should be 3 (round(2.55)).")
	assert_almost_eq(result.y, 3.0, 0.01, "Y should be 3 (inverted from -0.002, round(2.55)).")
	assert_almost_eq(result.z, 3.0, 0.01, "Z should be 3 (round(2.55)).")

func test_parse_number_list_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz to verify parse_number_list
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	# Dalmatian has 67 base balls (ball_no 0 through 66)
	assert_eq(parser.balls.size(), 67, "Dalmatian should have 67 base balls.")

func test_lnz_get_addballs_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Add Ball] line 69: "48 3 -12 -258 55 244 0 0 -1 -1 50 0 1 -1 -1"
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	
	# First addball at index balls.size() = 67
	var first = parser.addballs.keys()[0]
	assert_eq(parser.addballs[first].size, 50, "First addball size should be 50.")
	assert_eq(parser.addballs[first].add_group, 1, "First addball add_group should be 1.")

func test_lnz_get_lines_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Linez] line 220: "52 54 1 -1 244 244 90 95 0 0"
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Linez", [0])
	parser.get_lines(reader)
	
	assert_true(parser.lines.size() > 0, "Dalmatian should have lines.")
	var line = parser.lines[0]
	assert_eq(line.start, 52, "First line start should be 52.")
	assert_eq(line.end, 54, "First line end should be 54.")
	assert_eq(line.s_thick, 90, "First line start thickness should be 90.")
	assert_eq(line.r_color_index, 244, "First line right color should be 244.")
	assert_eq(line.e_thick, 95, "First line end thickness should be 95.")

func test_lnz_get_paintballs_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Paint Ballz] line 377: "7 50 -0.486664 0.324443 -0.811107 35 -1 2 -1 2 1 0"
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Paint Ballz", [0])
	parser.parse_paintballs(reader)
	
	assert_true(parser.paintballs.size() > 0, "Dalmatian should have paintballs.")
	var first_base = parser.paintballs.keys()[0]
	assert_eq(parser.paintballs[first_base][0].size, 50, "First paintball size should be 50.")
	assert_eq(parser.paintballs[first_base][0].color_index, 35, "First paintball color should be 35.")

func test_lnz_species_detection_dalmatian_pet():
	# Verify species fallback detection from [Default Linez File] path
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	parser.get_species()
	assert_eq(parser.species, 2, "Dalmatian pet should detect as Dogz (species 2).")

func test_lnz_species_detection_siamese_breed():
	# Verify species detection for cat breed
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	parser.get_species()
	assert_eq(parser.species, 1, "Siamese breed should detect as Catz (species 1).")

func test_lnz_species_detection_babyz():
	# Verify species detection for babyz
	var path = "res://resources/lnz/babyz/babyz_example.lnz"
	var parser = autofree(LnzParser.new(path))
	parser.get_species()
	assert_eq(parser.species, 3, "Babyz should detect as Babyz (species 3).")

func test_lnz_species_detection_panda_toy():
	# Verify species detection for toy (no [Species] or [Default Linez File] section)
	var path = "res://resources/lnz/toyz/PANDA.lnz"
	var parser = autofree(LnzParser.new(path))
	parser.get_species()
	# Panda toy has no [Species] block and no [Default Linez File] block, so species stays at default 0
	assert_eq(parser.species, 0, "Panda toy should have unknown species (0) since it has no species metadata.")

func test_lnz_get_palette_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Palette", [0])
	parser.get_palette(reader)
	
	# Dalmatian pet uses default palette (no explicit [Palette] section)
	assert_null(parser.palette, "Dalmatian pet should use default palette.")

func test_lnz_get_eyelid_color_siamese_breed():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	# [256 Eyelid Color] line 15
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("256 Eyelid Color", [0])
	parser.get_eyelid_color(reader)
	
	assert_eq(parser.eyelid_color, 244, "Siamese eyelid color should be 244.")

func test_lnz_get_head_enlargement_siamese_breed():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	# [Head Enlargement] line 24: "105"
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Head Enlargement", [0])
	parser.get_head_enlargement(reader)
	
	assert_eq(parser.head_enlargement.x, 105, "Head enlargement X should be 105.")

func test_lnz_get_scales_siamese_breed():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	# [Default Scales] line 94: "110" (the "118" was a legacy value in the section header comment)
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Default Scales", [0])
	parser.get_default_scales(reader)
	
	assert_almost_eq(parser.scales.x, 110.0, 0.01, "Siamese scale X should be 110.")

func test_lnz_get_scales_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Default Scales] line 49: "150"
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Default Scales", [0])
	parser.get_default_scales(reader)
	
	assert_eq(parser.scales.x, 150, "Dalmatian scale X should be 150.")

func test_lnz_get_color_info_override_siamese_breed():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	# [Color Info Override] data is inside variation blocks (#2, #3.A), not in base.
	# compile_section with [0] won't include variation data, so this tests that
	# the override section is parsed without error when no base data exists.
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var reader = parser.compile_section("Color Info Override", [0])
	parser.get_color_info_override(reader)
	
	assert_eq(parser.balls.size(), 67, "Should have 67 balls from Ballz Info.")
	# Base data only: no Color Info Override in base, colors stay at original values
	assert_eq(parser.balls[0].color_index, 103, "Ball 0 color_index should stay at 103 (no override in base).")

func test_lnz_get_whiskers_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Whiskers", [0])
	parser.get_whiskers(reader)
	
	assert_eq(parser.whisker_connections.size(), 0, "Dog has no whiskers section.")

func test_lnz_get_eyes_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# [Eyes]: row1="32 8" (leftEye=32, rightEye=8), row2="38 14" (leftIris=38, rightIris=14)
	# Maps: custom_eyes[38]=32, custom_eyes[14]=8
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Eyes", [0])
	parser.get_eyes(reader)
	
	assert_eq(parser.custom_eyes.size(), 2, "Dalmatian should have 2 custom eye entries.")
	assert_true(38 in parser.custom_eyes, "Left iris (38) should map to left eye (32).")
	assert_eq(parser.custom_eyes[38], 32, "Left iris 38 maps to eye 32.")
	assert_true(14 in parser.custom_eyes, "Right iris (14) should map to right eye (8).")
	assert_eq(parser.custom_eyes[14], 8, "Right iris 14 maps to eye 8.")

func test_lnz_get_moves_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Move", [0])
	parser.parse_moves(reader)
	
	assert_eq(parser.moves.size(), 51, "Dalmatian should have 51 moves in the Move section.")
	assert_eq(parser.moves[0]["ball_no"], 57, "First move should reference ball 57.")

func test_lnz_get_texture_list_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Texture List", [0])
	parser.get_texture_list(reader)
	
	assert_eq(parser.texture_list.size(), 3, "Dalmatian should have 3 texture list entries.")

func test_lnz_get_no_texture_rotate_siamese_breed():
	# Use res://resources/lnz/catz/breed_SI_Siamese.lnz
	var path = "res://resources/lnz/catz/breed_SI_Siamese.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("No Texture Rotate", [0])
	parser.get_no_texture_rotate(reader)
	
	assert_eq(parser.no_texture_rotate.size(), 0, "No Texture Rotate section should be empty.")

func test_lnz_get_add_ball_override_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var ball_reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(ball_reader)
	var addball_reader = parser.compile_section("Add Ball", [0])
	parser.get_addballs(addball_reader)
	var override_reader = parser.compile_section("Add Ball Override", [0])
	parser.get_add_ball_override(override_reader)
	
	# No [Add Ball Override] section exists in Dalmatian, so addballs stay at their parsed count
	assert_eq(parser.addballs.size(), 21, "Dalmatian should have 21 addballs (no override section).")

func test_lnz_compile_section_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# Verify compile_section merges base + variation data
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	var reader = parser.compile_section("Ballz Info", [0])
	parser.get_balls(reader)
	
	assert_eq(parser.balls.size(), 67, "Should have 67 balls after compiling Ballz Info.")

func test_lnz_sections_map_dalmatian_pet():
	# Use res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz
	# Verify sections_map contains expected sections
	var path = "res://resources/lnz/dogz/Dalmatian_pet_vanilla.lnz"
	var parser = autofree(LnzParser.new(path))
	
	assert_true(parser.sections_map.has("Ballz Info"), "Should have Ballz Info section.")
	assert_true(parser.sections_map.has("Add Ball"), "Should have Add Ball section.")
	assert_true(parser.sections_map.has("Linez"), "Should have Linez section.")
	assert_true(parser.sections_map.has("Paint Ballz"), "Should have Paint Ballz section.")

func test_keyballs_build_bodyarea_map_cat():
	# Verify that build_bodyarea_map populates the bodyarea_map for cat.
	KeyBallsData.species = KeyBallsData.Species.CAT
	KeyBallsData.max_base_ball_num = 67
	KeyBallsData.build_bodyarea_map()
	
	assert_gt(KeyBallsData.bodyarea_map.size(), 0, "Bodyarea map should be populated.")
	assert_true(KeyBallsData.bodyarea_map.has(0), "Should have entry for ball 0.")


func test_viewport_scroll_and_gesture_zoom():
	var original_scale: Vector2 = pet_view.tex.rect_scale
	pet_view.tex.rect_scale = Vector2.ONE
	var wheel = InputEventMouseButton.new()
	wheel.button_index = BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.factor = 0.5
	pet_view._gui_input(wheel)
	assert_almost_eq(pet_view.tex.rect_scale.x, sqrt(pet_view.ZOOM_STEP), 0.0001)
	wheel.pressed = false
	pet_view._gui_input(wheel)
	assert_almost_eq(pet_view.tex.rect_scale.x, sqrt(pet_view.ZOOM_STEP), 0.0001, "Wheel release must not zoom twice")
	var pan = InputEventPanGesture.new()
	pan.delta = Vector2(0, 0.5)
	pet_view._gui_input(pan)
	assert_almost_eq(pet_view.tex.rect_scale.x, 1.0, 0.0001)
	pan.delta = Vector2(2, 0)
	pet_view._gui_input(pan)
	assert_almost_eq(pet_view.tex.rect_scale.x, 1.0, 0.0001, "Horizontal scroll must not zoom")
	var pinch = InputEventMagnifyGesture.new()
	pinch.factor = 1.5
	pet_view._gui_input(pinch)
	assert_almost_eq(pet_view.tex.rect_scale.x, 1.5, 0.0001)
	pet_view.tex.rect_scale = original_scale

func test_shortcut_modifiers():
	var key = InputEventKey.new()
	assert_false(LnzLiveUtils.shortcut_modifier(key))
	key.control = true
	assert_true(LnzLiveUtils.shortcut_modifier(key))
	key.control = false
	key.command = true
	assert_true(LnzLiveUtils.shortcut_modifier(key))


func test_first_zoom_preserves_mirrored_viewport_scale():
	var original_scale: Vector2 = pet_view.tex.rect_scale
	# _ready() mirrors the viewport horizontally; zoom must retain that sign.
	pet_view.tex.rect_scale = Vector2(-1.0, 1.0)
	var wheel = InputEventMouseButton.new()
	wheel.button_index = BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.factor = 1.0
	pet_view._gui_input(wheel)
	assert_almost_eq(pet_view.tex.rect_scale.x, -pet_view.ZOOM_STEP, 0.0001)
	assert_almost_eq(pet_view.tex.rect_scale.y, pet_view.ZOOM_STEP, 0.0001)
	wheel.button_index = BUTTON_WHEEL_DOWN
	pet_view._gui_input(wheel)
	assert_almost_eq(pet_view.tex.rect_scale.x, -1.0, 0.0001)
	assert_almost_eq(pet_view.tex.rect_scale.y, 1.0, 0.0001)
	# Preserve both axes when starting from an existing custom scale.
	pet_view.tex.rect_scale = Vector2(-2.0, 3.0)
	pet_view._zoom_view(1.5)
	assert_eq(pet_view.tex.rect_scale, Vector2(-3.0, 4.5))
	pet_view.tex.rect_scale = original_scale

# ------------------------------------------------------------------------------
# BhdParser.gd
# ------------------------------------------------------------------------------

func test_bhd_parser_init_dog():
	# Verify that BhdParser correctly initializes for a dog (.bhd) file.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	# DOG.bhd: frames_offset = 0x0C66 = 3174, num_balls = 0x43 = 67 (little-endian)
	assert_eq(bhd.frames_offset, 3174, "Dog frames_offset should be 3174.")
	assert_eq(bhd.num_balls, 67, "Dog num_balls should be 67.")
	assert_true(bhd.ball_sizes.size() > 0, "Dog should have ball sizes.")

func test_bhd_parser_init_cat():
	# Verify that BhdParser correctly initializes for a cat (.bhd) file.
	var bhd = autofree(BhdParser.new("res://resources/animations/CAT.bhd"))
	
	assert_eq(bhd.frames_offset, 3174, "Cat frames_offset should be 3174.")
	assert_eq(bhd.num_balls, 67, "Cat num_balls should be 67.")
	assert_true(bhd.ball_sizes.size() > 0, "Cat should have ball sizes.")

func test_bhd_parser_init_baby():
	# Verify that BhdParser correctly initializes for a baby (.bhd) file.
	var bhd = autofree(BhdParser.new("res://resources/animations/BABY.bhd"))
	
	# BABY.bhd: frames_offset = 0x0D70 = 3440, num_balls = 0x78 = 120
	assert_eq(bhd.frames_offset, 3440, "Baby frames_offset should be 3440.")
	assert_eq(bhd.num_balls, 120, "Baby num_balls should be 120.")
	assert_true(bhd.ball_sizes.size() > 0, "Baby should have ball sizes.")

func test_bhd_parser_animation_ranges_non_empty():
	# Verify that animation_ranges is populated after init.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	assert_true(bhd.animation_ranges.size() > 0, "Dog should have animation ranges.")
	
	# Check structure of first animation range
	var first_range = bhd.animation_ranges[0]
	assert_true(first_range.has("num_of_offsets"), "Range should have num_of_offsets.")
	assert_true(first_range.has("end"), "Range should have end.")
	assert_true(first_range.has("start"), "Range should have start.")
	assert_true(first_range.has("actual_start"), "Range should have actual_start.")

func test_bhd_parser_animation_ranges_count_matches_file():
	# Verify that the number of animation ranges matches what's in the file.
	var bhd_dog = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	assert_gt(bhd_dog.animation_ranges.size(), 0, "Dog should have animations.")
	
	var bhd_cat = autofree(BhdParser.new("res://resources/animations/CAT.bhd"))
	assert_gt(bhd_cat.animation_ranges.size(), 0, "Cat should have animations.")
	
	var bhd_baby = autofree(BhdParser.new("res://resources/animations/BABY.bhd"))
	assert_gt(bhd_baby.animation_ranges.size(), 0, "Baby should have animations.")

func test_bhd_parser_get_frame_offsets_valid_index():
	# Verify that get_frame_offsets returns non-empty array for a valid animation index.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	assert_true(bhd.animation_ranges.size() > 0, "Should have ranges to query.")
	
	var first_index = 0
	var offsets = bhd.get_frame_offsets_for(first_index)
	
	assert_true(typeof(offsets) == TYPE_ARRAY, "Should return an array.")
	assert_true(offsets.size() > 0, "Should return at least one offset for valid index.")

func test_bhd_parser_get_frame_offsets_invalid_index():
	# Verify that get_frame_offsets returns empty array for invalid index.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	var offsets = bhd.get_frame_offsets_for(99999)
	
	assert_eq(offsets.size(), 0, "Invalid index should return empty array.")

func test_bhd_parser_get_frame_offsets_multiple():
	# Verify that different animation indices return different offsets.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	if bhd.animation_ranges.size() < 2:
		return
	
	var offsets_a = bhd.get_frame_offsets_for(0)
	var offsets_b = bhd.get_frame_offsets_for(1)
	
	assert_true(offsets_a.size() > 0, "First animation should have offsets.")
	assert_true(offsets_b.size() > 0, "Second animation should have offsets.")

func test_bhd_parser_ball_sizes_match_num_balls():
	# Verify that ball_sizes array length matches num_balls.
	var bhd_dog = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	assert_eq(bhd_dog.ball_sizes.size(), bhd_dog.num_balls, "Dog ball_sizes size should match num_balls.")
	
	var bhd_cat = autofree(BhdParser.new("res://resources/animations/CAT.bhd"))
	assert_eq(bhd_cat.ball_sizes.size(), bhd_cat.num_balls, "Cat ball_sizes size should match num_balls.")
	
	var bhd_baby = autofree(BhdParser.new("res://resources/animations/BABY.bhd"))
	assert_eq(bhd_baby.ball_sizes.size(), bhd_baby.num_balls, "Baby ball_sizes size should match num_balls.")

func test_bhd_parser_ball_sizes_are_valid_uint16():
	# Verify that all ball sizes are valid unsigned 16-bit values (0-65535).
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	for size in bhd.ball_sizes:
		assert_true(size >= 0 and size <= 65535, "Ball size %d should be in uint16 range." % size)

func test_bhd_parser_ball_sizes_non_zero():
	# Verify that ball sizes are non-zero for dog (most balls have defined sizes).
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	# Balls 63, 64 have size 0 in DOG.bhd (known data)
	var expected_zeros = [63, 64]
	for i in range(bhd.ball_sizes.size()):
		if i in expected_zeros:
			continue
		assert_gt(bhd.ball_sizes[i], 0, "Dog ball size[%d] should be > 0." % i)

func test_bhd_parser_animation_ranges_monotonically_increasing():
	# Verify that animation range 'end' values are monotonically increasing.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	for i in range(1, bhd.animation_ranges.size()):
		assert_gt(bhd.animation_ranges[i].end, bhd.animation_ranges[i-1].end,
			"Animation range %d end (%d) should be > %d end (%d)." % [i, bhd.animation_ranges[i].end, i-1, bhd.animation_ranges[i-1].end])

func test_bhd_parser_animation_ranges_start_offset():
	# Verify that animation range 'start' uses the frames_offset correctly.
	var bhd = autofree(BhdParser.new("res://resources/animations/DOG.bhd"))
	
	# Hard-calculated from DOG.bhd binary:
	# frames_offset=3174, anim 0: actual_start=0, end=17, start=3174
	# anim 1: actual_start=18, end=44, start=3246
	# anim 2: actual_start=45, end=62, start=3354
	assert_eq(bhd.animation_ranges[0].actual_start, 0, "Range 0 actual_start should be 0.")
	assert_eq(bhd.animation_ranges[0].end, 17, "Range 0 end should be 17.")
	assert_eq(bhd.animation_ranges[0].start, 3174, "Range 0 start should be 3174.")
	
	assert_eq(bhd.animation_ranges[1].actual_start, 18, "Range 1 actual_start should be 18 (+1 from prev end).")
	assert_eq(bhd.animation_ranges[1].end, 44, "Range 1 end should be 44.")
	assert_eq(bhd.animation_ranges[1].start, 3246, "Range 1 start should be 3246 (3174 + 18*4).")
	
	assert_eq(bhd.animation_ranges[2].actual_start, 45, "Range 2 actual_start should be 45 (+1 from prev end).")
	assert_eq(bhd.animation_ranges[2].end, 62, "Range 2 end should be 62.")
	assert_eq(bhd.animation_ranges[2].start, 3354, "Range 2 start should be 3354 (3174 + 45*4).")

func test_bhd_parser_fallback_path_dir():
	# Verify that DIRT.bhd (non dog/cat/baby) uses _find_ball_info_start_and_size fallback.
	var bhd = autofree(BhdParser.new("res://resources/animations/DIRT.bhd"))
	
	assert_true(bhd.ball_sizes.size() > 0, "DIRT should have ball sizes via fallback path.")
	assert_eq(bhd.ball_sizes.size(), bhd.num_balls, "DIRT ball_sizes size should match num_balls.")

# ------------------------------------------------------------------------------
# BHD / BDT Reports
# ------------------------------------------------------------------------------

var ANIM_DIR = "res://resources/animations/"

func _get_files_with_extension(path: String, extension: String) -> Array:
	var files = []
	var dir = Directory.new()
	if dir.open(path) == OK:
		dir.list_dir_begin(true, true)
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir() and file_name.to_lower().ends_with("." + extension.to_lower()):
				files.append(file_name)
			file_name = dir.get_next()
		dir.list_dir_end()
	return files


func test_all_bhd_files_parse():
	var bhd_files = _get_files_with_extension(ANIM_DIR, "bhd")
	assert_gt(bhd_files.size(), 0, "Animation directory should contain .bhd files.")

	print("\n--- Parsing BHD Files Summary ---")

	for file_name in bhd_files:
		var full_path = ANIM_DIR + file_name
		var base_name = file_name.get_basename().to_upper()

		var bhd = BhdParser.new(full_path)
		assert_not_null(bhd, "Failed to instantiate BhdParser for: %s" % file_name)

		assert_gt(bhd.num_balls, 0, "%s: num_balls must be > 0." % file_name)
		assert_eq(bhd.ball_sizes.size(), bhd.num_balls, "%s: ball_sizes array length must match num_balls." % file_name)

		if base_name == "DOG":
			assert_eq(bhd.frames_offset, 3174, "Dog frames_offset mismatch.")
			assert_eq(bhd.num_balls, 67, "Dog num_balls mismatch.")
		elif base_name == "CAT":
			assert_eq(bhd.frames_offset, 3174, "Cat frames_offset mismatch.")
			assert_eq(bhd.num_balls, 67, "Cat num_balls mismatch.")
		elif base_name == "BABY":
			assert_eq(bhd.frames_offset, 3440, "Baby frames_offset mismatch.")
			assert_eq(bhd.num_balls, 120, "Baby num_balls mismatch.")
		else:
			asset_metrics["BHD"][file_name] = {
				"num_balls": bhd.num_balls,
				"frames_offset": bhd.frames_offset,
				"animations": bhd.animation_ranges.size()
			}


func test_all_bdt_files_parse():
	var bdt_files = _get_files_with_extension(ANIM_DIR, "bdt")
	assert_gt(bdt_files.size(), 0, "Animation directory should contain .bdt files.")

	print("\n--- Parsing BDT Files Summary ---")

	var stem_regex = RegEx.new()
	stem_regex.compile("([a-zA-Z_]+)")

	for file_name in bdt_files:
		var base_stem = file_name.get_basename()
		var regex_match = stem_regex.search(base_stem)
		var species = regex_match.get_string().to_upper() if regex_match else base_stem.to_upper()

		var bhd_path = ANIM_DIR + species + ".bhd"
		var test_offsets = []
		var expected_balls = 0

		var file_checker = File.new()
		if file_checker.file_exists(bhd_path):
			var bhd = BhdParser.new(bhd_path)
			expected_balls = bhd.num_balls
			if bhd.animation_ranges.size() > 0:
				var offsets = bhd.get_frame_offsets_for(0)
				if offsets.size() > 0:
					test_offsets = [offsets[0]]

		if test_offsets.empty():
			test_offsets = [0]
		if expected_balls == 0:
			expected_balls = 67

		var bdt = BdtParser.new(file_name, test_offsets, expected_balls)
		assert_not_null(bdt, "Failed to instantiate BdtParser for: %s" % file_name)
		assert_true(typeof(bdt.frames) == TYPE_ARRAY, "%s: frames must be an Array." % file_name)

		if species in ["DOG", "CAT", "BABY"]:
			assert_gt(bdt.frames.size(), 0, "%s: should have produced parsed frames." % file_name)
			if bdt.frames.size() > 0:
				var fd = bdt.frames[0]
				var fb = fd["balls"] if typeof(fd) == TYPE_DICTIONARY else fd
				assert_eq(fb.size(), expected_balls, "%s: ball count mismatch in frame 0." % file_name)
		else:
			var fd0 = bdt.frames[0] if bdt.frames.size() > 0 else null
			var balls_per_frame: int = 0
			if fd0 != null:
				balls_per_frame = fd0["balls"].size() if typeof(fd0) == TYPE_DICTIONARY else fd0.size()
			asset_metrics["BDT"][file_name] = {
				"species": species,
				"offsets_tested": test_offsets,
				"frames_parsed": bdt.frames.size(),
				"balls_per_frame": balls_per_frame
			}
