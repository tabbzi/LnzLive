extends WindowDialog
## LnzDocsDialog.gd
## Viewer for the LNZ section reference docs in docs/lnz
## Renders the markdown docs and follows cross-doc links

const DOCS_DIR = "res://docs/lnz"
const NORMAL_FONT = "res://resources/fonts/font_pixel_operator_default.tres"
const BOLD_FONT = "res://resources/fonts/PixelOperator8-Bold.ttf"
const H1_FONT = "res://resources/fonts/font_pixel_maz_30.tres"
const H2_FONT = "res://resources/fonts/font_pixel_maz_24.tres"
const CODE_FONT = "res://resources/fonts/font_pixel_code_default.tres"
const HEADER_COLOR = Color(0.55, 0.78, 1.0)
const CODE_BG = Color(0.0, 0.0, 0.0, 0.25)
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

var _doc_paths: Array = []
var _item_list: ItemList
var _scroll: ScrollContainer
var _content: VBoxContainer

func _ready() -> void:
	window_title = "LNZ Docs"
	resizable = true
	rect_min_size = Vector2(560, 380)
	rect_size = Vector2(800, 560)
	_build_ui()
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
	sidebar.rect_min_size = Vector2(200, 0)
	split.add_child(sidebar)

	var sidebar_label = Label.new()
	sidebar_label.text = "LNZ Sections"
	sidebar.add_child(sidebar_label)

	_item_list = ItemList.new()
	_item_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_item_list.connect("item_selected", self, "_on_doc_selected")
	sidebar.add_child(_item_list)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(_scroll)

	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_content)
	_scroll.connect("resized", self, "_on_scroll_resized")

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

func _on_scroll_resized() -> void:
	if _content.rect_size.x < _scroll.rect_size.x:
		_content.rect_min_size.x = _scroll.rect_size.x

func _on_doc_selected(index: int) -> void:
	if index < 0 or index >= _doc_paths.size():
		return
	_render_doc(_doc_paths[index])

func _render_doc(path: String) -> void:
	for child in _content.get_children():
		child.queue_free()
	var f = File.new()
	if f.open(path, File.READ) != OK:
		_add_plain_label("Could not open " + path)
		return
	var text = f.get_as_text()
	f.close()
	_parse_and_render(text)
	_scroll.scroll_vertical = 0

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
		elif stripped.begins_with("## "):
			_add_heading(stripped.substr(3), 2)
			i += 1
		elif stripped.begins_with("# "):
			_add_heading(stripped.substr(2), 1)
			i += 1
		elif stripped.begins_with("- "):
			i = _render_list(lines, i)
		elif stripped.empty():
			i += 1
		else:
			i = _render_paragraph(lines, i)

func _add_heading(text: String, level: int) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.autowrap = true
	lbl.set("custom_colors/font_color", HEADER_COLOR)
	if level == 1:
		lbl.set("custom_fonts/font", load(H1_FONT))
	else:
		lbl.set("custom_fonts/font", load(H2_FONT))
	_content.add_child(lbl)

func _add_rich_text(bbcode: String) -> void:
	var rtl = RichTextLabel.new()
	rtl.bbcode_enabled = true
	rtl.fit_content_height = true
	rtl.scroll_active = false
	rtl.selection_enabled = false
	rtl.set("custom_fonts/normal_font", load(NORMAL_FONT))
	rtl.set("custom_fonts/bold_font", load(BOLD_FONT))
	rtl.set("custom_fonts/mono_font", load(NORMAL_FONT))
	rtl.connect("meta_clicked", self, "_on_meta_clicked")
	rtl.bbcode_text = bbcode
	_content.add_child(rtl)

func _render_paragraph(lines: Array, start: int) -> int:
	var i = start
	var block: Array = []
	while i < lines.size():
		var s = lines[i].strip_edges()
		if s.empty() or s.begins_with("```") or s.begins_with("|") or s.begins_with("# ") or s.begins_with("## ") or s.begins_with("- "):
			break
		block.append(lines[i])
		i += 1
	_add_rich_text(_fmt_inline(_join(block, "\n")))
	return i

func _render_list(lines: Array, start: int) -> int:
	var i = start
	var items: Array = []
	while i < lines.size() and lines[i].strip_edges().begins_with("- "):
		items.append(lines[i].strip_edges().substr(2))
		i += 1
	var bb = ""
	for idx in items.size():
		bb += "  •  " + _fmt_inline(items[idx])
		if idx < items.size() - 1:
			bb += "\n"
	_add_rich_text(bb)
	return i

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
	rtl.set("custom_fonts/normal_font", load(CODE_FONT))
	rtl.text = _join(code_lines, "\n")
	var sb = StyleBoxFlat.new()
	sb.bg_color = CODE_BG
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
	for r_idx in rows.size():
		var cells: Array = rows[r_idx]
		for c in col_count:
			var cell_text = ""
			if c < cells.size():
				cell_text = cells[c]
			grid.add_child(_make_table_cell(cell_text, r_idx == 0, widths[c]))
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

func _make_table_cell(text: String, is_header: bool, width: float) -> Label:
	var lbl = Label.new()
	lbl.text = _cell_text(text)
	lbl.autowrap = true
	lbl.valign = Label.VALIGN_TOP
	lbl.rect_min_size = Vector2(width, 0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if is_header:
		lbl.set("custom_colors/font_color", HEADER_COLOR)
	return lbl

func _cell_text(text: String) -> String:
	text = _re_sub(text, "\\[(.*?)\\]\\((.*?)\\)", "$1")
	text = text.replace("`", "").replace("**", "")
	return text

func _compute_column_widths(rows: Array, col_count: int) -> Array:
	var max_len: Array = []
	for c in col_count:
		max_len.append(4)
	for r in rows:
		var cells: Array = r
		for c in col_count:
			if c < cells.size():
				max_len[c] = max(max_len[c], (cells[c] as String).length())
	var total = 0
	for m in max_len:
		total += m
	var avail = _content.rect_size.x
	if avail < 200:
		avail = max(_scroll.rect_size.x - 24.0, FALLBACK_TABLE_WIDTH)
	var widths: Array = []
	for c in col_count:
		var w = avail * (max_len[c] as float) / max(total, 1)
		widths.append(clamp(w, 36.0, avail))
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
			out += "[url=" + s[2] + "]" + s[1] + "[/url]"
		elif s[3] != "":
			out += "[code]" + s[3] + "[/code]"
		elif s[4] != "":
			out += "[b]" + s[4] + "[/b]"
		else:
			out += "[i]" + s[5] + "[/i]"
		last = m.get_end()
	out += _escape_brackets(text.substr(last))
	return out

func _escape_brackets(text: String) -> String:
	# Bare [Section Name] references (later docs) would be eaten by the
	# BBCode parser, so render the bracket as literal code text. The mono
	# font is set to the normal font, so this stays visually seamless.
	return text.replace("[", "[code][[/code]")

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
