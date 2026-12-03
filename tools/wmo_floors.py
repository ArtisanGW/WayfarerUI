#!/usr/bin/env python3
"""Z-slice a WMO into floor levels, offline.

Reads a root .wmo (version 17, classic split-file), resolves its group files by
fileDataID from the root's GFID chunk against a directory of <fileDataID>.wmo,
reads every group's vertex Z from MOVT, and reports the floor levels.

Two methods:
  --hist (default-quality): pool every vertex Z and find density PEAKS. Each
    walkable floor deck is a slab of near-coplanar vertices, so it shows as a
    local maximum in the Z histogram. Robust for stacked dungeons, where rooms
    overlap in Z and per-group bounding boxes do not separate the floors.
  (no --hist): per-group bounding-box clustering by a Z gap. Cheap, and only
    correct for buildings whose groups really are stacked without overlap.

Coordinate note: WMO stores (X, Y, Z) with Z up. Floors separate along Z.

Forever (client build 1.60.x) ships no DBC that encodes floors, so this
geometry slice is the only offline source. See the repo notes / memory
forever-no-floor-dbc. The result is a heuristic: --min-sep is the per-WMO
floor height and must be tuned; ramps and multi-level rooms blur the peaks.
Validate counts against the pre-rendered per-floor map tiles.
"""
import os
import struct
import argparse
import json


def iter_chunks(buf):
    i = 0
    while i + 8 <= len(buf):
        tag = buf[i:i + 4][::-1].decode('latin1')
        size = struct.unpack_from('<I', buf, i + 4)[0]
        yield tag, i + 8, size
        i += 8 + size


def find_chunk(buf, want):
    for tag, off, size in iter_chunks(buf):
        if tag == want:
            return off, size
    return None, None


def read_root(path):
    buf = open(path, 'rb').read()
    ver_off, _ = find_chunk(buf, 'MVER')
    version = struct.unpack_from('<I', buf, ver_off)[0]
    mohd_off, _ = find_chunk(buf, 'MOHD')
    n_groups = struct.unpack_from('<I', buf, mohd_off + 4)[0]
    root_bbmin = struct.unpack_from('<3f', buf, mohd_off + 36)
    root_bbmax = struct.unpack_from('<3f', buf, mohd_off + 48)
    gfid_off, gfid_size = find_chunk(buf, 'GFID')
    group_fdids = None
    if gfid_off is not None and gfid_size >= 4 * n_groups:
        group_fdids = list(struct.unpack_from('<%dI' % n_groups, buf, gfid_off))
    mogi_off, _ = find_chunk(buf, 'MOGI')
    mogi = []
    for g in range(n_groups):
        base = mogi_off + g * 32
        flags = struct.unpack_from('<I', buf, base)[0]
        bbmin = struct.unpack_from('<3f', buf, base + 4)
        bbmax = struct.unpack_from('<3f', buf, base + 16)
        mogi.append({'flags': flags, 'bbmin': bbmin, 'bbmax': bbmax})
    return version, n_groups, root_bbmin, root_bbmax, group_fdids, mogi


def read_group_verts_z(path):
    """Every vertex Z in the group's MOVT chunk."""
    buf = open(path, 'rb').read()
    mogp_off, _ = find_chunk(buf, 'MOGP')
    # MOGP is a 68-byte header followed by sub-chunks.
    sub = buf[mogp_off + 68:]
    for tag, off, size in iter_chunks(sub):
        if tag == 'MOVT':
            n = size // 12
            return [struct.unpack_from('<f', sub, off + v * 12 + 8)[0] for v in range(n)]
    return []


def read_group_bbox_z(path):
    """(zmin, zmax, zmid, n_verts, flags) for one group: from MOVT, else the
    MOGP header bounding box."""
    buf = open(path, 'rb').read()
    mogp_off, _ = find_chunk(buf, 'MOGP')
    flags = struct.unpack_from('<I', buf, mogp_off + 8)[0]
    hdr_bbmin = struct.unpack_from('<3f', buf, mogp_off + 12)
    hdr_bbmax = struct.unpack_from('<3f', buf, mogp_off + 24)
    zs = read_group_verts_z(path)
    if zs:
        zmin, zmax = min(zs), max(zs)
        return zmin, zmax, (zmin + zmax) / 2, len(zs), flags
    return hdr_bbmin[2], hdr_bbmax[2], (hdr_bbmin[2] + hdr_bbmax[2]) / 2, 0, flags


def histogram_floors(all_z, nbins, peak_frac, min_sep):
    """Bin pooled vertex Z and return floor levels as density peaks.

    A floor deck is many near-coplanar vertices, so it is a local maximum of
    the Z histogram. Returns (zmin, width, counts, floor_z_levels). A candidate
    bin must be a local maximum with count >= peak_frac*max; of two peaks closer
    than min_sep yards the taller wins."""
    zmin, zmax = min(all_z), max(all_z)
    span = (zmax - zmin) or 1.0
    width = span / nbins
    counts = [0] * nbins
    for z in all_z:
        b = int((z - zmin) / width)
        if b == nbins:
            b -= 1
        counts[b] += 1
    thresh = peak_frac * max(counts)
    cands = []
    for b in range(nbins):
        if counts[b] < thresh:
            continue
        left = counts[b - 1] if b > 0 else -1
        right = counts[b + 1] if b < nbins - 1 else -1
        if counts[b] >= left and counts[b] >= right:
            cands.append(b)
    cands.sort(key=lambda b: -counts[b])
    kept = []
    for b in cands:
        z = zmin + (b + 0.5) * width
        if all(abs(z - k) >= min_sep for k in kept):
            kept.append(z)
    kept.sort()
    return zmin, width, counts, kept


