extends Reference
class_name LnzLiveUtils

const DEFAULT_PALETTE = preload("res://resources/textures/petzpalette.png")
const BABYZ_PALETTE   = preload("res://resources/palettes/babyz_palette.png")

const ICON_EYE_NEUTRAL = preload("res://resources/icons/ico_eyelid_neutral.png")
const ICON_EYE_NOLID = preload("res://resources/icons/ico_eyelid_nolid.png")
const ICON_EYE_ANGRY = preload("res://resources/icons/ico_eyelid_angry.png")
const ICON_EYE_SCARED = preload("res://resources/icons/ico_eyelid_scared.png")

const ATLAS_MANIFEST_PATH = "res://resources/texture_atlas/atlas_manifest.json"

# Shared row offsets for Petz circle fuzz variants, encoded as shift + 7.
const _CIRCLE_FUZZ_CACHE = {}

static func circle_fuzz_texture() -> ImageTexture:
	if _CIRCLE_FUZZ_CACHE.has("texture"):
		return _CIRCLE_FUZZ_CACHE.texture
	var pixels: PoolByteArray = PoolByteArray()
	pixels.resize(512 * 256)
	for i in range(pixels.size()): pixels[i] = 7
	var state: int = 1
	for diameter in range(1, 130):
		var first_row: int = diameter * (diameter - 1) / 2
		for row in range(diameter):
			for fuzz in range(1, 8):
				state = (state * 214013 + 2531011) & 0xffffffff
				var rand_value: int = (state >> 16) & 0x7fff
				var spread: int = min(fuzz, (diameter + 1) / 2 - 1)
				var shift: int = (rand_value >> 2) % (spread + 1) - spread / 2
				pixels[fuzz * 8385 + first_row + row] = shift + 7
	var image: Image = Image.new()
	image.create_from_data(512, 256, false, Image.FORMAT_L8, pixels)
	var texture: ImageTexture = ImageTexture.new()
	texture.create_from_image(image, 0)
	_CIRCLE_FUZZ_CACHE.texture = texture
	return texture

const PATH_TEXTEDIT = "Root/SceneRoot/HSplitContainer/HSplitContainer/TextPanelContainer/VBoxContainer/LnzTextEdit"
const PATH_PETROOT = "Root/PetRoot/Node"
const PATH_PETVIEW = "Root/SceneRoot/HSplitContainer/HSplitContainer/PetViewContainer"

# Godot maps command to Ctrl on Windows/Linux and Command on macOS.
# Keep physical Ctrl available on macOS for existing tool controls.
static func shortcut_modifier(event: InputEventWithModifiers) -> bool:
	return event.control or event.command

static func shortcut_modifier_pressed() -> bool:
	return Input.is_key_pressed(KEY_CONTROL) or (OS.get_name() == "OSX" and Input.is_key_pressed(KEY_META))

static func format_ball_ranges(ball_ids: Array) -> String:
	if ball_ids.empty():
		return ""
	
	ball_ids.sort()
	
	var start: int = ball_ids[0]
	var prev: int = start
	var ranges: Array = []
	
	for i in range(1, ball_ids.size()):
		var curr: int = ball_ids[i]
		if curr == prev + 1:
			prev = curr
		else:
			if start == prev:
				ranges.append(str(start))
			else:
				ranges.append(str(start) + "-" + str(prev))
			start = curr
			prev = curr
	
	if start == prev:
		ranges.append(str(start))
	else:
		ranges.append(str(start) + "-" + str(prev))
	
	var result: String = ""
	for i in range(ranges.size()):
		if i > 0:
			result += ","
		result += str(ranges[i])
	return result

static func update_ball_text(node: Control, ball_ids: Array, callback_target = null, callback_method = "") -> void:
	if not node or node.has_focus():
		return

	node.text = format_ball_ranges(ball_ids)

	if callback_target != null and callback_method != "":
		callback_target.call(callback_method, node.text)

static func parse_number_list(s: String, allow_negatives: bool = false) -> Array:
	var result: Array = []
	var parts: PoolStringArray = s.split(",", false)
	
	var range_regex: RegEx = RegEx.new()
	range_regex.compile("^\\s*(-?\\d+)\\s*-\\s*(-?\\d+)\\s*$")
	
	for part in parts:
		var this_match: RegExMatch = range_regex.search(part)
		
		if this_match:
			var start: int = this_match.get_string(1).to_int()
			var end: int = this_match.get_string(2).to_int()
			
			if not allow_negatives and (start < 0 or end < 0):
				continue
			
			var step: int = 1 if end >= start else -1
			
			for i in range(start, end + step, step):
				result.append(i)

		elif part.strip_edges().is_valid_integer():
			var val: int = part.strip_edges().to_int()
			
			if allow_negatives or val >= 0:
				result.append(val)
			
	return result

static func parse_flexible_integers(s: String) -> Array:
	var result: Array = []
	var regex: RegEx = RegEx.new()
	regex.compile("-?\\d+") 
	
	var matches: Array = regex.search_all(s)
	for m in matches:
		var match_obj: RegExMatch = m
		result.append(match_obj.get_string().to_int())
	
	return result

static func update_color_list_previews(container: Container, text: String, palette_colors: Array, max_previews: int = 8) -> void:
	if not is_instance_valid(container): return
	for child in container.get_children():
		var child_node: Node = child
		child_node.queue_free()

	if palette_colors.empty():
		return

	var parsed: Array = parse_number_list(text)
	var count: int = min(parsed.size(), max_previews)

	for i in range(count):
		var color_idx: int = parsed[i]
		var c: Color = Color.white
		if color_idx >= 0 and color_idx < palette_colors.size():
			c = palette_colors[color_idx]

		var rect: ColorRect = ColorRect.new()
		rect.rect_min_size = Vector2(16, 16)
		rect.color = c

		var border: ReferenceRect = ReferenceRect.new()
		border.editor_only = false
		border.border_color = Color(0, 0, 0, 0.5) if c.v > 0.5 else Color(1, 1, 1, 0.5)
		border.set_anchors_and_margins_preset(Control.PRESET_WIDE)
		rect.add_child(border)

		container.add_child(rect)

	if parsed.size() > max_previews:
		var label: Label = Label.new()
		label.text = "+" + str(parsed.size() - max_previews)
		container.add_child(label)

static func get_ramp_color(current_color_str: String, rule: Dictionary):
	if not rule.get("is_ramp") or \
	   not current_color_str.is_valid_integer() or \
	   not str(rule.before_color).is_valid_integer() or \
	   not str(rule.after_color).is_valid_integer():
		return null

	var current_color: int = int(current_color_str)
	var before_color: int = int(rule.before_color)
	var after_color: int = int(rule.after_color)

	if current_color < 10 or current_color > 199 or \
	   before_color < 10 or before_color > 199:
		return null

	var current_base: int = (current_color / 10) * 10
	var before_base: int = (before_color / 10) * 10

	if current_base != before_base:
		return null

	if after_color >= 10 and after_color <= 199:
		var offset: int = current_color - current_base
		var after_base: int = (after_color / 10) * 10
		return str(after_base + offset)
	else:
		return str(after_color)

