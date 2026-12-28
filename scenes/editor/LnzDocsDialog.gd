extends WindowDialog
## LnzDocsDialog.gd
## Markdown viewer for documentation files

enum DocSet { LNZ, USER_GUIDE }

const DOCS_DIR = "res://docs/lnz"
const GUIDE_PATH = "res://docs/GUIDE.md"
const NORMAL_FONT = "res://resources/fonts/font_pixel_operator_default.tres"
const BOLD_FONT = "res://resources/fonts/font_pixel_operator8_bold_11.tres"
const H1_FONT = "res://resources/fonts/font_pixel_operator8_bold_20.tres"
const H2_FONT = "res://resources/fonts/font_pixel_operator8_bold_14.tres"
const H3_FONT = "res://resources/fonts/font_pixel_operator8_bold_12.tres"
const H5_FONT = "res://resources/fonts/font_pixel_operator8_bold_10.tres"
const CODE_FONT = "res://resources/fonts/font_pixel_code_12.tres"
# Same teal LnzTextEdit paints [Section] headers with (its "[" "]" color region).
const HEADER_COLOR = Color(0.247119, 0.691406, 0.691406)
const BODY_COLOR = Color(0.86, 0.88, 0.90)
const INLINE_CODE_HEX = "#ffd98a"
const CODE_BG = Color(0.0, 0.0, 0.0, 0.25)
const CODE_BORDER = Color(0.0, 0.0, 0.0, 0.4)
const HEADER_ROW_BG = Color(1.0, 1.0, 1.0, 0.07)
const ROW_ALT_BG = Color(1.0, 1.0, 1.0, 0.04)
const CONTENT_PAD = 12.0
const CELL_PAD = 6.0
const COLUMN_SLACK = 4.0
const TABLE_HSEP = 12
const TABLE_VSEP = 6
const FALLBACK_TABLE_WIDTH = 560.0

const DOC_FILES = [
	"256-EYELID-COLOR.md",
	"ADD-BALL.md",
	"BALLZ-INFO.md",
	"BODY-EXTENSION.md",
	"DEFAULT-SCALES.md",
	"EAR-EXTENSION.md",
	"EYELASH-INFO.md",
	"EYES.md",
	"FACE-EXTENSION.md",
	"FEET-ENLARGEMENT.md",
	"FUR-COLOR-AREAS.md",
	"FUR-MARKINGS.md",
	"FUR-PATTERN-BALLS.md",
	"HEAD-ENLARGEMENT.md",
	"HEAD-ROTATION-LIMITS.md",
	"HEAD-SHOT.md",
	"HEAD-TILT-LIMITS.md",
	"LEG-EXTENSION.md",
	"LINEZ.md",
	"MOVE.md",
	"NO-TEXTURE-ROTATE.md",
	"NUM-BALLZ.md",
	"OMISSIONS.md",
	"PAINT-BALLZ.md",
	"PALETTE.md",
	"POLYGONS.md",
	"PROJECT-BALL.md",
	"TEXTURE-LIST.md",
	"VARIATIONS.md",
	"WHISKERS.md",
	"ADD-BALL-OVERRIDE.md",
	"BALL-SIZE-OVERRIDE.md",
	"COLOR-INFO-OVERRIDE.md",
	"FUZZ-OVERRIDE.md",
	"OUTLINE-COLOR-OVERRIDE.md",
]

var doc_set: int = DocSet.LNZ
var _doc_paths: Array = []
var _guide_sections: Array = []
var _base_dir: String = DOCS_DIR
var _item_list: ItemList
var _scroll: ScrollContainer
var _content: VBoxContainer

func use_user_guide() -> void:
	doc_set = DocSet.USER_GUIDE

func _ready() -> void:
	if doc_set == DocSet.USER_GUIDE:
		window_title = "User Guide"
		_base_dir = GUIDE_PATH.get_base_dir()
	else:
		window_title = "LNZ Docs"
	resizable = true
	rect_min_size = Vector2(560, 380)
	rect_size = Vector2(1000, 560)
	_build_ui()
	if doc_set == DocSet.USER_GUIDE:
		call_deferred("_render_doc", GUIDE_PATH)
	else:
		_load_doc_list()
		call_deferred("_select_first")

