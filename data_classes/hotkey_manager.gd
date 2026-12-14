extends Node
## HotkeyManager.gd
## Centralized hotkey management via Godot's InputMap system.
## All hotkeys are defined as InputMap actions with one or more InputEvent bindings.
## User-customizable bindings are saved to user://hotkeys.cfg under "Hotkeys" section.
## Default bindings are used as fallbacks if config is missing or corrupted.
## Context-specific bindings use a prefix: <context>_<action> (e.g., texture_editor_tool_brush).

const HOTKEYS_SECTION: String = "HotkeyProperties"
const PROFILES_SECTION: String = "HotkeyProfiles"

signal hotkeys_reloaded

# macOS keeps Cmd+Q (quit), Cmd+H (hide) and Cmd+Space (Spotlight) for itself
const MACOS_RESERVED_COMMAND_KEYS: Array = [KEY_Q, KEY_H, KEY_SPACE]

var _command_label_regex: RegEx = RegEx.new()

var context_specific_actions: Array = [
	"texture_tool_line", "texture_tool_hline", "texture_tool_vline",
	"texture_tool_brush", "texture_tool_eraser", "texture_tool_eyedropper",
	"texture_tool_fill",
	"texture_tool_bucket_toggle",
	"design_stamp_scale", "design_stamp_scale_down", "design_stamp_rotate", "design_stamp_rotate_down",
	"design_sync_brush", "design_sync_line", "design_sync_horizontal", "design_sync_vertical",
	"paint_palette_multi_pick",
	"text_save", "text_undo", "text_redo", "text_find",
	"text_next_section", "text_prev_section", "text_jump_ball_index",
]

var web_shift_aliases: Dictionary = {
	KEY_MINUS: KEY_UNDERSCORE,
	KEY_EQUAL: KEY_PLUS,
	KEY_BRACKETLEFT: KEY_BRACELEFT,
	KEY_BRACKETRIGHT: KEY_BRACERIGHT,
	KEY_SEMICOLON: KEY_COLON,
	KEY_APOSTROPHE: KEY_QUOTEDBL,
	KEY_COMMA: KEY_LESS,
	KEY_PERIOD: KEY_GREATER,
	KEY_SLASH: KEY_QUESTION,
	KEY_BACKSLASH: KEY_BAR
}

var non_remappable_actions: Array = [
	"viewport_rotate",
	"select_tools_menu_alt",
	"paint_draw",
	"paint_eraser",
	"paint_freeline",
	"preset_apply",
	"preset_eyedropper",
	"recolor_apply",
	"line_connect",
	"visual_scale",
	"global_box_select",
	"move_scale_group",
	"move_group_pan",
	"move_set_pivot",
]

func is_context_specific(action: String) -> bool:
	return action in context_specific_actions

func is_non_remappable(action: String) -> bool:
	return action in non_remappable_actions

