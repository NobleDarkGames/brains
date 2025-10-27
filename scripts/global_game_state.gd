extends Node
## Global game state singleton
## Stores settings that persist between scene changes

var is_solo_mode := false
var is_host := false
var server_address := "127.0.0.1"
var server_port := 7777


func reset():
	"""Reset all state to defaults"""
	is_solo_mode = false
	is_host = false
	server_address = "127.0.0.1"
	server_port = 7777
