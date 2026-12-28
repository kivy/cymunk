"""Check a release before it is uploaded to PyPI.

Usage:
    python check_release.py version TAG
    python check_release.py files FOLDER

version: the TAG has to be the version in setup.py, such as 1.0.0 or v1.0.0.
Without a TAG, it only shows the version.

files: every file in the FOLDER needs that version, no file may be missing, and
nothing may be needed from a link, because PyPI doesn't accept that.
"""
import pathlib
import re
import sys
import tarfile
import zipfile
from email.parser import Parser

ROOT = pathlib.Path(__file__).resolve().parents[2]
PYTHONS = ('cp311', 'cp312', 'cp313', 'cp314', 'cp315')
# Part of the name of the wheels, and the versions of Python they are for.
WHEELS = {
    r'manylinux.*_x86_64': PYTHONS,
    r'manylinux.*_aarch64': PYTHONS,
    r'win_amd64': PYTHONS,
    r'macosx_.*_universal2': PYTHONS,
    r'android_.*_arm64_v8a': ('cp314', 'cp315'),
    r'android_.*_x86_64': ('cp314', 'cp315'),
}


def version():
    text = (ROOT / 'setup.py').read_text(encoding='utf-8')
    return re.search(r"^    version='(.+)'", text, re.M)[1]


def metadata(path):
    if path.suffix == '.whl':
        with zipfile.ZipFile(path) as archive:
            name, = (n for n in archive.namelist()
                     if n.endswith('.dist-info/METADATA'))
            text = archive.read(name)
    else:
        with tarfile.open(path) as archive:
            name = path.name.removesuffix('.tar.gz') + '/PKG-INFO'
            text = archive.extractfile(name).read()
    return Parser().parsestr(text.decode())


def check_version(tag):
    print(f'Version: {version()}')
    if tag and tag.removeprefix('v') != version():
        return [f'The tag {tag} is not the version in setup.py']
    return []


def check_files(folder):
    problems = []
    files = sorted(p for p in pathlib.Path(folder).iterdir())
    for path in files:
        print(path.name)
        data = metadata(path)
        if data['Version'] != version():
            problems.append(f'{path.name} has the version {data["Version"]}')
        for needed in data.get_all('Requires-Dist', []):
            if '@' in needed:
                problems.append(f'{path.name} needs a link: {needed}')
    expected = [rf'cymunk-{re.escape(version())}\.tar\.gz'] + [
        rf'cymunk-.*-{python}-{python}-{platform}\.whl'
        for platform, pythons in WHEELS.items() for python in pythons]
    for pattern in expected:
        found = [p for p in files if re.fullmatch(pattern, p.name)]
        if len(found) != 1:
            problems.append(f'{len(found)} files instead of 1: {pattern}')
    if len(files) != len(expected):
        problems.append(f'{len(files)} files instead of {len(expected)}')
    return problems


if __name__ == '__main__':
    check = {'version': check_version, 'files': check_files}[sys.argv[1]]
    sys.exit('\n'.join(check(sys.argv[2])) or None)