var default_bindings: Dictionary = {
	# === Viewport / Camera ===
	"viewport_zoom_in": { "scancode": BUTTON_WHEEL_UP, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_zoom_out": { "scancode": BUTTON_WHEEL_DOWN, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_zoom_in_incremental": { "scancode": KEY_PLUS, "physical_scancode": KEY_EQUAL, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"viewport_zoom_out_incremental": { "scancode": KEY_MINUS, "physical_scancode": KEY_MINUS, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"viewport_zoom_in_alt2": { "scancode": KEY_KP_ADD, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"viewport_zoom_out_alt2": { "scancode": KEY_KP_SUBTRACT, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"viewport_pan": { "scancode": BUTTON_MIDDLE, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_pan_alt": { "scancode": KEY_SPACE, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_rotate": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_front": { "scancode": KEY_1, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_bottom": { "scancode": KEY_2, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_top": { "scancode": KEY_3, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_right": { "scancode": KEY_4, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_left": { "scancode": KEY_5, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_back": { "scancode": KEY_6, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_iso_rb": { "scancode": KEY_7, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_iso_rt": { "scancode": KEY_8, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_iso_lb": { "scancode": KEY_9, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"viewport_view_iso_lt": { "scancode": KEY_0, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"global_undo": { "scancode": KEY_Z, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"global_redo": { "scancode": KEY_Y, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"global_exit_mode": { "scancode": KEY_ESCAPE, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"global_box_select": { "scancode": BUTTON_LEFT, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"global_multi_select": { "scancode": BUTTON_LEFT, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"global_unhide_all": { "scancode": KEY_H, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"global_flash_ballz": { "scancode": KEY_Q, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"global_toggle_hotkey_overlay": { "scancode": KEY_F1, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Mode Toggles ===
	"mode_toggle_select": { "scancode": KEY_S, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_paintball": { "scancode": KEY_W, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_paintball_alt": { "scancode": KEY_B, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"mode_toggle_move": { "scancode": KEY_U, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_move_alt": { "scancode": KEY_M, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"mode_toggle_preset": { "scancode": KEY_R, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_preset_alt": { "scancode": KEY_G, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"mode_toggle_line": { "scancode": KEY_E, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_line_alt": { "scancode": KEY_L, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"mode_toggle_recolor": { "scancode": KEY_G, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_recolor_alt": { "scancode": KEY_F, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"mode_toggle_shape": { "scancode": KEY_D, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_shape_alt": { "scancode": KEY_P, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"mode_toggle_auto_paintballer": { "scancode": KEY_A, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_palette_viewer": { "scancode": KEY_T, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_variation_viewer": { "scancode": KEY_V, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"mode_toggle_capture_headshot": { "scancode": KEY_K, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Select Mode (hovering a ball) ===
	"select_jump_info": { "scancode": KEY_B, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_info_alt": { "scancode": KEY_Z, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_move": { "scancode": KEY_X, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_move_alt": { "scancode": KEY_M, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_project": { "scancode": KEY_C, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_project_alt": { "scancode": KEY_P, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_line": { "scancode": KEY_V, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_line_alt": { "scancode": KEY_L, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_jump_paintball": { "scancode": KEY_J, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_delete_ball": { "scancode": KEY_DELETE, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_hide_ball": { "scancode": KEY_H, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_cycle_nearby": { "scancode": KEY_N, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_cycle_nearby_alt": { "scancode": KEY_TAB, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"select_tools_menu": { "scancode": KEY_SPACE, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"select_tools_menu_alt": { "scancode": BUTTON_RIGHT, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Move Mode ===
	"move_lock_ball": { "scancode": KEY_Q, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_unlock_all": { "scancode": KEY_Q, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"move_set_pivot": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"move_scale_group": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": true, "alt": true, "meta": false },
	"move_group_pan": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"move_nudge_positive": { "scancode": KEY_EQUAL, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_nudge_positive_alt": { "scancode": KEY_KP_ADD, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_nudge_negative": { "scancode": KEY_MINUS, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_nudge_negative_alt": { "scancode": KEY_KP_SUBTRACT, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_nudge_value_up": { "scancode": KEY_UP, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_nudge_value_down": { "scancode": KEY_DOWN, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"move_mini_undo": { "scancode": KEY_Z, "ctrl": true, "shift": true, "alt": false, "meta": false },
	"move_mini_redo": { "scancode": KEY_X, "ctrl": true, "shift": true, "alt": false, "meta": false },
	"move_duplicate_selection": { "scancode": KEY_D, "ctrl": true, "shift": false, "alt": false, "meta": false },

	# === Paintball Mode ===
	"paint_draw": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"paint_eraser": { "scancode": BUTTON_LEFT, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"paint_freeline": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"paint_straight_line": { "scancode": KEY_L, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"paint_straight_line_alt": { "scancode": KEY_ALT, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"paint_lock_axis_x": { "scancode": KEY_X, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"paint_lock_axis_y": { "scancode": KEY_Y, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"paint_scale_brush": { "scancode": BUTTON_WHEEL_UP, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"paint_scale_brush_down": { "scancode": BUTTON_WHEEL_DOWN, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"paint_scale_brush_alt": { "scancode": KEY_UP, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"paint_scale_brush_alt_down": { "scancode": KEY_DOWN, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"paint_mini_undo": { "scancode": KEY_Z, "ctrl": true, "shift": true, "alt": false, "meta": false },
	"paint_mini_redo": { "scancode": KEY_X, "ctrl": true, "shift": true, "alt": false, "meta": false },
	"paint_palette_multi_pick": { "scancode": KEY_SHIFT, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Paintball Design Mode ===
	"design_stamp_scale": { "scancode": BUTTON_WHEEL_UP, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"design_stamp_scale_down": { "scancode": BUTTON_WHEEL_DOWN, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"design_stamp_rotate": { "scancode": BUTTON_WHEEL_UP, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"design_stamp_rotate_down": { "scancode": BUTTON_WHEEL_DOWN, "ctrl": false, "shift": false, "alt": true, "meta": false },
	"design_sync_brush": { "scancode": KEY_B, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"design_sync_line": { "scancode": KEY_L, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"design_sync_horizontal": { "scancode": KEY_H, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"design_sync_vertical": { "scancode": KEY_V, "ctrl": true, "shift": false, "alt": false, "meta": false },

	# === Visual Editing (global drag) ===
	"visual_move": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": true, "alt": false, "meta": false },
	"visual_scale": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": true, "alt": true, "meta": false },

	# === Axis Lock (dragging) ===
	"axis_lock_x": { "scancode": KEY_X, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"axis_lock_y": { "scancode": KEY_Y, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"axis_lock_z": { "scancode": KEY_Z, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Preset Mode ===
	"preset_apply": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"preset_eyedropper": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": true, "meta": false },

	# === Recolor Mode ===
	"recolor_apply": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Line Mode ===
	"line_connect": { "scancode": BUTTON_LEFT, "ctrl": false, "shift": false, "alt": false, "meta": false },

	# === Text Editor ===
	"text_save": { "scancode": KEY_S, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"text_undo": { "scancode": KEY_Z, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"text_redo": { "scancode": KEY_Y, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"text_find": { "scancode": KEY_F, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"text_next_section": { "scancode": KEY_PAGEDOWN, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"text_prev_section": { "scancode": KEY_PAGEUP, "ctrl": false, "shift": false, "alt": false, "meta": false },
	"text_jump_ball_index": { "scancode": KEY_Q, "ctrl": true, "shift": false, "alt": false, "meta": false },

	# === Texture Editor ===
	"texture_tool_line": { "scancode": KEY_L, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"texture_tool_hline": { "scancode": KEY_H, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"texture_tool_vline": { "scancode": KEY_V, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"texture_tool_brush": { "scancode": KEY_B, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"texture_tool_eraser": { "scancode": KEY_E, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"texture_tool_eyedropper": { "scancode": KEY_Q, "ctrl": true, "shift": false, "alt": false, "meta": false },
	"texture_tool_fill": { "scancode": KEY_G, "ctrl": true, "shift": false, "alt": false, "meta": false },
}

var action_groups: Dictionary = {
	"Viewport / Camera": [
		"viewport_zoom_in", "viewport_zoom_out", "viewport_zoom_in_incremental", "viewport_zoom_out_incremental",
		"viewport_pan", "viewport_pan_alt", "viewport_rotate",
		"viewport_view_front", "viewport_view_bottom", "viewport_view_top", "viewport_view_right",
		"viewport_view_left", "viewport_view_back", "viewport_view_iso_rb", "viewport_view_iso_rt",
		"viewport_view_iso_lb", "viewport_view_iso_lt",
		"global_undo", "global_redo", "global_exit_mode",
		"global_box_select", "global_multi_select", "global_unhide_all", "global_flash_ballz",
		"global_toggle_hotkey_overlay"
	],
	"Mode Toggles": [
		"mode_toggle_select", "mode_toggle_paintball", "mode_toggle_paintball_alt",
		"mode_toggle_move", "mode_toggle_move_alt", "mode_toggle_preset", "mode_toggle_preset_alt",
		"mode_toggle_line", "mode_toggle_line_alt", "mode_toggle_recolor", "mode_toggle_recolor_alt",
		"mode_toggle_shape", "mode_toggle_shape_alt",
		"mode_toggle_auto_paintballer", "mode_toggle_palette_viewer",
		"mode_toggle_variation_viewer", "mode_toggle_capture_headshot"
	],
	"Select Mode": [
		"select_jump_info", "select_jump_info_alt", "select_jump_move", "select_jump_move_alt",
		"select_jump_project", "select_jump_project_alt", 		"select_jump_line", "select_jump_line_alt",
		"select_jump_paintball",
		"select_delete_ball", "select_hide_ball", "select_cycle_nearby", "select_cycle_nearby_alt",
		"select_tools_menu", "select_tools_menu_alt"
	],
	"Move Mode": [
		"move_lock_ball", "move_unlock_all", "move_set_pivot", "move_scale_group", "move_group_pan",
		"move_nudge_positive", "move_nudge_positive_alt", "move_nudge_negative", "move_nudge_negative_alt",
		"move_nudge_value_up", "move_nudge_value_down",
		"move_mini_undo", "move_mini_redo",
		"move_duplicate_selection"
	],
	"Paintball Mode": [
		"paint_draw", "paint_eraser", "paint_freeline",
		"paint_straight_line", "paint_straight_line_alt",
		"paint_lock_axis_x", "paint_lock_axis_y",
		"paint_scale_brush", "paint_scale_brush_down", "paint_scale_brush_alt", "paint_scale_brush_alt_down",
		"paint_mini_undo", "paint_mini_redo",
		"paint_palette_multi_pick"
	],
	"Paintball Design": [
		"design_stamp_scale", "design_stamp_scale_down", "design_stamp_rotate", "design_stamp_rotate_down",
		"design_sync_brush", "design_sync_line", "design_sync_horizontal", "design_sync_vertical"
	],
	"Visual Editing": [
		"visual_move", "visual_scale"
	],
	"Axis Lock": [
		"axis_lock_x", "axis_lock_y", "axis_lock_z"
	],
	"Preset Mode": [
		"preset_apply", "preset_eyedropper"
	],
	"Recolor Mode": [
		"recolor_apply"
	],
	"Line Mode": [
		"line_connect"
	],
	"Text Editor": [
		"text_save", "text_undo", "text_redo", "text_find",
		"text_next_section", "text_prev_section", "text_jump_ball_index"
	],
	"Texture Editor": [
		"texture_tool_line", "texture_tool_hline", "texture_tool_vline",
		"texture_tool_brush", "texture_tool_eraser", "texture_tool_eyedropper",
		"texture_tool_fill"
	],
}

# User-customized bindings: action_name -> binding dictionary
var user_bindings: Dictionary = {}

# Loaded hotkey profiles: profile_name -> bindings dictionary
var profiles: Dictionary = {}

var action_display_names: Dictionary = {
	"viewport_zoom_in": "Zoom In (continuous)",
	"viewport_zoom_out": "Zoom Out (continuous)",
	"viewport_zoom_in_incremental": "Zoom In (incremental)",
	"viewport_zoom_out_incremental": "Zoom Out (incremental)",
	"viewport_pan": "Pan Camera",
	"viewport_pan_alt": "Pan Camera",
	"viewport_rotate": "Rotate Camera",
	"viewport_view_front": "View: Front",
	"viewport_view_bottom": "View: Bottom",
	"viewport_view_top": "View: Top",
	"viewport_view_right": "View: Right",
	"viewport_view_left": "View: Left",
	"viewport_view_back": "View: Back",
	"viewport_view_iso_rb": "View: Right-Bottom Iso",
	"viewport_view_iso_rt": "View: Right-Top Iso",
	"viewport_view_iso_lb": "View: Left-Bottom Iso",
	"viewport_view_iso_lt": "View: Left-Top Iso",
	"global_undo": "Undo",
	"global_redo": "Redo",
	"global_exit_mode": "Exit Mode",
	"global_box_select": "Box Selection",
	"global_multi_select": "Multi-Select",
	"global_unhide_all": "Unhide All Balls",
	"global_flash_ballz": "Flash Ballz/Linez",
	"global_toggle_hotkey_overlay": "Toggle Hotkey Overlay",
	"mode_toggle_select": "Toggle Select Mode",
	"mode_toggle_paintball": "Toggle Paintball Mode",
	"mode_toggle_paintball_alt": "Toggle Paintball Mode",
	"mode_toggle_move": "Toggle Move Mode",
	"mode_toggle_move_alt": "Toggle Move Mode",
	"mode_toggle_preset": "Toggle Preset Mode",
	"mode_toggle_preset_alt": "Toggle Preset Mode",
	"mode_toggle_line": "Toggle Line Mode",
	"mode_toggle_line_alt": "Toggle Line Mode",
	"mode_toggle_recolor": "Toggle Recolor Mode",
	"mode_toggle_recolor_alt": "Toggle Recolor Mode",
	"mode_toggle_shape": "Toggle Shape Mode",
	"mode_toggle_shape_alt": "Toggle Shape Mode",
	"mode_toggle_auto_paintballer": "Toggle Auto Paintballer",
	"mode_toggle_palette_viewer": "Toggle Palette Viewer",
	"mode_toggle_variation_viewer": "Toggle Variation Viewer",
	"mode_toggle_capture_headshot": "Capture Headshot",
	"select_jump_info": "Jump to Ball Info",
	"select_jump_info_alt": "Jump to Ball Info",
	"select_jump_move": "Jump to Move Lines",
	"select_jump_move_alt": "Jump to Move Lines",
	"select_jump_project": "Jump to Project Lines",
	"select_jump_project_alt": "Jump to Project Lines",
	"select_jump_line": "Jump to Linez",
	"select_jump_line_alt": "Jump to Linez",
	"select_jump_paintball": "Jump to Paintball",
	"select_delete_ball": "Delete Ball",
	"select_hide_ball": "Hide Ball",
	"select_cycle_nearby": "Cycle Nearby Balls",
	"select_cycle_nearby_alt": "Cycle Nearby Balls",
	"select_tools_menu": "Open Tools Menu",
	"select_tools_menu_alt": "Open Tools Menu",
	"move_lock_ball": "Lock/Unlock Ball",
	"move_unlock_all": "Unlock All",
	"move_set_pivot": "Set Pivot Ball",
	"move_scale_group": "Scale/Resize Group",
	"move_group_pan": "Group Pan",
	"move_nudge_positive": "(+) Nudge X/Y/Z +",
	"move_nudge_positive_alt": "(+) Nudge X/Y/Z +",
	"move_nudge_negative": "(-) Nudge X/Y/Z +",
	"move_nudge_negative_alt": "(-) Nudge X/Y/Z +",
	"move_nudge_value_up": "Inc Nudge Amount X/Y/Z +",
	"move_nudge_value_down": "Dec Nudge Amount X/Y/Z +",
	"move_mini_undo": "Mini-History Undo",
	"move_mini_redo": "Mini-History Redo",
	"move_duplicate_selection": "Duplicate Selection",
	"paint_draw": "Draw Paintball",
	"paint_eraser": "Eraser",
	"paint_freeline": "Freeline",
	"paint_straight_line": "Straight Line",
	"paint_straight_line_alt": "Straight Line",
	"paint_lock_axis_x": "Lock Axis X (straight line)",
	"paint_lock_axis_y": "Lock Axis Y (straight line)",
	"paint_scale_brush": "Scale Brush (up)",
	"paint_scale_brush_down": "Scale Brush (down)",
	"paint_scale_brush_alt": "Scale Brush (up)",
	"paint_scale_brush_alt_down": "Scale Brush (down)",
	"paint_mini_undo": "Mini-History Undo",
	"paint_mini_redo": "Mini-History Redo",
	"paint_palette_multi_pick": "Multi-Pick Palette Color (hold)",
	"design_stamp_scale": "Scale Stamp",
	"design_stamp_scale_down": "Scale Stamp (down)",
	"design_stamp_rotate": "Rotate Stamp",
	"design_stamp_rotate_down": "Rotate Stamp (down)",
	"design_sync_brush": "Sync Brush Mode",
	"design_sync_line": "Sync Line Mode",
	"design_sync_horizontal": "Sync Horizontal",
	"design_sync_vertical": "Sync Vertical",
	"visual_move": "Move Ball (drag)",
	"visual_scale": "Scale Ball (drag)",
	"axis_lock_x": "Axis Lock X",
	"axis_lock_y": "Axis Lock Y",
	"axis_lock_z": "Axis Lock Z",
	"preset_apply": "Apply Preset",
	"preset_eyedropper": "Eyedropper",
	"recolor_apply": "Apply Paint Bucket",
	"line_connect": "Connect Linez",
	"text_save": "Save / Apply Changes",
	"text_undo": "Undo (Text Editor)",
	"text_redo": "Redo (Text Editor)",
	"text_find": "Find/Replace",
	"text_next_section": "Jump to Next Section",
	"text_prev_section": "Jump to Previous Section",
	"text_jump_ball_index": "Jump to Ball Index",
	"texture_tool_line": "Line Tool",
	"texture_tool_hline": "Horizontal Line",
	"texture_tool_vline": "Vertical Line",
	"texture_tool_brush": "Brush Tool",
	"texture_tool_eraser": "Eraser Tool",
	"texture_tool_eyedropper": "Eyedropper",
	"texture_tool_fill": "Fill Tool",
}


func _ready() -> void:
	load_hotkeys()
	if OS.get_name() == "OSX":
		_command_label_regex.compile("\\b(CTRL|Ctrl)\\b(?!\\s*\\+\\s*(?:(?:SHIFT|Shift)\\s*\\+\\s*)?(?:Q|H|SPACE|Space)(?![A-Za-z]))")
		get_tree().connect("node_added", self, "_on_node_added")


## Show Cmd in scene help text for shortcuts that accept it on macOS
func _on_node_added(node: Node) -> void:
	if not node is Control:
		return
	if node.hint_tooltip != "":
		node.hint_tooltip = with_command_labels(node.hint_tooltip)
	# Leave editable text alone; it holds user content
	if node is RichTextLabel and node.bbcode_enabled:
		node.bbcode_text = with_command_labels(node.bbcode_text)
	elif node is Label or node is RichTextLabel or node is Button:
		node.text = with_command_labels(node.text)


func with_command_labels(text: String) -> String:
	if OS.get_name() != "OSX":
		return text
	# Swap the matched modifier names from the end so earlier offsets stay valid
	var matches: Array = _command_label_regex.search_all(text)
	var labelled: String = text
	for i in range(matches.size() - 1, -1, -1):
		var m: RegExMatch = matches[i]
		var name: String = "CMD" if m.get_string(1) == "CTRL" else "Cmd"
		labelled = labelled.substr(0, m.get_start(1)) + name + labelled.substr(m.get_end(1))
	return labelled


## Load hotkeys from config, falling back to defaults
func load_hotkeys() -> void:
	user_bindings = {}
	profiles = {}

	var config: ConfigFile = ConfigFile.new()
	var err: int = config.load(LnzLiveUtils.SETTINGS_PATH)
	if err == OK:
		if config.has_section(HOTKEYS_SECTION) and config.has_section_key(HOTKEYS_SECTION, "bindings"):
			var json_str: String = config.get_value(HOTKEYS_SECTION, "bindings")
			var json: JSONParseResult = JSON.parse(json_str)
			if json.result is Dictionary:
				user_bindings = json.result

		# Load profiles from JSON
		if config.has_section(PROFILES_SECTION):
			var profile_names: Array = config.get_section_keys(PROFILES_SECTION)
			for profile_name in profile_names:
				var val = config.get_value(PROFILES_SECTION, profile_name)
				if val is String:
					var json: JSONParseResult = JSON.parse(val)
					if json.result is Dictionary:
						profiles[profile_name] = json.result

	_apply_bindings()
	emit_signal("hotkeys_reloaded")


func save_hotkeys() -> void:
	_save_hotkeys_to_config()

	_apply_bindings()
	emit_signal("hotkeys_reloaded")

	print("[HotkeyManager] Hotkeys saved to settings.cfg")


func _save_hotkeys_to_config() -> void:
	var config: ConfigFile = ConfigFile.new()
	var err: int = config.load(LnzLiveUtils.SETTINGS_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		printerr("[HotkeyManager] Error loading settings config: ", err)

	if config.has_section(HOTKEYS_SECTION):
		config.erase_section(HOTKEYS_SECTION)

	var json_str: String = JSON.print(user_bindings)
	config.set_value(HOTKEYS_SECTION, "bindings", json_str)

	config.save(LnzLiveUtils.SETTINGS_PATH)


func save_profile(name: String) -> bool:
	if name == "" or name in ["Default"]:
		return false

	var profile: Dictionary = {}
	for action in user_bindings:
		profile[action] = user_bindings[action]

	profiles[name] = profile

	var config: ConfigFile = ConfigFile.new()
	var err: int = config.load(LnzLiveUtils.SETTINGS_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		printerr("[HotkeyManager] Error loading settings config for profile save: ", err)

	if not config.has_section(PROFILES_SECTION):
		config.set_value(PROFILES_SECTION, "_dummy_", null)

	config.set_value(PROFILES_SECTION, name, JSON.print(profile))

	var err2: int = config.save(LnzLiveUtils.SETTINGS_PATH)
	if err2 != OK:
		printerr("[HotkeyManager] Error saving profile: ", err2)
		return false

	print("[HotkeyManager] Profile '", name, "' saved.")
	return true


func load_profile(name: String) -> bool:
	if not profiles.has(name):
		print("[HotkeyManager] Profile '", name, "' not found.")
		return false

	var new_bindings: Dictionary = {}
	for action in profiles[name]:
		new_bindings[action] = profiles[name][action].duplicate()

	user_bindings = new_bindings
	_apply_bindings()
	emit_signal("hotkeys_reloaded")
	print("[HotkeyManager] Profile '", name, "' loaded.")
	return true


func reset_to_defaults() -> void:
	user_bindings = {}
	_apply_bindings()
	_save_hotkeys_to_config()
	emit_signal("hotkeys_reloaded")
	print("[HotkeyManager] Reset to defaults.")


func get_binding(action: String) -> Dictionary:
	if user_bindings.has(action):
		return user_bindings[action]
	if default_bindings.has(action):
		return default_bindings[action]
	return {}


func get_all_actions() -> Array:
	var actions: Array = []
	for action in default_bindings:
		actions.append(action)
	for action in user_bindings:
		if not actions.has(action):
			actions.append(action)
	return actions


func is_action_pressed(action: String) -> bool:
	return Input.is_action_pressed(action)

## On macOS, Ctrl bindings also answer to Cmd, except where the system owns Cmd.
## Ctrl+click arrives as a right-click there, so mouse bindings need Cmd too.
func has_command_alias(binding: Dictionary) -> bool:
	if OS.get_name() != "OSX" or not binding.get("ctrl", false) or binding.get("meta", false):
		return false
	return not binding.get("scancode", 0) in MACOS_RESERVED_COMMAND_KEYS

func is_exact_action(event: InputEvent, action: String) -> bool:
	if not event.is_action(action):
		return false
		
	var binding: Dictionary = get_binding(action)
	if not binding.empty() and (event is InputEventMouseButton or event is InputEventKey):
		var wants_ctrl: bool = binding.get("ctrl", false)
		var wants_meta: bool = binding.get("meta", false)
		if has_command_alias(binding) and event.meta and not event.control:
			wants_ctrl = false
			wants_meta = true
		if event.shift != binding.get("shift", false):
			return false
		if event.control != wants_ctrl:
			return false
		if event.alt != binding.get("alt", false):
			return false
		if event.meta != wants_meta:
			return false
			
	return true


func get_action_display_name(action: String) -> String:
	if action_display_names.has(action):
		return action_display_names[action]
	return action


func get_key_string(binding: Dictionary) -> String:
	if not binding or binding.size() == 0:
		return "None"

	var parts: Array = []

	if binding.get("ctrl", false):
		parts.append("Cmd" if has_command_alias(binding) else "Ctrl")
	if binding.get("shift", false):
		parts.append("Shift")
	if binding.get("alt", false):
		parts.append("Alt")
	if binding.get("meta", false):
		parts.append("Cmd" if OS.get_name() == "OSX" else "Meta")

	var scancode: int = binding.get("scancode", 0)

	if _is_standard_key(scancode):
		var scancode_str: String = OS.get_scancode_string(scancode)
		# Fallback for web exports where OS.get_scancode_string() returns empty
		if scancode_str == "":
			scancode_str = _get_fallback_scancode_string(scancode)
		parts.append(scancode_str)
	elif scancode == BUTTON_WHEEL_UP:
		parts.append("Wheel Up")
	elif scancode == BUTTON_WHEEL_DOWN:
		parts.append("Wheel Down")
	elif scancode == BUTTON_LEFT:
		parts.append("LMB")
	elif scancode == BUTTON_MIDDLE:
		parts.append("MMB")
	elif scancode == BUTTON_RIGHT:
		parts.append("RMB")
	elif scancode >= BUTTON_LEFT and scancode <= BUTTON_RIGHT:
		parts.append("Button " + str(scancode))

	var result: String = ""
	for i in range(parts.size()):
		result += parts[i]
		if i < parts.size() - 1:
			result += " + "
	return result


func _get_fallback_scancode_string(scancode: int) -> String:
	match scancode:
		KEY_SPACE: return "Space"
		KEY_ESCAPE: return "Escape"
		KEY_ENTER: return "Enter"
		KEY_BACKSPACE: return "Backspace"
		KEY_TAB: return "Tab"
		KEY_DELETE: return "Delete"
		KEY_UP: return "Up"
		KEY_DOWN: return "Down"
		KEY_LEFT: return "Left"
		KEY_RIGHT: return "Right"
		KEY_F1: return "F1"
		KEY_F2: return "F2"
		KEY_F3: return "F3"
		KEY_F4: return "F4"
		KEY_F5: return "F5"
		KEY_F6: return "F6"
		KEY_F7: return "F7"
		KEY_F8: return "F8"
		KEY_F9: return "F9"
		KEY_F10: return "F10"
		KEY_F11: return "F11"
		KEY_F12: return "F12"
		_:
			# For alphanumeric keys (A-Z, 0-9), convert ASCII/Unicode value directly
			if (scancode >= KEY_A and scancode <= KEY_Z) or (scancode >= KEY_0 and scancode <= KEY_9):
				return char(scancode).to_upper()
			return "Key_" + str(scancode)
			

func check_conflict(proposed_binding: Dictionary, exclude_action: String = "") -> String:
	if not proposed_binding or proposed_binding.size() == 0:
		return ""

	for action in default_bindings:
		if action == exclude_action:
			continue
		if is_context_specific(action) and not is_context_specific(exclude_action):
			continue
		if is_context_specific(exclude_action) and not is_context_specific(action):
			continue
		var effective = default_bindings[action].duplicate()
		if user_bindings.has(action):
			for key in user_bindings[action]:
				effective[key] = user_bindings[action][key]
		if _bindings_match(proposed_binding, effective):
			return action

	return ""


func _bindings_match(a: Dictionary, b: Dictionary) -> bool:
	if a.get("ctrl", false) != b.get("ctrl", false):
		return false
	if a.get("shift", false) != b.get("shift", false):
		return false
	if a.get("alt", false) != b.get("alt", false):
		return false
	if a.get("meta", false) != b.get("meta", false):
		return false

	var key_a: int = a.get("key_code", -1)
	var key_b: int = b.get("key_code", -1)
	if key_a != -1 and key_b != -1:
		if key_a != key_b:
			return false
	elif key_a != -1 or key_b != -1:
		return false

	var phys_a: int = a.get("physical_scancode", 0)
	var phys_b: int = b.get("physical_scancode", 0)
	
	if phys_a != 0 and phys_b != 0:
		return phys_a == phys_b
	return a.get("scancode", 0) == b.get("scancode", 0)


func _is_standard_key(scancode: int) -> bool:
	return (scancode >= KEY_SPACE and scancode <= KEY_Z) or \
		(scancode >= KEY_ESCAPE and scancode <= KEY_F16) or \
		(scancode >= KEY_SHIFT and scancode <= KEY_META) or \
		(scancode >= KEY_KP_MULTIPLY and scancode <= KEY_KP_9)


func _apply_bindings() -> void:
	_apply_bindings_for_actions(default_bindings.keys())


func _apply_bindings_for_actions(actions_to_apply: Array) -> void:
	# Erase only the actions being updated
	for action_name in actions_to_apply:
		if InputMap.has_action(action_name):
			InputMap.erase_action(action_name)

	# Re-add them with effective bindings
	for action_name in actions_to_apply:
		if not action_name in default_bindings:
			continue
		var binding: Dictionary = default_bindings[action_name]
		var user_override: Dictionary = {}
		if user_bindings.has(action_name):
			user_override = user_bindings[action_name]

		var effective: Dictionary = binding.duplicate()
		for key in user_override:
			effective[key] = user_override[key]

		_input_add_action_input(action_name, effective)


func _update_single_binding(action_name: String) -> void:
	_apply_bindings_for_actions([action_name])


func _input_add_action_input(action_name: String, binding: Dictionary) -> void:
	var input_event: InputEvent = _create_input_event(binding)
	if input_event == null:
		return

	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)

	InputMap.action_add_event(action_name, input_event)

	# Keep the Ctrl event so physical Ctrl still works on macOS
	if has_command_alias(binding):
		var command_binding: Dictionary = binding.duplicate()
		command_binding["ctrl"] = false
		command_binding["meta"] = true
		var command_event: InputEvent = _create_input_event(command_binding)
		if command_event != null:
			InputMap.action_add_event(action_name, command_event)

	# HTML5 / Web fallback: Automatically bind the translated symbol variant
	var scancode: int = binding.get("scancode", 0)
	if binding.get("shift", false) and web_shift_aliases.has(scancode):
		var alias_binding: Dictionary = binding.duplicate()
		alias_binding["scancode"] = web_shift_aliases[scancode]
		alias_binding["shift"] = false
		
		var alias_event: InputEvent = _create_input_event(alias_binding)
		if alias_event != null:
			InputMap.action_add_event(action_name, alias_event)


func _create_input_event(binding: Dictionary) -> InputEvent:
	if not binding or binding.size() == 0:
		return null

	var scancode: int = binding.get("scancode", 0)

	if scancode == BUTTON_WHEEL_UP or scancode == BUTTON_WHEEL_DOWN or \
	   scancode == BUTTON_LEFT or scancode == BUTTON_RIGHT or \
	   scancode == BUTTON_MIDDLE or (scancode >= BUTTON_LEFT and scancode <= BUTTON_XBUTTON2):
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = scancode
		event.control = binding.get("ctrl", false)
		event.shift = binding.get("shift", false)
		event.alt = binding.get("alt", false)
		event.meta = binding.get("meta", false)
		return event

	if _is_standard_key(scancode):
		var event: InputEventKey = InputEventKey.new()
		event.scancode = scancode
		var phys: int = binding.get("physical_scancode", 0)
		if phys != 0:
			event.unicode = phys
		event.pressed = true
		event.control = binding.get("ctrl", false)
		event.shift = binding.get("shift", false)
		event.alt = binding.get("alt", false)
		event.meta = binding.get("meta", false)
		return event

	return null


func get_profile_names() -> Array:
	var names: Array = ["Default"]
	for name in profiles:
		if not names.has(name):
			names.append(name)
	return names


func has_profile(name: String) -> bool:
	return profiles.has(name) or name == "Default"


func erase_profile(name: String) -> bool:
	if name == "Default":
		return false
	if not profiles.has(name):
		return false

	profiles.erase(name)

	var config: ConfigFile = ConfigFile.new()
	var err: int = config.load(LnzLiveUtils.SETTINGS_PATH)
	if err != OK and err != ERR_FILE_NOT_FOUND:
		printerr("[HotkeyManager] Error loading settings config for profile erase: ", err)

	if config.has_section(PROFILES_SECTION) and config.has_section_key(PROFILES_SECTION, name):
		config.erase_section_key(PROFILES_SECTION, name)

	config.save(LnzLiveUtils.SETTINGS_PATH)
	return true


func get_all_user_bindings() -> Dictionary:
	return user_bindings.duplicate()


func set_all_user_bindings(bindings: Dictionary) -> void:
	user_bindings = bindings.duplicate()
	_apply_bindings()
	emit_signal("hotkeys_reloaded")
