"""Run the public Windows installer only against disposable Steam libraries."""
from hashlib import sha256
import json
import os
from pathlib import Path
import subprocess
from tempfile import TemporaryDirectory
from unittest import TestCase, main
from zipfile import ZipFile


ROOT = Path(__file__).resolve().parents[1]
RELEASE = ROOT / "dist/public/FieldKit-Windows.zip"
SPEC = json.loads((ROOT / "src/manifest.json").read_text(encoding="utf-8"))
MOD_ID = f"{SPEC['namespace']}-{SPEC['name']}"
MOD = f"{MOD_ID}-{SPEC['version_number']}.zip"
FILES = ["Install.cmd", MOD, "LICENSE.txt", "安装说明.txt", "荒野电台图鉴.html"]
ACF = '''"AppWorkshop"
{
    "appid" "1942280"
    "WorkshopItemsInstalled"
    {
        "2944608034"
        {
            "manifest" "123456"
        }
    }
    "WorkshopItemDetails"
    {
        "2944608034"
        {
            "manifest" "123456"
        }
    }
}
'''


def snapshot(*roots):
    return {p: (p.stat().st_mtime_ns, sha256(p.read_bytes()).hexdigest()) if p.is_file() else None
            for root in roots for p in root.rglob("*")}


class ReleaseCheck(TestCase):
    @classmethod
    def setUpClass(cls):
        processes = subprocess.check_output(
            ["tasklist.exe", "/FI", "IMAGENAME eq Brotato.exe", "/FO", "CSV", "/NH"])
        if b'"brotato.exe"' in processes.lower():
            raise RuntimeError("测试受阻，Brotato.exe 正在运行。游戏未关闭，安装器未执行。")
        cls.digest = sha256((ROOT / "dist" / MOD).read_bytes()).hexdigest()

    def setUp(self):
        tmp = TemporaryDirectory(prefix="FieldKit 测试 ")
        self.addCleanup(tmp.cleanup)
        root = Path(tmp.name).resolve()
        self.package = root / "解压 目录"
        with ZipFile(RELEASE) as archive:
            self.assertCountEqual(archive.namelist(), FILES)
            self.assertEqual(sha256(archive.read(MOD)).hexdigest(), self.digest)
            archive.extractall(self.package)

        self.apps = root / "游戏 库/steamapps"
        self.game = self.apps / "common/Brotato"
        self.game.mkdir(parents=True)
        (self.game / "Brotato.exe").touch()
        self.item = self.apps / "workshop/content/1942280/2944608034"
        self.item.mkdir(parents=True)
        self.acf = self.apps / "workshop/appworkshop_1942280.acf"
        self.acf.write_text(ACF, encoding="ascii")
        with ZipFile(self.item / "other.zip", "w") as other:
            other.writestr("mods-unpacked/Other-Mod/manifest.json", "{}")
        self.env = os.environ.copy()
        for key in ("APPDATA", "LOCALAPPDATA", "USERPROFILE", "TEMP", "TMP"):
            (root / key).mkdir()
            self.env[key] = str(root / key)
        self.profile = root / "APPDATA/Brotato"
        self.profile.mkdir()
        (self.profile / "mod_user_profiles.json").write_bytes(b"{}")

    def install(self, message, answers=b"1\r\nY\r\n\r\n", *, expect_copy=False, status=0):
        roots = (self.apps, self.package, self.profile)
        before = snapshot(*roots)
        result = subprocess.run(
            ["cmd.exe", "/d", "/c", "Install.cmd", str(self.game)],
            cwd=self.package, env=self.env, input=answers, timeout=30,
            stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
        after = snapshot(*roots)
        diagnostic = result.stdout[-1200:].decode("utf-8", errors="replace")
        if expect_copy:
            copied = after.pop(self.item / MOD, None)
            self.assertIsNotNone(copied, diagnostic)
            self.assertEqual(copied[1], self.digest, diagnostic)
        self.assertEqual(after, before, diagnostic)
        self.assertIn(message, diagnostic)
        self.assertEqual(result.returncode, status, diagnostic)

    def test_install_and_repeat(self):
        self.install("安装完成", expect_copy=True)
        os.utime(self.item / MOD, (1600000000, 1600000000))
        self.install("已经安装此版本")

    def test_cancel(self):
        self.install("已取消", b"0\r\n\r\n")
        self.install("已取消", b"1\r\nN\r\n\r\n")

    def test_wrong_hash(self):
        with (self.package / MOD).open("ab") as package:
            package.write(b"changed")
        self.install("模组校验失败", status=1)

    def test_old_version(self):
        with ZipFile(self.item / f"{MOD_ID}-0.0.1.zip", "w") as old:
            old.writestr(f"mods-unpacked/{MOD_ID}/manifest.json", '{"version_number":"0.0.1"}')
        self.install("发现已有 FieldKit", status=1)

    def test_empty_item(self):
        (self.item / "other.zip").unlink()
        self.install("需要一个已订阅", status=1)

    def test_uninstalled_item(self):
        self.acf.write_text(ACF.replace("2944608034", "2931387684", 1), encoding="ascii")
        self.install("需要一个已订阅", status=1)

    def test_second_item(self):
        self.acf.write_text(ACF.replace('    "WorkshopItemsInstalled"\n    {',
                                        '    "WorkshopItemsInstalled"\n    {\n "2931387684" { }'), encoding="ascii")
        first = self.item.parent / "2931387684"
        first.mkdir()
        (first / "other.pck").write_bytes(b"third-party")
        self.install("安装完成", b"2\r\nY\r\n\r\n", expect_copy=True)

    def test_missing_library(self):
        (self.game / "Brotato.exe").unlink()
        self.install("没有找到唯一的游戏目录", status=1)


if __name__ == "__main__":
    main(verbosity=2)