func _build_ui() -> void:
	var split = HSplitContainer.new()
	split.anchor_right = 1.0
	split.anchor_bottom = 1.0
	split.margin_left = 10.0
	split.margin_top = 10.0
	split.margin_right = -10.0
	split.margin_bottom = -10.0
	add_child(split)

	var sidebar = VBoxContainer.new()
	# The guide contents list holds longer indented entries than the docs list.
	sidebar.rect_min_size = Vector2(260 if doc_set == DocSet.USER_GUIDE else 230, 0)
	split.add_child(sidebar)

	var sidebar_label = Label.new()
	sidebar_label.text = "LNZ Sections" if doc_set == DocSet.LNZ else "Contents"
	sidebar_label.set("custom_fonts/font", load(NORMAL_FONT))
	sidebar_label.set("custom_colors/font_color", HEADER_COLOR)
	sidebar.add_child(sidebar_label)

	var sidebar_gap = Control.new()
	sidebar_gap.rect_min_size = Vector2(0, 6)
	sidebar.add_child(sidebar_gap)

	_item_list = ItemList.new()
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_list.set("custom_fonts/font", load(NORMAL_FONT))
	_item_list.connect("item_selected", self, "_on_doc_selected")
	sidebar.add_child(_item_list)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.scroll_horizontal_enabled = false
	split.add_child(_scroll)

	var margin = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.margin_left = CONTENT_PAD
	margin.margin_right = CONTENT_PAD
	margin.margin_top = 8.0
	margin.margin_bottom = 8.0
	_scroll.add_child(margin)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_child(_content)

func _load_doc_list() -> void:
	var file = File.new()
	for file_name in DOC_FILES:
		var path = DOCS_DIR + "/" + file_name
		if not file.file_exists(path):
			print("[WARN] LnzDocsDialog: missing doc " + path)
			continue
		_doc_paths.append(path)
		_item_list.add_item(_read_title(path))

func _read_title(path: String) -> String:
	var f = File.new()
	if f.open(path, File.READ) != OK:
		return path.get_file().get_basename()
	var first = f.get_line()
	f.close()
	first = first.strip_edges()
	if first.begins_with("# "):
		return first.substr(2).strip_edges()
	return path.get_file().get_basename()

func _select_first() -> void:
	if _item_list.get_item_count() > 0:
		_item_list.select(0)
		_on_doc_selected(0)

func _on_doc_selected(index: int) -> void:
	if doc_set == DocSet.USER_GUIDE:
		_scroll_to_guide_section(index)
		return
	if index < 0 or index >= _doc_paths.size():
		return
	_render_doc(_doc_paths[index])

func _populate_guide_sidebar() -> void:
	_item_list.clear()
	for section in _guide_sections:
		var indent = "      ".repeat(section.depth)
		_item_list.add_item(indent + section.title)
		_item_list.set_item_tooltip(_item_list.get_item_count() - 1, section.title)

func _scroll_to_guide_section(index: int) -> void:
	if index < 0 or index >= _guide_sections.size():
		return
	var node: Control = _guide_sections[index].node
	var target_y = node.get_global_position().y - _scroll.get_global_position().y + _scroll.scroll_vertical
	_scroll.scroll_vertical = int(target_y) - 6

func _render_doc(path: String) -> void:
	for child in _content.get_children():
		child.queue_free()
	_guide_sections.clear()
	var f = File.new()
	if f.open(path, File.READ) != OK:
		_add_plain_label("Could not open " + path)
		return
	var text = f.get_as_text()
	f.close()
	_parse_and_render(text)
	_scroll.scroll_vertical = 0
	if doc_set == DocSet.USER_GUIDE:
		_populate_guide_sidebar()

