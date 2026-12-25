"""Verify the WoW manifest and build an AddOns-ready, single-folder ZIP."""
from pathlib import Path
import re
from xml.etree import ElementTree
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

root = Path(__file__).resolve().parents[1]
addon = root / "TouchWOW"
manifest = addon / "TouchWOW.toc"
lines = manifest.read_text(encoding="utf-8").splitlines()
version = next(line.split()[-1] for line in lines if line.startswith("## Version:"))
assert re.fullmatch(r"\d+\.\d+\.\d+", version)
core = (addon / "Core.lua").read_text(encoding="utf-8")
assert f'local version = "{version}"' in core.splitlines()
assert "## Interface: 16001" in lines
sources = [line for line in lines if line and not line.startswith("#")]
assert sources == ["Mode.lua", "Client.lua", "HUD.lua", "Panel.lua", "Core.lua"]
xml = addon / "Bindings.xml"
entries = ElementTree.parse(xml).getroot()
assert entries.tag == "Bindings"
assert [item.attrib["name"] for item in entries] == [
    "TOUCHWOW_TOGGLE", "TOUCHWOW_HOLD", "TOUCHWOW_RELEASE"
]
assert entries[1].attrib["runOnUp"] == "true"
client = (addon / "Client.lua").read_text(encoding="utf-8")
for item in entries:
    assert "BINDING_NAME_" + item.attrib["name"] + " =" in client
    assert "TouchWOW_Binding(" in item.text
files = [manifest, xml, root / "LICENSE"] + [addon / name for name in sources]
target = root / f"TouchWOW-{version}.zip"
with ZipFile(target, "w") as bundle:
    for src in files:
        # Keep permissions, file order and timestamps independent of checkout.
        entry = ZipInfo("TouchWOW/" + src.name)
        entry.create_system = 3
        entry.external_attr = 0o100644 << 16
        bundle.writestr(entry, src.read_bytes(), compress_type=ZIP_DEFLATED, compresslevel=9)
with ZipFile(target) as bundle:
    assert bundle.testzip() is None
    assert len(bundle.namelist()) == len(files)
    for src in files:
        assert bundle.read("TouchWOW/" + src.name) == src.read_bytes()
print(f"Verified {target.name} ({len(files)} files)")
