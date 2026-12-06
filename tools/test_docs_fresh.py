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

    def check(self, pr_body=""):
        return docs_fresh.check(self.root, "main", pr_body)

    def test_fresh_after_start(self):
        result = self.check()
        self.assertEqual(list(result), ["schema", "ok", "base", "commands", "problems", "docs"])
        self.assertEqual((result["schema"], result["ok"], result["problems"]), (1, True, []))
        self.assertEqual(len(result["base"]), 40)
        self.assertTrue(result["commands"].startswith("skipped"))
        self.assertEqual(
            result["docs"],
            [
                {
                    "doc": "docs/a.md",
                    "covered_changed": [],
                    "doc_changed": False,
                    "reason": None,
                    "stale": False,
                    "commands_unresolved": [],
                }
            ],
        )

    def test_code_without_doc_is_stale(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.commit("change code")
        result = self.check()
        self.assertFalse(result["ok"])
        self.assertEqual(result["problems"], [])
        self.assertEqual(result["docs"][0]["covered_changed"], ["Sources/A/One.swift"])
        self.assertTrue(result["docs"][0]["stale"])

    def test_code_with_doc_is_fresh(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.write("docs/a.md", "b\n")
        self.commit("change both")
        result = self.check()
        self.assertTrue(result["ok"])
        self.assertTrue(result["docs"][0]["doc_changed"])

    def test_a_reason_excuses_a_doc_and_must_name_a_listed_one(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.commit("rename a local\n\nDocs-Unchanged: docs/a.md: a local rename")
        result = self.check()
        self.assertTrue(result["ok"])
        self.assertEqual(result["docs"][0]["reason"], "a local rename")
        self.assertFalse(result["docs"][0]["stale"])

        self.write("Sources/A/One.swift", "3\n")
        self.commit("another\n\nDocs-Unchanged: docs/b.md: no such doc")
        self.assertEqual(
            self.check()["problems"],
            ["Docs-Unchanged names docs/b.md, which docs/covers.toml does not list"],
        )

    def test_a_reason_in_the_pull_request_body_counts(self):
        self.git("checkout", "-q", "-b", "change")
        self.write("Sources/A/One.swift", "2\n")
        self.commit("change code")
        self.assertTrue(self.check("Docs-Unchanged: docs/a.md: internal")["ok"])

    def test_uncommitted_change_counts(self):
        self.write("Sources/A/One.swift", "2\n")
        self.assertTrue(self.check()["docs"][0]["stale"])

    def test_uncovered_dead_and_missing_are_problems_with_the_map(self):
        self.write("Sources/B/Two.swift", "2\n")
        self.write(
            "docs/covers.toml",
            COVERS.replace("Sources/A/*.swift", "Sources/C/*.swift")
            + '\n[[doc]]\npath = "docs/gone.md"\n',
        )
        self.assertEqual(
            self.check()["problems"],
            [
                "docs/covers.toml: docs/a.md covers Sources/C/*.swift, which matches no file",
                "docs/covers.toml: docs/gone.md is listed but doesn't exist",
                "docs/covers.toml: no doc covers Sources/A/One.swift",
                "docs/covers.toml: no doc covers Sources/B/Two.swift",
            ],
        )

    def test_globs(self):
        self.assertTrue(docs_fresh.matches(["Sources/**"], "Sources/A/B/c.swift"))
        self.assertTrue(docs_fresh.matches(["**/x.md"], "x.md"))
        self.assertFalse(docs_fresh.matches(["Sources/*.swift"], "Sources/A/c.swift"))

    def test_command_line_json_and_exit_status(self):
        self.write("Sources/A/One.swift", "2\n")
        env = {**ENV, "DOCS_FRESH_BASE": "main", "DOCS_FRESH_PR_BODY": ""}
        command = [sys.executable, str(TOOL), "--json", "--root", str(self.root)]
        run = subprocess.run(command, capture_output=True, text=True, env=env)
        self.assertEqual(run.returncode, 1)
        self.assertFalse(json.loads(run.stdout)["ok"])
        env["DOCS_FRESH_PR_BODY"] = "Docs-Unchanged: docs/a.md: internal"
        run = subprocess.run(command, capture_output=True, text=True, env=env)
        self.assertEqual(run.returncode, 0)
        self.assertTrue(json.loads(run.stdout)["ok"])
        bad = subprocess.run([*command, "--since", "no-such-ref"], capture_output=True, text=True, env=env)
        self.assertEqual((bad.returncode, bad.stdout), (2, ""))


if __name__ == "__main__":
    unittest.main()
