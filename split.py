import os

file_path = "lib/screens/farmers/farmer_home_screen.dart"

with open(file_path, "r", encoding="utf-8") as f:
    lines = f.readlines()

header_lines = []
for i, line in enumerate(lines):
    if line.startswith("class FarmerHomeScreen"):
        break
    header_lines.append(line)
header = "".join(header_lines)

files_to_classes = {
    "fasal_status_screen.dart": ["FasalStatusScreen", "_FasalStatusScreenState"],
    "operators_screen.dart": ["OperatorsScreen", "_OperatorsScreenState"],
    "my_deals_screen.dart": ["MyDealsScreen", "_MyDealsScreenState"],
    "deal_detail_screen.dart": ["DealDetailScreen"],
    "crop_detail_screen.dart": ["CropDetailScreen"],
    "farmer_profile_screen.dart": ["FarmerProfileScreen", "_FarmerProfileScreenState"]
}

# Add import statements to header
extra_imports = "\n"
for filename in files_to_classes.keys():
    extra_imports += f"import 'tabs/{filename}';\n"

# Extract class blocks
class_code = {} # maps class name to list of lines

i = 0
while i < len(lines):
    line = lines[i]
    if line.startswith("class "):
        class_name = line.split("class ")[1].split(" ")[0].strip()
        
        # Check if we care about this class
        target_file = None
        for file, classes in files_to_classes.items():
            if class_name in classes:
                target_file = file
                break
                
        if target_file:
            start_idx = i
            braces = 0
            end_idx = i
            for j in range(i, len(lines)):
                braces += lines[j].count('{')
                braces -= lines[j].count('}')
                if braces == 0 and lines[j].count('}') > 0:
                    end_idx = j
                    break
            class_code[class_name] = lines[start_idx:end_idx+1]
            i = end_idx
    i += 1

# Write individual files
for file, classes in files_to_classes.items():
    path = f"lib/screens/farmers/tabs/{file}"
    with open(path, "w", encoding="utf-8") as f:
        f.write(header)
        for cls in classes:
            if cls in class_code:
                f.write("".join(class_code[cls]))
                f.write("\n\n")
    print(f"Extracted to {path}")

# Write updated main file
new_main_lines = []
for i, line in enumerate(lines):
    skip = False
    for cls_lines in class_code.values():
        if line in cls_lines: # This is dangerous if identical lines exist!
            # Instead of exact line match, let's just check if index i is within any extracted range
            pass

# Better logic for main file: we know start and end index of each extracted class.
class_ranges = []
i = 0
while i < len(lines):
    line = lines[i]
    if line.startswith("class "):
        class_name = line.split("class ")[1].split(" ")[0].strip()
        is_target = any(class_name in classes for classes in files_to_classes.values())
        if is_target:
            start_idx = i
            braces = 0
            end_idx = i
            for j in range(i, len(lines)):
                braces += lines[j].count('{')
                braces -= lines[j].count('}')
                if braces == 0 and lines[j].count('}') > 0:
                    end_idx = j
                    break
            class_ranges.append((start_idx, end_idx))
            i = end_idx
    i += 1

final_main_lines = []
imports_inserted = False
for i, line in enumerate(lines):
    in_range = any(start <= i <= end for start, end in class_ranges)
    if not in_range:
        final_main_lines.append(line)
        if not imports_inserted and line.startswith("import") and "package:flutter/material.dart" in line:
            final_main_lines.append(extra_imports)
            imports_inserted = True

with open(file_path, "w", encoding="utf-8") as f:
    f.writelines(final_main_lines)
print(f"Updated {file_path}")

