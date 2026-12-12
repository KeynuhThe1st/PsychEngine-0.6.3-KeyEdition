from pathlib import Path
import shutil
import json
import subprocess
import sys
import tempfile

with tempfile.TemporaryDirectory(prefix="kade-import-") as temp:
    root = Path(temp)
    content = root / "editors" / "content"
    content.mkdir(parents=True)
    for name in ("Codename", "Kade"):
        shutil.copy(f"source/editors/content/{name}.hx", content)
    shutil.copy("source/backend/ChartFormat.hx", root)
    (root / "Song.hx").write_text("typedef SwagSong = Dynamic; class Song {}")
    shutil.copy("tests/chart_editor/KadeCheck.hx", root)
    charts = []
    if len(sys.argv) > 1:
        for p in (Path(sys.argv[1]) / "assets/preload/data/songs").rglob("*.json"):
            if p.name == "_meta.json":
                continue
            data = json.loads(p.read_text().rstrip("\0\r\n\t "))
            # smash.json is a pre-SongData prototype, not a Kade chart.
            if isinstance(data.get("song"), dict):
                charts.append(str(p))
    subprocess.run(["haxe", "-cp", str(root), "--run", "KadeCheck", *charts], check=True)
