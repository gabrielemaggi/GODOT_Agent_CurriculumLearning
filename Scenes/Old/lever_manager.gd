extends Node3D

class_name LevelManager

@export var level_scenes: Array[PackedScene] = []
@export var sync_node_path: NodePath

var current_level: Node = null
var current_player: Node = null
@onready var current_sync: Node = $Sync

var level_index: int = 0

signal level_loaded

func _ready():
	if sync_node_path:
		current_sync = get_node(sync_node_path)
	load_level(level_index)

func load_level(index: int) -> bool:
	if index < 0 or index >= level_scenes.size():
		printerr("Invalid level index: ", index)
		return false
	
	# Cleanup previous level
	if current_level:
		current_level.queue_free()
		current_level = null
	
	# Instantiate new level
	current_level = level_scenes[index].instantiate()
	if not current_level:
		printerr("Failed to instantiate level: ", level_scenes[index].resource_name)
		return false
	
	add_child(current_level)
	
	# Find player and sync node
	find_player()
	if current_sync:
		current_sync.connect_level(current_level)
	
	emit_signal("level_loaded")
	print("Loaded level: ", level_scenes[index].resource_name)
	return true

func find_player():
	# Assuming player is directly under level root with name "Player"
	current_player = current_level.get_node_or_null("Player")
	
	if current_player and current_player.has_method("connect_episode_signal"):
		current_player.connect_episode_signal(self, "_on_episode_complete")
	else:
		printerr("Player node not found or missing required methods")

func _on_episode_complete():
	print("Episode completed. Advancing to next level...")
	level_index += 1
	load_level(level_index)

func _exit_tree():
	if current_level:
		current_level.queue_free()
