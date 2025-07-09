@icon("res://Advanced Vehicle Controller/Textures/MVehicleBody3D.png")
extends VehicleBody3D
class_name AVC3

# --- Core References ---
@export var ai_controller_3d: Node3D
@onready var ray_cast_sensor_3d: RayCastSensor3D = $RayCastSensor3D
@onready var spawn_point: Node3D = $"../SpawnPoint"

# --- Vehicle Parameters ---
@export_range(0.1, 5.0) var acceleration_power: float = 2.0
@export_range(0.1, 5.0) var brake_power: float = 3.0
@export_range(0.1, 1.0) var steering_sensitivity: float = 0.6
@export_range(0.1, 3.0) var max_speed: float = 2.0

# --- Input Settings ---
@export var acceleration_axis: String = "ui_up"
@export var brake_axis: String = "ui_down"
@export var steering_axis_sx: String = "ui_left"
@export var steering_axis_dx: String = "ui_rigth"
@export var reset_action: String = "ui_accept"

# --- AI Observation Data ---
var observations: Dictionary = {
	"rays": [],
	"velocity": 0.0,
	"rotation": 0.0,
	"checkpoints": []
}

# --- Runtime Variables ---
var current_speed: float = 0.0
var checkpoints_passed: Array = []
var rays = []
var ray_length = 50.0

#////////////////////////////////////////////////////////////////////////////////////////////////#
# Initialization & Core Loop
#////////////////////////////////////////////////////////////////////////////////////////////////#
func _ready() -> void:
	if ai_controller_3d:
		ai_controller_3d.init(self)
		ai_controller_3d.set_max_step(5000)
	
	rays = ray_cast_sensor_3d.rays

func _physics_process(delta: float) -> void:
	_calculate_speed()
	
	if ai_controller_3d:
		_update_observations()
		_apply_ai_controls()
		ai_controller_3d.reward -= 0.0001  # Small penalty for survival
	else:
		_apply_human_controls()
		
	# Common updates for both control types
	_update_debug_display()

#////////////////////////////////////////////////////////////////////////////////////////////////#
# AI Control Interface
#////////////////////////////////////////////////////////////////////////////////////////////////#
func _apply_ai_controls() -> void:
	# Get normalized inputs from AI
	var steering = ai_controller_3d.steering_input
	var acceleration = ai_controller_3d.throttle_input
	
	# Apply steering
	angular_velocity = Vector3(0, steering * steering_sensitivity, 0)
	
	# Apply movement forces
	var force = acceleration * acceleration_power
	engine_force = force
	brake = brake_power if abs(force) < 0.1 else 0

#////////////////////////////////////////////////////////////////////////////////////////////////#
# Human Control System
#////////////////////////////////////////////////////////////////////////////////////////////////#
func _apply_human_controls() -> void:
	# Get human input
	var steer_input = Input.get_axis(steering_axis_sx, steering_axis_dx )
	var accel_input = Input.get_axis(brake_axis, acceleration_axis)
	
	# Apply steering
	angular_velocity = Vector3(0, steer_input * steering_sensitivity, 0)
	
	# Apply movement forces
	var force = accel_input * acceleration_power
	engine_force = force
	brake = brake_power if abs(force) < 0.1 else 0
	
	# Handle reset
	if Input.is_action_just_pressed(reset_action):
		reset_vehicle()

#////////////////////////////////////////////////////////////////////////////////////////////////#
# Observation System
#////////////////////////////////////////////////////////////////////////////////////////////////#
func _update_observations() -> void:
	observations.velocity = linear_velocity.length()
	observations.rotation = rotation.y
	observations.rays = calculate_raycasts()
	observations.checkpoints = checkpoints_passed

func calculate_raycasts() -> Dictionary:
	var result = {"Tipo": [], "Distanze": []}
	for ray in rays:
		ray.set_enabled(true)
		ray.force_raycast_update()
		
		var distance = _get_raycast_distance(ray)
		var ray_type = _get_raycast_type(ray)

		# var ray_res = {"Tipo": ray_type, "Distanze": distance}
		if str(ray_type) == "Target":
			result["Tipo"].append(1)
		elif  str(ray_type) == "":
			result["Tipo"].append(0)
		else:
			result["Tipo"].append(-1)	
			
		result["Distanze"].append(distance)	
		ray.set_enabled(false)
		
	# print(result)
	return result


func _get_raycast_distance(ray : RayCast3D) -> float : 
	if !ray.is_colliding():
		return 0.0
	var distance = (global_transform.origin - ray.get_collision_point()).length()
	distance = clamp(distance, 0.0, ray_length)
	return (ray_length - distance) / ray_length

func _get_raycast_type(ray: RayCast3D):
	var coll = ""
	if ray.is_colliding():
		coll = ray.get_collider().get("name")
	return coll

#////////////////////////////////////////////////////////////////////////////////////////////////#
# Environment Interaction
#////////////////////////////////////////////////////////////////////////////////////////////////#
func _calculate_speed() -> void:
	current_speed = linear_velocity.length()



#////////////////////////////////////////////////////////////////////////////////////////////////#
# Reset System
#////////////////////////////////////////////////////////////////////////////////////////////////#
func reset_vehicle() -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = spawn_point.global_transform
	checkpoints_passed.clear()

#////////////////////////////////////////////////////////////////////////////////////////////////#
# Event Handlers
#////////////////////////////////////////////////////////////////////////////////////////////////#
func passed_goal():
	if ai_controller_3d:
		ai_controller_3d.reward += 1.0
		ai_controller_3d.done = true
	reset_vehicle()

func passed_checkpoint(id):
	if not checkpoints_passed.has(id):
		if ai_controller_3d:
			ai_controller_3d.reward += 0.1
		checkpoints_passed.append(id)

func hit_obstacle():
	if ai_controller_3d:
		ai_controller_3d.reward -= 0.5
		ai_controller_3d.done = true
	reset_vehicle()

#////////////////////////////////////////////////////////////////////////////////////////////////#
# Helper Functions
#////////////////////////////////////////////////////////////////////////////////////////////////#
func get_observation() -> Dictionary:
	return observations

func _update_debug_display():
	# Optional: Update debug info for both AI and human
	pass
