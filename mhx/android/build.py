"""Builds MHX for Android with only the Android SDK and Java, and puts it on the website. python mhx/android/build.py [--test FOLDER]

The key that signs it is in keys/, which is not in the repository. Android takes an update only from the same key: keep a copy of that folder."""
import hashlib, os, secrets, shutil, subprocess, sys, tempfile, zipfile
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[2]
FROM, SHARED, KEYS = ROOT / "mhx/android", ROOT / "mhx/shared", ROOT / "keys"
VERSION, CODE = "1.5", 6
sys.path.insert(0, str(ROOT / "mhx"))
sys.dont_write_bytecode = True
import latest, quests
SDK = Path(os.environ.get("ANDROID_HOME") or Path(os.environ["LOCALAPPDATA"]) / "Android/Sdk")
TOOLS, ANDROID = SDK / "build-tools/36.1.0", SDK / "platforms/android-36/android.jar"
JAVA = Path(shutil.which("javac")).parent
SIGN = "M34 22c2 16 9 24 19 27 9-5 25-5 34 0 10-3 17-11 19-27 9 19 5 36-11 44 2 8-1 15-7 19l-4 17-7-5-7 6-7-6-7 5-4-17c-6-4-9-11-7-19-16-8-20-25-11-44zM54 66l12 8-1 6c-6 1-11-5-11-14zm32 0-12 8 1 6c6 1 11-5 11-14z"


def run(*command):
    done = subprocess.run([str(c) for c in command], capture_output=True, text=True, errors="replace")
    if done.returncode:
        sys.exit(f"BUILD FAILED\n{done.stdout}\n{done.stderr}")
    return done.stdout


def pictures(res):
    """The icon of MHX for Windows, in every size, and as the front layer of round and square icons."""
    icon = Image.open(ROOT / "web/public/screens/mhx-icon.png").convert("RGBA")
    for name, size in (("mdpi", 48), ("hdpi", 72), ("xhdpi", 96), ("xxhdpi", 144), ("xxxhdpi", 192)):
        folder = res / f"mipmap-{name}"
        folder.mkdir(parents=True)
        icon.resize((size, size), Image.LANCZOS).save(folder / "icon.png")
        whole = size * 108 // 48
        inner = whole * 62 // 108
        front = Image.new("RGBA", (whole, whole))
        front.paste(icon.resize((inner, inner), Image.LANCZOS), ((whole - inner) // 2,) * 2)
        front.save(folder / "front.png")
    texts = {
        "mipmap-anydpi-v26/icon.xml": '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android"><background android:drawable="@color/ground"/><foreground android:drawable="@mipmap/front"/></adaptive-icon>',
        "drawable/sign.xml": f'<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="100" android:viewportHeight="100"><group android:translateX="-20" android:translateY="-14"><path android:fillColor="#FFF" android:fillType="evenOdd" android:pathData="{SIGN}"/></group></vector>',
        "drawable/flare.xml": '<vector xmlns:android="http://schemas.android.com/apk/res/android" android:width="24dp" android:height="24dp" android:viewportWidth="24" android:viewportHeight="24"><path android:strokeColor="#FFF" android:strokeWidth="2" android:strokeLineCap="round" android:pathData="M12 5.6a2.4 2.4 0 1 0 0 4.8a2.4 2.4 0 1 0 0-4.8M12 1.5v1M6.6 3.4l.8 .8M17.4 3.4l-.8 .8M4.5 8.6h1.2M18.3 8.6h1.2M12 13c1 3 -1.5 4.5 -.5 9.5"/></vector>',
        "values/all.xml": '<resources><color name="ground">#17402A</color><style name="App" parent="@android:style/Theme.Material.NoActionBar"><item name="android:windowBackground">@color/dark</item><item name="android:statusBarColor">@color/dark</item><item name="android:navigationBarColor">@color/dark</item></style><color name="dark">#111C12</color></resources>',
    }
    for name, text in texts.items():
        (res / name).parent.mkdir(parents=True, exist_ok=True)
        (res / name).write_text('<?xml version="1.0" encoding="utf-8"?>\n' + text, encoding="utf-8")


def build(out):
    with tempfile.TemporaryDirectory() as folder:
        t = Path(folder)
        pictures(t / "res")
        assets = shutil.copytree(FROM / "assets", t / "assets")
        for f in (*(SHARED / "fonts").iterdir(), *(SHARED / "games").glob("*.jpg")):
            shutil.copy(f, assets)
        shutil.copy(ROOT / "web/public/screens/mhx-icon.png", assets / "icon.png")
        quests.write(assets / "quests.json")
        run(TOOLS / "aapt2", "compile", "--dir", t / "res", "-o", t / "res.zip")
        run(TOOLS / "aapt2", "link", "-o", t / "raw.apk", "-I", ANDROID, "--manifest", FROM / "AndroidManifest.xml", "-A", assets, "--java", t / "gen",
            "--version-code", CODE, "--version-name", VERSION, t / "res.zip")
        run(JAVA / "javac", "-nowarn", "-encoding", "utf-8", "--release", "17", "-cp", ANDROID, "-d", t / "classes", *t.glob("gen/**/*.java"), *FROM.glob("src/**/*.java"))
        with zipfile.ZipFile(t / "classes.jar", "w") as z:
            for f in (t / "classes").rglob("*.class"):
                z.write(f, f.relative_to(t / "classes").as_posix())
        run(JAVA / "java", "-cp", TOOLS / "lib/d8.jar", "com.android.tools.r8.D8", "--release", "--min-api", "26", "--lib", ANDROID, "--output", t, t / "classes.jar")
        with zipfile.ZipFile(t / "raw.apk", "a", zipfile.ZIP_DEFLATED) as z:
            z.write(t / "classes.dex", "classes.dex")
        run(TOOLS / "zipalign", "-f", "4", t / "raw.apk", t / "even.apk")
        word = KEYS / "password.txt"
        if not (KEYS / "mhx.keystore").exists():
            KEYS.mkdir(exist_ok=True)
            word.write_text(secrets.token_urlsafe(24))
            run(JAVA / "keytool", "-genkeypair", "-keystore", KEYS / "mhx.keystore", "-storepass:file", word, "-alias", "mhx", "-keyalg", "RSA", "-keysize", "4096", "-validity", "20000", "-dname", "CN=MHF1X")
        run(JAVA / "java", "-jar", TOOLS / "lib/apksigner.jar", "sign", "--ks", KEYS / "mhx.keystore", "--ks-pass", f"file:{word}", "--v4-signing-enabled", "false", "--out", out, t / "even.apk")
    run(JAVA / "java", "-jar", TOOLS / "lib/apksigner.jar", "verify", out)
    print(f"OK: {out} ({out.stat().st_size} bytes), SHA-256 {hashlib.sha256(out.read_bytes()).hexdigest()}")


if __name__ == "__main__":
    test = sys.argv[1:2] == ["--test"]
    out = (Path(sys.argv[2]) if test else ROOT / "output") / "MHX.apk"
    build(out)
    if not test:
        (ROOT / "web/public/download").mkdir(exist_ok=True)
        shutil.copy(out, ROOT / "web/public/download/MHX.apk")
        latest.write("android", VERSION, ROOT / "web/public/download/MHX.apk")
