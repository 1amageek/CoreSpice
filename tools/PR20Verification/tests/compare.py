import hashlib,os,json
from pathlib import Path as P
b=P.cwd()
reference=P(os.environ['r'])
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
records=[]
for group in ['cut','join']:
    text=P('split-'+group+'-bypass.log').read_text()
    assert 'requires mapped dominance' in text
    assert not (b/'regress'/group/'bypass/fixture.program').exists()
for name in ('cut/direct','cut/implicit','join/direct','join/implicit','connected','phi'):
    rel=P(name)/'fixture.program'
    actual=b/rel if name in ('connected','phi') else b/'regress'/rel
    expected=reference/rel
    assert actual.read_bytes()==expected.read_bytes()
    assert (actual.parent/'qualification.json').is_file()
    if name.startswith('cut'):assert actual.stat().st_size==118319
    if name.startswith('join'):assert actual.stat().st_size==108927
    records.append((actual,rel))
for actual,rel in records:
    dest=b/'matched'/rel
    dest.parent.mkdir(parents=True,exist_ok=True)
    os.link(actual,dest)
    print(sha(dest),rel)
