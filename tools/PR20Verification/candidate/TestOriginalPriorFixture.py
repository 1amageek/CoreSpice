"""Fresh source fixture for connected prior, status and root consumption."""
from unittest.mock import patch


def _add_diagnostic_join(original, schedule):
    """Drive a single result demand on one arm of the EVALUATE stage."""
    from SourceOwners import Address
    nodes, blocks = original['nodes'], original['blocks']
    assert len(nodes) == 36 and len(blocks) == 4
    assert blocks[1]['code'] == [13, 14, 16, 17, 18, 19, 20]
    assert nodes[18]['op'] == 'diagnostic' and nodes[18]['args'][:2] == [3, 4]
    assert [nodes[k]['args'] for k in (19, 20)] == [[18, 'count'], [18, 'fatal']]
    nodes[4]['type'] = nodes[19]['type'] = 'unsigned int'
    nodes[18]['type'] = 'source_effect'
    if schedule.startswith('cut-'):
        # The first source arm is absent in MODEL but present in later stages.
        assert blocks[1]['end'] == ['branch', 6, 3, 2]
        blocks[1]['end'] = ['branch', 0, 3, 2]
        blocks[1]['code'][-3:] = [18, 36] if schedule == 'cut-direct' else [36]
        nodes[19]['site'] = nodes[20]['site'] = nodes[18]['site']
        count = [(0, 19), (1, 4)] if schedule == 'cut-bypass' else [(1, 19), (0, 4)]
        nodes.extend((
            dict(op='effect_field', type='int', args=[18, 'result'], site=nodes[18]['site']),
            dict(op='cell_phi', type='unsigned int', args=count, site=[3, 'entry']),
            dict(op='cell_phi', type='int', args=[(1, 20), (0, 3)], site=[3, 'entry']),
            dict(op='cast', type='double', args=['IntegralToFloating', 37], site=[3, 0]),
            dict(op='cast', type='double', args=['IntegralToFloating', 38], site=[3, 1]),
        ))
        blocks[3]['code'] = [39, 40]
        for index in range(2):
            original['roots'][3, Address(1, ('f', index))] = 39 + index
        return
    nodes[16]['site'] = [5, 0]
    for field in (18, 19, 20):
        nodes[field]['site'] = [5, 1]
    assert blocks[1]['end'] == ['branch', 6, 3, 2]
    blocks[1] = dict(code=[13, 14], end=['branch', 6, 3, 4])
    blocks.append(dict(code=[], end=['branch', 0, 5, 2]))
    code = [16, 17, 18, 36] if schedule == 'direct' else [16, 17, 36]
    blocks.append(dict(code=code, end=['jump', 2]))
    count = [(4, 19), (5, 4)] if schedule == 'bypass' else [(5, 19), (4, 4)]
    nodes.extend((
        dict(op='effect_field', type='int', args=[18, 'result'], site=[5, 1]),
        dict(op='cell_phi', type='unsigned int', args=count, site=[2, 'entry']),
        dict(op='cell_phi', type='int', args=[(5, 20), (4, 3)], site=[2, 'entry']),
        dict(op='cast', type='double', args=['IntegralToFloating', 37], site=[2, 0]),
        dict(op='cast', type='double', args=['IntegralToFloating', 38], site=[2, 1]),
    ))
    blocks[2]['code'].extend([39, 40])
    for index in range(2):
        original['roots'][2, Address(1, ('f', index))] = 39 + index


