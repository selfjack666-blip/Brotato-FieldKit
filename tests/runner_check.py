"""Fast checks for resumable runs and isolation. No game or Steam needed."""
import contextlib
import io
import json
import os
from pathlib import Path
import sys
from tempfile import TemporaryDirectory
from unittest import TestCase, main
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT))
import lab
import verify
from build import build


class SuiteCheckpoint(TestCase):
    @classmethod
    def setUpClass(cls):
        cls.package = build()
        cls.digest = verify.validate_build(cls.package)

    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.path = Path(tmp.name)
        self.record = self.path / "logs" / ("full-" + self.package.stem + ".json")
        self.order = []
        self.fail = None

    def simulated_case(self, case, project, package, verbose):
        self.assertEqual(package, self.package)
        self.order.append(case)
        if case == self.fail:
            raise RuntimeError("deliberate failure")
        return 3

    def run_profile(self, key="match"):
        self.order.clear()
        with (patch.object(verify, "stage", return_value=self.package),
              patch.object(verify, "run", side_effect=self.simulated_case),
              patch.object(verify, "V1", self.path),
              patch.object(verify, "test_fingerprint", return_value=key),
              patch.object(sys, "argv", ["verify.py", "--full", "--parallel", "--resume"]),
              contextlib.redirect_stdout(io.StringIO())):
            verify.main()
        report = json.loads(self.record.read_text(encoding="utf-8"))
        self.assertEqual(report["sha256"], self.digest)
        self.assertEqual(report["runner"], key)
        self.assertEqual(set(report["cases"]), set(report["tests"]))
        self.assertTrue(all(t == {"passed":True,"checks":3} for t in report["tests"].values()))
        self.assertFalse(self.record.with_suffix(".tmp").exists())
        return report

    def test_replay_interrupted_and_failed_profiles(self):
        self.fail = "tune_again"
        with self.assertRaisesRegex(SystemExit, "tune_again"):
            self.run_profile()
        self.fail = None
        self.run_profile()
        self.assertEqual(self.order, ["tune","tune_again"])
        full = self.run_profile()
        self.assertEqual(self.order, [])
        del full["tests"]["v30resume"]
        del full["tests"]["drive_tour"]
        self.record.write_text(json.dumps(full),encoding="utf-8")
        self.run_profile()
        self.assertCountEqual(self.order, ["v30seed","v30resume","drive_tour"])
        self.assertLess(self.order.index("v30seed"), self.order.index("v30resume"))

    def test_different_inputs_cannot_reuse_results(self):
        report = self.run_profile()
        report["sha256"] = "different"
        self.record.write_text(json.dumps(report),encoding="utf-8")
        self.run_profile()
        self.assertCountEqual(self.order, report["cases"])
        self.run_profile("new runner")
        self.assertCountEqual(self.order, report["cases"])

    def test_parallel_profile_order(self):
        report = self.run_profile()
        for name in {verify.profile_for(case) for case in report["cases"]}:
            expected = [case for case in report["cases"] if verify.profile_for(case)==name]
            self.assertEqual([case for case in self.order if verify.profile_for(case)==name], expected)

    def test_stage_refuses_a_retail_project(self):
        config = self.path / "project.godot"
        for text in ('config/custom_user_dir_name="Other"',
                     'config/custom_user_dir_name="BrotatoBallastLab"\n_custom_features="steam"'):
            config.write_text(text, encoding="utf-8")
            with self.assertRaisesRegex(RuntimeError,"isolated"):
                lab.stage(self.path)
        config.write_text('config/custom_user_dir_name="BrotatoBallastLab"', encoding="utf-8")
        (self.path / "Brotato.exe").touch()
        with self.assertRaisesRegex(RuntimeError, "isolated"):
            lab.stage(self.path)

    def test_user_audio_and_lab_paths(self):
        for mode, mute in [("radio", "0"),("play","0"),("radio","1")]:
            with (patch.object(lab,"V1",self.path),
                  patch.object(lab.subprocess,"CREATE_NO_WINDOW",0,create=True),
                  patch.object(lab.subprocess,"Popen") as start,
                  patch.dict(os.environ,{"FIELDKIT_MUTE":mute})):
                lab.run(mode,self.path,self.package,False)
            args = start.call_args.args[0]
            env = start.call_args.kwargs["env"]
            self.assertEqual("Dummy" in args, mute=="1")
            self.assertEqual(any(s.endswith("/radio.tscn") for s in args),mode=="radio")
            self.assertEqual(len([x for x in args if x.startswith("--mods-path=")]),1)
            for key in ("APPDATA","LOCALAPPDATA","TEMP","TMP"):
                self.assertTrue(Path(env[key]).is_relative_to(self.path/mode))
            self.assertNotIn("--no-window",args)
            self.assertNotIn("steam",Path(args[0]).name.lower())


if __name__=="__main__":
    main(verbosity=2)
