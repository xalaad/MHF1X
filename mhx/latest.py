"""web/public/download/latest.json: what the apps ask when they open, to say that a newer one is out. Each build writes its own part."""
import hashlib, json
from pathlib import Path

FILE = Path(__file__).resolve().parents[1] / "web/public/download/latest.json"


def write(part, version, file):
    parts = json.loads(FILE.read_text(encoding="utf-8")) if FILE.exists() else {}
    data = Path(file).read_bytes()
    parts[part] = {"version": version, "file": Path(file).name, "size": len(data), "sha256": hashlib.sha256(data).hexdigest()}
    FILE.write_text(json.dumps(dict(sorted(parts.items())), indent=1) + "\n", encoding="utf-8", newline="\n")
