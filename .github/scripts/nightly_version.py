"""Give the package the version of a nightly build.

The time of the last commit is added to the version in setup.py, such as
1.0.0.dev202612271830. So pip knows which build is newer, and building the same
commit again gives the same version.
"""
import os
import pathlib
import re
import subprocess

ROOT = pathlib.Path(__file__).resolve().parents[2]


def main():
    time = subprocess.run(
        ['git', 'log', '-1', '--format=%cd', '--date=format-local:%Y%m%d%H%M'],
        cwd=ROOT, env={**os.environ, 'TZ': 'UTC'},
        capture_output=True, text=True, check=True).stdout.strip()
    setup = ROOT / 'setup.py'
    text, count = re.subn(
        r"(version='[\d.]+?)(\.dev\d+)?'", rf"\1.dev{time}'",
        setup.read_text(encoding='utf-8'))
    if count != 1:
        raise SystemExit('setup.py must contain the version once')
    setup.write_text(text, encoding='utf-8')
    print(re.search(r"version='(.+)'", text)[1])


if __name__ == '__main__':
    main()
