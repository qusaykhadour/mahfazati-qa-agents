"""Mahfazati F4 release gates. Only the download command contacts GitHub."""
import hashlib
import json
import os
from pathlib import Path
import re
import struct
import subprocess
import sys
import tempfile
import time
import zipfile

ROOT = Path(__file__).resolve().parents[1]


def load(path):
    return json.loads(Path(path).read_text(encoding="utf-8"))


C = load(ROOT / "f4.json")


def require(ok, message):
    if not ok:
        raise ValueError(message)


def source(root):
    sha = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=root, text=True).strip()
    require(sha == C["commit"], "Wrong source commit")
    app = load(root / "app.json")["expo"]
    android = app["android"]
    props = [p[1]["android"] for p in app["plugins"]
             if isinstance(p, list) and p[0] == "expo-build-properties"]
    require("v" + app["version"] == C["tag"] and app["android"]["package"] == C["package"]
            and android["versionCode"] == C["versionCode"] and len(props) == 1
            and props[0]["targetSdkVersion"] == C["targetSdkVersion"], "Wrong Android contract")
    ar, en = (load(root / "src/lib/i18n" / (lang + ".json")) for lang in ("ar", "en"))
    require(len(ar) == C["i18n"] and ar.keys() == en.keys(), "Translation baseline drift")
    for lang in (ar, en):
        for key in ("tx.paymentProtected", "accounts.paymentProtected", "backup.paymentConflict"):
            require(lang.get(key, "").strip(), "Missing translation: " + key)
    print("Verified", C["tag"], sha, "versionCode", C["versionCode"], "targetSdkVersion",
          C["targetSdkVersion"], "keys per language", len(ar))


# Require actual successful assertions, including fault injection that a UI agent cannot prove.
PROOFS = {
    "v440-payment-integrity.test.tsx": ("standalone edit and delete", "account deletion",
                                         "rejects stale ledger writes and unilateral changes in other"),
    "v440-recovery.test.ts": ("second restart after interrupted rollback", "interrupted cleanup",
                              "a corrupt recovery record", "crash at S1_STAGED", "crash at S2_VERIFIED"),
    "v432-restore.test.ts": ("rejects 51 spaces", "rejects missing arrays", "space two fails",
                             "on cleanup failure", "refuses rollback"),
    "v431-pin-envelope.test.tsx": ("removing PIN unwraps S3", "never unwraps with a wrong PIN"),
    "pin-access.test.ts": ("failed native deletion", "failed readback after deletion"),
    "v440-security.test.ts": ("malformed backup headers",),
    "ink-jade-scenes.test.tsx": ("Android tablet status bar", "protected in ar", "protected in en"),
}


def verify_jest(result):
    require(result["success"] and result["numPassedTests"] == result["numTotalTests"] == C["tests"]
            and result["numPassedTestSuites"] == result["numTotalTestSuites"] == C["suites"],
            "Unexpected test totals, failures or skipped tests")
    suites = {Path(r["name"]).name: r["assertionResults"] for r in result["testResults"]}
    for name, fragments in PROOFS.items():
        titles = [a["title"] for a in suites.get(name, []) if a["status"] == "passed"]
        for fragment in fragments:
            require(any(fragment in title for title in titles), name + " missing proof: " + fragment)
    print("F4 regression proofs:", C["tests"], "tests,", C["suites"], "suites")


def find_run(runs):
    for run in runs:
        if (run["head_sha"] == C["commit"] and run["event"] == "workflow_dispatch"
                and run["conclusion"] == "success" and run["head_repository"]["full_name"] == C["repo"]):
            yield int(run["id"])


def download():
    # Keep auth with gh. Only consider artifacts of successful pinned CI runs.
    repo = C["repo"]

    def api(route):
        return json.loads(subprocess.check_output(["gh", "api", f"repos/{repo}/actions/{route}"]))

    query = "workflows/ci.yml/runs?event=workflow_dispatch&head_sha=" + C["commit"] + "&per_page=100"
    for run in find_run(api(query)["workflow_runs"]):
        artifacts = api(f"runs/{run}/artifacts?per_page=100")["artifacts"]
        if not any(a["name"] == C["artifact"] and not a["expired"] for a in artifacts):
            continue
        with tempfile.TemporaryDirectory() as tmp:
            subprocess.run(["gh", "run", "download", str(run), "--repo", repo,
                            "--name", C["artifact"], "--dir", tmp], check=True)
            apk = Path(tmp) / C["apk"]
            require(apk.is_file() and list(Path(tmp).iterdir()) == [apk], "Unexpected artifact layout")
            Path("app.apk").write_bytes(apk.read_bytes())
        print("F4 upstream run", run, C["tag"], C["commit"])
        with open(os.environ["GITHUB_STEP_SUMMARY"], "a", encoding="utf-8") as summary:
            print(f"F4 {repo} {C['tag']} at {C['commit']} • QA run {run}", file=summary)
        return
    raise ValueError("Dispatch ci.yml at " + C["tag"] + " with build_qa_apk=true. No matching QA artifact.")


