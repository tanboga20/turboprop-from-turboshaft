"""check_tree.py : looks through every file of a folder for what must not be published.

  python release/check_tree.py <folder> <word list>

Reads all files of the git index of the folder. A text file is read line by line. The others
are opened as far as they can be: the files in a zip (.slx), the variables of a .mat file, the
text fields of a .png. Of the rest the readable pieces are taken, in one and two bytes a letter.
Prints a line per finding and ends with 1 when there is one. Used by publish_tree.sh, which
gives by the environment:
  NAME      the name of the new repository; another one of the same account is a finding
  LICENCE   the licence number of MATLAB (never printed), or 'none'
  SOURCES   the folder of the standards and books; none of its files may be here
"""
import io, os, re, struct, subprocess, sys, zipfile, zlib

sys.stdout.reconfigure(encoding='utf-8', errors='replace')
root, words = sys.argv[1:3]
os.chdir(root)
files = [f for f in subprocess.run(['git', 'ls-files', '-z'], capture_output=True, check=True)
         .stdout.decode('utf-8').split('\0') if f]

RULES = []                                       # kind, expression, what is shown of it
for line in open(words, encoding='utf-8-sig'):
    line = line.strip()
    if line and not line.startswith('#'):
        RULES.append(('a word of the list', re.compile(line, re.I), True))
RULES.append(('another repository of the account',
              re.compile(r'github\.com/tanboga20(?!/' + re.escape(os.environ['NAME']) + r'(?![\w-]))', re.I), True))
RULES.append(('an e-mail address',
              re.compile(r'[\w.+-]+@(?!gbd\b)[\w-]+(\.[\w-]+)*\.(com|org|net|edu|tr|de|eu|io)\b', re.I), True))
own = {os.environ.get('USERNAME', ''), os.path.basename(os.path.expanduser('~'))}
for name in {n for n in own if len(n) > 2}:
    RULES.append(('a personal folder', re.compile(r'(users|home)[\\/]+' + re.escape(name), re.I), True))
computer = os.environ.get('COMPUTERNAME', '')
if len(computer) > 4:
    RULES.append(('the name of this computer', re.compile(re.escape(computer), re.I), True))
number = os.environ.get('LICENCE', 'none')
if number != 'none':
    RULES.append(('the licence number of MATLAB', re.compile(r'(?<!\d)' + re.escape(number) + r'(?!\d)'), False))


def readable(data):
    """The pieces of six letters and more in binary data, one and two bytes a letter."""
    piece = rb'[\x20-\x7e\x80-\xff]'
    for m in re.finditer(piece + rb'{6,}', data):
        text = m.group()
        if sum(32 <= c < 127 for c in text) > 0.9 * len(text):      # not a stretch of numbers
            yield text.decode('latin-1')
    for m in re.finditer(rb'(?:[\x20-\x7e]\x00){6,}', data):
        yield m.group().decode('utf-16-le')


def mat_parts(data):
    """The variables of a .mat file: level 5 by its elements, 7.3 (HDF5) by its packed blocks."""
    yield data[:128]
    if data[:8] == b'\x89HDF\r\n\x1a\n' or data[512:520] == b'\x89HDF\r\n\x1a\n':
        yield data
        for m in re.finditer(rb'\x78[\x01\x5e\x9c\xda]', data):
            try:
                yield zlib.decompressobj().decompress(data[m.start():])
            except zlib.error:
                pass
        return
    order = '<' if data[126:128] == b'IM' else '>'
    at = 128
    while at + 8 <= len(data):
        kind, size = struct.unpack(order + 'II', data[at:at + 8])
        body = data[at + 8:at + 8 + size]
        yield zlib.decompress(body) if kind == 15 else body
        at += 8 + size + (0 if kind == 15 else -size % 8)


