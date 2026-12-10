extends DraggablePanel
## PaletteViewer.gd
## Manages a popup that displays the currently loaded pet color palette
## This script generates a visual grid of colors from the active palette file
## 1. Initialization: Connects the close button to hide the popup
## 2. Population: Clears the existing view, loads the correct palette texture for the active pet, and creates a GridContainer
## 3. Display: Iterates through the palette's colors, generating a ColorRect and a numbered Label for each color index
## 4. Loading: Contains logic to find the appropriate palette file based on  LNZ document data
## 5. Sorting: Reorders the grid by index, hue, saturation, or luminance via LnzLiveUtils.get_sorted_palette_indices
## 6. Closest color: Picks any RGB and highlights the nearest palette index, the same RGB-to-index
##    lookup Recolor Mode performs with LnzLiveUtils.find_closest_color_index

const SORT_MODES: Array = ["", "hue", "saturation", "luminance"]

var dog_generator: Node = null

var color_grid: GridContainer

var palette_colors: Array = []
var cells_by_index: Dictionary = {}
var picked_color: Color = Color.white
var has_picked: bool = false
var highlight_border = null
var sort_option: OptionButton
var color_picker: ColorPickerButton
var closest_label: Label

onready var vbox = $VBoxContainer/ScrollContainer/VBoxContainer/MarginContainer/MainVBox/PaletteViewerScrollContainer/PaletteViewerVBoxContainer
onready var main_vbox: VBoxContainer = $VBoxContainer/ScrollContainer/VBoxContainer/MarginContainer/MainVBox
onready var title_label: Label = $VBoxContainer/ScrollContainer/VBoxContainer/MarginContainer/MainVBox/TitleLabel
onready var main_container: MarginContainer = $VBoxContainer/ScrollContainer/VBoxContainer/MarginContainer
onready var scroll_view = $VBoxContainer/ScrollContainer
onready var pixel_font: Font = load("res://resources/fonts/font_pixel_code_14.tres")

func _ready() -> void:
	dog_generator = LnzLiveUtils.get_pet_node(get_tree().root)
	_setup_toolbar()
		
	if dog_generator:
		dog_generator.connect("palette_changed", self, "_on_pet_palette_changed")
		populate_colors()
	else:
		printerr("[ERROR] PaletteViewer: Could not find dog_generator node.")

	vbox.connect("resized", self, "_on_vbox_resized")
	
	var user_settings: Node = get_tree().root.find_node("SceneRoot", true, false)
	if user_settings:
		user_settings.connect("global_font_updated", self, "populate_colors")

	scroll_view.connect("resized", self, "_on_vbox_resized")

func populate_colors() -> void:
	if not is_instance_valid(dog_generator) or dog_generator.lnz == null:
		title_label.text = "No palette loaded"
		palette_colors = []
		_clear_grid_area()
		var label: Label = Label.new()
		label.text = "No pet loaded"
		vbox.add_child(label)
		return

	var pal_texture: Texture = dog_generator.current_palette_texture
	var palette_path = dog_generator.lnz.palette
	
	if palette_path == null or palette_path == "":
		title_label.text = "default Babyz game palette" if dog_generator.is_babyz_mode else "default Petz game palette"
	else:
		title_label.text = "Palette: " + palette_path.get_basename()
		if dog_generator.is_babyz_mode and dog_generator.lnz.species != 3:
			title_label.text += " (game: Babyz)"

	if pal_texture == null:
		palette_colors = []
		_clear_grid_area()
		var label: Label = Label.new()
		label.text = "palette not found"
		vbox.add_child(label)
		return

	var img: Image = pal_texture.get_data()
	img.lock()
	
	palette_colors = []
	for y in range(img.get_height()):
		for x in range(img.get_width()):
			var color: Color = img.get_pixel(x, y)
			palette_colors.append(color)
	
	img.unlock()
	
	_rebuild_grid()

func _setup_toolbar() -> void:
	var toolbar := HBoxContainer.new()
	
	var sort_label := Label.new()
	sort_label.text = "Sort:"
	sort_label.valign = Label.VALIGN_CENTER
	sort_label.add_font_override("font", pixel_font)
	
	sort_option = OptionButton.new()
	sort_option.add_item("Index")
	sort_option.add_item("Hue")
	sort_option.add_item("Saturation")
	sort_option.add_item("Lightness")
	sort_option.selected = 0
	sort_option.hint_tooltip = "Reorder the grid by index, hue, saturation, or luminance (dark to light)"
	sort_option.add_font_override("font", pixel_font)
	sort_option.connect("item_selected", self, "_on_sort_selected")
	
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	
	var pick_label := Label.new()
	pick_label.text = "Pick a color to find closest:"
	pick_label.valign = Label.VALIGN_CENTER
	pick_label.add_font_override("font", pixel_font)
	
	color_picker = ColorPickerButton.new()
	color_picker.edit_alpha = false
	color_picker.color = Color(0.85, 0.25, 0.25)
	color_picker.hint_tooltip = "Pick an RGB color to highlight the closest palette index"
	color_picker.connect("color_changed", self, "_on_picker_color_changed")
	
	closest_label = Label.new()
	closest_label.valign = Label.VALIGN_CENTER
	closest_label.add_font_override("font", pixel_font)
	closest_label.hint_tooltip = "Palette index closest to the picked color"
	
	toolbar.add_child(sort_label)
	toolbar.add_child(sort_option)
	toolbar.add_child(spacer)
	toolbar.add_child(pick_label)
	toolbar.add_child(color_picker)
	toolbar.add_child(closest_label)
	
	main_vbox.add_child(toolbar)
	main_vbox.move_child(toolbar, 1)