static func generate_theory_colors(base_color: Color, theory_type: int, steps: int) -> Array:
	var generated_colors: Array = []
	
	var h: float = base_color.h
	var s: float = base_color.s
	var v: float = base_color.v
	
	# The base color is always the first in the list for reference
	generated_colors.append(base_color)
	
	match theory_type:
		0: # Off / Standard - Return just the base color or empty
			# In the context of the randomizer, 0 means "Off", so we return empty 
			# to signal that standard randomization should be used instead.
			return []
			
		1: # Monochromatic (Value & Saturation)
			for i in range(steps):
				var nv: float = clamp(v + rand_range(-0.4, 0.4), 0.1, 1.0)
				var ns: float = clamp(s + rand_range(-0.4, 0.4), 0.0, 1.0)
				generated_colors.append(Color.from_hsv(h, ns, nv))
				
		2: # Analogous (Neighboring)
			# Generate 'steps' colors spread around the hue circle
			for i in range(steps):
				# Spread hue by small increments
				var hue_offset: float = (i + 1) * 0.05 + rand_range(-0.02, 0.02)
				var new_h: float = fmod(h + hue_offset, 1.0)
				
				# Slight variation in S and V to keep it natural
				var new_s: float = clamp(s + rand_range(-0.1, 0.1), 0.0, 1.0)
				var new_v: float = clamp(v + rand_range(-0.1, 0.1), 0.0, 1.0)
				
				generated_colors.append(Color.from_hsv(new_h, new_s, new_v))
				
			# Also generate the "negative" analogous (counter-clockwise)
			for i in range(steps):
				var hue_offset: float = (i + 1) * 0.05 + rand_range(-0.02, 0.02)
				var new_h: float = fmod(h - hue_offset + 1.0, 1.0)
				var new_s: float = clamp(s + rand_range(-0.1, 0.1), 0.0, 1.0)
				var new_v: float = clamp(v + rand_range(-0.1, 0.1), 0.0, 1.0)
				
				generated_colors.append(Color.from_hsv(new_h, new_s, new_v))

		3: # Complementary 
			var comp_h: float = fmod(h + 0.5 + rand_range(-0.05, 0.05), 1.0)
			generated_colors.append(Color.from_hsv(comp_h, s, v))
			
			if steps > 1:
				generated_colors.append(Color.from_hsv(h, clamp(s * rand_range(0.5, 0.9), 0.0, 1.0), clamp(v * rand_range(0.6, 1.2), 0.0, 1.0)))
				generated_colors.append(Color.from_hsv(comp_h, clamp(s * rand_range(0.5, 0.9), 0.0, 1.0), clamp(v * rand_range(0.6, 1.2), 0.0, 1.0)))
				
		4: # Triadic 
			var t1: float = fmod(h + 0.333 + rand_range(-0.05, 0.05), 1.0)
			var t2: float = fmod(h + 0.666 + rand_range(-0.05, 0.05), 1.0)
			
			generated_colors.append(Color.from_hsv(t1, clamp(s+rand_range(-0.1,0.1), 0, 1), clamp(v+rand_range(-0.1,0.1), 0, 1)))
			generated_colors.append(Color.from_hsv(t2, clamp(s+rand_range(-0.1,0.1), 0, 1), clamp(v+rand_range(-0.1,0.1), 0, 1)))
			
			if steps > 2:
				generated_colors.append(Color.from_hsv(t1, clamp(s * rand_range(0.4, 0.8), 0.0, 1.0), clamp(v * rand_range(0.6, 1.1), 0.0, 1.0)))
				generated_colors.append(Color.from_hsv(t2, clamp(s * rand_range(0.4, 0.8), 0.0, 1.0), clamp(v * rand_range(0.6, 1.1), 0.0, 1.0)))
				
		5: # Split Complementary
			var sc1: float = fmod(h + 0.416 + rand_range(-0.05, 0.05), 1.0)
			var sc2: float = fmod(h + 0.583 + rand_range(-0.05, 0.05), 1.0)
			
			generated_colors.append(Color.from_hsv(sc1, clamp(s+rand_range(-0.1,0.1), 0, 1), clamp(v+rand_range(-0.1,0.1), 0, 1)))
			generated_colors.append(Color.from_hsv(sc2, clamp(s+rand_range(-0.1,0.1), 0, 1), clamp(v+rand_range(-0.1,0.1), 0, 1)))
			
			if steps > 2:
				generated_colors.append(Color.from_hsv(sc1, clamp(s * 0.7, 0.0, 1.0), clamp(v * rand_range(0.8, 1.2), 0.0, 1.0)))
				generated_colors.append(Color.from_hsv(sc2, clamp(s * 0.7, 0.0, 1.0), clamp(v * rand_range(0.8, 1.2), 0.0, 1.0)))

	return generated_colors


### SPATIAL UTILITIES ###
static func get_basis_from_normal(normal_vec: Vector3) -> Basis:
	var basis_y: Vector3 = normal_vec.normalized()
	var cross_vec: Vector3 = Vector3.UP.cross(basis_y)

	if cross_vec.length_squared() < 0.0001:
		cross_vec = Vector3.RIGHT.cross(basis_y)
	
	var basis_x: Vector3 = cross_vec.normalized()
	var basis_z: Vector3 = basis_y.cross(basis_x).normalized()
	
	return Basis(basis_x, basis_y, basis_z)

static func intersect_ray_with_plane(ray_origin: Vector3, ray_dir: Vector3, plane_normal: Vector3, plane_point: Vector3):
	var denom: float = plane_normal.dot(ray_dir)
	if abs(denom) < 0.0001:
		return null
	var d: float = plane_normal.dot(plane_point - ray_origin) / denom
	return ray_origin + ray_dir * d

static func flip_camera_view(camera_node: Camera) -> void:
	var camera_transform: Transform = camera_node.transform
	camera_transform.basis.x *= -1
	camera_node.transform = camera_transform


### COORDINATE CONVERSIONS ###
static func world_to_lnz_delta(world_delta: Vector3, pixel_world_size: float, engine_scale: float) -> Vector3:
	var lnz_scale: float = engine_scale / 255.0
	var lnz_delta_raw: Vector3 = world_delta / (pixel_world_size * lnz_scale)
	lnz_delta_raw.y *= -1.0 # Invert Y for LNZ format
	return Vector3(round(lnz_delta_raw.x), round(lnz_delta_raw.y), round(lnz_delta_raw.z))

static func lnz_to_world_delta(lnz_delta: Vector3, pixel_world_size: float, engine_scale: float) -> Vector3:
	var lnz_scale: float = engine_scale / 255.0
	var world_delta: Vector3 = lnz_delta
	world_delta.y *= -1.0 # Invert Y back to world format
	return world_delta * (pixel_world_size * lnz_scale)


### SIZE CONVERSIONS ###
static func visual_size_to_lnz_size(target_visual: float, is_addball: bool, engine_scale: float, bhd_size: int = 0, enl_x: float = 100.0, enl_y: float = 0.0, is_anchored: bool = false) -> int:
	# Converts a visual float size back to a raw LNZ integer size
	if engine_scale <= 0.0:
		return 0
	
	var req_total: float = (target_visual / (engine_scale / 255.0)) + 2.0
	req_total = (req_total - enl_y) / (enl_x / 100.0)
		
	return int(round(req_total - bhd_size))

static func lnz_to_visual_size(lnz_size: int, is_addball: bool, engine_scale: float, bhd_size: int = 0, enl_x: float = 100.0, enl_y: float = 0.0, is_anchored: bool = false) -> float:
	# Converts a raw LNZ integer size to a visual float size
	if engine_scale <= 0.0:
		return 0.0
	
	var total: float = lnz_size + bhd_size
	total = total * (enl_x / 100.0) + enl_y
	return (total - 2.0) * (engine_scale / 255.0)

