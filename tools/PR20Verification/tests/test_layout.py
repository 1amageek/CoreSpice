"""Reference checks for private storage using R41's FileIndex and Budget."""
import random
import tempfile
import unittest
from pathlib import Path
from itertools import accumulate
from setup_path import candidate, Tables
from ProgramExport.FileIndex import FileIndex
from ProgramExport import SourceMap
from Budget import Budget, Refusal

class LayoutTests(unittest.TestCase):
    def test_permutation(self):
        rng = random.Random(41)
        cases = [[], [0]*5, [0, 0, 67, 67, 0], [65]*33+[32]*34,
                 [31]*12+[32,0,32,0,32,33], [2294]*32+[0]+[2294]*3]
        for height in (1, 2, 31, 32, 33, 63, 64, 65):
            for width in (1, 31, 32, 33, 64, 65, 127):
                cases.append([width if rng.randrange(5) else 0 for _ in range(height)])
        for sizes in cases:
            offsets = list(accumulate(sizes, initial=0))
            for capacity in (len(sizes), len(sizes)//2):
                budget = Budget(100_000_000)
                tags = [0]*capacity
                Tables.plan_phi_tiles(offsets, tags, len(sizes), budget)
                seen = bytearray(offsets[-1])
                for row, width in enumerate(sizes):
                    tag = tags[row] if row < capacity else 0
                    for col in range(width):
                        slot = Tables.phi_address(offsets[row], width, tag | (row & 1), col, budget)
                        self.assertTrue(0 <= slot < len(seen) and not seen[slot])
                        seen[slot] = 1
                self.assertTrue(all(seen))

    def test_file_backed_predecessors(self):
        budget = Budget(100_000_000)
        with tempfile.TemporaryDirectory() as tmp:
            index = FileIndex(Path(tmp), budget, 2**22)
            try:
                sizes = [65,0]*35 + [1,7,33,33]
                starts = list(accumulate(sizes, initial=0))
                offsets = index.words('I', len(starts))
                for i, base in enumerate(starts):
                    offsets[i] = base
                layout = index.words('I', len(starts))
                decl = index.words('I', starts[-1], Tables.NONE)
                ordinal = index.words('I', starts[-1], Tables.NONE)
                length = index.length
                Tables.plan_phi_tiles(offsets, layout, len(sizes), budget)
                for col in range(max(sizes)):
                    for row, width in enumerate(sizes):
                        if col < width:
                            address = Tables.phi_word(offsets, layout, row, col, budget)
                            decl[address] = col
                            ordinal[address] = row
                for row, width in enumerate(sizes):
                    for col in range(width):
                        address = Tables.phi_address(starts[row], width, layout[row], col, budget)
                        self.assertEqual((decl[address], ordinal[address]), (col, row))
                self.assertEqual(index.length, length)
            finally:
                index.close()

    def test_refusals(self):
        self.assertEqual(Path(SourceMap.__file__).parent, candidate)
        for budget, code in [(Budget(1),'resource'), (Budget(1000,lambda:True),'cancelled')]:
            with self.assertRaises(Refusal) as raised:
                Tables.plan_phi_tiles([0,32,64],[0,0],2,budget)
            self.assertEqual(raised.exception.code, code)
        for ordinal, tag in ((-1,0),(64,0),(0, 1<<12),(0, 2<<6 | 2<<1)):
            with self.assertRaises(Refusal):
                Tables.phi_address(0,64,tag,ordinal,Budget(100))
        with tempfile.TemporaryDirectory() as tmp:
            index = FileIndex(Path(tmp), Budget(2_000_000), 2**18)
            try:
                view = index.words('I',4*513,Tables.NONE)
                fields = [SourceMap._InstructionField(view,k) for k in range(4)]
                for row in (0,255,256,511,512):
                    for k,field in enumerate(fields):
                        field[row]=4*row+k
                for row in range(513):
                    for k,field in enumerate(fields):
                        self.assertEqual(field[row], 4*row+k if row in (0,255,256,511,512) else Tables.NONE)
                for invalid in (-1,513,False):
                    with self.assertRaises(Refusal):
                        fields[0][invalid] = 1
            finally:
                index.close()
            with self.assertRaises(Refusal):
                _ = fields[0][0]

if __name__ == '__main__':
    unittest.main()
