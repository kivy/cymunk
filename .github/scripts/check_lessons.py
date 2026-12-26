"""Check that the lessons show and explain every line of their programs.

    python .github/scripts/check_lessons.py

Every block of code in a lesson says which file it is from, and at which line it
starts. The code must be the same as in the file, and the table below it must
explain every line. Together, the lessons must cover the whole file.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
FOLDERS = [ROOT / 'docs/code', ROOT / 'examples/kivy']
BLOCK = re.compile(r'^```\w+ title="([\w.]+)" linenums="(\d+)"\n(.*?)^```\n(.*?)(?=^#|^```|\Z)',
                   re.MULTILINE | re.DOTALL)
ROW = re.compile(r'^\| (\d+)(?:–(\d+))? \| (.+) \|$', re.MULTILINE)


def is_empty(line):
    """Lines that need no explanation: no words, or only brackets and quotes."""
    return not re.search(r'\w', line)


def file_for(name):
    """A program of the docs, or an example for Kivy"""
    for folder in FOLDERS:
        if (folder / name).exists():
            return folder / name


def main():
    problems, explained, lines_of = [], {}, {}
    for page in sorted((ROOT / 'docs').rglob('*.md')):
        text = page.read_text(encoding='utf-8')
        for block in BLOCK.finditer(text):
            name, start, code, below = block[1], int(block[2]), block[3], block[4]
            path = file_for(name)
            where = f'{page.relative_to(ROOT)}, {name} line {start}'
            if path is None:
                problems.append(f'{where}: there is no such file')
                continue
            if path not in lines_of:
                source = path.read_text(encoding='utf-8').expandtabs(4)
                lines_of[path] = [line.rstrip() for line in source.splitlines()]
                explained[path] = set()
            shown = code.splitlines()
            if shown != lines_of[path][start - 1:start - 1 + len(shown)]:
                problems.append(f'{where}: the code is not the same as in the file')
            told = set()
            for row in ROW.finditer(below):
                told.update(range(int(row[1]), int(row[2] or row[1]) + 1))
            for number, line in enumerate(shown, start):
                if not is_empty(line) and number not in told:
                    problems.append(f'{where}: line {number} is not explained: {line}')
            explained[path] |= told

    wanted = (ROOT / 'docs/code').glob('*.py')
    total = 0
    for path in sorted(set(wanted) | set(lines_of)):
        name = path.relative_to(ROOT)
        if path not in lines_of:
            problems.append(f'{name}: no lesson shows this file')
            continue
        for number, line in enumerate(lines_of[path], 1):
            if not is_empty(line):
                total += 1
                if number not in explained[path]:
                    problems.append(f'{name}: line {number} is not explained: {line}')

    print('\n'.join(problems))
    print(f'{len(lines_of)} files, {total} lines, {len(problems)} problems')
    return bool(problems)


if __name__ == '__main__':
    sys.exit(main())
