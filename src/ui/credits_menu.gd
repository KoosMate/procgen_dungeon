extends Control
## Format the project's credits as linked text for the main menu.

const MAIN_MENU_SCENE: String = "res://src/ui/main_menu.tscn"
const CREDITS_PATH: String = "res://CREDITS.md"
const HEADING_FONT_SIZE: int = 24
const CREDIT_FONT_SIZE: int = 20

var _markdown_link_regex: RegEx = RegEx.create_from_string(
		"\\[([^\\]]+)\\]\\((https?://[^\\s\\)]+)\\)")
var _bare_url_regex: RegEx = RegEx.create_from_string("https?://[^\\s\\[\\]]+")

@onready var menu_panel: MarginContainer = $MarginContainer
@onready var credits_label: RichTextLabel = %CreditsLabel
@onready var back_button: Button = %BackButton


func _ready() -> void:
	Utils.animate_menu_entrance(menu_panel)
	back_button.mouse_entered.connect(back_button.grab_focus)
	Utils.wire_menu_button(back_button)
	back_button.grab_focus()
	credits_label.text = _build_credits_bbcode()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()


func _on_back_button_pressed() -> void:
	SceneTransition.change_scene_to_file(MAIN_MENU_SCENE)


func _on_credits_label_meta_clicked(meta: Variant) -> void:
	OS.shell_open(str(meta))


func _build_credits_bbcode() -> String:
	var file: FileAccess = FileAccess.open(CREDITS_PATH, FileAccess.READ)
	if file == null:
		push_error("Couldn't open '%s': %s"
				% [CREDITS_PATH, error_string(FileAccess.get_open_error())])
		return "[i]Credits are unavailable.[/i]"
	return _markdown_to_bbcode(file.get_as_text())


func _markdown_to_bbcode(markdown: String) -> String:
	var heading_color: String = "#" + GlassStyles.GOLDEN_FONT_COLOR.to_html(false)
	var lines: PackedStringArray = []
	for raw_line: String in markdown.split("\n"):
		var line: String = raw_line.strip_edges()
		if line.begins_with("# "):
			continue
		elif line.begins_with("## "):
			lines.append("[font_size=%d][b][color=%s]%s[/color][/b][/font_size]"
					% [HEADING_FONT_SIZE, heading_color, _inline(line.substr(3))])
		elif line.begins_with("### "):
			lines.append("[font_size=%d][b]- %s[/b][/font_size]"
					% [CREDIT_FONT_SIZE, _inline(line.substr(4))])
		elif line.begins_with("- "):
			lines.append("[indent]• %s[/indent]" % _inline(line.substr(2)))
		else:
			lines.append(_inline(line))
	return "\n".join(lines)


## Convert links before emphasis to keep the BBCode valid.
func _inline(text: String) -> String:
	var result: String = ""
	var cursor: int = 0
	for link_match: RegExMatch in _markdown_link_regex.search_all(text):
		result += _format_plain_inline(text.substr(cursor, link_match.get_start() - cursor))
		result += "[url=%s]%s[/url]" % [
			link_match.get_string(2),
			_bold(link_match.get_string(1)),
		]
		cursor = link_match.get_end()
	result += _format_plain_inline(text.substr(cursor))
	return result


func _format_plain_inline(text: String) -> String:
	return _linkify(_bold(text))


func _bold(text: String) -> String:
	var result: String = ""
	var segments: PackedStringArray = text.split("**")
	for i: int in segments.size():
		result += segments[i] if i % 2 == 0 else "[b]%s[/b]" % segments[i]
	return result


## Skip formatter output already wrapped in BBCode.
func _linkify(text: String) -> String:
	return _bare_url_regex.sub(text, "[url=$0]$0[/url]", true)