def build(output, budget, consume, *, diagnostic_schedule=None):
    """Supply three live checker-return stages; fixture runs must be serial."""
    import SourceStageRematerialization as producer
    from SourceOwners import Address
    from TestSourceStageRematerialization import canonical_authority_fixture
    from ProgramExport.TestProgramExport import checked_root_fixture

    original_specifications = producer.complete_stage_specifications
    original_scalarizer = producer.scalarize_complete_stage
    assert diagnostic_schedule in (None, 'direct', 'implicit', 'bypass', 'cut-direct', 'cut-implicit', 'cut-bypass')
    coordinate_entries = []

    def source_real_prior(original, specifications, authority, work, limits):
        nodes = original['nodes']
        assert len(nodes) == 21
        assert nodes[0]['op'] == nodes[1]['op'] == 'entry_cell'
        assert nodes[0]['type'] == '_Bool' and nodes[1]['type'] == 'double'
        assert nodes[6] == dict(op='binary', type='_Bool', args=['<', 1, 5], site=[0, 0])
        assert nodes[7] == dict(op='cast', type='unsigned int', args=['IntegralCast', 6], site=[0, 1])
        assert nodes[12] == dict(op='store_if', type='double', args=[0, 1, 1, 10], site=[0, 0])
        assert nodes[15] == dict(op='binary', type='double', args=['+', 12, 13], site=[2, 0])
        work.charge(4096)
        two, zero, selected, finite = range(len(nodes), len(nodes) + 4)
        nodes.extend((
            dict(op='constant', type='unsigned int', args=['2'], site=None),
            dict(op='constant', type='unsigned int', args=['0'], site=None),
            dict(nodes[12], args=list(nodes[12]['args']), site=None),
            dict(op='builtin', type='int', args=['isfinite', [12], ['double']], site=None),
        ))
        nodes[7] = dict(op='store_if', type='unsigned int', args=[6, 1, two, zero], site=[0, 1])
        nodes[12] = dict(op='builtin', type='double', args=['log', [selected], ['double']], site=[0, 0])
        nodes[15] = dict(op='cast', type='double', args=['IntegralToFloating', finite], site=[2, 0])
        qualified, unused_parameters, unused_fact = canonical_authority_fixture(work, True)
        authority.update(qualified)
        owners = authority['sourceOwners']
        coordinates = owners.object('abi.coordinates', 'double[11]')
        authority['roots']['coordinates'] = coordinates
        work.charge(8192)
        for column in range(11):
            cell = Address(coordinates.owner, (column,))
            assert owners.node(cell) == 'double' and cell not in original['cells']
            source = len(nodes)
            nodes.append(dict(op='entry_cell', type='double', args=[cell], site=None))
            original['cells'][cell] = ('double', None)
            coordinate_entries.append(dict(
                node=source, cell=cell, type='double', live=False,
                binding=dict(kind='sdk', input=10, index=column, aux=4294967295, type=1),
            ))
        if diagnostic_schedule is not None:
            _add_diagnostic_join(original, diagnostic_schedule)
        return original_specifications(original, specifications, authority, work, limits)

    def declared_coordinate_inputs(original, stage, authority, proof, work, limits, *args, **kwargs):
        assert len(coordinate_entries) == 11 and len(original['nodes']) == (36 if diagnostic_schedule is None else 41)
        if diagnostic_schedule and diagnostic_schedule.startswith('cut-'):
            branch = stage['graph']['blocks'][1]['end']
            assert branch[0] == 'branch' and branch[1] in (6, 0) and branch[2] == 3
            branch[1] = 0
            for successor in proof['successors']:
                if successor['stage'] == 1:
                    assert successor['boundaryBlock'] == 1
                    assert successor['guard']['failureCondition'] in (6, 0)
                    successor['guard']['failureCondition'] = 0
        elif diagnostic_schedule is not None:
            for successor in proof['successors']:
                if successor['stage'] == 1:
                    assert successor['boundaryBlock'] == 1
                    assert successor['guard']['successTarget'] in (2, 4)
                    successor['guard']['successTarget'] = 4
        entries = proof['inputs']['entries']
        if len(entries) == 3:
            entries.extend(coordinate_entries)
        assert len(entries) == 14 and all(entries[3 + col] is row for col, row in enumerate(coordinate_entries))
        if 'cstringDomain' not in proof:
            proof['cstringDomain'] = dict(
                semanticProfile='official-bsim450-native-controlled-cstring-zero-class-v1',
                setupDigest=None, bindings=[],
            )
        return original_scalarizer(original, stage, authority, proof, work, limits, *args, **kwargs)

    scoped = patch.object(producer, 'complete_stage_specifications', source_real_prior)
    scoped.start()
    try:
        with patch.object(producer, 'scalarize_complete_stage', declared_coordinate_inputs):
            return checked_root_fixture(output, budget, consume)
    finally:
        scoped.stop()
