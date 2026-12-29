extends Reference
class_name LnzParser
## lnz_parser.gd
## A data class that parses entries from LNZ data

var r: RegEx = RegEx.new()
var str_r: RegEx = RegEx.new()
var ann_r: RegEx = RegEx.new()

class VariationBlock:
	var id: int
	var name: String
	var section: String
	var start_line: int
	var lines: Array = []
	var base_id: int = 0
	var subblock_key = null
	var is_linked: bool = false

	func _init(p_id: int, p_name: String, p_section: String, p_start_line: int) -> void:
		id = p_id
		name = p_name
		section = p_section
		start_line = p_start_line

class VirtualFileLineReader:
	var _lines: Array
	var _raw_line_indices: Array = []
	var _cursor: int = 0

	func _init(lines: Array, raw_line_indices: Array = []) -> void:
		_lines = lines
		_raw_line_indices = raw_line_indices

	func get_line() -> String:
		if _cursor < _lines.size():
			var line: String = _lines[_cursor]
			_cursor += 1
			return line
		return ""

	func eof_reached() -> bool:
		return _cursor >= _lines.size()

	func seek(pos: int) -> void:
		if pos == 0:
			_cursor = 0
		else:
			print("Warning: VirtualFileLineReader only supports seek(0)")

	func get_position() -> int:
		return _cursor

	func get_len() -> int:
		return _lines.size()

	func get_raw_line_index(cursor_pos: int) -> int:
		if cursor_pos >= 0 and cursor_pos < _raw_line_indices.size():
			return _raw_line_indices[cursor_pos]
		return -1

var species: int = 0
var scales: Vector2 = Vector2(100, 130)
var draw_small_balls: int = 1
var eyelid_color: int = 244
var eyelid_color_right: int = -1
var leg_extensions: Vector2 = Vector2(0, 0)
var body_extension: int = 0
var face_extension: int = 0
var ear_extension: int = 100
var head_enlargement: Vector2 = Vector2(100, 0)
var foot_enlargement: Vector2 = Vector2(100, 0)
var moves: Array = []
var balls: Dictionary = {}
var lines: Array = []
var polygons: Array = []
var addballs: Dictionary = {}
var paintballs: Dictionary = {}
var omissions: Dictionary = {}
var project_ball: Array = []
var texture_list: Array = []
var no_texture_rotate: Array = []
var quadrant_balls: Array = []
var palette = null

var sections_map: Dictionary = {}

var excluded_subblocks: Dictionary = {}

var whisker_connections: Array = []

var addball_raw_to_ball_map: Dictionary = {}

var custom_eyes: Dictionary = {}
var eye_left_base: int = -1
var eye_right_base: int = -1

var eyelash_lengths: Array = []
var eyelash_angle: int = 0
var eyelash_spacing: int = 0
var eyelash_color: int = -1

var z_shade_slope: int = 100

var file_path: String

func reset_parsed_data() -> void:
	balls.clear()
	lines.clear()
	polygons.clear()
	addballs.clear()
	paintballs.clear()
	omissions.clear()
	project_ball.clear()
	moves.clear()
	texture_list.clear()
	custom_eyes.clear()
	eye_left_base = -1
	eye_right_base = -1
	whisker_connections.clear()
	no_texture_rotate.clear()
	quadrant_balls.clear()
	addball_raw_to_ball_map.clear()

	scales = Vector2(100, 130)
	draw_small_balls = 1
	eyelid_color = 244
	eyelid_color_right = -1
	leg_extensions = Vector2(0, 0)
	body_extension = 0
	face_extension = 0
	ear_extension = 100
	head_enlargement = Vector2(100, 0)
	foot_enlargement = Vector2(100, 0)
	palette = null

	eyelash_lengths.clear()
	eyelash_angle = 0
	eyelash_spacing = 0
	eyelash_color = -1
	z_shade_slope = 100

func _init(file_path: String) -> void:
	if file_path == null:
		return
	
	self.file_path = file_path
	r.compile("[-.\\deE]+")
	str_r.compile("[\\S]+")
	ann_r.compile("^@([a-zA-Z_]+)\\s*(.*)$")
	
	var file: File = File.new()
	if file.file_exists(file_path):
		file.open(file_path, File.READ)
	else:
		print("File not found: " + file_path)
		return

	_scan_file(file)
	_finalize_sections()
	file.close()