static func snap_visual_size(target_visual: float, is_addball: bool, engine_scale: float, bhd_size: int = 0, enl_x: float = 100.0, enl_y: float = 0.0, is_anchored: bool = false) -> float:
	# Takes a visual size, converts to LNZ, snaps to even, converts back to visual size, and returns snapped value
	if engine_scale <= 0.0:
		return 0.0
	
	var final_lnz: int = visual_size_to_lnz_size(target_visual, is_addball, engine_scale, bhd_size, enl_x, enl_y, false)
	var current_base_size: float = bhd_size + final_lnz
	
	current_base_size = floor(current_base_size * (enl_x / 100.0)) + enl_y
		
	var offset: float = 2.0
	var snapped: float = round((current_base_size - offset) * (engine_scale / 255.0))
	snapped -= 1.0 - fmod(snapped, 2.0) # Apply LNZ's native snapping behavior
	return snapped

static func lnz_to_visual_size_snapped(lnz_size: float, engine_scale: float) -> float:
	# Converts raw LNZ size to visual float size with even-snapping
	if engine_scale <= 0.0:
		return 0.0
	var s = max(1, round((lnz_size - 2.0) * (engine_scale / 255.0)))
	s -= 1.0 - fmod(s, 2.0)
	return max(1.0, s)


### PATTERN & PAINTBALL UTILITIES ###
static func generate_surface_walk(start_pos: Vector3, center: Vector3, step_scale_radius: float, steps: int, walk_spread: float) -> Array:
	var path: Array = []
	var curr_pos: Vector3 = start_pos
	var actual_dist: float = (start_pos - center).length()
	if actual_dist == 0:
		actual_dist = 1.0
		curr_pos = center + Vector3.UP
		
	var dir: Vector3 = Vector3(rand_range(-1.0, 1.0), rand_range(-1.0, 1.0), rand_range(-1.0, 1.0)).normalized()
	
	for _s in range(steps):
		var normal: Vector3 = (curr_pos - center).normalized()
		var tangent: Vector3 = (dir - normal * dir.dot(normal)).normalized()
		
		dir = (tangent + Vector3(rand_range(-0.5, 0.5), rand_range(-0.5, 0.5), rand_range(-0.5, 0.5))).normalized()
		
		var step_dist: float = step_scale_radius * rand_range(1.0, 2.5) * walk_spread
		curr_pos += tangent * step_dist
		curr_pos = center + (curr_pos - center).normalized() * actual_dist
		
		path.append(curr_pos)
		
	return path

static func calculate_gray_scott_grid(size: int, iterations: int, diff_a: float, diff_b: float, feed: float, kill: float, timestep: float) -> Array:
	var total_cells: int = size * size
	var grid_a: PoolRealArray = PoolRealArray()
	var grid_b: PoolRealArray = PoolRealArray()
	grid_a.resize(total_cells)
	grid_b.resize(total_cells)
	
	for i in range(total_cells): 
		grid_a[i] = 1.0
		grid_b[i] = 0.0
	grid_b[(size/2) * size + (size/2)] = 1.0
	
	var next_a: PoolRealArray = PoolRealArray()
	var next_b: PoolRealArray = PoolRealArray()
	next_a.resize(total_cells)
	next_b.resize(total_cells)
	
	for _t in range(iterations):
		for x in range(1, size - 1):
			for y in range(1, size - 1):
				var i: int = y * size + x
				var a: float = grid_a[i]
				var b: float = grid_b[i]
				
				var lp_a: float = (grid_a[i-1] + grid_a[i+1] + grid_a[i-size] + grid_a[i+size]) - 4 * a
				var lp_b: float = (grid_b[i-1] + grid_b[i+1] + grid_b[i-size] + grid_b[i+size]) - 4 * b
				var r: float = a * b * b
				
				next_a[i] = clamp(a + (diff_a * lp_a - r + feed * (1.0 - a)) * timestep, 0.0, 1.0)
				next_b[i] = clamp(b + (diff_b * lp_b + r - (kill + feed) * b) * timestep, 0.0, 1.0)
		
		for i in range(total_cells):
			grid_a[i] = next_a[i]
			grid_b[i] = next_b[i]
	
	var final_grid: Array = []
	final_grid.resize(total_cells)
	for i in range(total_cells):
		final_grid[i] = {"a": grid_a[i], "b": grid_b[i]}
	
	grid_a.resize(0)
	grid_b.resize(0)
	next_a.resize(0)
	next_b.resize(0)
	
	return final_grid

static func parse_lsystem_rules(rules_text: String) -> Dictionary:
	var rules: Dictionary = {}
	var lines: PoolStringArray = rules_text.split("\n", false)
	for line in lines:
		var line_str: String = line
		var parts: PoolStringArray = line_str.split("=", false, 1)
		if parts.size() == 2:
			var key: String = parts[0].strip_edges()
			var value: String = parts[1].strip_edges()
			if not key.empty():
				rules[key] = value
	return rules

static func generate_lsystem_string(axiom: String, rules: Dictionary, iterations: int) -> String:
	if iterations > 15:
		print("[WARNING] LnzLiveUtils: generate_lsystem_string: iterations capped at 15 (was %d)" % iterations)
		iterations = 15
	var current_string: String = axiom
	var expected_len: int = axiom.length()
	for i in range(iterations):
		expected_len *= 2
		if expected_len > 5 * 1024 * 1024:
			print("[WARNING] LnzLiveUtils: generate_lsystem_string: expected output exceeds 5 MB, capping at %d iterations." % i)
			iterations = i
			break
	for _i in range(iterations):
		var next_parts: PoolStringArray = PoolStringArray()
		for char_idx in range(current_string.length()):
			var current_char: String = current_string[char_idx]
			if rules.has(current_char):
				for rule_char in rules[current_char]:
					next_parts.append(rule_char)
			else:
				next_parts.append(current_char)
		current_string = next_parts.join("")
		next_parts.resize(0)
		if current_string.length() > 5 * 1024 * 1024:
			print("[WARNING] LnzLiveUtils: generate_lsystem_string: string too large, capping iterations.")
			break
	return current_string

static func generate_random_lsystem() -> Dictionary:
	var variables: Array = ["F", "G", "A", "B", "X"]
	var constants: Array = ["+", "-"]
	var all_chars: Array = variables + constants

	var axiom: String = variables[randi() % variables.size()]
	var rules: Dictionary = {}
	var num_rules: int = 2 + randi() % 2 
	
	variables.shuffle()
	
	for i in range(num_rules):
		var key: String = variables[i]
		var value: String = ""
		var value_length: int = 3 + randi() % 5
		
		var current_len: int = 0
		while current_len < value_length:
			if randf() < 0.2 and current_len < value_length - 2:
				value += "[" + all_chars[randi() % all_chars.size()] + "]"
				current_len += 3
			else:
				value += all_chars[randi() % all_chars.size()]
				current_len += 1
		
		rules[key] = value

	var rule_lines: Array = []
	for key in rules:
		var str_key: String = key
		rule_lines.append(str_key + "=" + rules[str_key])
	
	var rules_pool: PoolStringArray = PoolStringArray(rule_lines)
	var rules_text: String = rules_pool.join("\n")
	rules_pool.resize(0) 

	return {"axiom": axiom, "rules_text": rules_text}