def cluster_floors(groups, gap):
    """Per-group bounding-box clustering: sort by mid-Z, start a new floor when
    a group's zmin clears the running floor's zmax by more than `gap`."""
    floors = []
    cur = None
    for g in sorted(groups, key=lambda g: g['zmid']):
        if cur is None or g['zmin'] > cur['zmax'] + gap:
            cur = {'zmin': g['zmin'], 'zmax': g['zmax'], 'groups': [g]}
            floors.append(cur)
        else:
            cur['zmax'] = max(cur['zmax'], g['zmax'])
            cur['groups'].append(g)
    return floors


def group_path(directory, fdid):
    path = os.path.join(directory, '%d.wmo' % fdid)
    return path if os.path.isfile(path) else None


def main():
    ap = argparse.ArgumentParser(description=__doc__,
                                 formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('root', help='root .wmo path, or a fileDataID resolved against --dir')
    ap.add_argument('--dir', default='.', help='directory of <fileDataID>.wmo group files')
    ap.add_argument('--hist', action='store_true',
                    help='pool all vertices and find floor levels as Z density peaks')
    ap.add_argument('--bins', type=int, default=40, help='histogram bins (--hist)')
    ap.add_argument('--peak-frac', type=float, default=0.25,
                    help='a Z bin is a floor deck if its count >= this fraction of the max bin')
    ap.add_argument('--min-sep', type=float, default=4.0,
                    help='minimum Z distance in yards between two floors (per-WMO floor height)')
    ap.add_argument('--gap', type=float, default=5.0,
                    help='Z gap in yards that starts a new floor (bbox clustering, no --hist)')
    ap.add_argument('--json', action='store_true')
    args = ap.parse_args()

    root_path = args.root
    if not os.path.isfile(root_path):
        root_path = os.path.join(args.dir, args.root + '.wmo')

    version, n_groups, rmin, rmax, fdids, mogi = read_root(root_path)

    if args.hist:
        all_z = []
        missing = 0
        for g in range(n_groups):
            path = group_path(args.dir, fdids[g]) if fdids else None
            if path:
                all_z += read_group_verts_z(path)
            else:
                missing += 1
        if not all_z:
            print('no group geometry present (group files missing from --dir)')
            return
        zmin, width, counts, floors = histogram_floors(
            all_z, args.bins, args.peak_frac, args.min_sep)
        result = {
            'root': os.path.basename(root_path), 'version': version,
            'nGroups': n_groups, 'groupsMissing': missing, 'verts': len(all_z),
            'method': 'hist', 'floors': [round(z, 2) for z in floors],
        }
        if args.json:
            print(json.dumps(result, indent=2))
            return
        print(f"root={result['root']} v{version} groups={n_groups} "
              f"missing={missing} verts={len(all_z)} "
              f"Z=[{zmin:.1f}..{zmin + width * args.bins:.1f}]")
        peak = max(counts) or 1
        floor_bins = {int((z - zmin) / width) for z in floors}
        for b, c in enumerate(counts):
            mark = ' <= floor' if b in floor_bins else ''
            print(f"  {zmin + b * width:8.1f} {c:7d} {'#' * int(40 * c / peak)}{mark}")
        print(f"{len(floors)} floor(s) at Z: " + ', '.join(f"{z:.1f}" for z in floors))
        return

    groups = []
    for g in range(n_groups):
        path = group_path(args.dir, fdids[g]) if fdids else None
        if path:
            zmin, zmax, zmid, nv, flags = read_group_bbox_z(path)
            source = 'MOVT'
        else:
            bb0, bb1 = mogi[g]['bbmin'], mogi[g]['bbmax']
            zmin, zmax, zmid, nv, flags = bb0[2], bb1[2], (bb0[2] + bb1[2]) / 2, 0, mogi[g]['flags']
            source = 'MOGI'
        groups.append({'index': g, 'zmin': zmin, 'zmax': zmax, 'zmid': zmid,
                       'verts': nv, 'flags': flags, 'indoor': bool(flags & 0x2000),
                       'source': source})

    floors = cluster_floors(groups, args.gap)
    result = {
        'root': os.path.basename(root_path), 'version': version, 'nGroups': n_groups,
        'method': 'bbox', 'rootZ': [round(rmin[2], 2), round(rmax[2], 2)],
        'floors': [{'floor': i, 'zmin': round(f['zmin'], 2), 'zmax': round(f['zmax'], 2),
                    'groups': [g['index'] for g in f['groups']]}
                   for i, f in enumerate(floors)],
    }
    if args.json:
        print(json.dumps(result, indent=2))
        return
    print(f"root={result['root']} v{version} groups={n_groups} "
          f"rootZ=[{rmin[2]:.1f},{rmax[2]:.1f}] gap={args.gap}")
    print(f"{len(floors)} floor(s):")
    for fl in result['floors']:
        gs = fl['groups']
        shown = gs if len(gs) <= 12 else str(gs[:12]) + '...'
        print(f"  floor {fl['floor']}: Z [{fl['zmin']:.1f} .. {fl['zmax']:.1f}]  "
              f"{len(gs)} groups {shown}")


if __name__ == '__main__':
    main()
