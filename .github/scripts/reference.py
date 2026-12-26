"""Write the API reference from the source code, while MkDocs builds the site.

Every class, variable, method and function of Cymunk is found by reading the .pxi
and .pxd files. The words come from the docstrings and comments there, and the
first lines of each page from reference_pages.txt next to this file. The build
fails if something has no words, or isn't on any page.

    python .github/scripts/reference.py     # only list what has no words
"""
import inspect
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'cymunk'
WORDS = Path(__file__).with_name('reference_pages.txt')

# page: (title, first sentence, source files)
# page: (title, first sentence, {source file: classes and functions})
PAGES = {
    'space': ('Space', 'The world that everything is in.', {'space.pxi': ['Space']}),
    'body': ('Body', 'A thing that can move.', {'body.pxi': ['Body']}),
    'shapes': ('Shapes', 'The outlines of bodies.', {'shape.pxi': [
        'Shape', 'Circle', 'Segment', 'BoxShape', 'Poly', 'SegmentQueryInfo']}),
    'joints': ('Joints', 'They hold two bodies together.', {'constraint.pxi': [
        'Constraint', 'PinJoint', 'SlideJoint', 'PivotJoint', 'DampedSpring', 'GrooveJoint',
        'DampedRotarySpring', 'RotaryLimitJoint', 'GearJoint']}),
    'collisions': ('Collisions', 'What the space tells you when two things touch.', {
        'core.pxi': ['Arbiter', 'Contact']}),
    'vec2d': ('Vec2d and BB', 'Places, directions and boxes.', {'core.pxi': ['Vec2d', 'BB']}),
    'functions': ('Functions', 'Work out a moment, look at a polygon, and more.', {
        'core.pxi': ['moment_for_circle', 'moment_for_box', 'moment_for_poly', 'moment_for_segment',
                     'enable_segment_to_segment_collisions', 'reset_shapeid_counter'],
        'shape.pxi': ['is_clockwise', 'calc_area', 'calc_center'],
        '__init__.py': ['get_includes']}),
}
# You get these from Cymunk, and don't make them yourself
NOT_MADE = {'Shape', 'Constraint', 'Arbiter', 'Contact', 'SegmentQueryInfo'}
# In two files, and the one in shape.pxi is used
TWICE = {('core.pxi', 'is_clockwise')}

CLASS = re.compile(r'^(?:cdef )?class (\w+)(?:\(([^)]*)\))?\s*:')
DEF = re.compile(r'^(def|cpdef|cdef)\s+(?:(?!class|struct|enum|extern)[\w*<> \[\].]*?[\s*])?(\w+)\s*\((.*)\)\s*([^:]*):\s*(?:#.*)?$')


def read_docstring(lines, i):
    """The docstring that starts at line i, and the line after it"""
    while i < len(lines) and not lines[i].strip():
        i += 1
    match = i < len(lines) and re.match(r'\s*[ru]?("""|\'\'\')', lines[i])
    if not match:
        return '', i
    quotes, text = match[1], [lines[i].split(match[1], 1)[1]]
    while quotes not in text[-1]:
        i += 1
        if i >= len(lines):
            return '', i
        text.append(lines[i])
    text[-1] = text[-1].split(quotes)[0]
    return inspect.cleandoc('\n'.join(text)), i + 1


def full_line(lines, i):
    """A line, with the lines that belong to it because a bracket is still open"""
    def code(line):
        """The line without a comment. A # in quotes is not a comment."""
        return re.match(r"""(?:'[^']*'|"[^"]*"|[^#'"]|['"])*""", line)[0]

    def depth(text):
        text = re.sub(r"'[^']*'|\"[^\"]*\"", '', text)
        return sum(text.count(c) for c in '([{') - sum(text.count(c) for c in ')]}')

    text = code(lines[i])
    while depth(text) > 0 and i + 1 < len(lines):
        i += 1
        text += ' ' + code(lines[i]).strip()
    return re.sub(r'\s+', ' ', text.strip()), i


