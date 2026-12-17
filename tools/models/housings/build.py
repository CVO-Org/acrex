"""
Builds the housings' models (see housings.py, which runs this in Blender):

    blender -b --factory-startup --python tools/models/housings/build.py -- <addon data dir> <work dir> [--bake]

Writes <data dir>/<model>.p3d and model.cfg, and <work dir>/housings.blend. With --bake also <work dir>/<atlas>_*.npy:
what textures.py paints from (ambient occlusion, edges, noise, material map, print, normals). Bake again after every
change of a shape: the texture layout is made new from the items each time. --bake <atlas> ... bakes only these.
"""

import json
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector
from mathutils.geometry import normal as face_normal

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import mlod  # noqa: E402
import parts  # noqa: E402
from geo import MATS, to_arma  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
DATA, WORK = (os.path.abspath(p) for p in argv[:2])
BAKE = argv[argv.index("--bake") + 1:] or None if "--bake" in argv else []      # None: all
PREFIX = "zrn\\acrex\\addons\\housings\\data\\"
FONT = r"C:\Windows\Fonts\bahnschrift.ttf"
# texture size, default texture and material of each atlas; the atlas' name is also its selection
ATLAS = {
    "metal": (2048, "metal_gray_light_co.paa", "metal_light.rvmat"),
    "case": (2048, "case_black_light_co.paa", "case_light.rvmat"),
    "cabinet": (4096, "cabinet_gray_light_co.paa", "cabinet_light.rvmat"),
    "radios": (1024, "radios_co.paa", "radios.rvmat"),
    "box": (2048, "box_co.paa", "box.rvmat"),
}
LAMP_TEX, LAMP_MAT = "#(argb,8,8,3)color(0.45,0.7,0.12,1.0,CO)", PREFIX + "lamp_on.rvmat"
LODS = ((1, 1.0), (2, 2.0), (3, 4.0))
ANGLE = np.cos(np.radians(42))     # smooth faces that meet at less than this are shaded round
SPACING = 3.0


def normals(it):
    return [face_normal([it.v[i] for i in f[:4]]) for f in it.f]


# ---------- unwrap ----------

