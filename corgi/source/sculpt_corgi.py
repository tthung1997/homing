"""Bake the original meter-scale corgi sculpt and skin: numpy + scikit-image."""

import json
import struct
from pathlib import Path

import numpy as np
from skimage.measure import marching_cubes


HEAD_PIVOT = (0, .510, -.376)
# The foreleg bends back at the elbow; the hind leg bends forward at the stifle.
FORE_UPPER = (.137, .261, -.314)
FORE_LOWER = (.141, .150, -.303)
HIND_UPPER = (.143, .284, .459)
HIND_LOWER = (.147, .101, .506)


def mix(a, b, t):
    return a + (b - a) * t


def smooth(lo, hi, v):
    t = np.clip((v - lo) / (hi - lo), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def unite(a, b, blend):
    h = np.maximum(blend - np.abs(a - b), 0.0) / blend
    return np.minimum(a, b) - 0.25 * blend * h * h


def ellipsoid(x, y, z, center, radii, tilt=0.0):
    x, y, z = x - center[0], y - center[1], z - center[2]
    c, s = np.cos(tilt), np.sin(tilt)
    y, z = c * y + s * z, -s * y + c * z
    a, b, c = radii
    return (np.sqrt((x / a) ** 2 + (y / b) ** 2 + (z / c) ** 2) - 1.0) * min(radii)


def mouth_opening(x, y, z):
    # The lower lip drops toward the front while the corners rise into the cheeks.
    corner = smooth(-.673, -.527, z)
    middle = .481 + .034 * corner
    half_height = mix(.018, .005, corner)
    across = mix(.064, .09, smooth(-.670, -.552, z))
    return (np.sqrt((x / across) ** 2 + ((y - middle) / half_height) ** 2) - 1) * .021


def sculpt(x, y, z):
    side = np.abs(x)
    # A deep ribcage, a slight lift under the loin, and a level back into rounded haunches.
    d = ellipsoid(x, y, z, (0, .304, -.082), (.201, .181, .359), -.035)
    d = unite(d, ellipsoid(x, y, z, (0, .332, .234), (.149, .129, .311), -.05), .095)
    d = unite(d, ellipsoid(x, y, z, (0, .316, .474), (.177, .145, .158), .06), .082)
    d = unite(d, ellipsoid(x, y, z, (0, .318, -.313), (.169, .173, .172), .27), .075)
    d = unite(d, ellipsoid(x, y, z, (0, .252, -.353), (.118, .123, .120), .29), .059)
    d = unite(d, ellipsoid(x, y, z, (0, .453, -.370), (.127, .151, .149), .61), .072)
    # Wide forehead and cheeks; a sloping bridge leads to a compact nose.
    d = unite(d, ellipsoid(x, y, z, (0, .598, -.465), (.167, .112, .137), .07), .06)
    d = unite(d, ellipsoid(side, y, z, (.100, .535, -.493), (.078, .072, .093), -.16), .055)
    d = unite(d, ellipsoid(side, y, z, (.077, .606, -.541), (.069, .042, .067), .12), .035)
    d = unite(d, ellipsoid(x, y, z, (0, .566, -.588), (.083, .044, .087), .26), .042)
    d = unite(d, ellipsoid(side, y, z, (.027, .518, -.640), (.058, .043, .066), -.01), .027)
    d = unite(d, ellipsoid(x, y, z, (0, .476, -.608), (.065, .025, .074), -.20), .023)
    d = unite(d, ellipsoid(x, y, z, (0, .539, -.701), (.039, .026, .022), .17), .009)
    mouth = np.maximum(mouth_opening(x, y, z), z + .548)
    d = -unite(-d, mouth, .007)
    # The ears splay from broad bases and curve forward at their rims.
    t = smooth(.638, .842, y)
    ear_x = (side - (.113 + .085 * t)) / mix(.098, .043, t)
    ear_z = (z - (-.435 + .011 * t)) / mix(.075, .031, t)
    ear = (np.sqrt(ear_x**2 + ear_z**2 + ((y - .726) / .121) ** 2) - 1) * .047
    cup = ellipsoid(side, y, z, (.161, .736, -.485), (.060, .068, .052), -.13)
    ear = -unite(-ear, cup, .014)
    d = unite(d, ear, .036)
    fore = ellipsoid(side, y, z, (.138, .222, -.304), (.058, .104, .071), .14)
    fore = unite(fore, ellipsoid(side, y, z, FORE_LOWER, (.043, .050, .048)), .029)
    fore = unite(fore, ellipsoid(side, y, z, (.142, .101, -.324), (.035, .074, .039), .27), .025)
    fore = unite(fore, ellipsoid(side, y, z, (.142, .035, -.343), (.046, .034, .058)), .024)
    d = unite(d, fore, .043)

    hind = ellipsoid(side, y, z, (.126, .262, .446), (.096, .145, .113), .33)
    hind = unite(hind, ellipsoid(side, y, z, (.144, .159, .448), (.057, .062, .074), -.53), .032)
    hind = unite(hind, ellipsoid(side, y, z, HIND_LOWER, (.037, .050, .041), -.24), .024)
    hind = unite(hind, ellipsoid(side, y, z, (.147, .063, .494), (.033, .049, .035), .27), .023)
    hind = unite(hind, ellipsoid(side, y, z, (.147, .032, .470), (.045, .031, .060)), .022)
    d = unite(d, hind, .044)
    eye_x, eye_z = side - .101, z + .592
    u = eye_x * .81 + eye_z * .585
    depth = eye_x * .585 - eye_z * .81
    lens = (np.sqrt((u / .029) ** 2 + ((y - .600 + u * .12) / .020) ** 2
                    + (depth / .028) ** 2) - 1) * .019
    return -unite(-d, lens, .011)


def shade(p):
    x, y, z = p.T
    side = np.abs(x)
    feather = np.sin(176 * x + 24 * z) * np.sin(74 * y + 57 * z) * .0045
    topline = smooth(.31, .493, y) * smooth(-.49, -.16, z)
    top = np.array([.66, .333, .157])
    tan = np.array([.79, .483, .262])
    cream = np.array([.91, .848, .749])
    ivory = np.array([.82, .744, .633])
    col = mix(tan, top, (topline * .57)[:, None])
    belly = 1 - smooth(.14, .205, y + .16 * side + feather)
    shoulder_wrap = z - .17 * side + .33 * (y - .285) + feather
    chest = (1 - smooth(-.306, -.241, shoulder_wrap)) * (1 - smooth(.522, .598, y))
    paws = 1 - smooth(.072, .118, y + .19 * (z + .04) + feather)
    hind = smooth(.40, .55, z) * (1 - smooth(.160, .25, y + feather))
    cheek = (1 - smooth(-.492, -.404, z + .57 * (y - .53))) * (1 - smooth(.547, .582, y + feather))
    muzzle = (1 - smooth(-.605, -.556, z)) * (1 - smooth(.558, .596, y + feather))
    blaze_width = mix(.040, .015, smooth(.566, .695, y))
    blaze = ((1 - smooth(blaze_width - .009, blaze_width + .012, np.abs(x + .006 * np.sin(y * 21)) + feather))
             * (1 - smooth(-.518, -.453, z)) * (1 - smooth(.682, .711, y)))
    white = np.maximum.reduce([belly * .53, chest, paws, hind * .87, cheek, muzzle, blaze])
    col = mix(col, mix(cream, ivory, (1 - smooth(.13, .41, y))[:, None] * .41), white[:, None])
    inner = smooth(.656, .722, y) * (1 - smooth(-.469, -.413, z)) * smooth(.086, .154, side)
    col = mix(col, np.array([.58, .337, .237]), (inner * .51)[:, None])
    eye_mask = np.exp(-((side - .103) / .039) ** 2 - ((y - .601) / .027) ** 2)
    eye_mask *= (1 - smooth(-.547, -.494, z)) * smooth(.032, .065, side)
    col = mix(col, np.array([.44, .258, .155]), (eye_mask * .38)[:, None])
    nose = (1 - smooth(-.709, -.686, z)) * smooth(.512, .533, y)
    col = mix(col, np.array([.127, .113, .111]), nose[:, None])
    mouth = (1 - smooth(.001, .011, mouth_opening(x, y, z)))
    mouth *= (1 - smooth(-.547, -.534, z))
    col = mix(col, np.array([.133, .076, .073]), (mouth * .97)[:, None])
    return np.clip(col, 0.0, 1.0) ** 2.2


def rig(p):
    x, y, z = p.T
    bones = [("Body", -1, (0, .31, .048)), ("Head", 0, HEAD_PIVOT)]
    w = np.zeros((len(p), 10), dtype=np.float32)
    w[:, 1] = smooth(.367, .607, y - .57 * (z + .43)) * (1 - smooth(-.28, -.15, z))
    w[:, 1] = np.maximum(w[:, 1], 1 - smooth(-.567, -.517, z))
    for limb_index, (upper_joint, lower_joint) in enumerate(
        ((FORE_UPPER, FORE_LOWER), (HIND_UPPER, HIND_LOWER))
    ):
        hip_x, hip_y, hip_z = upper_joint
        paw_x, paw_y, paw_z = lower_joint
        for sign in (-1, 1):
            upper, lower = len(bones), len(bones) + 1
            suffix = ("Hind" if limb_index else "Fore") + ("L" if sign < 0 else "R")
            bones.extend([(suffix, 0, (sign * hip_x, hip_y, hip_z)),
                          (suffix + "Paw", upper, (sign * paw_x, paw_y, paw_z))])
            limb = smooth(.045, .110, x * sign) * (1 - smooth(paw_y + .039, hip_y + .055, y))
            limb *= 1 - smooth(.082, .172, np.abs(z - mix(paw_z, hip_z, smooth(paw_y, hip_y, y))))
            distal = 1 - smooth(paw_y - .05, paw_y + .052, y)
            w[:, upper], w[:, lower] = limb * (1 - distal), limb * distal
    w[:, 0] = np.maximum(1.0 - w[:, 1:].sum(axis=1), .0)
    ids = np.argsort(-w, axis=1)[:, :4].astype("<u2")
    weights = np.take_along_axis(w, ids, axis=1)
    weights /= weights.sum(axis=1, keepdims=True)
    return bones, ids, weights


def export():
    step = .011
    origin = np.array([-.32, -.03, -.83], dtype=np.float32)
    x, y, z = (axis * step for axis in np.ogrid[:60, :88, :140])
    field = sculpt(x + origin[0], y + origin[1], z + origin[2]).astype(np.float32)
    p, tri, _, _ = marching_cubes(field, level=0, spacing=(step,) * 3, allow_degenerate=False)
    p = (p + origin).astype("<f4")
    eps = .001
    grad = np.stack([
        sculpt(*(p + offset).T) - sculpt(*(p - offset).T)
        for offset in np.eye(3) * eps
    ], axis=1)
    normals = (grad / np.linalg.norm(grad, axis=1, keepdims=True)).astype("<f4")
    a, b, c = p[tri].transpose(1, 0, 2)
    if np.sum(np.cross(b - a, c - a) * normals[tri[:, 0]]) < 0:
        tri = tri[:, ::-1]
    edges = np.sort(np.concatenate((tri[:, [0, 1]], tri[:, [1, 2]], tri[:, [2, 0]])), axis=1)
    assert np.all(np.unique(edges, axis=0, return_counts=True)[1] == 2), "Sculpt is not watertight"
    assert p[:, 1].min() > -.01 and p[:, 1].max() < .98
    assert p[:, 2].max() < .67, "Unexpected extension behind the rump"
    assert len(p) < 29_000 and np.isfinite(normals).all()
    bones, ids, weights = rig(p)

    data, views, accessors = bytearray(), [], []

    def accessor(array, component, kind, bounds=False):
        data.extend(b"\x00" * (-len(data) % 4))
        views.append({"buffer": 0, "byteOffset": len(data), "byteLength": array.nbytes})
        data.extend(array.tobytes())
        entry = {"bufferView": len(views) - 1, "componentType": component,
                 "type": kind, "count": len(array)}
        if bounds:
            entry.update(min=array.min(axis=0).tolist(), max=array.max(axis=0).tolist())
        accessors.append(entry)
        return len(accessors) - 1

    primitive = {
        "attributes": {
            "POSITION": accessor(p, 5126, "VEC3", True),
            "NORMAL": accessor(normals, 5126, "VEC3"),
            "COLOR_0": accessor(shade(p).astype("<f4"), 5126, "VEC3"),
            "JOINTS_0": accessor(ids, 5123, "VEC4"),
            "WEIGHTS_0": accessor(weights.astype("<f4"), 5126, "VEC4"),
        },
        "indices": accessor(tri.reshape(-1).astype("<u2"), 5123, "SCALAR"),
    }
    nodes = [{"name": name, "translation": (np.array(at) - (
        bones[parent][2] if parent >= 0 else (0, 0, 0))).tolist()} for name, parent, at in bones]
    bind = np.tile(np.eye(4, dtype="<f4").reshape(-1), (len(bones), 1))
    for index, (_, parent, at) in enumerate(bones):
        bind[index, 12:15] = -np.array(at)
        if parent >= 0:
            nodes[parent].setdefault("children", []).append(index)
    nodes.append({"name": "CoatMesh", "mesh": 0, "skin": 0})
    scene = {
        "asset": {"version": "2.0", "generator": "Homing sculpt_corgi.py"},
        "scene": 0, "scenes": [{"nodes": [0, len(bones)]}], "nodes": nodes,
        "meshes": [{"name": "CorgiCoat", "primitives": [primitive]}],
        "skins": [{"joints": list(range(len(bones))), "skeleton": 0,
                   "inverseBindMatrices": accessor(bind, 5126, "MAT4")}],
        "bufferViews": views, "accessors": accessors, "buffers": [{"byteLength": len(data)}],
    }
    packed = json.dumps(scene, separators=(",", ":")).encode()
    packed += b" " * (-len(packed) % 4)
    data.extend(b"\x00" * (-len(data) % 4))
    result = struct.pack("<4sII", b"glTF", 2, 28 + len(packed) + len(data))
    result += struct.pack("<I4s", len(packed), b"JSON") + packed
    result += struct.pack("<I4s", len(data), b"BIN\x00") + data
    out = Path(__file__).resolve().parents[1] / "corgi_sculpt.glb"
    out.write_bytes(result)
    print(f"{out.name}: {len(p):,} vertices, {len(tri):,} triangles, {len(bones)} joints")


if __name__ == "__main__":
    export()