def scan(path):
    """All classes and functions of a file"""
    lines = path.read_text(encoding='utf-8').replace('\r', '').expandtabs(4).split('\n')
    classes, functions, current, marks, comments, i = [], [], None, [], [], 0
    while i < len(lines):
        line, text = lines[i], lines[i].strip()
        if text.startswith('#: '):
            comments.append(text[3:])
        if not text or text.startswith('#'):
            i += 1
            continue
        if re.match(r'[ru]?("""|\'\'\')', text):
            _, i = read_docstring(lines, i)
            continue
        depth = len(line) - len(line.lstrip())
        text, last = full_line(lines, i)
        if depth == 0:
            current = None
            if match := CLASS.match(text):
                doc, after = read_docstring(lines, last + 1)
                current = {'name': match[1], 'bases': [b.strip() for b in (match[2] or '').split(',') if b.strip()],
                           'doc': doc, 'attributes': {},
                           'c_attributes': {}, 'methods': []}
                classes.append(current)
                i, marks = max(after, last + 1) if doc else last + 1, []
                continue
        if depth == (4 if current else 0):
            if text.startswith('@'):
                marks.append(text)
                i = last + 1
                continue
            if match := DEF.match(text):
                doc, after = read_docstring(lines, last + 1)
                kind, name, args = match[1], match[2], match[3]
                method = {'kind': kind, 'name': name, 'args': args, 'doc': doc}
                if current is None:
                    functions.append(method)
                elif '@property' in marks:
                    current['attributes'][name] = {'doc': doc, 'write': False}
                elif any(mark.endswith('.setter') for mark in marks):
                    current['attributes'].setdefault(name, {'doc': doc})['write'] = True
                else:
                    current['methods'].append(method)
                i, marks = after if doc else last + 1, []
                continue
            if current and (match := re.match(r'^cdef (?:public |readonly )?[\w.*\[\] ]*?\*?(\w+)$', text)) and comments:
                current['c_attributes'][match[1]] = ' '.join(comments)
        marks, comments, i = [], [], last + 1
    return classes, functions


def scan_with_header(path):
    """The overview of a file, its classes and its functions. A .pxd file adds C attributes."""
    lines = path.read_text(encoding='utf-8').replace('\r', '').split('\n')
    start = next(i for i, line in enumerate(lines) if line.strip() and not line.startswith('#'))
    classes, functions = scan(path)
    if path.with_suffix('.pxd').exists():
        more = {c['name']: c['c_attributes'] for c in scan(path.with_suffix('.pxd'))[0]}
        for c in classes:
            c['c_attributes'].update(more.get(c['name'], {}))
    return read_docstring(lines, start)[0], classes, functions