### IMAGE/MASKING UTILITIES ###
static func compute_distance_transform(mask: Array, size: int) -> Array:
	var dists: Array = []
	dists.resize(size * size)
	for i in range(dists.size()):
		if not mask[i]:
			dists[i] = 0.0
			continue
		
		var x: int = i % size
		var y: int = i / size
		var min_d_sq: float = 10000.0
		for my in range(size):
			var dy = y - my
			for mx in range(size):
				if not mask[my * size + mx]:
					var dx = x - mx
					var d_sq = dx * dx + dy * dy
					if d_sq < min_d_sq:
						min_d_sq = d_sq

		var min_d = sqrt(min_d_sq)
		min_d = min(min_d, min(x + 0.5, min(y + 0.5, min(size - 1 - x + 0.5, size - 1 - y + 0.5))))
		dists[i] = min_d
	return dists

static func verify_palette_compatibility(bmp_palette: Array, palette: Array) -> float:
	var total_diff: float = 0.0
	var samples: int = 0
	for i in range(0, 256, 10):
		if i == 0:
			continue
		if i < bmp_palette.size() and i < palette.size():
			var bmp_col: Color = bmp_palette[i]
			var petz_col: Color = palette[i]
			total_diff += abs(bmp_col.r - petz_col.r) + abs(bmp_col.g - petz_col.g) + abs(bmp_col.b - petz_col.b)
			samples += 1
	
	return total_diff / float(samples)

static func get_bmp_dimensions(path: String) -> Dictionary:
	var result: Dictionary = {"width": 0, "height": 0}
	var f: File = File.new()
	if f.open(path, File.READ) != OK:
		return result
	
	if f.get_len() < 54:
		f.close()
		return result
	
	if f.get_8() != 66 or f.get_8() != 77:
		f.close()
		return result
	
	f.seek(10)
	var pixel_offset: int = f.get_32()
	
	f.seek(14)
	var header_size: int = f.get_32()
	
	var w: int = 0
	var h: int = 0
	
	if header_size == 12:
		w = f.get_16()
		h = f.get_16()
	elif header_size >= 40:
		w = f.get_32()
		h = f.get_32()
	
	f.close()
	
	result["width"] = w
	result["height"] = abs(h)
	return result

static func get_texture_dimensions(path: String) -> Dictionary:
	var result: Dictionary = {"width": 0, "height": 0}
	
	if path.begins_with("res://resources/textures/"):
		var atlas_key: String = path.get_file().get_basename()
		var manifest = _load_atlas_manifest()
		if manifest.has(atlas_key.to_lower()):
			result["width"] = manifest[atlas_key.to_lower()].get("w", 0)
			result["height"] = manifest[atlas_key.to_lower()].get("h", 0)
			return result
	
	if not path.begins_with("res://"):
		return result
	
	var texture = ResourceLoader.load(path)
	if texture == null:
		return result
	if texture is Texture:
		result["width"] = texture.get_width()
		result["height"] = texture.get_height()
	return result

static func _load_atlas_manifest() -> Dictionary:
	var cache_key = "atlas_manifest_cache"
	var cache = Engine.get_meta(cache_key)
	if cache != null:
		return cache

	var manifest := {}
	var f := File.new()
	if f.open(ATLAS_MANIFEST_PATH, File.READ) == OK:
		var json_text := f.get_as_text()
		f.close()
		var parsed = JSON.parse(json_text)
		if parsed.result is Dictionary:
			for key in parsed.result:
				var lower_key = str(key).to_lower()
				manifest[lower_key] = parsed.result[key]
	elif ResourceLoader.exists(ATLAS_MANIFEST_PATH):
		var res = ResourceLoader.load(ATLAS_MANIFEST_PATH)
		if res is Dictionary:
			for key in res:
				var lower_key = str(key).to_lower()
				manifest[lower_key] = res[key]

	Engine.set_meta(cache_key, manifest)
	return manifest

static func clear_atlas_manifest_cache() -> void:
	if Engine.has_meta("atlas_manifest_cache"):
		Engine.remove_meta("atlas_manifest_cache")

static func validate_8bit_bmp(path: String) -> Dictionary:
	var f: File = File.new()
	if f.open(path, File.READ) != OK:
		return {"valid": false, "reason": "Could not open file"}
		
	if f.get_len() < 54:
		f.close()
		return {"valid": false, "reason": "File too small"}
	
	if f.get_8() != 66 or f.get_8() != 77:
		f.close()
		return {"valid": false, "reason": "Not a BMP file"}
	
	f.seek(14)
	var _header_size: int = f.get_32()
	
	f.seek(28)
	var bpp: int = f.get_16()
	f.close()
	
	if bpp != 8:
		return {"valid": false, "reason": "Not an 8-bit BMP (BPP: " + str(bpp) + ")"}
		
	return {"valid": true}

# Petz resolves BMP resources by filename, independent of the Windows art path.
static func texture_filename(path: String) -> String:
	return path.replace("\\", "/").get_file()

# Each imported LNZ has its own resource folder; BMP names and LNZ remain intact.
static func imported_texture_directory(lnz_path: String) -> String:
	if lnz_path.empty(): return ""
	return lnz_path.get_base_dir().plus_file("textures").plus_file(lnz_path.get_file())

static func find_texture_file(directory: String, texture_path: String) -> String:
	if directory.empty(): return ""
	var filename: String = texture_filename(texture_path)
	var dir: Directory = Directory.new()
	if dir.file_exists(directory.plus_file(filename)):
		return directory.plus_file(filename)
	if dir.open(directory) != OK: return ""
	dir.list_dir_begin(true, true)
	var entry: String = dir.get_next()
	var result: String = ""
	while not entry.empty():
		if not dir.current_is_dir() and entry.to_lower() == filename.to_lower():
			result = directory.plus_file(entry)
			break
		entry = dir.get_next()
	dir.list_dir_end()
	return result

static func resolve_user_texture(texture_path: String, lnz_path: String = "") -> String:
	var path: String = find_texture_file(imported_texture_directory(lnz_path), texture_path)
	if not path.empty(): return path
	if not lnz_path.empty():
		path = find_texture_file(lnz_path.get_base_dir().plus_file("textures"), texture_path)
		if not path.empty(): return path
		var dir: String = lnz_path.get_base_dir()
		while not dir.empty():
			path = find_texture_file(dir.plus_file("textures"), texture_path)
			if not path.empty(): return path
			var parent: String = dir.get_base_dir()
			if parent == dir: break
			dir = parent
	return find_texture_file("user://resources/textures", texture_path)

