#!/usr/bin/env python3
"""Tests for tools/wmo_floors.py, on synthetic v17 WMOs built in a temp dir.

No game assets are committed: every fixture is generated here.
"""
import os
import sys
import struct
import tempfile
import importlib.util

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location(
    'wmo_floors', os.path.join(HERE, '..', 'wmo_floors.py'))
wmo = importlib.util.module_from_spec(spec)
spec.loader.exec_module(wmo)


def chunk(tag, data):
    # On disk WMO chunk tags are stored reversed (MVER -> 'REVM').
    return tag[::-1].encode('latin1') + struct.pack('<I', len(data)) + data


def write_group(path, verts, flags=0x2000):
    movt = b''.join(struct.pack('<3f', x, y, z) for (x, y, z) in verts)
    header = bytearray(68)
    struct.pack_into('<I', header, 8, flags)  # flags at MOGP+8
    mogp = chunk('MOGP', bytes(header) + chunk('MOVT', movt))
    open(path, 'wb').write(chunk('MVER', struct.pack('<I', 17)) + mogp)


def write_root(path, group_fdids, group_bboxes):
    n = len(group_fdids)
    mohd = bytearray(64)
    struct.pack_into('<I', mohd, 4, n)  # nGroups
    struct.pack_into('<3f', mohd, 36, -100.0, -100.0, -100.0)
    struct.pack_into('<3f', mohd, 48, 100.0, 100.0, 100.0)
    mogi = b''
    for (zmin, zmax) in group_bboxes:
        mogi += struct.pack('<I', 0x2000) + struct.pack('<3f', 0, 0, zmin) \
            + struct.pack('<3f', 0, 0, zmax) + struct.pack('<i', -1)
    gfid = struct.pack('<%dI' % n, *group_fdids)
    buf = chunk('MVER', struct.pack('<I', 17)) + chunk('MOHD', bytes(mohd)) \
        + chunk('MOGI', mogi) + chunk('GFID', gfid)
    open(path, 'wb').write(buf)


def deck(z, n, span=0.0):
    # n coplanar verts at height z, spread over a span-wide plane in X/Y
    return [((i % 10) * 1.0, (i // 10) * 1.0, z + (i % 3) * span) for i in range(n)]


def run():
    failures = []

    def check(name, cond):
        print(('ok   ' if cond else 'FAIL ') + name)
        if not cond:
            failures.append(name)

    with tempfile.TemporaryDirectory() as d:
        # --- parser basics ---
        write_group(os.path.join(d, '2000.wmo'), deck(0.0, 200))
        zmin, zmax, zmid, nv, flags = wmo.read_group_bbox_z(os.path.join(d, '2000.wmo'))
        check('reads MOVT vert count', nv == 200)
        check('reads indoor flag 0x2000', bool(flags & 0x2000))

        # --- two-floor tower: decks at z=0 and z=10, thin walls between ---
        write_group(os.path.join(d, '2001.wmo'), deck(0.0, 300))
        write_group(os.path.join(d, '2002.wmo'), deck(10.0, 300))
        # a stair group spanning both floors (few verts), overlaps in Z
        stair = [(0.0, 0.0, z * 0.1) for z in range(0, 100)]
        write_group(os.path.join(d, '2003.wmo'), stair)
        write_root(os.path.join(d, '100.wmo'), [2001, 2002, 2003],
                   [(0, 0.5), (10, 10.5), (0, 10)])

        ver, ng, rmin, rmax, fdids, mogi = wmo.read_root(os.path.join(d, '100.wmo'))
        check('root version 17', ver == 17)
        check('root nGroups 3', ng == 3)
        check('GFID resolved', fdids == [2001, 2002, 2003])

        all_z = []
        for fd in fdids:
            all_z += wmo.read_group_verts_z(os.path.join(d, '%d.wmo' % fd))
        _, _, _, floors = wmo.histogram_floors(all_z, nbins=40, peak_frac=0.25, min_sep=4.0)
        check('hist finds 2 floors despite overlapping stair group', len(floors) == 2)
        check('floor 0 near z=0', abs(floors[0] - 0.0) < 2.0)
        check('floor 1 near z=10', abs(floors[1] - 10.0) < 2.0)

        # --- bbox clustering: cleanly stacked, no overlap ---
        groups = [
            {'index': 0, 'zmin': 0, 'zmax': 3, 'zmid': 1.5},
            {'index': 1, 'zmin': 10, 'zmax': 13, 'zmid': 11.5},
        ]
        fl = wmo.cluster_floors(groups, gap=5.0)
        check('bbox clustering splits stacked groups', len(fl) == 2)
        overlap = [
            {'index': 0, 'zmin': 0, 'zmax': 10, 'zmid': 5},
            {'index': 1, 'zmin': 0, 'zmax': 10, 'zmid': 5},
        ]
        check('bbox clustering merges overlapping groups',
              len(wmo.cluster_floors(overlap, gap=5.0)) == 1)

    if failures:
        print('\n%d FAILED' % len(failures))
        sys.exit(1)
    print('\nall passed')


if __name__ == '__main__':
    run()