def markdown(doc):
    """Turn a docstring into Markdown"""
    doc = re.sub(r':\w+:`~?(?:[\w.]*\.)?(\w+)`', r'`\1`', doc)
    doc = re.sub(r'`([^`<]+?)\s*<([^>]+)>`_', lambda m: f'[{" ".join(m[1].split())}]({m[2]})', doc)
    out, lines, i, in_list = [], doc.split('\n'), 0, False

    def clean(text):
        text = re.sub(r'\*\*([\w.()]+)\*\*', r'`\1`', text.replace('``', '`'))
        pieces = re.split(r'(`[^`]*`|\]\([^)]*\))', text)
        return ''.join(p if n % 2 else p.replace('<', '&lt;').replace('*', r'\*').replace('|', r'\|')
                       for n, p in enumerate(pieces))

    while i < len(lines):
        text = lines[i].strip()
        depth = len(lines[i]) - len(lines[i].lstrip())
        if match := re.match(r'\.\. code-block::\s*(\w+)', text):
            block, i = [], i + 1
            while i < len(lines) and (not lines[i].strip() or len(lines[i]) - len(lines[i].lstrip()) > depth):
                block.append(lines[i])
                i += 1
            out += ['', f'```{match[1]}', *inspect.cleandoc('\n'.join(block)).split('\n'), '```', '']
            in_list = False
            continue
        if match := re.match(r'^\**((?:Optional )?(?:Args|Kwargs|Returns?|Parameters))\**:?\**:?\s*$', text):
            out += ['', {'Args': '**You give it:**', 'Parameters': '**You give it:**', 'Kwargs': '**You can also give it:**',
                         'Optional Args': '**You can also give it:**'}.get(match[1], '**You get back:**'), '']
            in_list = True
        elif not text:
            out.append('')
        elif in_list and depth and (match := re.match(r'^\**([\w ]+?)\**\s*(\([^)]*\))?\s*:\s+(.*)$', text)):
            out += ['', f'- `{match[1]}`{" " + clean(match[2]) if match[2] else ""}: {clean(match[3])}']
        else:
            if in_list and not depth:
                in_list = False
                out.append('')
            out.append(clean(text) if not (in_list and out and out[-1].startswith(('- ', '  '))) else '  ' + clean(text))
        i += 1
    return re.sub(r'\n{3,}', '\n\n', '\n'.join(out)).strip()


def signature(name, args):
    """The way you call it, without the types of Cython"""
    parts, depth, part = [], 0, ''
    for c in args + ',':
        depth += (c in '([{') - (c in ')]}')
        if c == ',' and not depth:
            parts.append(part.strip())
            part = ''
        else:
            part += c
    shown = []
    for part in filter(None, parts):
        left, _, default = part.partition('=')
        word = re.findall(r'\**\w+', left.strip())[-1].strip() if '**' in left else re.findall(r'\*?\w+', left)[-1]
        if '**' not in left and not left.strip().startswith('*'):
            word = word.lstrip('*')
        shown.append(word + (f'={default.strip()}' if default else ''))
    return f'{name}({", ".join(p for p in shown if p != "self")})'


def load_words():
    """{page: its first lines}"""
    lines = WORDS.read_text(encoding='utf-8').split('\n')
    return dict(line.split(' => ', 1) for line in lines if ' => ' in line)


def collect():
    """The files, {page: (classes, functions)}, and what isn't on any page"""
    files = {path.name: scan_with_header(path) for path in sorted(SOURCE.glob('*.pxi')) + [SOURCE / '__init__.py']}
    known = {(source, thing['name']): thing for source, (_, classes, functions) in files.items()
             for thing in classes + [f for f in functions if f['kind'] == 'def']}
    pages, left = {}, {key for key in known if not key[1].startswith('_')} - TWICE
    for page, (_, _, sources) in PAGES.items():
        things = [known[source, name] for source, names in sources.items() for name in names]
        left -= {(source, name) for source, names in sources.items() for name in names}
        pages[page] = [t for t in things if 'methods' in t], [t for t in things if 'args' in t]
    return files, pages, sorted(left)


def front(title, description):
    """The first lines of a page, for search engines and link previews"""
    return ['---', f'title: "{title} reference"', f'description: "{description}"', '---', '']