func _add_plain_label(msg: String) -> void:
	var lbl = Label.new()
	lbl.text = msg
	lbl.autowrap = true
	_content.add_child(lbl)

func _parse_and_render(text: String) -> void:
	var lines = text.replace("\r", "").split("\n")
	var i = 0
	while i < lines.size():
		var stripped = lines[i].strip_edges()
		if stripped.begins_with("```"):
			i = _render_code_block(lines, i)
		elif stripped.begins_with("|"):
			i = _render_table(lines, i)
		elif stripped.begins_with("!["):
			i = _render_image(lines, i)
		elif stripped.begins_with(">"):
			i = _render_blockquote(lines, i)
		elif stripped.begins_with("#####"):
			_add_heading(stripped.substr(5).strip_edges(), 5)
			i += 1
		elif stripped.begins_with("####"):
			_add_heading(stripped.substr(4).strip_edges(), 4)
			i += 1
		elif stripped.begins_with("###"):
			_add_heading(stripped.substr(3).strip_edges(), 3)
			i += 1
		elif stripped.begins_with("## "):
			_add_heading(stripped.substr(3), 2)
			i += 1
		elif stripped.begins_with("# "):
			_add_heading(stripped.substr(2), 1)
			i += 1
		elif _is_list_item(stripped):
			i = _render_list(lines, i)
		elif stripped.empty():
			i += 1
		else:
			i = _render_paragraph(lines, i)

func _add_heading(text: String, level: int) -> void:
	var top_gap = 10.0
	if level == 1:
		top_gap = 16.0
	elif level >= 3:
		top_gap = 8.0
	var spacer = Control.new()
	spacer.rect_min_size = Vector2(0, top_gap)
	_content.add_child(spacer)
	var lbl = Label.new()
	lbl.text = text
	lbl.autowrap = true
	lbl.set("custom_colors/font_color", HEADER_COLOR)
	if level == 1:
		lbl.set("custom_fonts/font", load(H1_FONT))
	elif level == 2:
		lbl.set("custom_fonts/font", load(H2_FONT))
	elif level == 3:
		lbl.set("custom_fonts/font", load(H3_FONT))
	elif level == 4:
		lbl.set("custom_fonts/font", load(BOLD_FONT))
	else:
		lbl.set("custom_fonts/font", load(H5_FONT))
	_content.add_child(lbl)
	if doc_set == DocSet.USER_GUIDE and (level == 2 or level == 3):
		_guide_sections.append({"title": text, "node": lbl, "depth": level - 2})

func _add_rich_text(bbcode: String) -> void:
	var rtl = RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content_height = true
	rtl.scroll_active = false
	rtl.selection_enabled = false
	rtl.set("custom_fonts/normal_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/bold_font", load(BOLD_FONT))
	rtl.set("custom_fonts/mono_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/italics_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/bold_italics_font", load(BOLD_FONT))
	rtl.set("custom_colors/default_color", BODY_COLOR)
	rtl.connect("meta_clicked", self, "_on_meta_clicked")
	rtl.bbcode_text = bbcode
	_content.add_child(rtl)

func _render_paragraph(lines: Array, start: int) -> int:
	var i = start
	var block: Array = []
	while i < lines.size():
		var s = lines[i].strip_edges()
		if s.empty() or s.begins_with("```") or s.begins_with("|") or s.begins_with("#") or s.begins_with(">") or s.begins_with("![") or _is_list_item(s):
			break
		block.append(lines[i])
		i += 1
	_add_rich_text(_fmt_inline(_join(block, "\n")))
	return i

func _render_list(lines: Array, start: int) -> int:
	var i = start
	var bb = ""
	var count = 0
	while i < lines.size():
		var raw = lines[i]
		var s = raw.strip_edges()
		if _is_list_item(s):
			if count > 0:
				bb += "\n"
			count += 1
			bb += _indent_str(_list_indent(raw)) + "  " + _list_marker(s) + "  " + _fmt_inline(_list_body(s))
			i += 1
		elif s.empty():
			var j = i
			while j < lines.size() and lines[j].strip_edges().empty():
				j += 1
			if j < lines.size() and _is_list_item(lines[j].strip_edges()):
				i = j
			else:
				break
		else:
			break
	_add_rich_text(bb)
	return i

