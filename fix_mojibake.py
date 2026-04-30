import os
import re

def fix_mojibake_in_file(path):
    with open(path, 'r', encoding='utf-8') as f:
        content = f.read()

    fixed_content = content
    
    matches = re.finditer(r"'([^'\\]*(?:\\.[^'\\]*)*)'", content)
    for match in matches:
        original = match.group(1)
        if 'Р' in original or 'С' in original or 'Т' in original:
            try:
                # Some characters might not map to cp1251 perfectly if they are not mojibake
                # but real Cyrillic. We use errors='ignore' or 'replace' ?
                # Actually, if it's perfectly mojibaked UTF-8, all characters map to exactly 1 byte in cp1251
                # EXCEPT if the original text had characters outside CP1251.
                # Let's try encode with replace. If it decodes to something nice, we use it.
                bytes_cp = original.encode('cp1251')
                fixed = bytes_cp.decode('utf-8')
                if fixed != original:
                    print(f'Fixing in {path}: {original} -> {fixed}')
                    fixed_content = fixed_content.replace("'" + original + "'", "'" + fixed + "'")
            except Exception as e:
                pass

    if fixed_content != content:
        with open(path, 'w', encoding='utf-8') as f:
            f.write(fixed_content)

for root, dirs, files in os.walk('lib'):
    for f in files:
        if f.endswith('.dart'):
            fix_mojibake_in_file(os.path.join(root, f))
