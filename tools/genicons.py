import sys, re
src, dst, tag = sys.argv[1], sys.argv[2], sys.argv[3]
pat = re.compile(r'^(\d+);interface/icons/([^/]+)\.blp$', re.I)
names = {}
with open(src, encoding='utf-8', errors='replace') as f:
    for line in f:
        m = pat.match(line.strip())
        if m:
            n = m.group(2).lower()
            if re.fullmatch(r'[a-z0-9_\-\. ]+', n):
                names[int(m.group(1))] = n
with open(dst, 'w', encoding='utf-8', newline='\n') as o:
    o.write('-- Generated from the wowdev community listfile (github.com/wowdev/wow-listfile), release %s.\n' % tag)
    o.write('-- Icon file ID -> file name, used for searching. Regenerate with tools/genicons.py.\n')
    o.write('local _, ns = ...\nns.IconNames = {\n')
    for k in sorted(names):
        o.write('[%d]="%s",\n' % (k, names[k]))
    o.write('}\n')
print(len(names))