func _is_list_item(s: String) -> bool:
	return s.begins_with("- ") or s.begins_with("* ") or _is_ordered_item(s)

func _is_ordered_item(s: String) -> bool:
	var re = RegEx.new()
	re.compile("^[0-9]+\\. ")
	return re.search(s) != null

func _list_marker(s: String) -> String:
	if _is_ordered_item(s):
		var re = RegEx.new()
		re.compile("^([0-9]+)\\.")
		return re.search(s).get_string(1) + "."
	return "•"

func _list_body(s: String) -> String:
	if _is_ordered_item(s):
		var re = RegEx.new()
		re.compile("^[0-9]+\\.\\s*")
		return re.sub(s, "", true)
	return s.substr(2).strip_edges()

func _list_indent(raw: String) -> int:
	var width = 0
	for c in raw:
		if c == "\t":
			width += 4
		elif c == " ":
			width += 1
		else:
			break
	return int(width / 4.0)

func _indent_str(level: int) -> String:
	var out = ""
	for i in level:
		out += "    "
	return out

func _render_blockquote(lines: Array, start: int) -> int:
	var i = start
	var block: Array = []
	while i < lines.size():
		var s = lines[i].strip_edges()
		if not s.begins_with(">"):
			break
		block.append(s.substr(1).strip_edges())
		i += 1
	var panel = PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb = StyleBoxFlat.new()
	sb.bg_color = Color(1.0, 1.0, 1.0, 0.05)
	sb.border_color = HEADER_COLOR
	sb.border_width_left = 3
	sb.corner_radius_top_left = 3
	sb.corner_radius_bottom_left = 3
	sb.content_margin_left = 10.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	panel.set("custom_styles/panel", sb)
	_content.add_child(panel)
	var rtl = RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content_height = true
	rtl.scroll_active = false
	rtl.selection_enabled = false
	rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rtl.set("custom_fonts/normal_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/bold_font", load(BOLD_FONT))
	rtl.set("custom_fonts/mono_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/italics_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/bold_italics_font", load(BOLD_FONT))
	rtl.set("custom_colors/default_color", BODY_COLOR)
	rtl.connect("meta_clicked", self, "_on_meta_clicked")
	rtl.bbcode_text = _fmt_inline(_join(block, "\n"))
	panel.add_child(rtl)
	return i

func _render_image(lines: Array, start: int) -> int:
	var s = lines[start].strip_edges()
	var re = RegEx.new()
	re.compile("^!\\[(.*?)\\]\\((.*?)\\)$")
	var m = re.search(s)
	if m == null:
		return start + 1
	var alt = m.get_string(1)
	var path = _resolve_resource_path(m.get_string(2))
	var tex: Texture = null
	if ResourceLoader.exists(path):
		tex = load(path) as Texture
	if tex != null:
		var tr = TextureRect.new()
		tr.texture = tex
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.size_flags_horizontal = 0
		var tsize = tex.get_size()
		var max_w = _available_content_width()
		if tsize.x > max_w and tsize.x > 0.0:
			tsize.y *= max_w / tsize.x
			tsize.x = max_w
		tr.rect_min_size = tsize
		_content.add_child(tr)
	else:
		var lbl = Label.new()
		lbl.text = alt
		lbl.autowrap = true
		lbl.set("custom_colors/font_color", Color(0.55, 0.57, 0.60))
		_content.add_child(lbl)
	var spacer = Control.new()
	spacer.rect_min_size = Vector2(0, 8)
	_content.add_child(spacer)
	return start + 1

func _resolve_resource_path(path: String) -> String:
	if path.begins_with("res://") or path.begins_with("user://") or path.begins_with("/"):
		return path
	if path.begins_with("http://") or path.begins_with("https://"):
		return path
	return (_base_dir + "/" + path).simplify_path()