def png_parts(data):
    """The fields of a .png but its picture, and what stands behind its end."""
    at = 8
    while at + 8 <= len(data):
        size, kind = struct.unpack('>I4s', data[at:at + 8])
        body = data[at + 8:at + 8 + size]
        at += 12 + size
        if kind in (b'zTXt', b'iTXt', b'iCCP'):
            yield body
            for m in re.finditer(rb'\x78[\x01\x5e\x9c\xda]', body):
                try:
                    yield zlib.decompress(body[m.start():])
                except zlib.error:
                    pass
        elif kind not in (b'IDAT', b'PLTE', b'tRNS'):
            yield body
        if kind == b'IEND':
            yield data[at:]
            return


def pieces(name, data):
    """(place, text) of everything that can be read in the data of a file."""
    if data[:8] == b'\x89PNG\r\n\x1a\n':
        for part in png_parts(data):
            yield from (('in its text fields', t) for t in readable(part))
    elif name.lower().endswith('.mat'):
        for part in mat_parts(data):
            yield from (('in its variables', t) for t in readable(part))
    elif data[:4] == b'PK\x03\x04':
        z = zipfile.ZipFile(io.BytesIO(data))
        for n in z.namelist():
            yield 'name in the zip', n
            yield from ((n + ' ' + str(place), t) for place, t in pieces(n, z.read(n)))
    else:
        try:
            text = data.decode('utf-16' if data[:2] in (b'\xff\xfe', b'\xfe\xff') else 'utf-8-sig')
            if '\0' in text:
                raise UnicodeDecodeError('utf-8', b'', 0, 1, 'binary')
            yield from enumerate(text.splitlines(), 1)
        except UnicodeDecodeError:
            yield from (('in its data', t) for t in readable(data))


found, opened = {}, {}
def add(kind, text):
    if text not in found.setdefault(kind, []):
        found[kind].append(text)

for f in files:
    data = open(f, 'rb').read()
    kind = os.path.splitext(f)[1].lower() or os.path.basename(f)
    opened[kind] = opened.get(kind, 0) + 1
    try:
        parts = [('name', f)] + list(pieces(f, data))
    except (zlib.error, struct.error, zipfile.BadZipFile, MemoryError) as e:
        add('a file that could not be opened', f'{f}: {e}')
        parts = [('name', f)] + [('in its data', t) for t in readable(data)]
    for place, text in parts:
        for what, rule, show in RULES:
            m = rule.search(text)
            if m:
                near = text[max(0, m.start() - 30):m.end() + 30].strip() if show else '(not shown)'
                add(what, f'{f}, {"line " if isinstance(place, int) else ""}{place}: {near}')
    if f.endswith('.md'):                        # a link or picture to a file that is not here
        text = data.decode('utf-8')
        for link in re.findall(r'\]\((?!https?:|#|mailto:|\{)([^)\s#]+)', text) + re.findall(r'(?:src|href)="(?!https?:|#|\{)([^"#]+)"', text):
            if not f.startswith('manual/') and not os.path.exists(os.path.join(os.path.dirname(f), link)):
                add('a link to a file that is not in the tree', f'{f}: {link}')

sources = os.environ.get('SOURCES', '')
if os.path.isdir(sources):
    size = {}
    for d, _, names in os.walk(sources):
        for n in names:
            p = os.path.join(d, n)
            try:
                size.setdefault(os.path.getsize(p), []).append(p)
            except OSError:
                pass
    for f in files:
        n = os.path.getsize(f)
        for p in size.get(n, []) if n else []:
            if open(p, 'rb').read() == open(f, 'rb').read():
                add('a file of the sources folder', f'{f} is {os.path.basename(p)}')
else:
    print(f'NOTE: the sources folder {sources} is not here, its check was left out')
if number == 'none':
    print('NOTE: the licence number of MATLAB was not looked for')

print(f'read {len(files)} files: ' + ', '.join(f'{n} {k}' for k, n in sorted(opened.items(), key=lambda x: -x[1])))
for kind, rows in found.items():
    print(f'FAULT, {kind} ({len(rows)}):')
    for r in rows[:40]:
        print('  ' + (r if number == 'none' else r.replace(number, '(licence number)'))[:200])
    if len(rows) > 40:
        print(f'  and {len(rows) - 40} more')
sys.exit(1 if found else 0)
