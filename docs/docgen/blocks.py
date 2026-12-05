"""Split a Dart file into top-level blocks so the documentation can show
each declaration with its own explanation."""
import re
from dataclasses import dataclass, field

# A top-level declaration starts at column 0 with one of these shapes.
DECL_START = re.compile(
    r'^(?:'
    r'(?:abstract |sealed |final |base )?class \w+'
    r'|enum \w+'
    r'|mixin \w+'
    r'|(?:Future|Stream|void|int|double|String|bool|Widget|IconData|List|Map|Set|Habit|UserProfile|Quote|PreferredSizeWidget|QuoteStatus|Database|HabitSort)[\w<>,\s\?]*\s+\w+\s*[=(]'
    r'|const \w+'
    r'|final \w+'
    r'|extension \w+'
    r'|typedef \w+'
    r')'
)


@dataclass
class Block:
    name: str
    code: str
    doc: str = ''
    start: int = 0


@dataclass
class DartFile:
    path: str
    imports: list = field(default_factory=list)
    header: str = ''
    blocks: list = field(default_factory=list)


def _name_of(line: str) -> str:
    m = re.search(r'\b(class|enum|mixin|extension|typedef)\s+(\w+)', line)
    if m:
        return m.group(2)
    m = re.search(r'\b(\w+)\s*(?:=|<|\()', line)
    return m.group(1) if m else line.strip()[:40]


def parse(path: str, source: str) -> DartFile:
    lines = source.split('\n')
    imports, body_start = [], 0
    for i, line in enumerate(lines):
        if line.startswith('import '):
            imports.append(line)
            body_start = i + 1
        elif line.startswith('///') or line.startswith('//') or not line.strip():
            body_start = i + 1
        else:
            break

    blocks, current, doc, depth = [], [], [], 0
    for line in lines[body_start:]:
        stripped = line.strip()
        is_top = depth == 0 and DECL_START.match(line) is not None
        if is_top and current:
            code = '\n'.join(current).rstrip()
            blocks.append(Block(_name_of(current[0]), code, '\n'.join(doc).strip()))
            current, doc = [], []
        if depth == 0 and line.startswith('///'):
            doc.append(line[3:].strip())
            continue
        if depth == 0 and line.startswith('//') and not current:
            doc.append(line[2:].strip())
            continue
        if is_top or current:
            current.append(line)
        # keep a rough brace count so we only split at top level
        depth += line.count('{') - line.count('}')
        if depth < 0:
            depth = 0
    if current:
        blocks.append(Block(_name_of(current[0]), '\n'.join(current).rstrip(),
                            '\n'.join(doc).strip()))
    header = '\n'.join(lines[body_start:body_start + 2]).strip()
    return DartFile(path, imports, header, blocks)


METHOD_START = re.compile(
    r'^\s{2,6}(?:@override\s*)?(?:static\s+)?(?:Future|Stream|void|int|double|String|bool|Widget|IconData|List|Map|Set|Habit|UserProfile|Quote|Database|PhotoResult|PreferredSizeWidget)[\w<>,\s\?]*\s+(\w+)\s*\('
)


def split_members(block: Block) -> list:
    """Turn a class block into: the class header (fields) + one block per method."""
    lines = block.code.split('\n')
    out, current, depth, name, doc = [], [], 0, None, []
    for line in lines:
        if depth == 1:
            m = METHOD_START.match(line)
            if m and current:
                out.append(Block(f'{block.name}.{name or "header"}',
                                 '\n'.join(current).rstrip(), '\n'.join(doc).strip()))
                current, doc, name = [], [], None
            if m and m.group(1) not in ('Future', 'Function', 'void'):
                name = m.group(1)
        if depth == 1 and line.strip().startswith('///') and not current:
            doc.append(line.strip()[3:].strip())
            continue
        current.append(line)
        depth += line.count('{') - line.count('}')
        if depth < 0:
            depth = 0
    if current:
        out.append(Block(f'{block.name}.{name}' if name else block.name,
                         '\n'.join(current).rstrip(), '\n'.join(doc).strip()))
    # Leftovers from a wrapped signature get a readable label.
    for b in out:
        if b.name.endswith(('.Future', '.Function', '.void')):
            b.name = b.name.rsplit('.', 1)[0] + '.callback'
    return out


if __name__ == '__main__':
    import pathlib, sys
    root = pathlib.Path('.')
    total = 0
    for p in sorted((root / 'lib').rglob('*.dart')):
        f = parse(str(p.relative_to(root)), p.read_text())
        expanded = []
        for b in f.blocks:
            expanded.extend(split_members(b) if 'class ' in b.code.split('\n')[0]
                            or 'class ' in b.code[:200] else [b])
        print(f'{f.path}: {len(expanded)} blocks')
        for b in expanded:
            print('   -', b.name)
        total += len(expanded)
    print('TOTAL', total)
