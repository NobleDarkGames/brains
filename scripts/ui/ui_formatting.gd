extends Node
## Utility class for common UI formatting functions
## Provides static methods for time, numbers, and other display formatting

class_name UIFormatting


## Format time in MM:SS format
static func format_time(seconds: float) -> String:
	var mins: int = int(seconds / 60.0)
	var secs: int = int(seconds) % 60
	return "%02d:%02d" % [mins, secs]


## Format number with comma separators for better readability
static func format_number(value: float) -> String:
	var num_str := str(int(value))
	var result := ""
	var count := 0

	for i in range(num_str.length() - 1, -1, -1):
		if count > 0 and count % 3 == 0:
			result = "," + result
		result = num_str[i] + result
		count += 1

	return result
