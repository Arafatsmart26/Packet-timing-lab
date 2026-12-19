"""Fail on final layout markers, failing timing or missing evidence."""
import json
from pathlib import Path
import sys
import xml.etree.ElementTree as ET

root = Path(sys.argv[1])
base = Path("nangate45/checksum_tree/base")
logs = root / "logs" / base
reports = root / "reports" / base
metrics = json.loads((logs / "6_report.json").read_text())
items = ET.parse(reports / "6_drc.lyrdb").findall("./items/item")
if items:
    sys.exit(f"KLayout violations: {[i.findtext('category') for i in items]}")
for check in ("setup", "hold"):
    slack = metrics[f"finish__timing__{check}__ws"]
    print(check, slack, "ns")
    if not slack >= 0:
        sys.exit("Timing failed")
if "Circuits are IDENTICAL" not in (logs / "6_final_lec_check.log").read_text():
    sys.exit("Missing final equivalence result")
print("PASS timing, equivalence and KLayout DRC")
