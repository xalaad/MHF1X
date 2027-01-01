"""Builds MHX for Windows, one file for Windows, with the C# compiler that comes with it, and packs it for the website.
python mhx/windows/build.py [--test FOLDER]"""
import hashlib, os, re, subprocess, sys, tempfile, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FROM, SHARED = ROOT / "mhx/windows", ROOT / "mhx/shared"
NET = Path(os.environ["WINDIR"]) / "Microsoft.NET/Framework64/v4.0.30319"
LIBRARIES = ["System.dll", "System.Core.dll", "System.Drawing.dll", "System.Windows.Forms.dll", "System.Web.Extensions.dll", "System.Xml.dll", "System.Xaml.dll",
             "Microsoft.CSharp.dll", "System.Runtime.dll", "System.Runtime.WindowsRuntime.dll", "System.Runtime.InteropServices.WindowsRuntime.dll",
             "WPF/PresentationCore.dll", "WPF/PresentationFramework.dll", "WPF/WindowsBase.dll"]

WINDOWS = [Path(os.environ["WINDIR"]) / "System32/WinMetadata" / f"Windows.{part}.winmd" for part in ("Devices", "Foundation", "Networking", "Security")]  # its own Wi-Fi

test = Path(sys.argv[2]) if sys.argv[1:2] == ["--test"] else None
out = (test or ROOT / "output") / "MHX.exe"
out.parent.mkdir(exist_ok=True)
try:
    out.exists() and out.open("r+b").close()
except PermissionError:
    out = out.with_name("MHX_new.exe")
    print("MHX.exe is open, so the new one is beside it.")
sys.path.insert(0, str(ROOT / "mhx"))
sys.dont_write_bytecode = True
import latest, quests
made = tempfile.TemporaryDirectory()
listed = quests.write(Path(made.name) / "quests.json")
run = subprocess.run([str(NET / "csc.exe"), "/nologo", "/optimize", "/warn:4", "/codepage:65001", f"/target:{'exe' if test else 'winexe'}", f"/out:{out}", *(["/define:TEST"] if test else []),
                      *(f"/r:{path}" for path in [*(NET / name for name in LIBRARIES), *WINDOWS]), f"/resource:{FROM / 'Window.xaml'},Window.xaml", f"/resource:{FROM / 'icon.ico'},icon.ico", f"/resource:{listed},quests.json",
                      *(f"/resource:{f},{f.name}" for f in [*sorted((SHARED / "fonts").glob("*.ttf")), *sorted((SHARED / "games").glob("*.jpg"))]),
                      f"/win32icon:{FROM / 'icon.ico'}", f"/win32manifest:{FROM / 'app.manifest'}", *map(str, sorted(FROM.glob("*.cs")))], capture_output=True, text=True, errors="replace")
print(run.stdout.strip())
if run.returncode:
    sys.exit("BUILD FAILED")
print(f"OK: {out} ({out.stat().st_size} bytes)")

READ_ME = """MHX, Monster Hunter on the PSP, online from one window

1. Unpack this folder anywhere.
2. Close PPSSPP and start MHX.exe. There is nothing to install.
3. Choose the game, your name and a server, and press Play.

Windows may warn the first time, because the program is not signed: More info, Run anyway.
The title pictures of the games belong to Capcom. MHX is made by fans and has nothing to do with Capcom.

Made by Aoratos
GitHub:        https://github.com/xalaad/MHF1X
New versions:  https://github.com/xalaad/MHF1X/releases
Problems:      https://github.com/xalaad/MHF1X/issues
Website:       https://mhf1x.vercel.app
"""
if not test:
    pack = ROOT / "web/public/download/MHX.zip"
    pack.parent.mkdir(exist_ok=True)
    inside = {"MHX.exe": out.read_bytes(), "Read me.txt": READ_ME.replace("\n", "\r\n").encode(), "License.txt": (ROOT / "LICENSE").read_bytes(),
              **{f"Fonts/{f.name}": f.read_bytes() for f in sorted((SHARED / "fonts").glob("*.txt"))}}
    with zipfile.ZipFile(pack, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for name, data in inside.items():
            z.writestr(f"MHX/{name}", data)
    latest.write("windows", re.search(r'AssemblyVersion\("(\d+\.\d+)', (FROM / "App.cs").read_text(encoding="utf-8")).group(1), pack)
    print(f"OK: {pack} ({pack.stat().st_size} bytes), SHA-256 {hashlib.sha256(pack.read_bytes()).hexdigest()}")