class Writer:

    def __init__(self):
        self.words, self.missing = load_words(), []
        self.files, self.pages, self.left = collect()
        self.home = {c['name']: page for page, (classes, _) in self.pages.items() for c in classes}

    def explain(self, name, doc):
        if not doc.strip():
            self.missing.append(name)
        return markdown(doc)

    def link(self, name):
        return f'[{name}]({self.home[name]}.md#{name})' if name in self.home else f'`{name}`'

    def member(self, owner, name, title, label, words):
        return [f'#### `{title}` {{#{owner}.{name}}}', '', f'<small>{label}</small>' if label else '', '', words, '']

    def write_class(self, c):
        name, out, members = c['name'], [], []
        start = next((m for m in c['methods'] if m['name'] in ('__init__', '__cinit__')), None)
        out += [f'## {name} {{#{name}}}', '']
        if start and name not in NOT_MADE:
            out += ['```python', signature(f'cymunk.{name}', start['args']), '```', '']
        bases = c['bases']
        if bases:
            out += [f'It also has everything that {" and ".join(self.link(b) for b in bases)} has.', '']
        out += [self.explain(name, c['doc']), '']
        public = [m for m in c['methods'] if m['kind'] != 'cdef' and not m['name'].startswith('_')]
        for key, a in c['attributes'].items():
            if not key.startswith('_'):
                kind, colon, words = a['doc'].partition(': ')
                if not colon or '.' in kind or len(kind) > 60:
                    kind, words = '', a['doc']
                label = f'{kind}{", " if kind else ""}{"you can read and change it" if a["write"] else "read only"}'
                words = words[:1].upper() + words[1:]
                members += self.member(name, key, key, label, self.explain(f'{name}.{key}', words))
        if members:
            out += [f'**Variables of {name}**', '', *members]
        if public:
            out += [f'**Methods of {name}**', '']
            for m in public:
                out += self.member(name, m['name'], signature(m['name'], m['args']), '', self.explain(f'{name}.{m["name"]}', m['doc']))
        private = [m for m in c['methods'] if m['kind'] == 'cdef' and not m['name'].startswith('_')]
        if c['c_attributes'] or private:
            out += [f'??? info "{name}: only from Cython"', '']
            out += [f'    - `{key}`: {markdown(words)}' for key, words in c['c_attributes'].items()]
            for m in private:
                words = re.split(r'\n\s*(?:Args|Return|Kwargs):', self.explain(f'{name}.{m["name"]}', m['doc']) and m['doc'])[0]
                out += [f'    - `{signature(m["name"], m["args"])}`: {" ".join(markdown(words).split())}']
            out += ['']
        return out

    def write_page(self, page):
        title, first, _ = PAGES[page]
        out = [*front(title, first), f'# {title}', '', first, '', self.words.get(page, ''), '']
        classes, functions = self.pages[page]
        for c in classes:
            out += self.write_class(c)
        for f in functions:
            out += [f'## `{signature(f["name"], f["args"])}` {{#{f["name"]}}}', '', self.explain(f['name'], f['doc']), '']
        return '\n'.join(out)

    def write_index(self):
        out = [self.words['index'], '', '| Page | What is on it |', '|---|---|']
        for page, (title, _, _) in PAGES.items():
            classes, functions = self.pages[page]
            names = [self.link(c['name']) for c in classes] + [f'[{f["name"]}]({page}.md#{f["name"]})' for f in functions]
            out.append(f'| [{title}]({page}.md) | {", ".join(names)} |')
        head = front('All classes', 'Every class, variable and method of Cymunk, with an explanation.')
        return '\n'.join(head) + '\n# Reference\n\n' + '\n'.join(out) + '\n'

    def write(self):
        pages = {page: self.write_page(page) for page in PAGES} | {'index': self.write_index()}
        for name, (overview, _, _) in self.files.items():
            self.explain(name, overview)
        return pages, ([f'has no words: {name}' for name in self.missing]
                       + [f'is not on any page: {name} in {source}' for source, name in self.left])


def on_files(files, config):
    """MkDocs calls this before it builds the site"""
    from mkdocs.exceptions import PluginError
    from mkdocs.structure.files import File
    pages, problems = Writer().write()
    if problems:
        raise PluginError('The reference is not complete:\n' + '\n'.join(problems))
    for page, text in pages.items():
        files.append(File.generated(config, f'reference/{page}.md', content=text))
    return files


if __name__ == '__main__':
    _, problems = Writer().write()
    print('\n'.join(problems))
    print(f'{len(problems)} problems')
    sys.exit(bool(problems))
