"""Collect the ORFS report bundle from a Linux build or downloaded CI artifact."""
import json
from pathlib import Path
import shutil
import sys
import xml.etree.ElementTree as ET

root = Path(sys.argv[1])
base = Path("nangate45/checksum_tree/base")
logs = root / "logs" / base
reports = root / "reports" / base
out = Path("results/asic")
out.mkdir(exist_ok=True, parents=True)
finish = json.loads((logs / "6_report.json").read_text())
route = json.loads((logs / "5_2_route.json").read_text())
fields = ["timing__setup__ws", "timing__hold__ws", "timing__setup__tns",
          "timing__hold__tns", "clock__skew__setup", "clock__skew__hold",
          "design__die__area", "design__instance__area__stdcell",
          "design__instance__utilization", "power__total",
          "design_powergrid__drop__worst__net:VDD__corner:default"]
data = {key: finish["finish__" + key] for key in fields}
data["wirelength_um"] = route["detailedroute__route__wirelength"]
items = ET.parse(reports / "6_drc.lyrdb").findall("./items/item")
data["klayout_markers"] = [i.findtext("category") for i in items]
print(json.dumps(data, indent=2))
if "--save" in sys.argv:
    if items:
        sys.exit("Resolve KLayout markers before publishing")
    (out / "metrics.json").write_text(json.dumps(data, indent=2) + "\n")
    for view in ("routing", "clocks", "ir_drop", "placement"):
        shutil.copyfile(reports / f"final_{view}.webp", out / f"final_{view}.webp")
