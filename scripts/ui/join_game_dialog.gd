extends Control
## Dialog for entering server IP address and port to join multiplayer game

signal join_requested(ip_address: String, port: int)
signal cancelled

@onready var ip_input: LineEdit = $Panel/VBoxContainer/IPContainer/IPInput
@onready var port_input: LineEdit = $Panel/VBoxContainer/PortContainer/PortInput
@onready var join_button: Button = $Panel/VBoxContainer/ButtonContainer/JoinButton
@onready var cancel_button: Button = $Panel/VBoxContainer/ButtonContainer/CancelButton


func _ready() -> void:
	# Set default values
	ip_input.text = "127.0.0.1"
	port_input.text = str(GlobalGameState.server_port)

	# Connect signals
	join_button.pressed.connect(_on_join_button_pressed)
	cancel_button.pressed.connect(_on_cancel_button_pressed)
	ip_input.text_submitted.connect(_on_ip_submitted)
	port_input.text_submitted.connect(_on_port_submitted)

	# Focus IP input
	ip_input.grab_focus()


func _on_join_button_pressed() -> void:
	AudioManager.play_button_click()
	var ip: String = ip_input.text.strip_edges()
	var port: int = int(port_input.text)

	# Validate inputs
	if ip.is_empty():
		ip = "127.0.0.1"

	if port <= 0 or port > 65535:
		port = GlobalGameState.server_port

	join_requested.emit(ip, port)
	queue_free()


func _on_cancel_button_pressed() -> void:
	AudioManager.play_button_click()
	cancelled.emit()
	queue_free()


func _on_ip_submitted(_text: String) -> void:
	# Enter on IP field moves to port
	port_input.grab_focus()


func _on_port_submitted(_text: String) -> void:
	# Enter on port field triggers join
	_on_join_button_pressed()