def manifest(badging, files):
    for key, value in (("package: name", C["package"]), ("versionName", C["tag"][1:]),
                       ("versionCode", C["versionCode"]), ("targetSdkVersion", C["targetSdkVersion"])):
        require(re.search(r"(?:^|\s)" + key + r"[:=]\s*'" + re.escape(str(value)) + "'",
                          badging), "Wrong or absent " + key)
    require("lib/x86_64/libreactnative.so" in files, "Missing emulator ABI")
    for permission in ("MANAGE_EXTERNAL_STORAGE", "REQUEST_INSTALL_PACKAGES"):
        require("android.permission." + permission not in badging, "Forbidden permission: " + permission)


def verify_apk():
    tools = list((Path(os.environ["ANDROID_HOME"]) / "build-tools").glob("*/aapt2"))
    tool = max(tools, key=lambda p: tuple(map(int, re.findall(r"\d+", p.parent.name))))
    data = subprocess.check_output([tool, "dump", "badging", "app.apk"], text=True)
    with zipfile.ZipFile("app.apk") as apk:
        manifest(data, apk.namelist())
    print("Verified APK", C["tag"], hashlib.sha256(Path("app.apk").read_bytes()).hexdigest())


def size(data):
    require(data[:8] == b"\x89PNG\r\n\x1a\n", "Invalid screenshot")
    return struct.unpack(">II", data[16:24])


def device(persona):
    people = load(ROOT / "personas.json")
    profile = next(p["device"]["profile"] for p in people if p["id"] == persona)
    return C["devices"][profile]


def display(persona):
    # AVD profiles can have different natural rotations. Check actual framebuffer pixels.
    d = device(persona)
    expected = (d["width"], d["height"])

    def shell(*args):
        return subprocess.check_output(["adb", "shell", *args], text=True)

    shell("wm", "size", "%dx%d" % expected)
    shell("wm", "density", str(d["dpi"]))
    shell("settings", "put", "system", "accelerometer_rotation", "0")
    for rotation in ("0", "1"):
        shell("settings", "put", "system", "user_rotation", rotation)
        time.sleep(3)
        actual = size(subprocess.check_output(["adb", "exec-out", "screencap", "-p"]))
        if actual == expected:
            density = re.findall(r"density:\s*(\d+)", shell("wm", "density"))
            require(density and int(density[-1]) == d["dpi"], "Unexpected density")
            print("F4 display", persona, expected, d["dpi"], "dpi, rotation", rotation)
            return
    raise ValueError("Wrong screen geometry for " + persona)


def report(folder, persona):
    text = (folder / "report.md").read_text(encoding="utf-8")
    d = device(persona)
    # screen.py stores half-size PNGs. Refuse missing evidence, failures and blocked rows.
    expected = (d["width"] // 2, d["height"] // 2)
    seen = set()
    for check in C["checks"]:
        rows = [s for s in text.splitlines() if s.startswith("F4 " + check + " ")]
        require(len(rows) == 1, "Missing or duplicate F4 row: " + check)
        header = check in C["checks"][:5]
        measure = r" statusBottom=(\d+) titleTop=(\d+)" if header else ""
        match = re.fullmatch(r"F4 \w+ PASS ([0-9]{2,4}(?:,[0-9]{2,4})*)" + measure, rows[0].strip())
        require(match, "Unverified F4 check: " + check)
        if header:
            require(0 < int(match[2]) <= int(match[3]) < d["height"] // 3,
                    "Clipped or unverifiable header: " + check)
        images = match[1].split(",")
        require(len(set(images)) >= (1 if header else 2), "Missing before/after")
        for image in images:
            require(image not in seen, "Reused F4 evidence")
            seen.add(image)
            with (folder / (image + ".png")).open("rb") as png:
                require(size(png.read(24)) == expected, "Unexpected evidence dimensions")
    print("F4 complete evidence rows:", len(C["checks"]))


if __name__ == "__main__":
    command, *args = sys.argv[1:]
    if command == "source":
        source(Path(args[0]))
    elif command == "jest":
        verify_jest(load(args[0]))
    elif command == "download":
        download()
    elif command == "apk":
        verify_apk()
    elif command == "display":
        display(args[0])
    elif command == "report":
        report(ROOT / "results" / args[0], args[0])
    else:
        raise SystemExit("Unknown F4 command")
