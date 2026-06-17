import os
import glob

directory = "lib/screens/farmers/tabs/"
files = glob.glob(directory + "*.dart")

for file in files:
    with open(file, "r", encoding="utf-8") as f:
        content = f.read()
    
    # Replace ../../ with ../../../
    content = content.replace("'../../utils/", "'../../../utils/")
    content = content.replace("'../../db/", "'../../../db/")
    content = content.replace("'../../widgets/", "'../../../widgets/")
    content = content.replace("'../../main.dart'", "'../../../main.dart'")
    
    # Replace ../shared/ with ../../shared/
    content = content.replace("'../shared/", "'../../shared/")
    
    with open(file, "w", encoding="utf-8") as f:
        f.write(content)

print("Imports fixed.")
