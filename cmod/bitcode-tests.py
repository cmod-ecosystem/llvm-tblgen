#!/usr/bin/env python3
"""Run upstream's llvm/test/Bitcode tests that need only llvm-dis and
FileCheck, as lit would: each RUN: line through a shell, with %s, %S, %p
and %t substituted, and the tools from the given directories first on PATH.

Usage: bitcode-tests.py <test-dir> <tool-dir>...
Exits non-zero when any selected test fails, and lists them.

The RUN lines go through bash: CMOD_BASH names it where `bash` on PATH is
another one (on Windows, System32's bash.exe starts WSL, not Git Bash).
Paths in them use forward slashes, which bash does not take for escapes.
"""
import os, re, shutil, subprocess, sys, tempfile

TOOLS = {"llvm-dis", "FileCheck", "not", "count"}

def run_lines(text):
    lines, cur = [], ""
    for raw in text.splitlines():
        m = re.search(r"RUN:(.*)$", raw)
        if not m:
            continue
        part = m.group(1).rstrip()
        if part.endswith("\\"):
            cur += part[:-1] + " "
            continue
        lines.append((cur + part).strip())
        cur = ""
    return lines

def commands(line):
    # The programs a RUN line starts: the first word of each pipeline stage
    for stage in re.split(r"\|\||&&|\|", line):
        words = stage.split()
        while words and words[0] in ("not", "count") and len(words) > 1 and not words[1].isdigit():
            yield words[0]
            words = words[1:]
        if words:
            yield words[0]

def main():
    test_dir, tool_dirs = sys.argv[1].replace("\\", "/").rstrip("/"), sys.argv[2:]
    bash = os.environ.get("CMOD_BASH") or shutil.which("bash") or "bash"
    env = dict(os.environ)
    here = os.path.dirname(os.path.abspath(__file__))
    env["PATH"] = os.pathsep.join([os.path.abspath(d) for d in tool_dirs] + [here, env["PATH"]])
    passed, failed, skipped = [], [], 0
    for name in sorted(os.listdir(test_dir)):
        if not name.endswith(".ll"):
            continue
        path = f"{test_dir}/{name}"
        text = open(path, encoding="utf-8", errors="replace").read()
        if re.search(r"^\s*;\s*(REQUIRES|UNSUPPORTED|XFAIL):", text, re.M):
            skipped += 1
            continue
        lines = run_lines(text)
        if not lines or any(c not in TOOLS for l in lines for c in commands(l)):
            skipped += 1
            continue
        with tempfile.TemporaryDirectory() as tmp:
            ok = True
            for line in lines:
                cmd = (line.replace("%s", path).replace("%S", test_dir).replace("%p", test_dir)
                           .replace("%t", tmp.replace("\\", "/") + "/t"))
                r = subprocess.run([bash, "-o", "pipefail", "-c", cmd], env=env,
                                   stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
                if r.returncode != 0:
                    ok = False
                    failed.append((name, cmd, r.stdout[-1500:]))
                    break
            if ok:
                passed.append(name)
    for name, cmd, out in failed:
        print(f"FAIL: {name}\n  $ {cmd}\n{out}")
    print(f"{len(passed)} passed, {len(failed)} failed, {skipped} not run (other tools or REQUIRES)")
    return 1 if failed else 0

sys.exit(main())