func _rebuild_grid() -> void:
	_clear_grid_area()
	
	if palette_colors.empty():
		return
	
	var order: Array = LnzLiveUtils.get_sorted_palette_indices(palette_colors, _current_sort_mode())
	
	var sorted_colors: Array = []
	for idx in order:
		sorted_colors.append(palette_colors[idx])
	
	color_grid = GridContainer.new()
	vbox.add_child(color_grid)
	
	PaletteGrid.populate_grid(
		color_grid,
		sorted_colors,
		PaletteGrid.CellType.COLOR_RECT,
		max(22.0, pixel_font.size * 2 + 4),
		0,
		0,
		"",
		"",
		self,
		order
	)
	
	for i in range(color_grid.get_child_count()):
		cells_by_index[order[i]] = color_grid.get_child(i)
	
	if has_picked:
		_refresh_closest(false)
	
	call_deferred("_on_vbox_resized")

func _clear_grid_area() -> void:
	_clear_highlight()
	for child in vbox.get_children():
		vbox.remove_child(child)
		child.queue_free()
	cells_by_index.clear()

func _current_sort_mode() -> String:
	if not is_instance_valid(sort_option):
		return ""
	var mode_id: int = sort_option.get_selected_id()
	if mode_id < 0 or mode_id >= SORT_MODES.size():
		return ""
	return SORT_MODES[mode_id]

func _on_sort_selected(_index: int) -> void:
	if palette_colors.empty():
		return
	_rebuild_grid()

func _on_picker_color_changed(color: Color) -> void:
	picked_color = color
	has_picked = true
	_refresh_closest(true)

func _refresh_closest(scroll_to_cell: bool) -> void:
	if palette_colors.empty():
		closest_label.text = ""
		return
	var closest_idx: int = LnzLiveUtils.find_closest_color_index(palette_colors, picked_color)
	closest_label.text = "Closest: #" + str(closest_idx)
	_highlight_cell(closest_idx)
	if scroll_to_cell:
		_scroll_cell_into_view(closest_idx)

func _highlight_cell(index: int) -> void:
	_clear_highlight()
	var cell = cells_by_index.get(index)
	if not is_instance_valid(cell):
		return
	var border := ReferenceRect.new()
	border.editor_only = false
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	border.border_color = Color(1.0, 0.85, 0.1, 1.0)
	border.border_width = 2.0
	border.set_anchors_and_margins_preset(Control.PRESET_WIDE)
	cell.add_child(border)
	highlight_border = border

func _clear_highlight() -> void:
	if is_instance_valid(highlight_border):
		var border_parent = highlight_border.get_parent()
		if border_parent != null:
			border_parent.remove_child(highlight_border)
		highlight_border.queue_free()
	highlight_border = null

func _scroll_cell_into_view(index: int) -> void:
	if not is_instance_valid(color_grid) or color_grid.columns <= 0:
		return
	var cell = cells_by_index.get(index)
	if not is_instance_valid(cell):
		return
	var row: int = cell.get_index() / color_grid.columns
	var cell_height: float = cell.rect_min_size.y
	var target_y: int = int(row * cell_height) - int(scroll_view.rect_size.y / 2.0)
	var max_y: int = max(0, int(color_grid.rect_size.y) - int(scroll_view.rect_size.y))
	scroll_view.scroll_vertical = int(clamp(target_y, 0, max_y))

func _on_vbox_resized() -> void:
	if not color_grid or color_grid.get_child_count() == 0:
		return
	
	var available_width: float = scroll_view.rect_size.x
	
	var v_scroll: VScrollBar = scroll_view.get_v_scrollbar()
	if v_scroll.is_visible_in_tree():
		available_width -= v_scroll.rect_size.x

	var margin_container: MarginContainer = vbox.get_parent() 
	if margin_container is MarginContainer:
		available_width -= (margin_container.get_constant("margin_right") + margin_container.get_constant("margin_left"))
	
	var cell_width: float = color_grid.get_child(0).rect_min_size.x
	PaletteGrid.recalculate_columns(color_grid, available_width, cell_width, 0, 0)

func load_palette_texture(palette_filename: String) -> Texture:
	var texture: Texture = null
	var clean_filename: String = palette_filename.strip_edges()
	
	var user_res_path: String = "user://resources/palettes".plus_file(clean_filename)
	var res_res_path: String = "res://resources/palettes".plus_file(clean_filename)

	if ResourceLoader.exists(user_res_path):
		texture = ResourceLoader.load(user_res_path)
	elif ResourceLoader.exists(res_res_path):
		texture = ResourceLoader.load(res_res_path)
	else:
		var resource_key: String = "palette_" + clean_filename.to_lower()
		var preloader: ResourcePreloader = get_tree().root.get_node("Root/ResourcePreloader") as ResourcePreloader
		if preloader.has_resource(resource_key):
			texture = preloader.get_resource(resource_key)

	return texture

func _on_palette_selected(filename_no_ext: String) -> void:
	if not is_instance_valid(dog_generator.lnz):
		return 
		
	dog_generator.lnz.palette = filename_no_ext + ".png"
	populate_colors()

func _on_pet_palette_changed(_palette_name) -> void:
	populate_colors()
