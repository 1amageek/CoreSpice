"""Extend a fresh or in-memory review without altering archived attempts."""
from textwrap import indent


def replace_once(text, old, new):
    if text.count(old) != 1:
        raise ValueError(f"Missing unique review boundary {old!r}")
    return text.replace(old, new)


def interrupted_review(text):
    start = "    assert source/'qualification.json' in outputs and record['sourceSummary'] is not None"
    end = "    returned=[row['stage'] for row in record['sourceStages'] if 'projection-stage' in row]"
    complete = text[text.index(start):text.index(end)]
    text = replace_once(text, complete, "    if record['sourceSummary'] is not None:\n" +
                        indent(complete, "    "))
    marker = "    returned=[item['stage'] for item in observed['stages'] if item['sourceCheckerReturned'] is True]"
    text = replace_once(text, marker,
                        "    assert type(observed) is dict and type(observed.get('stages')) is list\n" + marker)
    start = "    assert observed['status']=='source-return-observations-only' and observed['attemptStatus']=='failed'"
    end = "    assert not any((area/'qualification.json').exists() for area in (source,worker))"
    saved = text[text.index(start):text.index(end)]
    return replace_once(text, saved, PARTIAL + indent(saved, "    "))


PARTIAL = """    if observed is None:
        assert s['reason']=='disk-floor-stop' and w is None
        assert not (z/'attempt-r1/export-output').exists()
        assert returned==list(range(len(returned))) and len(returned)<3
        rows=record['sourceStages']
        assert [row['stage'] for row in rows]==[0,1,2]
        produced=[row['stage'] for row in rows if 'producer-completed-stage' in row]
        assert produced in (returned,returned+[len(returned)])
        expected=set()
        for i,row in enumerate(rows):
            kinds=set()
            for kind,indices in (('producer-completed-stage',produced),('projection-stage',returned)):
                if i not in indices:continue
                kinds.add(kind)
                path=source/f'{kind}-{i}.json'
                expected.add(path)
                assert path in outputs
                original=read(path)
                assert original['stage']==row[kind]['stage']==i
                assert original['status']==row[kind]['status']=='passed'
                if kind=='projection-stage':
                    checked=original['checked']
                    triples=checked.pop('scheduledNonvalueDeclarations')
                    assert len(triples)<=p['retentionAdmission']['maximumScheduledDeclarationsPerStage']
                    assert checked['scheduledNonvalueDeclarationBytes']==512+256*len(triples)
                    digest=hashlib.sha256(b'[')
                    size=2
                    for index,triple in enumerate(triples):
                        assert type(triple) is list and len(triple)==3
                        assert all(type(n) is int and 0<=n<2**32 for n in triple)
                        assert not index or triples[index-1]<triple
                        data=json.dumps(triple,separators=(',',':')).encode('ascii')
                        if index:digest.update(b',')
                        digest.update(data)
                        size+=len(data)+(index>0)
                    digest.update(b']')
                    checked['scheduledNonvalueDeclarationCount']=len(triples)
                    checked['scheduledNonvalueDeclarationDigest']=dict(algorithm='sha256-canonical-JSON-uint32-triples-v1',
                        bytes=size,sha256=digest.hexdigest())
                assert original==row[kind]
            assert set(row)==kinds|{'stage'}
            if i in returned:
                assert all(row['producer-completed-stage'][key]==row['projection-stage'][key]
                           for key in ('inventoryBytes','planBytes','adapterBytes','publicRoots',
                                       'candidatePairs','candidateStagePairs','sourceDemands'))
        facts=record['sourceReceiptFacts']
        assert len(facts)==len(expected) and {P(f['path']) for f in facts}==expected
        assert {f for f in outputs if f.is_relative_to(source)}==expected
        assert set(source.glob('producer-completed-stage-*.json'))=={f for f in expected if f.name.startswith('producer-')}
        print('Interrupted source with no worker summary',returned,produced)
    else:
"""