func _render_code_block(lines: Array, start: int) -> int:
	var i = start + 1
	var code_lines: Array = []
	while i < lines.size() and not lines[i].strip_edges().begins_with("```"):
		code_lines.append(lines[i])
		i += 1
	i += 1
	var rtl = RichTextLabel.new()
	rtl.fit_content_height = true
	rtl.scroll_active = false
	rtl.selection_enabled = true
	rtl.set("custom_fonts/normal_font", load(CODE_FONT))
	rtl.set("custom_colors/default_color", BODY_COLOR)
	rtl.text = _join(code_lines, "\n")
	var sb = StyleBoxFlat.new()
	sb.bg_color = CODE_BG
	sb.border_color = CODE_BORDER
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 1
	sb.corner_radius_top_left = 3
	sb.corner_radius_top_right = 3
	sb.corner_radius_bottom_right = 3
	sb.corner_radius_bottom_left = 3
	sb.content_margin_left = 8.0
	sb.content_margin_right = 8.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	rtl.set("custom_styles/normal", sb)
	_content.add_child(rtl)
	return i

func _render_table(lines: Array, start: int) -> int:
	var i = start
	var rows: Array = []
	while i < lines.size() and lines[i].strip_edges().begins_with("|"):
		var row_line = lines[i].strip_edges()
		if not _is_separator_row(row_line):
			rows.append(_parse_table_row(row_line))
		i += 1
	if rows.empty():
		return i
	var col_count = 0
	for r in rows:
		col_count = max(col_count, (r as Array).size())
	if col_count <= 0:
		return i
	var widths = _compute_column_widths(rows, col_count)
	var grid = GridContainer.new()
	grid.columns = col_count
	grid.set("custom_constants/hseparation", TABLE_HSEP)
	grid.set("custom_constants/vseparation", TABLE_VSEP)
	for r_idx in rows.size():
		var cells: Array = rows[r_idx]
		for c in col_count:
			var cell_text = ""
			if c < cells.size():
				cell_text = cells[c]
			grid.add_child(_make_table_cell(cell_text, r_idx == 0, r_idx % 2 == 1, widths[c], c == col_count - 1))
	_content.add_child(grid)
	return i

func _parse_table_row(line: String) -> Array:
	var parts = line.split("|")
	var cells: Array = []
	for p in parts:
		cells.append((p as String).strip_edges())
	if not cells.empty() and cells[0].empty():
		cells.remove(0)
	if not cells.empty() and (cells[cells.size() - 1] as String).empty():
		cells.remove(cells.size() - 1)
	return cells

func _is_separator_row(line: String) -> bool:
	var cells = _parse_table_row(line)
	if cells.empty():
		return false
	for c in cells:
		var t = (c as String).replace(" ", "").replace(":", "").replace("-", "")
		if not t.empty():
			return false
	return true

func _make_table_cell(text: String, is_header: bool, is_alt_row: bool, width: float, expand: bool) -> Label:
	var lbl = Label.new()
	lbl.text = _cell_text(text)
	lbl.autowrap = true
	lbl.valign = Label.VALIGN_TOP
	lbl.rect_min_size = Vector2(width, 0)
	if expand:
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.set("custom_fonts/font", load(BOLD_FONT if is_header else NORMAL_FONT))
	lbl.set("custom_colors/font_color", HEADER_COLOR if is_header else BODY_COLOR)
	var sb = StyleBoxFlat.new()
	if is_header:
		sb.bg_color = HEADER_ROW_BG
	elif is_alt_row:
		sb.bg_color = ROW_ALT_BG
	else:
		sb.bg_color = Color(0, 0, 0, 0)
	sb.content_margin_left = CELL_PAD
	sb.content_margin_right = CELL_PAD
	sb.content_margin_top = 3.0
	sb.content_margin_bottom = 3.0
	sb.corner_radius_top_left = 2
	sb.corner_radius_top_right = 2
	sb.corner_radius_bottom_right = 2
	sb.corner_radius_bottom_left = 2
	lbl.set("custom_styles/normal", sb)
	return lbl

