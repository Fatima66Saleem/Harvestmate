# Removes legacy FarmerDashboard from farmer_home_screen.dart (UTF-8 safe).
from pathlib import Path

path = Path(__file__).resolve().parents[1] / "lib/screens/farmers/farmer_home_screen.dart"
text = path.read_text(encoding="utf-8")

start_marker = "// ============================================================\n// FARMER DASHBOARD"
end_marker = "// ============================================================\n// FASAL STATUS SCREEN"

start = text.find(start_marker)
end = text.find(end_marker)
if start == -1 or end == -1:
    raise SystemExit(f"markers not found: start={start}, end={end}")

path.write_text(text[:start] + text[end:], encoding="utf-8", newline="\n")
print("Removed legacy FarmerDashboard block")