func _scan_file(file: File) -> void:
	sections_map = {}
	var current_section: String = "Header"
	var current_var_id: int = 0
	var current_subblock_key = 0
	var line_number: int = 0
	var _subblock_counter: int = -1

	var var_regex: RegEx = RegEx.new()
	var_regex.compile("^#(\\d+)(\\.([A-Z]))?(.*)")

	_ensure_block(current_section, 0, 0)

	while !file.eof_reached():
		var line: String = file.get_line()
		var line_stripped: String = line.strip_edges()

		if line_stripped.begins_with("["):
			var end_bracket: int = line_stripped.find("]")
			if end_bracket != -1:
				current_section = line_stripped.substr(1, end_bracket - 1)
				current_var_id = 0
				current_subblock_key = 0
				_ensure_block(current_section, current_var_id, line_number)
				_subblock_counter = -1
		elif line_stripped == "##":
			_subblock_counter += 1
			current_var_id = 0
		elif line_stripped.begins_with("#"):
			var match_res: RegExMatch = var_regex.search(line_stripped)
			if match_res:
				var parsed_id: int = int(match_res.get_string(1))
				var suffix: String = match_res.get_string(3)
				var var_name: String = match_res.get_string(4).strip_edges()
				if var_name.begins_with("-"):
					var_name = var_name.substr(1).strip_edges()

				var new_subblock_key = _ensure_subblock(current_section, parsed_id, suffix, var_name, line_number, _subblock_counter)
				current_var_id = parsed_id
				current_subblock_key = new_subblock_key
			else:
				_append_line(current_section, current_var_id, line, line_number, current_subblock_key)
		else:
			_append_line(current_section, current_var_id, line, line_number, current_subblock_key)

		line_number += 1

func _finalize_sections() -> void:
	for section in sections_map:
		var section_data = sections_map[section]
		if typeof(section_data) != TYPE_DICTIONARY:
			continue
		for id in section_data:
			if id == 0: continue
			var val = section_data[id]
			if typeof(val) == TYPE_OBJECT:
				var new_dict = {}
				new_dict[0] = val
				sections_map[section][id] = new_dict

func _ensure_block(section: String, id: int, start_line: int, custom_name: String = "") -> void:
	if !sections_map.has(section):
		sections_map[section] = {}
	if !sections_map[section].has(id):
		var name: String = "Base" if id == 0 else "Variation " + str(id)
		if custom_name != "":
			name = custom_name
		sections_map[section][id] = VariationBlock.new(id, name, section, start_line)
	elif custom_name != "":
		sections_map[section][id].name = custom_name

func _ensure_subblock(section: String, parsed_id: int, suffix: String, custom_name: String, start_line: int, subblock_counter: int):
	if !sections_map.has(section):
		sections_map[section] = {}
	
	var is_linked = suffix != ""
	var subblock_key = subblock_counter + 1
	
	if sections_map[section].has(parsed_id):
		var existing = sections_map[section][parsed_id]
		if typeof(existing) == TYPE_OBJECT:
			var new_dict = {}
			new_dict[0] = existing
			sections_map[section][parsed_id] = new_dict
		elif typeof(existing) == TYPE_DICTIONARY:
			pass
	
	var block_dict
	if sections_map[section].has(parsed_id):
		block_dict = sections_map[section][parsed_id]
	else:
		block_dict = {}
		sections_map[section][parsed_id] = block_dict
	
	if typeof(block_dict) != TYPE_DICTIONARY:
		block_dict = {}
		sections_map[section][parsed_id] = block_dict
	
	if block_dict.has(subblock_key):
		if custom_name != "":
			block_dict[subblock_key].name = custom_name
		return subblock_key
	
	var name: String = "Variation " + str(parsed_id)
	if custom_name != "":
		name = custom_name
	
	var block = VariationBlock.new(parsed_id, name, section, start_line)
	block.base_id = parsed_id
	block.subblock_key = subblock_key
	block.is_linked = is_linked
	block_dict[subblock_key] = block
	return subblock_key

func _append_line(section: String, id: int, line: String, line_number: int, subblock_key = 0):
	if sections_map.has(section):
		var section_data = sections_map[section]
		if typeof(section_data) != TYPE_DICTIONARY:
			return
		if section_data.has(id):
			var block_or_dict = section_data[id]
			if typeof(block_or_dict) == TYPE_DICTIONARY:
				if block_or_dict.has(subblock_key):
					block_or_dict[subblock_key].lines.append({"text": line, "raw_idx": line_number})
				else:
					var new_block = VariationBlock.new(id, "Variation " + str(id), section, 0)
					new_block.base_id = id
					new_block.subblock_key = subblock_key
					block_or_dict[subblock_key] = new_block
					block_or_dict[subblock_key].lines.append({"text": line, "raw_idx": line_number})
			else:
				block_or_dict.lines.append({"text": line, "raw_idx": line_number})

func set_excluded_subblocks(p_data: Dictionary) -> void:
	excluded_subblocks = p_data

