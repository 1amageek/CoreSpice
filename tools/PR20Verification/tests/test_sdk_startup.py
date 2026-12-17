"""Exercise the fixed worker ABI on a verified fixture, never an incomplete model."""
import hashlib
import json
from pathlib import Path
import struct
import sys
from tempfile import TemporaryDirectory
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import sdk_startup as sdk

CONNECTED = "900686c664722a554e7f00bec6ddb0b991a7ab0cf8d3b949496861788ebd2578"
R14 = "dbdc03827bdd1586d7a56b43febe627fbaa79646b98bdd4d92870ba5ada0c96d"
R45 = "c622fab68fd6958572d2929e47dcf745a59759b52521899cdfb1f5efbaf95c85"
COLLAPSED = [0, 1, 2, 3, 0, 2, 1, 1, 3, 3, 3]


class StartupTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.profile = sdk.fixed_abi()
        cls.prior = sdk.pinned_json(sdk.ABI.with_name("admission-r14.json"), R14, 131072)
        directory = Path(sys.argv[1]).resolve(strict=True) / "connected"
        result = json.loads((directory / "qualification.json").read_bytes())
        if (result["counts"] != result["census"]["counts"]
                or result["independent"]["status"] != "passed-independent-connected-original-occurrence-mapping"
                or result["program"]["sha256"] != CONNECTED):
            raise AssertionError("Unverified connected fixture")
        cls.path = directory / "fixture.program"
        cls.program = dict(result["program"], path=str(cls.path))
        cls.tables = result["counts"]["tables"]
        cls.census = sdk.scan(cls.program, cls.tables)
        cls.tape = cls.path.read_bytes()
        if hashlib.sha256(cls.tape).hexdigest() != CONNECTED:
            raise AssertionError("Fixture changed")

    def test_exact_allocation_ledger(self):
        plan = sdk.storage(self.profile, self.census, 4, 144)
        self.assertEqual(plan["duplicateComparisons"], 970)
        self.assertEqual(plan["arenaExtents"], {row["name"]: row["arenaExtentBytes"]
                                                for row in self.prior["allocationLedger"]})
        self.assertFalse(plan["workerAuthorized"])
        for mode in ("point", "range"):
            self.assertEqual(plan[mode]["minimumExplicitArenaBytes"],
                             self.prior[mode]["minimumExplicitArenaBytes"])
            self.assertEqual(plan[mode]["mappingBytes"], self.prior["sharedSlabs"][mode+"-0-fact"]["mappingBytes"])

    def test_worker_boundaries(self):
        native = sdk.ARCHIVE / "native-family"
        sys.path.insert(0, str(native / "worker-source/Tools/OSDIPrecisionVerification"))
        from verify_worker import Worker, setup
        from verify_range import RangeWorker
        for mapping, facts in [(COLLAPSED, ()), (list(range(11)), ((0, 1, 0),))]:
            setup_bytes = setup(11, facts, mapping)
            active = len(set(mapping))
            plan = sdk.storage(self.profile, self.census, active, len(setup_bytes))
            for mode, kind in (("point", Worker), ("range", RangeWorker)):
                for difference in (-1, 0):
                    arena = plan[mode]["minimumExplicitArenaBytes"] + difference
                    worker = kind(native / "numeric/osdi-precision-worker", self.tape,
                                  arena=arena, setup_bytes=setup_bytes, precision=192)
                    try:
                        self.assertEqual(len(worker.map), plan[mode]["mappingBytes"])
                        self.assertEqual(worker.start(), None if difference else 0)
                    finally:
                        code = worker.close()
                    print(mode, active, len(setup_bytes), arena, code, flush=True)
                    self.assertEqual(code, 80 if difference else 0)

    def test_failed_export(self):
        previous = sdk.ARCHIVE / "program-export/original-export-r45/outcome-metadata-r1.json"
        with self.assertRaisesRegex(sdk.Refusal, "No completed original export"):
            sdk.inspect(previous, R45, 4, 144)
        with self.assertRaisesRegex(sdk.Refusal, "Receipt identity"):
            sdk.inspect(previous, "0"*64, 4, 144)

    def test_boundaries(self):
        self.assertEqual(sdk.identity_size(2**29-16), (2**30+1, 2**31))
        for registers in (-1, 2**29-15, 2**31):
            with self.assertRaises(sdk.Refusal):
                sdk.identity_size(registers)
        for active, setup in [(-1, 144), (12, 144), (True, 144), (4, 139), (4, 2**63)]:
            with self.assertRaises(sdk.Refusal):
                sdk.storage(self.profile, self.census, active, setup)
        with self.assertRaises(InterruptedError):
            sdk.scan(self.program, self.tables, lambda: True)
        for key in ("bytes", "maximumPhiEdgesPerBlock", "phiEdges", "sumSquaredPhiEdges", "cumulativeRows"):
            with self.assertRaises(sdk.Refusal):
                sdk.scan(self.program, self.tables | {key: self.tables[key]+1})

    def test_receipt_binding_in_temporary_directory(self):
        # A synthetic envelope exercises the consumer. No original execution is claimed.
        with TemporaryDirectory() as tmp:
            root = Path(tmp).resolve()
            attempt = root / "attempt-r1"
            output = attempt / "export-output"
            output.mkdir(parents=True)
            tape = output / "program.program"
            tape.write_bytes(self.tape)
            profile = attempt / "invocation-profile.json"
            streams = [dict(sha256=hashlib.sha256(bytes([i])).hexdigest(), bytes=1) for i in range(3)]
            profile.write_text(json.dumps(dict(exportOutput=str(output), export=dict(streams=streams))))
            receipt = root / "test-only.json"
            stages = [dict(stage=i, sparse=dict(stream, status="passed-conditional-source-AD-stream"))
                      for i, stream in enumerate(streams)]
            summary = dict(independentStatus="passed-independent-connected-original-occurrence-mapping",
                           sparseStages=stages, program=dict(self.program, path=str(tape)), tables=self.tables)
            case = dict(status="passed-original-source-and-independent-export", supervisorStatus="passed",
                        runtime=dict(cleanupConfirmed=True, finalOwnedLivePIDs=[]), workerFailure=None,
                        originalSourceCheckerPassed=True, freshSparseChecksPassed=True, independentMappingPassed=True,
                        invocationProfile=dict(path=str(profile), sha256=hashlib.sha256(profile.read_bytes()).hexdigest()),
                        accounting=dict(noRefund=True, completedSupervisorCursor=17), postWork=3, continuationCursor=20,
                        sourceSummary=dict(status="passed", sourceProjectionQualified=True), exportSummary=summary)

            def check(record):
                receipt.write_text(json.dumps(record))
                return sdk.inspect(receipt, hashlib.sha256(receipt.read_bytes()).hexdigest(), 4, 144)

            self.assertEqual(check(case)["range"]["minimumExplicitArenaBytes"], 787864)
            for key in ("independentMappingPassed", "freshSparseChecksPassed", "originalSourceCheckerPassed"):
                with self.assertRaises(sdk.Refusal):
                    check(case | {key: False})
            with self.assertRaises(sdk.Refusal):
                check(case | {"continuationCursor": 19})
            with self.assertRaises(sdk.Refusal):
                check(case | {"exportSummary": dict(summary, sparseStages=stages[::-1])})
            profile.write_text("{}")
            with self.assertRaisesRegex(sdk.Refusal, "Receipt identity"):
                check(case)

    def test_corruption(self):
        with TemporaryDirectory() as tmp:
            path = Path(tmp).resolve() / "changed"
            program = dict(self.program, path=str(path))
            path.write_bytes(self.tape[:-1])
            with self.assertRaisesRegex(sdk.Refusal, "Program size"):
                sdk.scan(program, self.tables)
            path.write_bytes(self.tape[:-1] + bytes([self.tape[-1]^1]))
            with self.assertRaisesRegex(sdk.Refusal, "Program identity"):
                sdk.scan(program, self.tables)
            for offset, reason in [(0, "header"), (72, "geometry"), (248, "Register kind")]:
                changed = bytearray(self.tape)
                struct.pack_into("<I", changed, offset, 0)
                path.write_bytes(changed)
                with self.assertRaisesRegex(sdk.Refusal, reason):
                    sdk.scan(dict(program, sha256=hashlib.sha256(changed).hexdigest()), self.tables)


if __name__ == "__main__":
    unittest.main(argv=[sys.argv[0], "-v"])