static func load_raw_8bit_bmp(path: String, is_babyz_mode: bool = false, debug: bool = false, custom_lnz_palette: Array = []):
	var f: File = File.new()
	if f.open(path, File.READ) != OK:
		return {}
		
	if f.get_len() < 54:
		f.close()
		return {}
	
	f.seek(0)
	if f.get_8() != 66 or f.get_8() != 77: 
		f.close()
		return {}
	
	f.seek(10)
	var pixel_offset: int = f.get_32()
	
	f.seek(14)
	var _header_size: int = f.get_32()
	
	var w: int = 0
	var h_raw: int = 0
	var bpp: int = 0
	
	if _header_size == 12:
		w = f.get_16()
		h_raw = f.get_16()
		f.seek(24)
		bpp = f.get_16()
	elif _header_size >= 40:
		w = f.get_32()
		h_raw = f.get_32()
		f.seek(28)
		bpp = f.get_16()
		f.seek(30)
		if f.get_32() != 0:
			print("[WARNING] load_raw_8bit_bmp: Compressed BMPs not supported: ", path)
			f.close()
			return {}
	else:
		f.close()
		return {}

	f.seek(14 + _header_size) 
	var bmp_palette: Array = []
	
	if debug:
		print("[DEBUG] BMP Import - Dumping first 5 palette entries for: ", path)
		
	f.seek(46)
	var colors_used: int = f.get_32()
	var palette_entry_count: int = colors_used if (colors_used > 0 and colors_used < 256) else 256
	
	f.seek(14 + _header_size)
	var max_possible_entries: int = (pixel_offset - (14 + _header_size)) / 4
	var palette_limit: int = min(palette_entry_count, max_possible_entries)
	
	var palette_bytes: PoolByteArray = f.get_buffer(palette_limit * 4)
	if palette_bytes.size() < palette_limit * 4:
		palette_limit = palette_bytes.size() / 4
	for i in range(palette_limit):
		var base: int = i * 4
		var b: int = int(palette_bytes[base])
		var g: int = int(palette_bytes[base + 1])
		var r: int = int(palette_bytes[base + 2])
		bmp_palette.append(Color(r/255.0, g/255.0, b/255.0))
		
		if debug and i < 5:
			print("  Entry ", i, ": (R:", r, " G:", g, " B:", b, ")")
	
	var h: int = abs(h_raw)
	var is_bottom_up: bool = (h_raw > 0)
	
	if bpp != 8:
		f.close()
		return {}
	
	if w <= 0 or h <= 0 or w > 16384 or h > 16384:
		print("[WARNING] lnzlive_utils: BMP dimensions out of range: ", w, "x", h)
		f.close()
		return {}
		
	f.seek(pixel_offset)
	var row_size: int = int((w + 3) / 4) * 4
	var pixel_data_size: int = row_size * h
	var raw_pixels: PoolByteArray = f.get_buffer(pixel_data_size)
	f.close()
	
	if raw_pixels.size() < pixel_data_size:
		print("[WARNING] load_raw_8bit_bmp: Truncated pixel data: ", path)
		return {}
	
	var index_data: PoolByteArray = PoolByteArray()
	if not is_bottom_up:
		if row_size == w:
			index_data = raw_pixels
		else:
			for i in range(h):
				var start: int = i * row_size
				index_data.append_array(raw_pixels.subarray(start, start + w - 1))
	else:
		for i in range(h - 1, -1, -1):
			var start: int = i * row_size
			index_data.append_array(raw_pixels.subarray(start, start + w - 1))

	var target_tex: Texture = BABYZ_PALETTE if is_babyz_mode else DEFAULT_PALETTE
	var target_palette: Array = extract_palette_from_rampimg(target_tex)

	var decision: Dictionary = get_texture_load_action(bmp_palette, target_palette, custom_lnz_palette)

	if debug:
		print("[DEBUG] Palette difference score: ", decision)

	if decision["action"] == "quantize":
		if debug:
			print("[INFO] Palette mismatch detected. Requantizing: ", path)
		var new_index_data: PoolByteArray = requantize_bmp_data(index_data, bmp_palette, decision["target_palette"])
		index_data.resize(0)
		index_data = new_index_data

	if debug:
		var unique_indices: Dictionary = {}
		for idx in index_data:
			unique_indices[idx] = true

		print("[DEBUG] BMP Import - File: ", path)
		print("[DEBUG] - Detected unique palette indices in file: ", unique_indices.keys().size())
		print("[DEBUG] - Contains Magenta (253)?: ", unique_indices.has(253))

	return { "w": w, "h": h, "data": index_data }

static func extract_palette_from_rampimg(tex: Texture, use_cache: bool = true) -> Array:
	if use_cache and tex != null and tex.get("resource_path") != "":
		var cache_key: String = "palette_extract_" + str(hash(tex.resource_path))
		if Engine.has_meta(cache_key):
			return Engine.get_meta(cache_key)
	var img: Image = tex.get_data()
	if img == null:
		print("[ERROR] extract_palette_from_rampimg: Texture data is null!")
		return []
		
	img.lock()
	var pal: Array = []
	for i in range(256):
		pal.append(img.get_pixel(i, 0))
	img.unlock()
	if use_cache and tex != null and tex.get("resource_path") != "":
		Engine.set_meta("palette_extract_" + str(hash(tex.resource_path)), pal)
	return pal

static func clear_palette_cache() -> void:
	var keys_to_remove = []
	for key in Engine.get_meta_list():
		if str(key).begins_with("palette_extract_"):
			keys_to_remove.append(key)
	for key in keys_to_remove:
		Engine.remove_meta(key)

static func get_texture_load_action(bmp_palette: Array, default_palette: Array, custom_lnz_palette: Array = []) -> Dictionary:
	var default_diff: float = verify_palette_compatibility(bmp_palette, default_palette)

	if default_diff < 1.0:
		return { "action": "use_as_is", "target_palette": default_palette }

	if custom_lnz_palette.size() > 0:
		var custom_diff: float = verify_palette_compatibility(bmp_palette, custom_lnz_palette)

		if custom_diff < 1.0:
			return { "action": "use_as_is", "target_palette": custom_lnz_palette }

	var target: Array = custom_lnz_palette if custom_lnz_palette.size() > 0 else default_palette
	return { "action": "quantize", "target_palette": target }

static func resolve_palette_resource(palette_name, is_babyz_mode: bool, preloader: ResourcePreloader = null) -> Texture:
	var pal_texture: Texture = null
	var default_palette: Texture = DEFAULT_PALETTE
	if is_babyz_mode:
		default_palette = BABYZ_PALETTE

	if palette_name != null and palette_name != "":
		var user_res_path = "user://resources/palettes".plus_file(palette_name)
		var res_res_path = "res://resources/palettes".plus_file(palette_name)

		if ResourceLoader.exists(user_res_path):
			pal_texture = ResourceLoader.load(user_res_path)
		elif ResourceLoader.exists(res_res_path):
			pal_texture = ResourceLoader.load(res_res_path)
		else:
			if not preloader:
				var tree = Engine.get_main_loop()
				if tree:
					var root_node = tree.get_root()
					if root_node:
						preloader = root_node.get_node_or_null("Root/ResourcePreloader")
			var lookup_key = "palette_" + palette_name.to_lower()
			if preloader and preloader.has_resource(lookup_key):
				pal_texture = preloader.get_resource(lookup_key)

	if pal_texture == null:
		pal_texture = default_palette

	return pal_texture

static func get_custom_palette_array(pet_node: Node, is_babyz_mode: bool = false) -> Array:
	var custom_palette: Array = []
	if not pet_node or not pet_node.lnz or not pet_node.lnz.palette:
		return custom_palette

	var pal_name: String = pet_node.lnz.palette
	var pal_texture: Texture = resolve_palette_resource(pal_name, is_babyz_mode)
	if pal_texture:
		custom_palette = extract_palette_from_rampimg(pal_texture)

	return custom_palette

static func requantize_bmp_data(raw_data: PoolByteArray, bmp_palette: Array, target_palette: Array) -> PoolByteArray:
	var lut: PoolByteArray = PoolByteArray()
	lut.resize(256)
	for i in range(bmp_palette.size()):
		var best_idx: int = 10
		var min_dist: float = 1000000.0
		var col1: Color = bmp_palette[i]
		for j in range(10, target_palette.size()):
			var col2: Color = target_palette[j]
			var dr: float = col1.r - col2.r
			var dg: float = col1.g - col2.g
			var db: float = col1.b - col2.b
			var d: float = dr * dr + dg * dg + db * db
			if d < min_dist:
				min_dist = d
				best_idx = j
		lut[i] = best_idx
		
	var new_data: PoolByteArray = PoolByteArray()
	new_data.resize(raw_data.size())
	for i in range(raw_data.size()):
		new_data[i] = lut[raw_data[i]]
	
	lut.resize(0)
	return new_data