func compile_section(section_name: String, active_config) -> VirtualFileLineReader:
	var temp_lines: Array = []

	if not sections_map.has(section_name):
		return VirtualFileLineReader.new([], [])

	var section_dict = sections_map[section_name]
	if typeof(section_dict) != TYPE_DICTIONARY:
		return VirtualFileLineReader.new([], [])

	if section_dict.has(0):
		var base_block = section_dict[0]
		if typeof(base_block) == TYPE_DICTIONARY:
			for key in base_block:
				var subblock = base_block[key]
				if typeof(subblock) == TYPE_OBJECT:
					_append_compiled_lines(temp_lines, subblock.lines)
		elif typeof(base_block) == TYPE_OBJECT:
			_append_compiled_lines(temp_lines, base_block.lines)

	if typeof(active_config) == TYPE_DICTIONARY:
		# active_config is {subblock_key: id_or_suffix_string}
		for subblock_key in active_config:
			var val = active_config[subblock_key]
			var parsed_id: int = 0
			var parsed_suffix: String = ""

			if typeof(val) == TYPE_INT:
				parsed_id = val
			elif typeof(val) == TYPE_STRING:
				var parts: Array = (val as String).split(".")
				if parts.size() >= 1 and parts[0].is_valid_integer():
					parsed_id = parts[0].to_int()
				if parts.size() == 2:
					parsed_suffix = parts[1]

			if parsed_id == 0 or not section_dict.has(parsed_id):
				continue

			var block_or_dict = section_dict[parsed_id]
			if typeof(block_or_dict) == TYPE_OBJECT:
				_append_compiled_lines(temp_lines, block_or_dict.lines)
			elif typeof(block_or_dict) == TYPE_DICTIONARY:
				if block_or_dict.has(subblock_key):
					var sub = block_or_dict[subblock_key]
					if typeof(sub) == TYPE_OBJECT:
						_append_compiled_lines(temp_lines, sub.lines)
				elif parsed_suffix != "" and block_or_dict.has(parsed_suffix):
					var sub = block_or_dict[parsed_suffix]
					if typeof(sub) == TYPE_OBJECT:
						_append_compiled_lines(temp_lines, sub.lines)
				elif block_or_dict.has(0):
					var sub = block_or_dict[0]
					if typeof(sub) == TYPE_OBJECT:
						_append_compiled_lines(temp_lines, sub.lines)
	else:
		var active_ids: Array = active_config if typeof(active_config) == TYPE_ARRAY else [0]
		var active_int_ids: Array = []
		var active_suffixes = {}

		for entry in active_ids:
			if typeof(entry) == TYPE_INT:
				if entry == 0:
					continue
				active_int_ids.append(entry)
			elif typeof(entry) == TYPE_STRING:
				var parts: Array = (entry as String).split(".")
				if parts.size() == 2 and parts[0].is_valid_integer():
					var entry_id: int = parts[0].to_int()
					if entry_id == 0:
						continue
					if not active_suffixes.has(entry_id):
						active_suffixes[entry_id] = []
					active_suffixes[entry_id].append(parts[1])

		for id in active_int_ids:
			if not section_dict.has(id):
				continue
			var block_or_dict = section_dict[id]

			if typeof(block_or_dict) == TYPE_OBJECT:
				_append_compiled_lines(temp_lines, block_or_dict.lines)
				continue

			if typeof(block_or_dict) != TYPE_DICTIONARY:
				continue

			for key in block_or_dict:
				var sub = block_or_dict[key]
				if typeof(sub) == TYPE_OBJECT:
					_append_compiled_lines(temp_lines, sub.lines)

	temp_lines.sort_custom(self, "_sort_by_raw_idx")

	# 4. Extract into final parsed arrays
	var compiled_lines: Array = []
	var raw_line_indices: Array = []
	for entry in temp_lines:
		compiled_lines.append(entry["text"])
		raw_line_indices.append(entry["raw_idx"])

	return VirtualFileLineReader.new(compiled_lines, raw_line_indices)

func _sort_by_raw_idx(a: Dictionary, b: Dictionary) -> bool:
	return a["raw_idx"] < b["raw_idx"]

func _append_compiled_lines(temp_lines: Array, lines: Array) -> void:
	for entry in lines:
		if typeof(entry) == TYPE_DICTIONARY:
			temp_lines.append(entry)
		else:
			temp_lines.append({"text": entry, "raw_idx": -1})

func _parse_petzx_annotations(comment: String) -> Dictionary:
	# Trailing PetzX directives like ";@texture 3" or ";@eye C R"; ordinary comments have no "@"
	var annotations: Dictionary = {}
	if comment.empty():
		return annotations
	for segment in comment.split(";"):
		var m = ann_r.search(segment.strip_edges())
		if m and not annotations.has(m.get_string(1)):
			annotations[m.get_string(1)] = m.get_string(2).strip_edges()
	return annotations

