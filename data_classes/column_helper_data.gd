extends Reference
class_name ColumnHelperData
## column_helper_data.gd
## Maps LNZ section tags to their column display names in order

const SECTION_COLUMNS = {
	"[Ballz Info]": [
		"Color (col)", "Outline color (outCol)", "Speckle color (spklCl)",
		"Fuzz (fuzz)", "Outline type (otlntTyp)", "Size (sizeDif)",
		"Group (group)", "Texture (texture)"
	],
	"[Add Ball]": [
		"Base ball (base)", "X offset (x)", "Y offset (y)", "Z offset (z)",
		"Color (color)", "Outline color (otlnCol)", "Speckle color (spckCol)",
		"Fuzz (fuzz)", "Group (group)", "Outline (outline)",
		"Ball size (ballzize)", "Body area (bodyarea)", "Add group (addGroup)",
		"Texture (texture)", "Anchor ball (optional)"
	],
	"[Linez]": [
		"Start ball (srt)", "End ball (end)", "Fuzz (fuzz)", "Color (col)",
		"Left edge color (lfCol)", "Right edge color (rtCol)",
		"Start thickness (sThck)", "End thickness (eThck)",
		"Outline (optional)", "Draw order (optional)"
	],
	"[Paint Ballz]": [
		"Base ball (base ball)", "Diameter (diameter)",
		"Direction X (direction)", "Direction Y (direction)",
		"Direction Z (direction)", "Color (color)",
		"Outline color (outlinecolor)", "Fuzz (fuzz)", "Outline (outline)",
		"Group (group)", "Texture (texture)", "Anchor (optional)"
	],
	"[Move]": [
		"Ball", "X offset", "Y offset", "Z offset", "Relative ball (optional)"
	],
	"[Project Ball]": [
		"Stationary ball", "Projected ball", "Distance"
	],
	"[Omissions]": [
		"Ball"
	],
	"[Texture List]": [
		"Path", "Color argument", "Width (optional)", "Height (optional)"
	],
	"[Eyes]": [
		"Right", "Left"
	],
	"[Ball Size Override]": [
		"Ball", "Size"
	],
	"[Color Info Override]": [
		"Ball", "Color", "Group (optional)", "Texture (optional)"
	],
	"[Outline Color Override]": [
		"Ball", "Outline color"
	],
	"[Fuzz Override]": [
		"Ball", "Fuzz"
	],
	"[Add Ball Override]": [
		"Ball", "x", "y", "z"
	]
}

static func get_columns(section_tag: String) -> Array:
	return SECTION_COLUMNS.get(section_tag, [])

static func get_generic_columns(count: int) -> Array:
	var names: Array = []
	for i in range(count):
		names.append("Column " + str(i))
	return names
