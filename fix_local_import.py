import os
import glob

directory = "lib/screens/farmers/tabs/"
files = glob.glob(directory + "*.dart")

for file in files:
    with open(file, "r", encoding="utf-8") as f:
        content = f.read()
    
    # Replace the local import with the relative import going one level up
    content = content.replace("import 'farmer_dashboard_tab.dart';", "import '../farmer_dashboard_tab.dart';")
    
    with open(file, "w", encoding="utf-8") as f:
        f.write(content)

print("farmer_dashboard_tab.dart import fixed.")