func get_parsed_lines(reader: VirtualFileLineReader, keys: Array) -> Array:
	var return_array: Array = []
	while true:
		var current_pos = reader.get_position()
		var line: String = reader.get_line().strip_edges()
		if line.empty() and reader.eof_reached():
			break
		if line.begins_with("["): # Should not happen in compiled section usually
			break
		if line.empty() or line.begins_with(";") or line.begins_with("#"):
			continue
		
		var semi_pos: int = line.find(";")
		var data_only: String = line
		var comment: String = ""
		if semi_pos >= 0:
			data_only = line.substr(0, semi_pos)
			comment = line.substr(semi_pos + 1)
		var parsed: Array = r.search_all(data_only) 

		if parsed.size() == 0:
			continue
		var dict: Dictionary = {}
		for i in range(keys.size()):
			if i < parsed.size():
				dict[keys[i]] = int(parsed[i].get_string())
				
		dict["_raw_idx"] = reader.get_raw_line_index(current_pos)
		dict["_ann"] = _parse_petzx_annotations(comment)
		return_array.append(dict)
	return return_array

func get_parsed_line_strings(reader: VirtualFileLineReader, keys: Array) -> Array:
	var return_array: Array = []
	while true:
		var line: String = reader.get_line().strip_edges()
		if line.empty() and reader.eof_reached():
			break
		if line.begins_with("["):
			break
		if line.empty() or line.begins_with(";") or line.begins_with("#"):
			continue
		var parsed: Array = str_r.search_all(line)
		var dict: Dictionary = {}
		var i: int = 0
		for key in keys:
			if i < parsed.size():
				dict[key] = parsed[i].get_string()
				i += 1
			else:
				dict[key] = ""
		return_array.append(dict)
	return return_array

func get_species() -> void:
	var reader: VirtualFileLineReader = compile_section("Species", [0])
	var parsed_lines: Array = get_parsed_lines(reader, ["species"])
	if parsed_lines.size() == 0:
		print("[Species] not found. Looking for [Default Linez File] as a fallback.")
		reader = compile_section("Default Linez File", [0])
		var path_line: String = reader.get_line().strip_edges()
		var lower_path: String = path_line.to_lower()
		if "dog" in lower_path:
			print("[STATUS] lnz_parser: get_species: detected [Default Linez File] path contained 'dog'. Setting species to Dogz (Species = 2)")
			species = 2
		elif "cat" in lower_path:
			print("[STATUS] lnz_parser: get_species: detected [Default Linez File] path contained 'cat'. Setting species to Catz (Species = 1)")
			species = 1
		elif "baby" in lower_path:
			print("[STATUS] lnz_parser: get_species: detected [Default Linez File] path contained 'baby'. Setting species to Babyz (Species = 3)")
			species = 3
		else:
			print("[STATUS] lnz_parser: get_species: could not determine species from file")
			species = 0
	else:
		species = parsed_lines[0].species
		if species == 1:
			print("[STATUS] lnz_parser: get_species: detected [Species]: Catz (Species = " + str(species) + ")")
		elif species == 2:
			print("[STATUS] lnz_parser: get_species: detected [Species]: Dogz (Species = " + str(species) + ")")
		elif species == 3:
			print("[STATUS] lnz_parser: get_species: detected [Species]: Babyz (Species = " + str(species) + ")")
		else:
			print("[STATUS] lnz_parser: get_species: no detected [Species]: ??? (Species = " + str(species) + ")")	