func _cell_text(text: String) -> String:
	text = _re_sub(text, "\\[(.*?)\\]\\((.*?)\\)", "$1")
	text = text.replace("`", "").replace("**", "")
	return text

func _available_content_width() -> float:
	var w = _scroll.rect_size.x - CONTENT_PAD * 2.0 - 20.0
	if w < 200.0:
		w = FALLBACK_TABLE_WIDTH
	return w

func _compute_column_widths(rows: Array, col_count: int) -> Array:
	var font = load(NORMAL_FONT)
	var bold_font = load(BOLD_FONT)
	var cell_pad = CELL_PAD * 2.0
	var widths: Array = []
	for c in col_count:
		widths.append(24.0)
	for r_idx in rows.size():
		var cells: Array = rows[r_idx]
		var measure_font = bold_font if r_idx == 0 else font
		for c in col_count:
			if c < cells.size():
				# ceil + slack: GridContainer truncates column minimums to whole
				# pixels, so a bare float width can lose the last character.
				var w = ceil(measure_font.get_string_size(_cell_text(cells[c] as String)).x) + cell_pad + COLUMN_SLACK
				if w > (widths[c] as float):
					widths[c] = w
	var avail = _available_content_width()
	var sep_total = float(col_count - 1) * TABLE_HSEP
	var fixed_total = sep_total
	for c in col_count - 1:
		fixed_total += widths[c] as float
	var last_min = 120.0
	if fixed_total + last_min > avail:
		var shrink = (avail - sep_total - last_min) / max(fixed_total - sep_total, 1.0)
		for c in col_count - 1:
			widths[c] = max((widths[c] as float) * shrink, 24.0)
	widths[col_count - 1] = last_min
	return widths

func _fmt_inline(text: String) -> String:
	var re = RegEx.new()
	re.compile("\\[(.*?)\\]\\((.*?)\\)|`([^`]*)`|\\*\\*(.*?)\\*\\*|\\*(.*?)\\*")
	var out = ""
	var last = 0
	for m in re.search_all(text):
		out += _escape_brackets(text.substr(last, m.get_start() - last))
		var s = m.get_strings()
		if s[1] != "":
			var link_text = s[1]
			if link_text.find("**") >= 0 or link_text.find("*") >= 0 or link_text.find("`") >= 0:
				link_text = _fmt_inline(link_text)
			out += "[url=" + s[2] + "]" + link_text + "[/url]"
		elif s[3] != "":
			out += "[color=" + INLINE_CODE_HEX + "][code]" + s[3] + "[/code][/color]"
		elif s[4] != "":
			var bold_text = s[4]
			if bold_text.find("`") >= 0:
				bold_text = _fmt_inline(bold_text)
			out += "[b]" + bold_text + "[/b]"
		else:
			var ital_text = s[5]
			if ital_text.find("`") >= 0:
				ital_text = _fmt_inline(ital_text)
			out += "[i]" + ital_text + "[/i]"
		last = m.get_end()
	out += _escape_brackets(text.substr(last))
	return out

func _escape_brackets(text: String) -> String:
	return text.replace("[", "[lb]")

func _re_sub(text: String, pattern: String, replace: String) -> String:
	var re = RegEx.new()
	if re.compile(pattern) != OK:
		return text
	return re.sub(text, replace, true)

func _join(arr: Array, sep: String) -> String:
	var out = ""
	for i in arr.size():
		out += arr[i]
		if i < arr.size() - 1:
			out += sep
	return out

func _on_meta_clicked(meta) -> void:
	var target = str(meta)
	if target.begins_with("http://") or target.begins_with("https://"):
		OS.shell_open(target)
		return
	var file_name = target.get_file()
	for i in _doc_paths.size():
		if _doc_paths[i].get_file() == file_name:
			_item_list.select(i)
			_on_doc_selected(i)
			return