### COLOR UTILITIES ###
static func get_luminance(color: Color) -> float:
	return 0.2126 * color.r + 0.7152 * color.g + 0.0722 * color.b

static func get_saturation(color: Color) -> float:
	var max_c: float = max(color.r, max(color.g, color.b))
	var min_c: float = min(color.r, min(color.g, color.b))
	if max_c == 0.0:
		return 0.0
	return (max_c - min_c) / max_c

static func get_hue(color: Color) -> float:
	var max_c: float = max(color.r, max(color.g, color.b))
	var min_c: float = min(color.r, min(color.g, color.b))
	var delta: float = max_c - min_c
	if delta == 0.0:
		return 0.0
	var h: float = 0.0
	if max_c == color.r:
		h = fmod((color.g - color.b) / delta, 6.0)
	elif max_c == color.g:
		h = fmod(((color.b - color.r) / delta) + 2.0, 6.0)
	elif max_c == color.b:
		h = fmod(((color.r - color.g) / delta) + 4.0, 6.0)
	h *= 60.0
	if h < 0.0:
		h += 360.0
	return h

static func darken_color(color: Color, factor: float) -> Color:
	return Color(
		clamp(color.r * factor, 0.0, 1.0),
		clamp(color.g * factor, 0.0, 1.0),
		clamp(color.b * factor, 0.0, 1.0),
		color.a
	)

static func lighten_color(color: Color, factor: float) -> Color:
	return Color(
		clamp(color.r / factor, 0.0, 1.0),
		clamp(color.g / factor, 0.0, 1.0),
		clamp(color.b / factor, 0.0, 1.0),
		color.a
	)

static func clamp_color_within_range(base_color: Color, factor: float, min_factor: float) -> Color:
	var result = darken_color(base_color, factor)
	var min_c = darken_color(base_color, min_factor)
	var max_c = lighten_color(base_color, factor)
	return Color(
		clamp(result.r, min_c.r, max_c.r),
		clamp(result.g, min_c.g, max_c.g),
		clamp(result.b, min_c.b, max_c.b),
		result.a
	)


static func save_config(section: String, values: Dictionary, path: String) -> int:
	var config: ConfigFile = ConfigFile.new()
	var err: int = config.load(path)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		print("[WARNING] LnzLiveUtils: error loading existing config for save: ", err)
		return err

	for key in values.keys():
		config.set_value(section, key, values[key])

	var save_err: int = config.save(path)
	if save_err != OK:
		print("[WARNING] LnzLiveUtils: failed to save config to %s (Error: %s)" % [path, save_err])
	return save_err

static func load_config(section: String, path: String) -> Dictionary:
	var result: Dictionary = {}
	var config: ConfigFile = ConfigFile.new()
	var err: int = config.load(path)
	if err != OK:
		return result

	if not config.has_section(section):
		return result

	for key in config.get_section_keys(section):
		result[key] = config.get_value(section, key)
	return result

### WEB UTILITIES ###
static func web_file_dialog(accept_extensions: String) -> void:
	JavaScript.eval("""
	window.fileUploadData = {}

	let el = document.createElement("input");
	el.type = "file"
	el.accept = '""" + accept_extensions + """'
	el.addEventListener("change", (e) => {
	  if (e.target.files.length > 0) {
		let file = e.target.files[0]
		window.fileUploadData.name = file.name

		let reader = new FileReader()
		reader.readAsArrayBuffer(file)
		reader.onloadend = (ev) => {
		  window.fileUploadData.blob = ev.target.result
		}
	  }
	})
	el.click()
	""")

static func get_web_file_blob() -> Object:
	return JavaScript.eval("window.fileUploadData.blob")

static func get_web_file_name() -> String:
	var name = JavaScript.eval("window.fileUploadData.name")
	return name if name != null else ""

static func web_download_text(filename: String, content: String) -> void:
	var escaped = content.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"').replace("\n", "\\n")
	var safe_filename = filename.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")
	var js_code = """
	var element = document.createElement('a');
	element.setAttribute('href', 'data:text/plain;charset=utf-8,' + encodeURIComponent('""" + escaped + """'));
	element.setAttribute('download', '""" + safe_filename + """');
	element.style.display = 'none';
	document.body.appendChild(element);
	element.click();
	document.body.removeChild(element);
	"""
	JavaScript.eval(js_code)

static func web_download_json(filename: String, content: String) -> void:
	var base64_content: String = Marshalls.raw_to_base64(content.to_utf8())
	var safe_filename = filename.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")
	var js_code = """
	var element = document.createElement('a');
	element.setAttribute('href', 'data:application/json;base64,' + '""" + base64_content + """');
	element.setAttribute('download', '""" + safe_filename + """');
	element.style.display = 'none';
	document.body.appendChild(element);
	element.click();
	document.body.removeChild(element);
	"""
	JavaScript.eval(js_code)

static func web_prompt_import_text(callback_target: Object, callback_method: String) -> void:
	var js_code = """
	var input = document.createElement('input');
	input.type = 'file';
	input.accept = 'text/plain,.lnz,.json,.bmp,.png';
	input.onchange = e => { 
	   var file = e.target.files[0]; 
	   var reader = new FileReader();
	   reader.readAsText(file,'UTF-8');
	   reader.onload = readerEvent => {
		   var content = readerEvent.target.result;
		   window.godotTextImport(content);
	   }
	}
	input.click();
	"""
	var cb = JavaScript.create_callback(callback_target, callback_method)
	JavaScript.get_interface("window").godotTextImport = cb
	JavaScript.eval(js_code)

static func get_lnz_text_edit(root_node: Node) -> Node:
	return root_node.get_node_or_null(PATH_TEXTEDIT)

static func get_pet_view_container(root_node: Node) -> Node:
	return root_node.get_node_or_null(PATH_PETVIEW)

static func get_pet_node(root_node: Node, node_name: String = "") -> Node:
	if node_name != "":
		var full_path: String = PATH_PETROOT + "/" + node_name
		var result: Node = root_node.get_node_or_null(full_path)
		if result != null:
			return result
		return null
	var result: Node = root_node.get_node_or_null(PATH_PETROOT)
	if result != null:
		return result
	return root_node.get_node_or_null("Root/PetRoot")

static func queue_free_safe(node: Node) -> void:
	if is_instance_valid(node):
		node.queue_free()

static func color_from_index(index: int, palette: Array) -> Color:
	if index >= 0 and index < palette.size():
		return palette[index]
	return Color.white

static func export_json_preset(settings_dict: Dictionary, preset_name: String, callback_target: Node, callback_method: String, exporter_name: String = "LnzLive") -> void:
	settings_dict["exporter"] = exporter_name
	var json_string: String = JSON.print(settings_dict, "  ")
	var filename: String = str(preset_name, "_", OS.get_unix_time(), ".json")
	
	if OS.has_feature("HTML5"):
		var safe_filename = filename.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")
		var base64_content: String = Marshalls.raw_to_base64(json_string.to_utf8())
		var js_code: String = """
		var element = document.createElement('a');
		element.setAttribute('href', 'data:application/json;base64,' + '""" + base64_content + """');
		element.setAttribute('download', '""" + safe_filename + """');
		element.style.display = 'none';
		document.body.appendChild(element);
		element.click();
		document.body.removeChild(element);
		"""
		JavaScript.eval(js_code)
	else:
		var file_dialog: FileDialog = FileDialog.new()
		file_dialog.window_title = "Export " + preset_name + " Preset"
		file_dialog.mode = FileDialog.MODE_SAVE_FILE
		file_dialog.access = FileDialog.ACCESS_FILESYSTEM
		file_dialog.filters = ["*.json ; JSON Preset"]
		file_dialog.rect_min_size = Vector2(400, 400)
		file_dialog.current_file = filename
		file_dialog.connect("file_selected", callback_target, callback_method)
		file_dialog.connect("popup_hide", callback_target, "_on_file_dialog_closed")
		if is_instance_valid(callback_target):
			callback_target.add_child(file_dialog)
		file_dialog.popup_centered_ratio(0.6)

