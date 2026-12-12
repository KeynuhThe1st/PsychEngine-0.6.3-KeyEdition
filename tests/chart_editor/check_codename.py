from pathlib import Path
import shutil
import subprocess
import tempfile

with tempfile.TemporaryDirectory(prefix="codename-import-") as temp:
    root = Path(temp)
    content = root / "editors" / "content"
    content.mkdir(parents=True)
    shutil.copy("source/editors/content/Codename.hx", content)
    shutil.copy("tests/chart_editor/CodenameCheck.hx", root)
    subprocess.run(["haxe", "-cp", str(root), "--run", "CodenameCheck"], check=True)
