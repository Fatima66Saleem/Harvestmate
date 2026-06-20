import os
import re

files_with_appbars = [
    r"lib\screens\workers\worker_qr_scanner_screen.dart",
    r"lib\screens\workers\workers_screen.dart",
    r"lib\screens\shared\profile_qr_screen.dart",
    r"lib\screens\shared\harvestmate_qr_scanner_screen.dart",
    r"lib\screens\settings\settings_screen.dart",
    r"lib\screens\operator\operator_deals_screen.dart",
    r"lib\screens\operator\fasal_map_screen.dart",
    r"lib\screens\login\otp_screen.dart",
    r"lib\screens\login\login_screen.dart",
    r"lib\screens\home\home_screen.dart",
    r"lib\screens\farmer_payments\farmer_payments_screen.dart",
    r"lib\screens\farmers\tabs\fasal_status_screen.dart",
    r"lib\screens\farmers\tabs\deal_detail_screen.dart",
    r"lib\screens\farmers\tabs\crop_detail_screen.dart",
    r"lib\screens\farmers\qr_scanner_screen.dart",
    r"lib\screens\farmers\farmer_home_screen.dart"
]

import_statement = "import '../../widgets/language_menu_button.dart';"

def calculate_depth(filepath):
    # e.g., lib\screens\workers\workers_screen.dart
    parts = filepath.split('\\')
    # For lib/screens/home/home_screen.dart -> 3 folders deep -> '../../widgets/language_menu_button.dart'
    # Actually depth from file directory to lib/widgets
    depth = len(parts) - 2 # lib is 1, screens is 2. So len=4 => depth=2
    return '../' * depth + 'widgets/language_menu_button.dart'

for filepath in files_with_appbars:
    with open(filepath, 'r', encoding='utf-8') as f:
        content = f.read()

    # Check if we need to add LanguageMenuButton import
    import_path = calculate_depth(filepath)
    import_stmt = f"import '{import_path}';"
    
    if 'LanguageMenuButton' not in content:
        # insert import
        # find last import
        imports = list(re.finditer(r"^import '.*';$", content, flags=re.MULTILINE))
        if imports:
            last_import = imports[-1]
            content = content[:last_import.end()] + f"\n{import_stmt}" + content[last_import.end():]
        else:
            content = import_stmt + "\n" + content

    # Now let's find all AppBar( instances and replace their properties
    # We will use regex to find AppBar( ... ) block.
    # Actually it's safer to just replace specific lines or use a simple parser.
    # Instead of complex parsing, let's just do it manually for each or use simple regex replacements.
    
    # 1. replace backgroundColor: const Color(...) or backgroundColor: Theme... with Theme.of(context).colorScheme.primary
    content = re.sub(r"backgroundColor:\s*const\s*Color\([^)]+\),", "backgroundColor: Theme.of(context).colorScheme.primary,", content)
    content = re.sub(r"backgroundColor:\s*UIConstants\.[a-zA-Z]+,", "backgroundColor: Theme.of(context).colorScheme.primary,", content)
    
    # 2. replace foregroundColor: ... with foregroundColor: Colors.white
    if 'foregroundColor: Colors.white,' not in content:
        content = re.sub(r"appBar:\s*AppBar\(", "appBar: AppBar(\n          foregroundColor: Colors.white,", content)

    # 3. Add actions: const [LanguageMenuButton()], if actions is missing
    # We can just replace appBar: AppBar( with appBar: AppBar( actions: const [LanguageMenuButton()], 
    # but only if actions: doesn't exist in that block.
    # A simpler way is to find appBar: AppBar( and check if the next 10 lines have actions:
    # If not, add it.
    
    appbar_match = re.search(r"appBar:\s*AppBar\(", content)
    if appbar_match:
        # Check if LanguageMenuButton is in the file. It should be since we just imported it,
        # but let's check if it's already in the AppBar
        if 'LanguageMenuButton' not in content[appbar_match.end():appbar_match.end()+300]:
            if 'actions:' not in content[appbar_match.end():appbar_match.end()+300]:
                content = content[:appbar_match.end()] + "\n          actions: const [LanguageMenuButton()]," + content[appbar_match.end():]
            else:
                # If actions: exists, we can inject LanguageMenuButton into the actions list
                # This is tricky, let's just print a warning for manual fix
                print(f"WARNING: {filepath} already has actions. Manually add LanguageMenuButton.")

    with open(filepath, 'w', encoding='utf-8') as f:
        f.write(content)
    print(f"Processed {filepath}")