static func load_json_preset(file_path: String) -> Dictionary:
	var result: Dictionary = {}
	var file: File = File.new()
	if file.open(file_path, File.READ) == OK:
		var text: String = file.get_as_text()
		file.close()
		var json_res = JSON.parse(text)
		if json_res.error == OK and typeof(json_res.result) == TYPE_DICTIONARY:
			result = json_res.result
	return result

static func ensure_web_ref_dir() -> void:
	JavaScript.eval("""
	if (!window.fileUploadData) window.fileUploadData = {}
	""")

static func web_upload_image(dest_dir: String, callback_target: Object, callback_method: String) -> void:
	var safe_dest_dir = dest_dir.replace("\\", "\\\\").replace("'", "\\'").replace('"', '\\"').replace("\n", "\\n").replace("\r", "\\r")
	var js_code = """
	window.refUploadData = {}
	var el = document.createElement("input");
	el.type = "file"
	el.accept = '.png,.jpg,.jpeg,.gif'
	el.addEventListener("change", (e) => {
	  if (e.target.files.length > 0) {
		let file = e.target.files[0]
		window.refUploadData.name = file.name
		let reader = new FileReader()
		reader.readAsArrayBuffer(file)
		reader.onloadend = (ev) => {
		  window.refUploadData.blob = ev.target.result
		}
	  }
	})
	el.click()
	"""
	var cb = JavaScript.create_callback(callback_target, callback_method)
	JavaScript.get_interface("window").godotRefUpload = cb
	JavaScript.eval(js_code)

static func get_web_ref_blob() -> Object:
	return JavaScript.eval("window.refUploadData.blob")

static func get_web_ref_name() -> String:
	var name = JavaScript.eval("window.refUploadData.name")
	return name if name != null else ""

static func save_web_ref_to_disk(file_name: String, file_blob) -> int:
	var dir: Directory = Directory.new()
	var dest_dir: String = "user://resources/references/"
	var err: int = dir.make_dir_recursive(dest_dir)
	if err != OK:
		print("[ERROR] LnzLiveUtils: save_web_ref_to_disk: error creating dir: ", err)
		return err
	var dest_path: String = dest_dir + file_name
	var file: File = File.new()
	err = file.open(dest_path, File.WRITE)
	if err != OK:
		print("[ERROR] LnzLiveUtils: save_web_ref_to_disk: error opening file: ", err)
		return err
	file.store_buffer(file_blob)
	file.close()
	return OK

static func setup_preview_wrapper(parent_script: Object, le: Control, le_name: String) -> void:
	if not is_instance_valid(le):
		return
	var parent: Node = le.get_parent()

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.name = le_name + "Wrapper"
	hbox.size_flags_horizontal = 0
	hbox.add_constant_override("separation", 2)

	var pos: int = le.get_index()
	var orig_owner: Node = le.owner

	parent.remove_child(le)
	parent.add_child(hbox)
	parent.move_child(hbox, pos)

	hbox.add_child(le)
	if is_instance_valid(orig_owner):
		hbox.owner = orig_owner
	le.owner = orig_owner

	var preview_container: HBoxContainer = HBoxContainer.new()
	preview_container.name = le_name + "_Preview"
	preview_container.rect_min_size = Vector2(16, 0)
	hbox.add_child(preview_container)
	if is_instance_valid(orig_owner):
		preview_container.owner = orig_owner

	if not le.is_connected("text_changed", parent_script, "_on_color_list_text_changed"):
		le.connect("text_changed", parent_script, "_on_color_list_text_changed", [preview_container])

static func setup_relative_width(control: Control, char_count: int = 3) -> void:
	if not is_instance_valid(control):
		return
	if control is LineEdit:
		control.add_constant_override("minimum_spaces", 1)
	elif control is SpinBox:
		var inner_le: LineEdit = control.get_line_edit()
		if is_instance_valid(inner_le):
			inner_le.add_constant_override("minimum_spaces", 1)

	var font: Font = control.get_font("font") if control.has_method("get_font") else null
	var sample: String = ""
	for _i in range(max(1, char_count)):
		sample += "0"

	var text_width: float = float(char_count) * 8.0
	if font:
		text_width = font.get_string_size(sample).x

	var style_pad: float = 8.0
	if control.has_method("get_stylebox"):
		var sb: StyleBox = control.get_stylebox("normal")
		if sb:
			style_pad = max(6.0, sb.get_minimum_size().x + 2.0)

	var target_w: float = clamp(ceil(text_width + style_pad), 28.0, 128.0)
	control.rect_min_size.x = target_w
	control.rect_size.x = target_w
	control.set_meta("relative_char_count", char_count)

static func color_to_hsv(color: Color) -> Vector3:
	var h: float = 0.0
	var s: float = 0.0
	var v: float = 0.0
	var min_c: float = min(color.r, min(color.g, color.b))
	var max_c: float = max(color.r, max(color.g, color.b))
	var delta: float = max_c - min_c
	v = max_c
	if delta != 0.0:
		if max_c == color.r:
			h = fmod((color.g - color.b) / delta, 6.0)
		elif max_c == color.g:
			h = fmod((color.b - color.r) / delta + 2.0, 6.0)
		else:
			h = fmod((color.r - color.g) / delta + 4.0, 6.0)
		h = fmod(h, 6.0)
		if h < 0.0:
			h += 6.0
		h = h / 6.0
		s = delta / max_c
	else:
		s = 0.0
	return Vector3(h, s, v)

static func hsv_to_color(h: float, s: float, v: float) -> Color:
	var r: float = 0.0
	var g: float = 0.0
	var b: float = 0.0
	var hi: int = int(floor(h * 6.0)) % 6
	var f: float = (h * 6.0) - floor(h * 6.0)
	var p: float = v * (1.0 - s)
	var q: float = v * (1.0 - f * s)
	var t: float = v * (1.0 - (1.0 - f) * s)
	if hi == 0:
		r = v; g = t; b = p
	elif hi == 1:
		r = q; g = v; b = p
	elif hi == 2:
		r = p; g = v; b = t
	elif hi == 3:
		r = p; g = q; b = v
	elif hi == 4:
		r = t; g = p; b = v
	else:
		r = v; g = p; b = q
	return Color(r, g, b, 1.0)

static func color_distance_rgb(a: Color, b: Color) -> float:
	var dr: float = a.r - b.r
	var dg: float = a.g - b.g
	var db: float = a.b - b.b
	return sqrt(dr * dr + dg * dg + db * db)

class ColorSorter:
	static func cmp_hue(a: Array, b: Array) -> bool:
		var ca: Color = a[1]
		var cb: Color = b[1]
		return ca.h < cb.h

	static func cmp_sat(a: Array, b: Array) -> bool:
		var ca: Color = a[1]
		var cb: Color = b[1]
		return ca.s < cb.s

	static func cmp_val(a: Array, b: Array) -> bool:
		var ca: Color = a[1]
		var cb: Color = b[1]
		return ca.v < cb.v

	static func cmp_lum(a: Array, b: Array) -> bool:
		var ca: Color = a[1]
		var cb: Color = b[1]
		return 0.2126 * ca.r + 0.7152 * ca.g + 0.0722 * ca.b < 0.2126 * cb.r + 0.7152 * cb.g + 0.0722 * cb.b

