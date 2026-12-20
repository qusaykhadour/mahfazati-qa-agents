"""Offline release checks. No cloud access or live device is needed."""
from pathlib import Path
import struct
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import f4  # noqa: E402


def png(w, h):
    return b"\x89PNG\r\n\x1a\n" + struct.pack(">I4sII", 13, b"IHDR", w, h)


class F4(unittest.TestCase):
    def test_release_and_workflow(self):
        c = f4.C
        self.assertEqual((c["tag"], c["versionCode"], c["targetSdkVersion"]), ("v4.4.0", 30, 36))
        self.assertEqual(c["commit"], "41cd5a705b57c56d2896ef8b2980792b914a939b")
        self.assertEqual((c["tests"], c["suites"], c["i18n"]), (1806, 113, 1342))
        workflow = (ROOT / ".github/workflows/agent-testers.yml").read_text(encoding="utf-8")
        for marker in ("default: " + c["package"], "ref: refs/tags/" + c["tag"],
                       "repository: " + c["repo"], "steps.f4_source.outputs.commit"):
            self.assertIn(marker, workflow)
        order = [workflow.index("scripts/f4.py " + mode) for mode in ("source", "jest", "download", "apk")]
        self.assertEqual(order, sorted(order))
        self.assertNotIn("RELEASE_TAG=", workflow)
        runner = (ROOT / "scripts/android/run_agent.sh").read_text(encoding="utf-8")
        self.assertLess(runner.index("scripts/f4.py display"), runner.index("adb install"))
        self.assertIn("scripts/f4.py report", runner)

    def test_complete_live_matrix(self):
        people = f4.load(ROOT / "personas.json")
        self.assertEqual(len(people), 8)
        cells = set()
        for p in people:
            d = p["device"]
            self.assertEqual((p["platform"], d["android_api"]), ("android", 36))
            self.assertIn("v4.4.0", p["goal"])
            self.assertIn("F4", p["goal"])
            geometry = f4.device(p["id"])
            self.assertEqual(tuple(geometry[k] for k in ("width", "height", "dpi")),
                             (1280, 800, 160) if d["profile"] == "pixel_tablet" else (1170, 2532, 480))
            cells.add((p["locale"], d["profile"], d["theme"]))
        self.assertEqual(cells, {(l, p, t) for l in ("ar", "en") for p in ("pixel_7", "pixel_tablet")
                                 for t in ("dark", "light")})
        brief = (ROOT / "AGENT_BRIEF.md").read_text(encoding="utf-8")
        for marker in (f4.C["commit"], "tx.paymentProtected", "accounts.paymentProtected", "170", "800x1280"):
            self.assertIn(marker, brief)

    def test_only_successful_pinned_manual_builds(self):
        good = dict(id=42, head_sha=f4.C["commit"], head_repository={"full_name": f4.C["repo"]},
                    event="workflow_dispatch", conclusion="success")
        others = [dict(good, **change) for change in ({"event": "pull_request"}, {"head_sha": "old"},
                  {"head_repository": {"full_name": "fork/app"}}, {"conclusion": "failure"})]
        self.assertEqual(list(f4.find_run(others)), [])
        self.assertEqual(list(f4.find_run(others + [good])), [42])

    def test_apk_rejects_stale_metadata_permissions_and_missing_abi(self):
        data = "package: name='com.mahfazati.app' versionCode='30' versionName='4.4.0'\ntargetSdkVersion:'36'"
        files = ["lib/x86_64/libreactnative.so"]
        f4.manifest(data, files)
        for marker in ("com.mahfazati.app", "4.4.0", "30", "36"):
            with self.assertRaises(ValueError):
                f4.manifest(data.replace(marker, "wrong"), files)
        for permission in ("MANAGE_EXTERNAL_STORAGE", "REQUEST_INSTALL_PACKAGES"):
            with self.assertRaises(ValueError):
                f4.manifest(data + "\nuses-permission: name='android.permission." + permission + "'", files)
        with self.assertRaises(ValueError):
            f4.manifest(data, [])

    def test_counts_alone_do_not_prove_recovery(self):
        result = dict(success=True, numPassedTests=1806, numTotalTests=1806, numPassedTestSuites=113,
                      numTotalTestSuites=113, testResults=[])
        for name, markers in f4.PROOFS.items():
            result["testResults"].append(dict(name=name, assertionResults=[
                dict(status="passed", title=m) for m in markers]))
        f4.verify_jest(result)
        for suite in result["testResults"]:
            a = suite["assertionResults"][0]
            a["status"] = "pending"
            with self.assertRaises(ValueError):
                f4.verify_jest(result)
            a["status"] = "passed"
        with self.assertRaises(ValueError):
            f4.verify_jest(dict(result, numPassedTests=1805))

    @patch("f4.time.sleep")
    @patch("f4.subprocess.check_output")
    def test_display_rejects_portrait_and_wrong_density(self, call, _sleep):
        call.side_effect = [""] * 4 + [png(800, 1280), "", png(1280, 800), "Override density: 160"]
        f4.display("ar-tablet-dark")
        for values in ([png(800, 1280), "", png(800, 1280)], [png(1280, 800), "Physical density: 240"]):
            call.side_effect = [""] * 4 + values
            with self.assertRaises(ValueError):
                f4.display("en-tablet-light")

    def test_missing_blocked_duplicate_and_wrong_geometry_evidence(self):
        with tempfile.TemporaryDirectory() as tmp:
            folder = Path(tmp)
            lines = []
            for n, check in enumerate(f4.C["checks"], start=1):
                for i in [2*n, 2*n+1]:
                    (folder / f"{i:02}.png").write_bytes(png(640, 400))
                bounds = " statusBottom=24 titleTop=38" if n <= 5 else ""
                lines.append(f"F4 {check} PASS {2*n:02},{2*n+1:02}{bounds}")
            text = "\n".join(lines)
            path = folder / "report.md"
            path.write_text(text, encoding="utf-8")
            f4.report(folder, "ar-tablet-dark")
            with self.assertRaises(ValueError):
                f4.report(folder, "en-phone-light")
            for bad in (text.replace("PASS", "BLOCKED"), text.replace("PASS", "FAIL"),
                        text.replace("titleTop=38", "titleTop=17"), text.replace("statusBottom=24", ""),
                        text.replace("02,03", "04,05"), text + "\n" + lines[-1], text.split("\n", 1)[1]):
                path.write_text(bad, encoding="utf-8")
                with self.assertRaises(ValueError):
                    f4.report(folder, "en-tablet-dark")
