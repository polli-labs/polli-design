"""tools/docs-fresh against throwaway repositories."""

import importlib.machinery
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOL = Path(__file__).resolve().parent / "docs-fresh"
loader = importlib.machinery.SourceFileLoader("docs_fresh", str(TOOL))
spec = importlib.util.spec_from_loader("docs_fresh", loader)
docs_fresh = importlib.util.module_from_spec(spec)
loader.exec_module(docs_fresh)

COVERS = """
require = ["Sources/**"]

[[doc]]
path = "docs/a.md"
covers = ["Sources/A/*.swift"]
"""

ENV = {
    **os.environ,
    "GIT_AUTHOR_NAME": "t",
    "GIT_AUTHOR_EMAIL": "t@example.invalid",
    "GIT_COMMITTER_NAME": "t",
    "GIT_COMMITTER_EMAIL": "t@example.invalid",
    "GIT_CONFIG_GLOBAL": os.devnull,
}


class DocsFresh(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.root = Path(self.dir.name)
        self.git("init", "-q", "-b", "main")
        self.write("docs/covers.toml", COVERS)
        self.write("docs/a.md", "a\n")
        self.write("Sources/A/One.swift", "1\n")
        self.commit("start")

    def tearDown(self):
        self.dir.cleanup()

    def git(self, *args):
        subprocess.run(["git", "-C", str(self.root), *args], check=True, env=ENV, capture_output=True)

    def write(self, path, text):
        (self.root / path).parent.mkdir(parents=True, exist_ok=True)
        (self.root / path).write_text(text)

    def commit(self, message):
        self.git("add", "-A")
        self.git("commit", "-q", "-m", message)

    def check(self, since=None):
        return docs_fresh.check(self.root, since)

    def test_fresh_after_start(self):
        self.assertTrue(self.check()["fresh"])
        self.assertTrue(self.check("main")["fresh"])

    def test_code_without_doc_is_stale(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.commit("change code")
        report = self.check("main")
        self.assertFalse(report["fresh"])
        self.assertEqual(report["docs"][0]["changed"], ["Sources/A/One.swift"])
        self.assertFalse(self.check()["fresh"])

    def test_code_with_doc_is_fresh(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.write("docs/a.md", "b\n")
        self.commit("change both")
        self.assertTrue(self.check("main")["fresh"])
        self.assertTrue(self.check()["fresh"])

    def test_trailer_acknowledges_an_unaffected_doc(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.commit("rename a local\n\nDocs-Unaffected: docs/a.md")
        self.assertTrue(self.check("main")["fresh"])
        self.assertTrue(self.check()["fresh"])

    def test_uncommitted_change_counts(self):
        self.write("Sources/A/One.swift", "2\n")
        self.assertFalse(self.check()["fresh"])

    def test_uncovered_and_dead_patterns(self):
        self.write("Sources/B/Two.swift", "2\n")
        self.write("docs/covers.toml", COVERS.replace("Sources/A/*.swift", "Sources/C/*.swift"))
        self.write("docs/a.md", "b\n")
        self.commit("move")
        report = self.check()
        self.assertEqual(report["uncovered"], ["Sources/A/One.swift", "Sources/B/Two.swift"])
        self.assertEqual(report["docs"][0]["dead"], ["Sources/C/*.swift"])

    def test_globs(self):
        self.assertTrue(docs_fresh.matches(["Sources/**"], "Sources/A/B/c.swift"))
        self.assertTrue(docs_fresh.matches(["**/x.md"], "x.md"))
        self.assertFalse(docs_fresh.matches(["Sources/*.swift"], "Sources/A/c.swift"))

    def test_command_line_json_and_exit_status(self):
        self.write("Sources/A/One.swift", "2\n")
        run = subprocess.run(
            [sys.executable, str(TOOL), "--json", "--root", str(self.root)],
            capture_output=True, text=True, env=ENV,
        )
        self.assertEqual(run.returncode, 1)
        self.assertFalse(json.loads(run.stdout)["fresh"])
        bad = subprocess.run(
            [sys.executable, str(TOOL), "--since", "no-such-ref", "--root", str(self.root)],
            capture_output=True, text=True, env=ENV,
        )
        self.assertEqual(bad.returncode, 2)


if __name__ == "__main__":
    unittest.main()