def atlas_object(name, its):
    """All items of one atlas as one object, next to each other, with a UV map; the UVs go back into the items."""
    verts, faces, mats, smooth, owner = [], [], [], [], []
    for n, it in enumerate(its):
        o, shift = len(verts), Vector((n * SPACING, 0, 0))
        verts += [p + shift for p in it.v]
        faces += [[o + k for k in f] for f in it.f]
        mats += it.mat
        smooth += it.smooth
        owner += [n] * len(it.f)
    me = bpy.data.meshes.new(name)
    me.from_pydata(verts, [], faces)
    for m in MATS:
        me.materials.append(bpy.data.materials.get(m) or bpy.data.materials.new(m))
    me.polygons.foreach_set("material_index", mats)
    me.polygons.foreach_set("use_smooth", smooth)
    me.update()
    me.set_sharp_from_angle(angle=np.radians(42))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    me.uv_layers.new(name="uv")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=np.radians(60), island_margin=0.0, area_weight=0.0)
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.average_islands_scale()
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.empty(len(me.loops) * 2, "f")
    me.uv_layers[0].data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 2)
    for p in me.polygons:
        uv[p.loop_start:p.loop_start + p.loop_total] *= its[owner[p.index]].density
    me.uv_layers[0].data.foreach_set("uv", uv.ravel())
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.select_all(action="SELECT")
    bpy.ops.uv.pack_islands(rotate=True, rotate_method="CARDINAL", scale=True, margin_method="FRACTION",
                            margin=3.0 / ATLAS[name][0], shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    me.uv_layers[0].data.foreach_get("uv", uv2 := np.empty(len(me.loops) * 2, "f"))
    uv = uv2.reshape(-1, 2)
    for it in its:
        it.uv = []
    area3 = area2 = 0
    for p in me.polygons:
        q = uv[p.loop_start:p.loop_start + p.loop_total]
        its[owner[p.index]].uv.append([tuple(map(float, c)) for c in q])
        area3 += p.area
        area2 += abs(np.dot(q[:, 0], np.roll(q[:, 1], 1)) - np.dot(q[:, 1], np.roll(q[:, 0], 1))) / 2
    print(f"ATLAS {name}: {len(its)} items, {len(faces)} faces, {area3:.2f} m2, {area2 * 100:.0f}% used, "
          f"{ATLAS[name][0] * (area2 / area3) ** .5:.0f} px/m, uv {uv.min():.3f}..{uv.max():.3f}")
    return ob


# ---------- bake ----------

def nodes_of(mat):
    nt = mat.node_tree
    nt.nodes.clear()
    return nt, nt.nodes.new("ShaderNodeOutputMaterial")


def bake(ob, name, size, what, samples, dtype="f2"):
    """what(nodetree, material index) builds the emission colour's socket; None bakes AO or normals."""
    img = bpy.data.images.new(name, size, size, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    for i, m in enumerate(ob.data.materials):
        m.use_nodes = True
        nt, out = nodes_of(m)
        if what in ("AO", "NORMAL"):
            s = nt.nodes.new("ShaderNodeBsdfDiffuse")
            if what == "NORMAL":
                b = nt.nodes.new("ShaderNodeBevel")
                b.samples = 8
                b.inputs["Radius"].default_value = 0.0022
                nt.links.new(b.outputs[0], s.inputs["Normal"])
        else:
            s = nt.nodes.new("ShaderNodeEmission")
            nt.links.new(what(nt, i), s.inputs["Color"])
        nt.links.new(s.outputs[0], out.inputs[0])
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        nt.nodes.active = t
    sc = bpy.context.scene
    sc.cycles.samples = samples
    b = sc.render.bake
    b.margin, b.margin_type = 8, "EXTEND"
    b.use_selected_to_active = False
    b.normal_space, b.normal_r, b.normal_g, b.normal_b = "TANGENT", "POS_X", "NEG_Y", "POS_Z"
    bpy.ops.object.bake(type=what if isinstance(what, str) else "EMIT")
    return pixels(img, dtype)


def pixels(img, dtype="f2"):
    a = np.empty(img.size[0] * img.size[1] * 4, "f")
    img.pixels.foreach_get(a)
    return a.reshape(img.size[1], img.size[0], 4)[::-1, :, :3].astype(dtype)    # first row = top, like PIL


def fields_a(nt, i):
    """r: large noise, g: medium, b: fine (all in the object's space, so no seams)."""
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    c = nt.nodes.new("ShaderNodeCombineColor")
    for k, (scale, detail) in enumerate(((9, 5), (38, 5), (170, 3))):
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = scale, detail
        nt.links.new(geo.outputs["Position"], n.inputs["Vector"])
        nt.links.new(n.outputs[0], c.inputs[k])
    return c.outputs[0]


def fields_b(nt, i):
    """r: how close to an outer edge, g: scratches, b: streaks that run down."""
    c = nt.nodes.new("ShaderNodeCombineColor")
    ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
    ao.inside, ao.only_local, ao.samples = True, True, 8
    ao.inputs["Distance"].default_value = 0.0035
    inv = nt.nodes.new("ShaderNodeMath")
    inv.operation = "SUBTRACT"
    inv.inputs[0].default_value = 1
    nt.links.new(ao.outputs["AO"], inv.inputs[1])
    nt.links.new(inv.outputs[0], c.inputs[0])
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    last = None
    for k, (rot, sc) in enumerate((((.3, .5, .2), (1, 1, 22)), ((.1, .9, .7), (20, 1, 1)), ((.8, .2, .4), (1, 18, 1)))):
        mp = nt.nodes.new("ShaderNodeMapping")
        mp.inputs["Rotation"].default_value, mp.inputs["Scale"].default_value = rot, sc
        n = nt.nodes.new("ShaderNodeTexNoise")
        n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = 17 + 5 * k, 1.5
        nt.links.new(geo.outputs["Position"], mp.inputs["Vector"])
        nt.links.new(mp.outputs[0], n.inputs["Vector"])
        if last:
            m = nt.nodes.new("ShaderNodeMath")
            m.operation = "MAXIMUM"
            nt.links.new(last, m.inputs[0])
            nt.links.new(n.outputs[0], m.inputs[1])
            last = m.outputs[0]
        else:
            last = n.outputs[0]
    nt.links.new(last, c.inputs[1])
    mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = (1, 1, .12)
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value, n.inputs["Detail"].default_value = 34, 5
    nt.links.new(geo.outputs["Position"], mp.inputs["Vector"])
    nt.links.new(mp.outputs[0], n.inputs["Vector"])
    nt.links.new(n.outputs[0], c.inputs[2])
    return c.outputs[0]


def position(nt, i):
    return nt.nodes.new("ShaderNodeNewGeometry").outputs["Position"]


def fields_d(nt, i):
    """r: in a corner or next to a fitting, g: near an outer edge (wider than fields_b), b: noise for paint chips."""
    c = nt.nodes.new("ShaderNodeCombineColor")
    for k, (inside, dist) in enumerate(((False, .011), (True, .016))):
        ao = nt.nodes.new("ShaderNodeAmbientOcclusion")
        ao.inside, ao.only_local, ao.samples = inside, inside, 8
        ao.inputs["Distance"].default_value = dist
        inv = nt.nodes.new("ShaderNodeMath")
        inv.operation = "SUBTRACT"
        inv.inputs[0].default_value = 1
        nt.links.new(ao.outputs["AO"], inv.inputs[1])
        nt.links.new(inv.outputs[0], c.inputs[k])
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    n = nt.nodes.new("ShaderNodeTexNoise")
    n.inputs["Scale"].default_value, n.inputs["Detail"].default_value, n.inputs["Roughness"].default_value = 75, 6, .62
    nt.links.new(geo.outputs["Position"], n.inputs["Vector"])
    nt.links.new(n.outputs[0], c.inputs[2])
    return c.outputs[0]


def fields_c(nt, i):
    """r: material index / 32, g: how much the face looks up (0..1), b: height above the item's origin (m)."""
    c = nt.nodes.new("ShaderNodeCombineColor")
    c.inputs[0].default_value = i / 32
    geo = nt.nodes.new("ShaderNodeNewGeometry")
    for src, k in (("True Normal", 1), ("Position", 2)):
        s = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(geo.outputs[src], s.inputs[0])
        nt.links.new(s.outputs[2], c.inputs[k])
    return c.outputs[0]


def bake_print(ob, its, size):
    """The printed texts, baked from text objects that float just above the faces."""
    font = bpy.data.fonts.load(FONT)
    obs = []
    for n, it in enumerate(its):
        for s, m, h, align in it.prints:
            cu = bpy.data.curves.new("text", "FONT")
            cu.body, cu.size, cu.align_x, cu.align_y, cu.font = s, h * 1.35, align, "CENTER", font
            o = bpy.data.objects.new("text", cu)
            o.matrix_world = Matrix.Translation((n * SPACING, 0, 0)) @ m @ Matrix.Translation((0, 0, .0006))
            bpy.context.scene.collection.objects.link(o)
            obs.append(o)
    if not obs:
        return np.zeros((size, size), "f2")
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    bpy.ops.object.convert(target="MESH")
    if len(obs) > 1:
        bpy.ops.object.join()
    tx = bpy.context.view_layer.objects.active
    tx.name = ob.name + "_print"
    m = bpy.data.materials.new("print")
    m.use_nodes = True
    nt, out = nodes_of(m)
    e = nt.nodes.new("ShaderNodeEmission")
    nt.links.new(e.outputs[0], out.inputs[0])
    tx.data.materials.clear()
    tx.data.materials.append(m)
    img = bpy.data.images.new("print", size * 2, size * 2, alpha=False, float_buffer=True)
    img.colorspace_settings.name = "Non-Color"
    for mt in ob.data.materials:
        nt, out = nodes_of(mt)
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = img
        nt.nodes.active = t
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    sc = bpy.context.scene
    sc.cycles.samples = 4
    b = sc.render.bake
    b.use_selected_to_active, b.cage_extrusion, b.max_ray_distance, b.margin = True, .0012, .0014, 0
    bpy.ops.object.bake(type="EMIT")
    tx.hide_render = True
    a = pixels(img)[:, :, 0].astype("f")
    return a.reshape(size, 2, size, 2).mean(axis=(1, 3)).astype("f2")


def bake_atlas(ob, its):
    n, size = ob.name, ATLAS[ob.name][0]
    bpy.ops.object.select_all(action="DESELECT")
    ob.select_set(True)
    bpy.context.view_layer.objects.active = ob
    for o in bpy.context.scene.objects:
        o.hide_render = o is not ob
    bpy.context.scene.world.light_settings.distance = .10
    np.save(os.path.join(WORK, n + "_ao.npy"), bake(ob, "ao", size, "AO", 64)[:, :, 0])
    np.save(os.path.join(WORK, n + "_normal.npy"), bake(ob, "normal", size, "NORMAL", 8))
    with open(os.path.join(WORK, n + "_items.json"), "w") as fh:
        json.dump([dict(name=i.name, touch=i.touch, splash=i.splash) for i in its], fh)
    np.save(os.path.join(WORK, n + "_pos.npy"), bake(ob, "pos", size, position, 1, "f4"))
    for k, f, s in (("a", fields_a, 1), ("b", fields_b, 6), ("c", fields_c, 1), ("d", fields_d, 8)):
        np.save(os.path.join(WORK, f"{n}_{k}.npy"), bake(ob, k, size, f, s))
    np.save(os.path.join(WORK, n + "_print.npy"), bake_print(ob, its, size))
    print("BAKED", n)


# ---------- p3d ----------

class Lod:
    def __init__(self):
        self.points, self.psel, self.normals, self.faces = [], [], [], []
        self.nidx = {}

    def point(self, p, sels):
        self.points.append(to_arma(p))
        self.psel.append(set(sels))
        return len(self.points) - 1

    def normal(self, n):
        """Object Builder stores normals that point inwards."""
        a = to_arma(n)
        k = tuple(round(-c, 5) for c in a)
        if k not in self.nidx:
            self.nidx[k] = len(self.normals)
            self.normals.append(list(k))
        return self.nidx[k]

    def face(self, pis, ns, uvs, tex, mat, sels):
        for i in range(1, len(pis) - 1) if len(pis) > 4 else [0]:
            ix = [0, i, i + 1] if len(pis) > 4 else range(len(pis))
            self.faces.append(dict(verts=[[pis[k], ns[k], uvs[k][0], 1 - uvs[k][1]] for k in ix],
                                   spare=[[0, 0, 0.0, 0.0]] * (4 - len(ix)), flags=0, tex=tex, mat=mat,
                                   sel={s: 1 for s in sels}, uv2=None))

    def add_item(self, it, m, level, sels):
        for sub, sm, last in it.subs:
            if level <= last:
                self.add_item(sub, m @ sm, level, sels)
        keep = [i for i in range(len(it.f)) if it.lod[i] >= level]
        if not keep:
            return
        ns = normals(it)
        rot = m.to_3x3()
        sels = set(sels) | {it.atlas}
        if it.atlas == "lamp":
            tex, mat = LAMP_TEX, LAMP_MAT
        else:
            tex, mat = PREFIX + ATLAS[it.atlas][1], PREFIX + ATLAS[it.atlas][2]
        # smooth faces share their points with the smooth neighbours they meet at a small angle
        around = {}
        for i in keep:
            if it.smooth[i]:
                for v in it.f[i]:
                    around.setdefault(v, []).append(i)
        shared = {}
        for v, fs in around.items():
            groups = []
            for i in fs:
                hit = [g for g in groups if any(ns[i].dot(ns[j]) > ANGLE for j in g)]
                groups = [g for g in groups if g not in hit] + [sum(hit, []) + [i]]
            for g in groups:
                n = sum((ns[j] for j in g), Vector()).normalized()
                pi, ni = self.point(m @ it.v[v], sels), self.normal(rot @ n)
                for j in g:
                    shared[j, v] = (pi, ni)
        for i in keep:
            f, uv = it.f[i], it.uv[i] if it.uv else [(0, 0)] * len(it.f[i])
            if it.smooth[i]:
                pn = [shared[i, v] for v in f]
                self.face([p for p, _ in pn], [n for _, n in pn], uv, tex, mat, sels)
                continue
            pts = [it.v[v] for v in f]
            if level > 1 and it.low[i]:
                pts = it.low[i]     # with the chamfered face's texture, slightly stretched
            n = self.normal(rot @ ns[i])
            self.face([self.point(m @ p, sels) for p in pts], [n] * len(f), uv, tex, mat, sels)

    def box(self, size, loc, sels):
        h = Vector(size) / 2
        idx = {}
        for x in (0, 1):
            for y in (0, 1):
                for z in (0, 1):
                    idx[x, y, z] = self.point(Vector(loc) + Vector(((2 * x - 1) * h.x, (2 * y - 1) * h.y, (2 * z - 1) * h.z)), sels)
        for ax in range(3):
            a1, a2 = [k for k in range(3) if k != ax]
            for s in (0, 1):
                q = []
                for c1, c2 in ((0, 0), (1, 0), (1, 1), (0, 1)):
                    c = [0, 0, 0]
                    c[ax], c[a1], c[a2] = s, c1, c2
                    q.append(tuple(c))
                n = Vector((0, 0, 0))
                n[ax] = 2 * s - 1
                p = [Vector(c) for c in q]
                if (p[1] - p[0]).cross(p[2] - p[0]).dot(n) < 0:
                    q.reverse()
                ni = self.normal(n)
                for t in ((0, 1, 2), (0, 2, 3)):
                    self.face([idx[q[k]] for k in t], [ni] * 3, [(0, 0)] * 3, "", self.geo_mat, sels)

    geo_mat = ""

    def out(self, res, props=(), mass=None, sharp=False, uvset=True):
        names = sorted({n for s in self.psel for n in s} | {n for f in self.faces for n in f["sel"]})
        pts = [dict(pos=list(map(float, p)), flag=0, sel={n: 1 for n in s}, mass=mass / len(self.points) if mass else None)
               for p, s in zip(self.points, self.psel)]
        tags = []
        if sharp:
            e = {tuple(sorted((f["verts"][k][0], f["verts"][(k + 1) % len(f["verts"])][0]))) for f in self.faces for k in range(len(f["verts"]))}
            tags.append((1, "#SharpEdges#", "edges", np.array(sorted(e), "<i4").tobytes()))
        tags += [(1, n, "sel", b"") for n in names]
        tags += [(1, "#Property#", "raw", k.encode().ljust(64, b"\0") + v.encode().ljust(64, b"\0")) for k, v in props]
        if mass:
            tags.append((1, "#Mass#", "mass", b""))
        if uvset:
            tags.append((1, "#UVSet#", "uvset", b"\0\0\0\0"))
        tags.append((1, "#EndOfFile#", "eof", b""))
        return dict(res=float(res), version=(28, 256), flags=0, points=pts, normals=self.normals or [[0.0, 1.0, 0.0]],
                    faces=self.faces, tags=tags)


def build_model(m):
    auto = (("autocenter", "0"),)
    lods, info = [], []
    for level, res in LODS:
        L = Lod()
        for name, mat, sels in m["parts"]:
            L.add_item(parts.items[name], mat, level, sels)
        if not L.faces:
            continue
        lods.append(L.out(res, auto if level == 1 else ()))
        shown = [f for f in L.faces if not any(s.startswith("mount_") and not s.endswith("_prc117f") for s in f["sel"])]
        info.append(f"{sum(len(f['verts']) - 2 for f in shown)}/{sum(len(f['verts']) - 2 for f in L.faces)}")

    def boxes(spec, mat="", component=True):
        L = Lod()
        L.geo_mat = mat
        for k, (size, loc, sel) in enumerate(spec, 1):
            L.box(size, loc, ([f"Component{k:02d}"] if component else []) + ([sel] if sel else []))
        return L

    lods.append(boxes(m["shadow"], component=False).out(1e4, sharp=True))
    lods.append(boxes(m["geo"]).out(1e13, auto + (("class", "house"), ("map", "hide")), m["mass"], True))
    L = Lod()
    for k, p in m["points"].items():
        L.point(p, [k] + m.get("psel", {}).get(k, []))
    if m["points"]:
        lods.append(L.out(1e15, uvset=False))
    lods.append(boxes(m["geo"]).out(6e15, sharp=True))
    lods.append(boxes(m["geo"], PREFIX + m.get("fire", "fire_metal") + ".rvmat").out(7e15, sharp=True))
    path = os.path.join(DATA, m["name"] + ".p3d")
    mlod.save(dict(version=257, lods=lods), path)
    mlod.load(path)
    print(f"MODEL {m['name']}: triangles shown/all per LOD {', '.join(info)}; {len(m['points'])} memory points")


def rank(m, b):
    """Order of the bones that no box holds: what hangs on another bone first, as it has to follow it, and last the shapes of
    the cable, with the two that the second LOD has too before the others."""
    shown = m.get("shown", {})
    return b not in m.get("child", {}), b in shown, b in shown and None not in shown[b], b


def model_cfg(models):
    out = ["// generated by tools/models/housings/housings.py", "class CfgSkeletons {", "    class Default {", "        isDiscrete = 1;",
           '        skeletonInherit = "";', "        skeletonBones[] = {};", "    };"]
    for m in models:
        # bones of the box LODs (geometry, shadow) first: such a LOD holds only these, and the game complains about a bone
        # whose number is higher than their count ("Subskeleton index out of range")
        # first: bones of a distant LOD that doesn't have all of them, for the same reason
        # With a parent, the game counts its children right after it, so the loose bones have to come first
        parent, loose = m.get("parent", ("", ()))
        child = m.get("child", {})      # {bone: the one it hangs on}
        shadow, geo = ({s for _, _, s in m[k] if s} for k in ("shadow", "geo"))
        bones = sorted({s for _, _, sels in m["parts"] for s in sels if s != "lamp"},
                       key=lambda b: (b not in m.get("first", ()), b not in geo, bool(parent) and not b.startswith(loose), b != parent, b not in shadow, *rank(m, b)))
        m["bones"] = bones
        out += [f"    class acrex_housings_{m['name']}_skeleton: Default {{", "        skeletonBones[] = {" +
                ", ".join(f'"{b}", "{child.get(b) or (parent if b != parent and not b.startswith(loose or ("-",)) else "")}"' for b in bones) + "};", "    };"]
    out += ["};", "", "class CfgModels {", "    class Default {", '        sectionsInherit = "";', "        sections[] = {};",
            '        skeletonName = "";', "    };"]
    for m in models:
        ats = sorted({parts.items[n].atlas for n, _, _ in m["parts"]})
        out += [f"    class {m['name']}: Default {{", f"        skeletonName = \"acrex_housings_{m['name']}_skeleton\";",
                "        sections[] = {" + ", ".join(f'"{a}"' for a in ats) + "};", "        class Animations {"]
        for b in m["bones"]:
            if b == m.get("parent", ("",))[0]:     # moves from <bone>_axis to <bone>_axis_end
                out += [f"            class {b} {{", '                type = "translation";', f'                source = "{b}";',
                        f'                selection = "{b}";', f'                begin = "{b}_axis";',
                        f'                end = "{b}_axis_end";', "                memory = 1;",
                        "                minValue = 0;", "                maxValue = 1;",
                        "                offset0 = 0;", "                offset1 = 1;", "            };"]
                continue
            if b in m.get("shown", {}):     # (source, from, to): only in its place between these, else at <name>_axis_end
                source, start, end = m["shown"][b]
                name, e = b.rsplit("_", 1)[0], .002
                for part, at, o0, o1 in (("in", start, 1, 0), ("out", end, 0, 1)):
                    if at is not None:
                        out += [f"            class {b}_{part} {{", '                type = "translation";', f'                source = "{source}";',
                                f'                selection = "{b}";', f'                begin = "{name}_axis";',
                                f'                end = "{name}_axis_end";', "                memory = 1;",
                                f"                minValue = {at - e:.4f};", f"                maxValue = {at:.4f};",
                                f"                offset0 = {o0};", f"                offset1 = {o1};", "            };"]
                continue
            t = m.get("turn", {}).get(b)        # degrees, or (source, degrees): the axis goes by the source's name
            hider = m.get("hide", {}).get(b)    # the source that hides a turning part
            if t:
                source, t = t if isinstance(t, tuple) else (b, t)
                out += [f"            class {b} {{", '                type = "rotation";', f'                source = "{source}";',
                        f'                selection = "{b}";', f'                begin = "{source}_axis";',
                        f'                end = "{source}_axis_end";', "                memory = 1;",
                        "                minValue = 0;", "                maxValue = 1;", "                angle0 = 0;",
                        # negative: the game turns the other way round than Blender
                        f"                angle1 = {-np.radians(t):.5f};", "            };"]
            if not t or hider:   # source 0 = shown, 1 = hidden
                out += [f"            class {b}{'_hide' if t else ''} {{", '                type = "hide";', f'                source = "{hider or b}";',
                        f'                selection = "{b}";', "                minValue = 0;", "                maxValue = 1;",
                        "                hideValue = 0.5;", "            };"]
        out += ["        };", "    };"]
    out += ["};", ""]
    with open(os.path.join(DATA, "model.cfg"), "w", newline="\r\n") as fh:
        fh.write("\n".join(out))


def main():
    os.makedirs(DATA, exist_ok=True)
    os.makedirs(WORK, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.render.threads_mode, sc.render.threads = "FIXED", 10
    sc.world = bpy.data.worlds.new("world")
    models = parts.build_all()
    for a in ATLAS:
        its = [i for i in parts.items.values() if i.atlas == a and i.f]
        if its:
            ob = atlas_object(a, its)
            if BAKE is None or a in BAKE:
                bake_atlas(ob, its)
    for m in models:
        build_model(m)
    model_cfg(models)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(WORK, "housings.blend"), compress=True)


main()
