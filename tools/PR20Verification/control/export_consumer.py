"""Consume live original checker owners through the qualified public exporter."""
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[6]
sys.path.insert(0, str(ROOT/'tools/OfficialBSIM4Provider/SourcePrecision'))
from Budget import Refusal
from SourceAD.Contract import ProjectionLimits, StreamLimits
from SourceAD.ProjectionBinding import capture_checked
from SourceAD.StageProjection import project
from SourceAD.StageProjectionChecker import check_projection
from SourceAD.SparseStageChecker import check_sparse
from ProgramExport import ActualBoundary
from ProgramExport.FreshSourceRetention import FreshSourceRetention
from ProgramExport.SparseClaimView import SparseClaimView
from ProgramExport.Tables import ExportLimits

CONSUMER_BYTES = 65536
MAX_MANAGED = 2**63-1
NONE = 2**32-1
OWNER_KEYS = ('original','stage','adapter','plan','inventory','checked','proof')


def _need(condition, detail, code='original-export-capacity'):
    if not condition:
        raise Refusal(code, detail)


def consume(retention, budget, *, occupied_bytes, profile, output, exporter=None):
    """Caller owns the live source baseline and observation-phase Budget scope.

    exporter is an explicit finite-fixture injection only. The actual launcher
    omits it and always invokes ActualBoundary.export_actual with fixed R22 joins.
    """
    views = claims = owned = stages = checks = None
    row = stage = args = view = claim = checked = binding = result = None
    primary = None
    try:
        _need(type(retention) is FreshSourceRetention and not retention.closed
            and retention.count == 3 and retention.budget is budget,
            'Three live source stages use their original cumulative Budget', 'original-export-source')
        keys=('managedBytes','outputBytes','maximumRows','projection','streams','encodedRowBytes',
            'sparseRowBytes','rowLimits','maximumOccurrences','maximumOccurrenceDepth',
            'maximumTargetBlocks','maximumControlPairs','maximumStorageBytes','occupiedStorageBytes','descriptorContract')
        _need(type(profile) is dict and all(key in profile for key in keys), 'Explicit export operating profile')
        managed = profile['managedBytes']
        _need(type(managed) is int and type(occupied_bytes) is int
            and 0 <= occupied_bytes <= managed <= MAX_MANAGED
            and CONSUMER_BYTES <= managed-occupied_bytes,
            'Consumer header coexists with the full retained source offer')
        start = budget.used
        budget.charge(CONSUMER_BYTES)
        views, claims, owned, stages, checks = [], [], [], [], []
        projection = profile['projection']
        streams = profile['streams']
        _need(type(projection) is dict and all(key in projection for key in ('nodes','edges','roots'))
            and type(projection['roots']) in (list,tuple)
            and len(projection['roots']) == 3 and type(streams) in (list,tuple) and len(streams) == 3,
            'Three explicit projection/root and sparse stream profiles')
        _need(all(type(projection[key]) is int and 0 < projection[key] <= MAX_MANAGED
            for key in ('nodes','edges'))
            and all(type(value) is int and 0 < value < NONE for value in projection['roots']),
            'Explicit source namespace and per-stage root capacities')
        for key, minimum, maximum in (
            ('outputBytes',248,2**31), ('maximumRows',1,NONE),
            ('encodedRowBytes',1,2**31), ('sparseRowBytes',1,2**31),
            ('maximumOccurrences',0,NONE-1), ('maximumOccurrenceDepth',1,NONE-1),
            ('maximumTargetBlocks',1,NONE-1), ('maximumControlPairs',0,NONE-1),
            ('maximumStorageBytes',1,MAX_MANAGED), ('occupiedStorageBytes',0,MAX_MANAGED)):
            value = profile[key]
            _need(type(value) is int and minimum <= value <= maximum, 'Explicit bounded '+key)
        _need(exporter is None or callable(exporter), 'Explicit fixture exporter callable', 'original-export-input')
        minimum_source = retention.occupied_bytes+retention.header_bytes
        for number in range(3):
            row = retention.row(number)
            minimum_source += retention.envelope(number)
            binding = capture_checked(*row, budget)
            stages.append(dict(zip(OWNER_KEYS, row), binding=binding))
        _need(minimum_source <= occupied_bytes, 'Full retained source envelopes remain admitted')
        claim_disk = 8*sum(len(stage['adapter'].nodes) for stage in stages)
        storage_baseline = profile['occupiedStorageBytes']+claim_disk
        _need(storage_baseline <= profile['maximumStorageBytes'], 'All private claim indexes coexist in storage')
        output = Path(output)
        try:
            output.mkdir(exist_ok=False)
        except FileExistsError as error:
            raise Refusal('original-export-publication', 'Consumer output directory already exists') from error
        source_offer = occupied_bytes+CONSUMER_BYTES
        def held():
            return source_offer+sum(item.managed_bytes for item in views)+sum(item.bytes for item in claims)
        for number, stage in enumerate(stages):
            args = tuple(stage[key] for key in OWNER_KEYS)
            limits = ProjectionLimits(projection['nodes'],projection['edges'],projection['roots'][number],managed,held())
            view = project(*args,budget,limits,binding=stage['binding'])
            views.append(view);owned.append(view.close)
            check_projection(*args,view,budget,limits,binding=stage['binding'])
            stream = streams[number]
            _need(type(stream) is dict and type(stream.get('bytes')) is int and 0 < stream['bytes'] <= 2**31
                and isinstance(stream.get('path'),(str,Path)) and type(stream.get('sha256')) is str
                and len(stream['sha256']) == 64 and all(c in '0123456789abcdef' for c in stream['sha256']),
                'Exact caller-selected sparse stream identity', 'original-export-stream')
            checked = check_sparse(view,Path(stream['path']),budget,StreamLimits(stream['bytes'],profile['sparseRowBytes']))
            _need(checked['sha256'] == stream['sha256'] and checked['bytes'] == stream['bytes'],
                'Fresh sparse checker matches the selected stream', 'original-export-stream')
            directory = output/('claim-'+str(number));directory.mkdir()
            claim = SparseClaimView(view,Path(stream['path']),checked,budget,directory=directory,
                maximum_bytes=max(stream['bytes'],profile['encodedRowBytes']),row_bytes=profile['encodedRowBytes'],managed_bytes=managed,
                occupied_bytes=held(),row_limits=profile['rowLimits'])
            claims.append(claim);owned.append(claim.close)
            checks.append(dict(stage=number,projectionBytes=view.managed_bytes,claimBytes=claim.bytes,
                callerBytes=claim.caller_bytes,sparse=checked))
        stages = tuple(stages)
        limits = ExportLimits(profile['outputBytes'],profile['maximumRows'],managed,held())
        action = ActualBoundary.export_actual if exporter is None else exporter
        result = action(stages,budget,output/'program.program',limits,claims=tuple(claims),
            descriptor_contract=profile['descriptorContract'],maximum_occurrences=profile['maximumOccurrences'],
            maximum_occurrence_depth=profile['maximumOccurrenceDepth'],maximum_target_blocks=profile['maximumTargetBlocks'],
            maximum_control_pairs=profile['maximumControlPairs'],maximum_storage_bytes=profile['maximumStorageBytes'],
            occupied_storage_bytes=storage_baseline)
        result['consumer'] = dict(work=budget.used-start,headerBytes=CONSUMER_BYTES,
            sourceManagedBytes=retention.managed_bytes,exportManagedBytes=managed,
            retainedSourceOfferBytes=occupied_bytes,checkedStages=checks,
            claimIndexBytes=claim_disk,fixtureExporter=exporter is not None)
        return result
    except BaseException as error:
        primary = error
        raise
    finally:
        errors = []
        for close in reversed(owned or ()):
            try:
                close()
            except BaseException as error:
                errors.append(error)
        retention = row = stage = args = view = claim = checked = binding = stages = views = claims = owned = None
        if errors:
            cleanup = errors[0] if len(errors) == 1 else BaseExceptionGroup('Original export consumer cleanup',errors)
            if primary is not None:
                raise primary from cleanup
            raise cleanup
        # No cleanup chaining needs the saved exception after this boundary.
        # Clear it so its traceback cannot retain the caller's live source frame.
        primary = None