static func get_sorted_palette_indices(colors: Array, sort_mode: String) -> Array:
	var indexed: Array = []
	for i in range(colors.size()):
		indexed.append([i, colors[i]])
	var sorter = ColorSorter.new()

	if sort_mode.begins_with("hue"):
		indexed.sort_custom(sorter, "cmp_hue")
	elif sort_mode.begins_with("saturation"):
		indexed.sort_custom(sorter, "cmp_sat")
	elif sort_mode.begins_with("value"):
		indexed.sort_custom(sorter, "cmp_val")
	elif sort_mode.begins_with("luminance"):
		indexed.sort_custom(sorter, "cmp_lum")

	if sort_mode.ends_with("_desc"):
		indexed.invert()

	var result: Array = []
	for entry in indexed:
		result.append(entry[0])
	return result

static func find_closest_color_index(colors: Array, target: Color) -> int:
	var best_idx: int = 0
	var best_dist: float = color_distance_rgb(colors[0], target)
	for i in range(1, colors.size()):
		var d = color_distance_rgb(colors[i], target)
		if d < best_dist:
			best_dist = d
			best_idx = i
	return best_idx

static func find_closest_color(colors: Array, target: Color) -> Color:
	var idx = find_closest_color_index(colors, target)
	return colors[idx]

static func visual_size_to_lnz_size_snapped(target_visual: float, engine_scale: float) -> float:
	if engine_scale <= 0.0:
		return 0.0
	var raw: int = int(((target_visual / engine_scale) + 2.0) * 256.0)
	var s: int = raw if raw > 0 else 1
	s -= 1 - (s & 1)
	return float(s if s > 0 else 1)

static func lnz_to_visual_size_fixedpoint(lnz_size: float, engine_scale: float) -> float:
	if engine_scale <= 0.0:
		return 0.0
	return (lnz_size * engine_scale) / 256.0

static func radius_from_lnz_size(lnz_size: float, engine_scale: float) -> float:
	if engine_scale <= 0.0:
		return 0.0
	return (lnz_size * engine_scale) / 512.0

static func s16(v: int) -> int:
	v = v & 0xFFFF
	if v >= 32768:
		return v - 65536
	return v

static func s32(v: int) -> int:
	v = v & 0xFFFFFFFF
	if v >= 2147483648:
		return v - 4294967296
	return v

static func trunc_div(a: int, b: int) -> int:
	# truncating integer division that rounds towards zero (game behavior)
	if b == 0:
		return 0
	var sgn: int = -1 if ((a < 0) != (b < 0)) else 1
	var qa: int = abs(a)
	var qb: int = abs(b)
	var q: int = int(qa / qb)
	return sgn * q

static func _build_cos_table() -> Array:
	# 256-entry cosine table scaled by 256 (half-away-from-zero rounding)
	# cos_table[i] = round(cos(2*PI*i/256) * 256)
	var table: Array = []
	table.resize(256)
	for i in range(256):
		var angle: float = 2.0 * 3.14159265358979 / 256.0 * float(i)
		var raw: float = cos(angle) * 256.0
		# Half-away-from-zero rounding
		table[i] = int(raw + 0.5) if raw >= 0.0 else int(raw - 0.5)
	return table

static func _build_sin_table() -> Array:
	# 256-entry sine table (quarter-cycle shift)
	# sin(x) = cos(x - 64)
	var cos_table: Array = _build_cos_table()
	var table: Array = []
	table.resize(256)
	for i in range(256):
		table[i] = cos_table[(i - 64) & 255]
	return table

static func _get_cos_table() -> Array:
	if Engine.has_meta("cos_table"):
		return Engine.get_meta("cos_table")
	var table: Array = _build_cos_table()
	Engine.set_meta("cos_table", table)
	return table

static func _get_sin_table() -> Array:
	if Engine.has_meta("sin_table"):
		return Engine.get_meta("sin_table")
	var table: Array = _build_sin_table()
	Engine.set_meta("sin_table", table)
	return table

static func s_rotate_point(pos: Vector3, rot_bytes: Vector3) -> Vector3:
	var cos_table: Array = _get_cos_table()
	var sin_table: Array = _get_sin_table()
	var x: int = int(pos.x)
	var y: int = int(pos.y)
	var z: int = int(pos.z)
	
	# XZ rotation using byte 7 (rot_bytes.y)
	var c1: int = cos_table[int(rot_bytes.y) & 255]
	var s1: int = sin_table[int(rot_bytes.y) & 255]
	var nx1: int = s32(s32(x * c1) + s32(z * s1)) >> 8
	var nz1: int = s32(s32(z * c1) - s32(x * s1)) >> 8
	x = nx1
	z = nz1
	
	# XY rotation using byte 8 (rot_bytes.z)
	var c2: int = cos_table[int(rot_bytes.z) & 255]
	var s2: int = sin_table[int(rot_bytes.z) & 255]
	var nx2: int = s32(s32(x * c2) - s32(y * s2)) >> 8
	var ny2: int = s32(s32(y * c2) + s32(x * s2)) >> 8
	x = nx2
	y = ny2
	
	# YZ rotation using byte 6 (rot_bytes.x)
	var c3: int = cos_table[int(rot_bytes.x) & 255]
	var s3: int = sin_table[int(rot_bytes.x) & 255]
	var ny3: int = s32(s32(y * c3) + s32(z * s3)) >> 8
	var nz3: int = s32(s32(z * c3) - s32(y * s3)) >> 8
	y = ny3
	z = nz3
	
	return Vector3(float(x), float(y), float(z))

static func s_rotate_point_inverse(pos: Vector3, rot_bytes: Vector3) -> Vector3:
	# Compensate delta xyz for [Project Ball] effects
	var cos_table: Array = _get_cos_table()
	var sin_table: Array = _get_sin_table()
	var x: float = float(pos.x)
	var y: float = float(pos.y)
	var z: float = float(pos.z)
	
	# Undo YZ rotation
	var c3: float = float(cos_table[int(rot_bytes.x) & 255])
	var s3: float = float(sin_table[int(rot_bytes.x) & 255])
	var ny: float = (y * c3 - z * s3) / 256.0
	var nz: float = (z * c3 + y * s3) / 256.0
	y = ny
	z = nz
	
	# Undo XY rotation
	var c2: float = float(cos_table[int(rot_bytes.z) & 255])
	var s2: float = float(sin_table[int(rot_bytes.z) & 255])
	var nx: float = (x * c2 + y * s2) / 256.0
	var ny2: float = (y * c2 - x * s2) / 256.0
	x = nx
	y = ny2
	
	# Undo XZ rotation
	var c1: float = float(cos_table[int(rot_bytes.y) & 255])
	var s1: float = float(sin_table[int(rot_bytes.y) & 255])
	var ox: float = (x * c1 - z * s1) / 256.0
	var oz: float = (z * c1 + x * s1) / 256.0
	
	return Vector3(int(round(ox)), int(round(y)), int(round(oz)))

static func sanitize_filename(name: String) -> String:
	var sanitized := ""
	var regex := RegEx.new()
	regex.compile("[a-zA-Z0-9 _\\-\\.]")
	var matches := regex.search_all(name)
	for m in matches:
		sanitized += m.get_string()
	if sanitized.empty():
		sanitized = "unnamed"
	return sanitized