func get_texture_list(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_line_strings(reader, ["filepath", "transparent_color", "width", "height"])
	for line in parsed_lines:
		var filename: String = LnzLiveUtils.texture_filename(line.filepath)
		var texture_size = null

		if line.has("width") and line.has("height"):
			var width: float = float(line.width) if line.width.is_valid_float() else 256
			var height: float = float(line.height) if line.height.is_valid_float() else 256
			if width != null and height != null:
				texture_size = Vector2(width, height)

		texture_list.append({filename = filename, transparent_color = line.transparent_color, texture_size = texture_size})

func get_no_texture_rotate(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball", "use_quadrants"])
	
	no_texture_rotate.clear()
	quadrant_balls.clear()

	for line in parsed_lines:
		var ball_id: int = line.ball
		no_texture_rotate.append(ball_id) 
		
		if line.has("use_quadrants") and line.use_quadrants == 1:
			quadrant_balls.append(ball_id)

func get_palette(reader: VirtualFileLineReader) -> void:
	var raw_line: String = reader.get_line().strip_edges()
	
	while raw_line.empty() or raw_line.begins_with(";"):
		if reader.eof_reached():
			break
		raw_line = reader.get_line().strip_edges()
	
	if not raw_line.empty():
		palette = raw_line + ".png"
	else:
		palette = null

func parse_paintballs(reader: VirtualFileLineReader) -> void:
	while true:
		var line: String = reader.get_line()
		if line.empty() and reader.eof_reached():
			break
		if line.begins_with("["):
			break
		if line.empty() or line.begins_with(";") or line.begins_with("#"):
			continue
		var split_line: Array = r.search_all(line)
		if split_line.size() < 11:
			continue
		var base: int = int(split_line[0].get_string())
		var diameter: int = int(split_line[1].get_string())
		var position: Vector3 = Vector3(
			float(split_line[2].get_string()),
			float(split_line[3].get_string()),
			float(split_line[4].get_string())
		)
		var color: int = int(split_line[5].get_string())
		var outline_color: int = int(split_line[6].get_string()) if int(split_line[6].get_string()) != -1 else 0
		var fuzz: int = int(split_line[7].get_string())
		var outline: int = int(split_line[8].get_string())
		var texture: int = int(split_line[10].get_string())
		var anchored: int = int(split_line[11].get_string()) if split_line.size() > 11 else 1

		if base < 0:
			print("[WARNING] lnz_parser: negative paintball base ball index ", base, " skipped")
			continue

		var paintball: PaintBallData = PaintBallData.new(base, diameter, position, color, outline_color, outline, fuzz, 0, texture, anchored)
		var pb_array: Array = self.paintballs.get(base, [])
		pb_array.append(paintball)
		self.paintballs[base] = pb_array

func parse_moves(reader: VirtualFileLineReader) -> void:
	while true:
		var raw: String = reader.get_line()
		var line: String = raw.strip_edges()
		if line.empty() and reader.eof_reached():
			break
		if line.begins_with("["):
			break
		if line == "" or line.empty():
			continue
		if line.begins_with(";") or line.begins_with("#"):
			continue
		var split_line: Array = r.search_all(line)
		if split_line.size() < 4:
			continue
		var base: int = int(split_line[0].get_string())
		if base < 0:
			print("[WARNING] lnz_parser: negative move base ball index ", base, " skipped")
			continue
		var position: Vector3 = Vector3(
			int(split_line[1].get_string()),
			int(split_line[2].get_string()),
			int(split_line[3].get_string())
		)
		var relative_to: int = int(split_line[4].get_string()) if split_line.size() > 4 else base
		moves.append({"ball_no": base, "position": position, "relative_to": relative_to})
		
func get_project_balls(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["fixed_ball", "project_ball", "amount"])
	for line in parsed_lines:
		var amount: int = line.amount
		project_ball.append({
			"fixed_ball": line.fixed_ball,
			"project_ball": line.project_ball,
			"amount": amount,
			"comment": ""
		})

func get_eyes(reader: VirtualFileLineReader) -> void:
	# Row 1: Right Eye Base, Left Eye Base
	# Row 2: Right Iris, Left Iris
	var parsed_lines: Array = get_parsed_lines(reader, ["right", "left"])
	
	if parsed_lines.size() >= 2:
		custom_eyes.clear()
		var eye_right: int = parsed_lines[0].right
		var eye_left: int = parsed_lines[0].left
		var iris_right: int = parsed_lines[1].right
		var iris_left: int = parsed_lines[1].left
		
		if iris_left >= 0 and eye_left >= 0:
			custom_eyes[iris_left] = eye_left
		if iris_right >= 0 and eye_right >= 0:
			custom_eyes[iris_right] = eye_right
		
		eye_left_base = eye_left
		eye_right_base = eye_right
		
		print("[STATUS] lnz_parser: get_eyes: parsed custom eyes mapping: ", custom_eyes)

func get_whiskers(reader: VirtualFileLineReader) -> void:
	whisker_connections.clear()

	if reader.get_len() == 0:
		var defaults = KeyBallsData.get_default_whisker_connections(species)
		for conn in defaults:
			whisker_connections.append(conn)
		return

	while true:
		var line: String = reader.get_line().strip_edges()
		if line.empty() and reader.eof_reached():
			break
		if line.begins_with("["):
			break
		if line.empty() or line.begins_with(";") or line.begins_with("#"):
			continue
			
		var parsed: Array = r.search_all(line)
		if parsed.size() >= 2:
			var jowl_ball: int = int(parsed[0].get_string())
			var whisker_ball: int = int(parsed[1].get_string())
			whisker_connections.append({"start": whisker_ball, "end": jowl_ball})

func get_eyelid_color(reader: VirtualFileLineReader) -> void:
	eyelid_color_right = -1
	var parsed_lines: Array = get_parsed_lines(reader, ["color", "group"])
	if parsed_lines.size() > 0:
		eyelid_color = parsed_lines[0]["color"]
		var ann: Dictionary = parsed_lines[0].get("_ann", {})
		if ann.has("right"):
			var right_val: String = str(ann["right"]).split(" ")[0]
			if right_val.is_valid_integer():
				eyelid_color_right = int(right_val)
	else:
		eyelid_color = 244

func get_eyelash_info(reader: VirtualFileLineReader) -> void:
	if reader.get_len() == 0:
		return
	
	var raw_lines: Array = []
	while true:
		var line: String = reader.get_line().strip_edges()
		if line.empty() and reader.eof_reached():
			break
		if line.begins_with("["):
			break
		if line.empty() or line.begins_with(";") or line.begins_with("#") or line.begins_with("="):
			continue
		raw_lines.append(line)

	if raw_lines.size() >= 4:
		var all_lengths: Array = LnzLiveUtils.parse_flexible_integers(raw_lines[0])
		eyelash_lengths = []
		for val in all_lengths:
			if val == -1: break
			eyelash_lengths.append(val)
		
		var angle_vals: Array = LnzLiveUtils.parse_flexible_integers(raw_lines[1])
		eyelash_angle = angle_vals[0] if angle_vals.size() > 0 else 15
		
		var spacing_vals: Array = LnzLiveUtils.parse_flexible_integers(raw_lines[2])
		eyelash_spacing = spacing_vals[0] if spacing_vals.size() > 0 else 50
		
		var color_vals: Array = LnzLiveUtils.parse_flexible_integers(raw_lines[3])
		eyelash_color = color_vals[0] if color_vals.size() > 0 else 244
		
	print("[STATUS] lnz_parser: get_eyelash_info: parsed eyelash info: ", eyelash_lengths, " with angle: ", eyelash_angle)

func get_balls(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["color", "outline_color", "speckle", "fuzz", "outline", "size", "group", "texture"])
	if parsed_lines.size() == 0:
		print("[ERROR] lnz_parser: get_balls: no [Ballz Info] found")
	var i: int = 0
	for line in parsed_lines:
		var bd: BallData = BallData.new(
			line.size, 
			Vector3.ZERO, 
			i, 
			Vector3.ZERO,
			line.color,
			line.outline_color, 
			line.outline, 
			line.fuzz, 
			0.0, 
			line.group, 
			line.texture)
		self.balls[i] = bd
		#print("[STATUS] lnz_parser: get_balls: added ball " + str(i) + " with size " + str(line.size))
		i += 1

func get_addballs(reader: VirtualFileLineReader) -> void:
	# 15th column (anchor_ball): when > -1, defines which base ball's final rendered size (after BHD + Ballz Info + extension/enlargement + Default Scales) reference base size for addballz unscaled size delta
	var parsed_lines: Array = get_parsed_lines(
		reader,
		[
			"base",
			"x",
			"y",
			"z",
			"color",
			"outline_color",
			"speckle",
			"fuzz",
			"group",
			"outline",
			"size",
			"body_area",
			"add_group",
			"texture",
			"anchor_ball"
		]
	)

	var max_ball_num: int = 0
	if balls.size() > 0:
		max_ball_num = balls.keys().max() + 1

	addball_raw_to_ball_map.clear()
	
	for line in parsed_lines:
		var pos: Vector3 = Vector3(line.x, line.y, line.z)
		var ball: AddBallData = AddBallData.new(
			line.base,
			max_ball_num,
			line.size,
			pos,
			line.color,
			line.outline_color,
			line.outline,
			line.fuzz,
			0,
			line.group,
			line.body_area,
			line.get("texture", -1),
			line.get("add_group", 0),
			line.get("anchor_ball", -1)
		)
		addballs[max_ball_num] = ball
		
		if line.has("_raw_idx") and line["_raw_idx"] != -1:
			addball_raw_to_ball_map[line["_raw_idx"]] = max_ball_num
			
		max_ball_num += 1

func get_default_scales(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["scale"])
	if parsed_lines.size() > 0:
		scales = Vector2(parsed_lines[0].scale, parsed_lines[1].scale)

func get_draw_small_balls(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["draw_small_balls"])
	if parsed_lines.size() > 0:
		draw_small_balls = parsed_lines[0].draw_small_balls
	
func get_leg_extensions(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["extension"])
	if parsed_lines.size() > 1:
		leg_extensions = Vector2(parsed_lines[0].extension, parsed_lines[1].extension)
	elif parsed_lines.size() == 1:
		leg_extensions = Vector2(parsed_lines[0].extension, parsed_lines[0].extension)
	else:
		leg_extensions = Vector2(0,0)
	
func get_body_extension(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["extension"])
	if parsed_lines.size() > 0:
		body_extension = parsed_lines[0].extension
	
func get_face_extension(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["extension"])
	if parsed_lines.size() > 0:
		face_extension = parsed_lines[0].extension

func get_ear_extension(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["extension"])
	if parsed_lines.size() > 0:
		ear_extension = parsed_lines[0].extension
	
func get_head_enlargement(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["scale"])
	if parsed_lines.size() > 0:
		head_enlargement = Vector2(parsed_lines[0].scale, parsed_lines[1].scale)
	
func get_feet_enlargement(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["scale"])
	if parsed_lines.size() > 0:
		foot_enlargement = Vector2(parsed_lines[0].scale, parsed_lines[1].scale)
	
func get_omissions(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball_no"])
	omissions = {}
	for line in parsed_lines:
		omissions[line.ball_no] = true
		
func get_lines(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["start", "end", "fuzz", "color", "l_color", "r_color", "start_thickness", "end_thickness", "full_outline", "draw_order"])
	for line in parsed_lines:
		var full_outline: int = line.get("full_outline", -1)
		var draw_order: int = line.get("draw_order", -1)
		var line_data: LineData = LineData.new(
			line.start,
			line.end,
			line.start_thickness,
			line.end_thickness,
			line.fuzz, line.color,
			line.l_color,
			line.r_color,
			full_outline,
			draw_order)
		var ann: Dictionary = line.get("_ann", {})
		if ann.has("texture"):
			var tex_val: String = str(ann["texture"]).split(" ")[0]
			if tex_val.is_valid_integer():
				line_data.texture_id = int(tex_val)
		lines.append(line_data)

func get_polygons(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball1", "ball2", "ball3", "ball4", "color", "l_edge_color", "r_edge_color", "fuzz", "texture"])
	for line in parsed_lines:
		var poly_data: PolyData = PolyData.new(
			line.ball1,
			line.ball2,
			line.ball3,
			line.ball4,
			line.color,
			line.l_edge_color,
			line.r_edge_color,
			line.fuzz,
			line.texture
		)
		polygons.append(poly_data)

func get_ball_size_override(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball", "size"])
	for line in parsed_lines:
		if line.ball < 0:
			print("[WARNING] lnz_parser: get_ball_size_override: negative ball index ", line.ball, " skipped")
			continue
		if balls.has(line.ball):
			balls[line.ball].size = line.size
		elif addballs.has(line.ball):
			addballs[line.ball].size = line.size
		else:
			print("[WARNING] lnz_parser: get_ball_size_override: size override attempted for non-existent ball ", line.ball)

func get_color_info_override(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball", "color", "group", "texture"])
	for line in parsed_lines:
		if line.ball < 0:
			print("[WARNING] lnz_parser: get_color_info_override: negative ball index ", line.ball, " skipped")
			continue
		if balls.has(line.ball):
			var ball_data: BallData = balls[line.ball]
			if "color_index" in ball_data:
				ball_data.color_index = line.color
			if "group" in ball_data and line.has("group"):
				ball_data.group = line.group
			if "texture_id" in ball_data and line.has("texture"):
				ball_data.texture_id = line.texture
		elif addballs.has(line.ball):
			var ball_data: AddBallData = addballs[line.ball]
			if "color" in ball_data:
				ball_data.color = line.color
			if "color_index" in ball_data:
				ball_data.color_index = line.color
			if "group" in ball_data and line.has("group"):
				ball_data.group = line.group
			if "texture_id" in ball_data and line.has("texture"):
				ball_data.texture_id = line.texture
		else:
			print("[WARNING] lnz_parser: get_color_info_override: color override attempted for non-existent ball ", line.ball)

func get_outline_color_override(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball", "outline_color"])
	for line in parsed_lines:
		if line.ball < 0:
			print("[WARNING] lnz_parser: get_outline_color_override: negative ball index ", line.ball, " skipped")
			continue
		if balls.has(line.ball):
			var ball_data: BallData = balls[line.ball]
			if "outline_color_index" in ball_data:
				ball_data.outline_color_index = line.outline_color
		elif addballs.has(line.ball):
			var ball_data: AddBallData = addballs[line.ball]
			if "outline_color" in ball_data:
				ball_data.outline_color = line.outline_color
			if "outline_color_index" in ball_data:
				ball_data.outline_color_index = line.outline_color
		else:
			print("[WARNING] lnz_parser: get_outline_color_override: outline color override attempted for non-existent ball ", line.ball)

func get_fuzz_override(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball", "fuzz"])
	for line in parsed_lines:
		if line.ball < 0:
			print("[WARNING] lnz_parser: get_fuzz_override: negative ball index ", line.ball, " skipped")
			continue
		if balls.has(line.ball):
			var ball_data: BallData = balls[line.ball]
			if "fuzz" in ball_data:
				ball_data.fuzz = line.fuzz
		elif addballs.has(line.ball):
			var ball_data: AddBallData = addballs[line.ball]
			if "fuzz" in ball_data:
				ball_data.fuzz = line.fuzz
		else:
			print("[WARNING] lnz_parser: get_fuzz_override: fuzz override attempted for non-existent ball ", line.ball)

func get_add_ball_override(reader: VirtualFileLineReader) -> void:
	var parsed_lines: Array = get_parsed_lines(reader, ["ball", "x", "y", "z"])
	for line in parsed_lines:
		if line.ball < 0:
			print("[WARNING] lnz_parser: get_add_ball_override: negative ball index ", line.ball, " skipped")
			continue
		if addballs.has(line.ball):
			addballs[line.ball].position = Vector3(line.x, line.y, line.z)
		else:
			print("[WARNING] lnz_parser: get_add_ball_override: add ball override attempted for non-existent ball ", line.ball)

func get_z_shade_slope(reader: VirtualFileLineReader) -> void:
	if reader.get_len() > 0:
		var parsed_lines: Array = get_parsed_lines(reader, ["slope"])
		if parsed_lines.size() > 0:
			z_shade_slope = int(parsed_lines[0].slope)

func flatten_section(section_name: String, active_config: Dictionary) -> Array:
	var result = []
	
	if not sections_map.has(section_name):
		return result
	
	var section_data = sections_map[section_name]
	if typeof(section_data) != TYPE_DICTIONARY:
		return result
	
	var temp_lines = []
	
	_flatten_append_block(temp_lines, section_data, 0)
	
	for subblock_key in active_config:
		var val = active_config[subblock_key]
		var parsed_id = _flatten_resolve_id(val)
		var parsed_suffix = _flatten_resolve_suffix(val)
		
		if parsed_id == 0 or not section_data.has(parsed_id):
			continue
		
		var id_data = section_data[parsed_id]
		if typeof(id_data) == TYPE_DICTIONARY:
			# Find the right subblock within this variation
			var target_block = null
			if typeof(subblock_key) == TYPE_INT and id_data.has(subblock_key):
				target_block = id_data[subblock_key]
			elif parsed_suffix != "" and id_data.has(parsed_suffix):
				target_block = id_data[parsed_suffix]
			elif id_data.has(0):
				target_block = id_data[0]
			
			if typeof(target_block) == TYPE_OBJECT:
				_flatten_append_lines(temp_lines, target_block.lines)
		elif typeof(id_data) == TYPE_OBJECT:
			# Bare variation block (no subblocks)
			_flatten_append_lines(temp_lines, id_data.lines)
	
	temp_lines.sort_custom(self, "_sort_by_raw_idx")
	
	# Build the final array of text strings
	result.append("[" + section_name + "]")
	for entry in temp_lines:
		result.append(entry["text"])
		
	return result

func _flatten_append_block(temp_lines: Array, section_data: Dictionary, id: int) -> void:
	if not section_data.has(id):
		return
	var block = section_data[id]
	if typeof(block) == TYPE_OBJECT:
		_flatten_append_lines(temp_lines, block.lines)
	elif typeof(block) == TYPE_DICTIONARY:
		for sk in block:
			var sub = block[sk]
			if typeof(sub) == TYPE_OBJECT:
				_flatten_append_lines(temp_lines, sub.lines)

func _flatten_append_lines(temp_lines: Array, lines: Array) -> void:
	for line in lines:
		var text: String
		var raw_idx: int = -1
		
		if typeof(line) == TYPE_DICTIONARY:
			text = line["text"]
			raw_idx = line["raw_idx"]
		else:
			text = line
			
		var stripped = text.strip_edges()
		if stripped == "":
			continue
		elif stripped.begins_with("#") and stripped.length() > 1 and stripped[1].is_valid_integer():
			# Skip #N variation headers
			continue
		elif stripped == "##":
			# Skip ## subblock separators
			continue
		else:
			temp_lines.append({"text": text, "raw_idx": raw_idx})

func _flatten_resolve_id(val) -> int:
	if typeof(val) == TYPE_INT:
		return val
	if typeof(val) == TYPE_STRING:
		var parts = (val as String).split(".")
		if parts.size() >= 1 and parts[0].is_valid_integer():
			return parts[0].to_int()
	return 0

func _flatten_resolve_suffix(val) -> String:
	if typeof(val) != TYPE_STRING:
		return ""
	var parts = (val as String).split(".")
	if parts.size() == 2:
		return parts[1]
	return ""
