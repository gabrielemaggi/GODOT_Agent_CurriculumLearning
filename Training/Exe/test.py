import json

# Load the JSON file
with open('demo_verdi_2025-07-28_09-49-39.json', 'r') as file:
    data = json.load(file)

# Count the number of elements
if isinstance(data, dict):
    count = len(data)
elif isinstance(data, list):
    count = len(data)
else:
    count = 1  # For a single value

print(f"Number of elements in the JSON: {count}")
