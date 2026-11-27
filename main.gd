extends Control

var session

var waiting_for_slot = false
var waiting_for_pass = false
var password = ""

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	if FileAccess.file_exists("user://save.dat"):
		var text = load_from_file()
		if !text.is_empty():
			$Panel/IPTextEdit.text = text
	session = load("res://Backend.cs").new()
	session.APChatText.connect(_on_ap_chat_text)
	session.APHint.connect(_on_ap_hint)

func _exit_tree() -> void:
	if !$Panel/IPTextEdit.text.is_empty():
		save_to_file($Panel/IPTextEdit.text)
	$Panel/LogRichTextLabel.free()
	session.free()


func _on_connect_button_pressed() -> void:
	if $Panel/ConnectButton.text == "Connect":
		var ip: String = session.Connect($Panel/IPTextEdit.text)
		if ip == "Connection failed. The server may not be up!" or ip.is_empty():
			$Panel/LogRichTextLabel.add_text("Connection failed. The server may not be up!")
			$Panel/LogRichTextLabel.newline()
			return
		$Panel/IPTextEdit.editable = false
		$Panel/LogRichTextLabel.add_text(ip)
		$Panel/LogRichTextLabel.newline()
		if ip.contains("a password is required"):
			waiting_for_pass = true
			$Panel/LogRichTextLabel.add_text("Enter the password:")
			$Panel/LogRichTextLabel.newline()
		else:
			waiting_for_slot = true
			$Panel/LogRichTextLabel.add_text("Enter your slot name:")
			$Panel/LogRichTextLabel.newline()
		$Panel/ConnectButton.text = "Disconnect"
		$Panel/TextEdit.editable = true
	elif $Panel/ConnectButton.text == "Disconnect":
		session.Disconnect()
		waiting_for_slot = false
		waiting_for_pass = false
		password = ""
		$Panel/IPTextEdit.editable = true
		$Panel/ConnectButton.text = "Connect"
		$Panel/LogRichTextLabel.add_text("Disconnected. Press connect to rejoin.")
		$Panel/LogRichTextLabel.newline()
		$Panel/TextEdit.editable = false
		var count = $Panel/HintPanel/ScrollContainer/VBoxContainer.get_child_count()
		for i in count:
			var node = $Panel/HintPanel/ScrollContainer/VBoxContainer.get_child(i)
			$Panel/HintPanel/ScrollContainer/VBoxContainer.remove_child(node)
			node.free()



func _on_text_edit_text_submitted(new_text: String) -> void:
	$Panel/TextEdit.clear()
	if waiting_for_pass:
		password = new_text
		$Panel/LogRichTextLabel.add_text("Enter your slot name:")
		$Panel/LogRichTextLabel.newline()
		waiting_for_slot = true
		waiting_for_pass = false
		return
	elif waiting_for_slot:
		if session.LoginSlot(new_text, password):
			waiting_for_slot = false
			waiting_for_pass = false
	else:
		session.SendMSG(new_text)


func _on_ap_chat_text(text: String) -> void:
	call_deferred("_display_ap_chat_text", text)

func _display_ap_chat_text(text: String) -> void:
	$Panel/LogRichTextLabel.add_text(text)
	$Panel/LogRichTextLabel.newline()


func _on_hint_button_toggled(toggled_on: bool) -> void:
	if toggled_on:
		$Panel/HBoxContainer/ArchipelagoButton.button_pressed = false
		$Panel/HBoxContainer/HintButton.button_pressed = true
		$Panel/LogRichTextLabel.visible = false
		$Panel/HintPanel.visible = true
	elif !$Panel/HBoxContainer/ArchipelagoButton.button_pressed:
		$Panel/HBoxContainer/HintButton.button_pressed = true


func _on_archipelago_button_toggled(toggled_on: bool) -> void:
	if toggled_on:
		$Panel/HBoxContainer/ArchipelagoButton.button_pressed = true
		$Panel/HBoxContainer/HintButton.button_pressed = false
		$Panel/LogRichTextLabel.visible = true
		$Panel/HintPanel.visible = false
	elif !$Panel/HBoxContainer/HintButton.button_pressed:
		$Panel/HBoxContainer/ArchipelagoButton.button_pressed = true


func _on_ap_hint(hints: Array) -> void:
	call_deferred("_display_ap_hint", hints)

func _display_ap_hint(hints: Array) -> void:
	for hint in hints:
		if hint.is_empty():
			continue
		var box = HBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var counter = 0
		for item: String in hint:
			var label = Label.new()
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if counter != 1:
				label.text = item
			match counter:
				0: label.add_theme_color_override("font_color", Color("#EE00EE"))
				1: 
					var split = item.split(':')
					label.text = split[0]
					var itemtier = int(split[1])
					match itemtier:
						0: label.add_theme_color_override("font_color", Color("#00EEEE"))
						1: label.add_theme_color_override("font_color", Color("#AD98ED"))
						2: label.add_theme_color_override("font_color", Color("#6A88E2"))
						4: label.add_theme_color_override("font_color", Color("#FA8072"))
						_: pass
				2: label.add_theme_color_override("font_color", Color("#FAFAD2"))
				3: label.add_theme_color_override("font_color", Color("#119C5C"))
				4: label.add_theme_color_override("font_color", Color("#9CCAFF"))
				5:
					match item:
						"Found": label.add_theme_color_override("font_color", Color("#119C5C"))
						"NoPriority": label.add_theme_color_override("font_color", Color("#00EEEE"))
						"Avoid": label.add_theme_color_override("font_color", Color("#FA8072"))
						"Priority": label.add_theme_color_override("font_color", Color("#AD98ED"))
						_: pass
				_: pass
			box.add_child(label)
			counter = counter + 1
		$Panel/HintPanel/ScrollContainer/VBoxContainer.add_child(box)

func save_to_file(content: String):
	var file = FileAccess.open("user://save.dat", FileAccess.WRITE)
	file.store_string(content)

func load_from_file():
	var file = FileAccess.open("user://save.dat", FileAccess.READ)
	var content = file.get_as_text()
	return content
