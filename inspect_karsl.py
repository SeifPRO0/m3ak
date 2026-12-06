
import os
from collections import Counter
from pathlib import Path

print("=== KArSL Dataset Inspector ===")

root = input("Enter KArSL folder path: ").strip().strip('"')
root = Path(root)

if not root.is_dir():
    print("ERROR: Folder not found!")
    raise SystemExit

extensions = Counter()
total_files = 0
total_folders = 0
report = []

for current, folders, files in os.walk(root):
    current_path = Path(current)
    total_folders += len(folders)

    relative = current_path.relative_to(root)
    report.append(f"\n[FOLDER] {relative}")

    for folder in sorted(folders):
        report.append(f"  DIR: {folder}")

    for filename in sorted(files):
        file_path = current_path / filename
        ext = file_path.suffix.lower() or "[no extension]"
        extensions[ext] += 1
        total_files += 1

        report.append(
            f"  FILE: {filename} | "
            f"Type: {ext} | "
            f"Size: {file_path.stat().st_size} bytes"
        )

summary = [
    "=== DATASET SUMMARY ===",
    f"Root: {root}",
    f"Total folders: {total_folders}",
    f"Total files: {total_files}",
    "\n=== FILE TYPES ==="
]

for ext, count in extensions.most_common():
    summary.append(f"{ext}: {count}")

output = "\n".join(summary + report)

report_path = root / "KArSL_Report.txt"
report_path.write_text(output, encoding="utf-8")

print("\n".join(summary))
print(f"\nFull report saved to: {report_path}")
