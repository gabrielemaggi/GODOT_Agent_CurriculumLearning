extends Node

func get_timestamps():
	var timestamp = Time.get_date_string_from_system() + "_" + Time.get_time_string_from_system()
	return timestamp.replace(":", "-")
	
