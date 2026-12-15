"""
Pictures of the finished p3d files with the painted textures (runs in Blender, see housings.py):
    ... --render [shot ...]
Reads the p3d files themselves, so a picture shows what the game gets (but not the game's light and shaders).
"""

import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Vector

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import mlod  # noqa: E402

argv = sys.argv[sys.argv.index("--") + 1:]
DATA, WORK = argv[:2]
ONLY = argv[2:]
OUT = os.path.join(WORK, "shots")
CACHE = {}


def rd(p):
    """Object Builder's axes -> the builder's axes."""
    return Vector((-p[0], -p[2], p[1]))


def material(sel, tex, colour, wear):
    png = os.path.basename(tex.replace("\\", "/"))[:-4]
    if sel in ("metal", "case", "cabinet"):
        png, w = f"{sel}_{colour}_{wear}_co", f"{sel}_{wear}"
    else:
        w = sel
    key = (png, w)
    if key in CACHE:
        return CACHE[key]
    m = CACHE[key] = bpy.data.materials.new(png)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    if sel == "lamp":
        b.inputs["Base Color"].default_value = (.4, .8, .1, 1)
        b.inputs["Emission Color"].default_value = (.5, 1, .12, 1)
        b.inputs["Emission Strength"].default_value = 2.5
        return m

    def img(name, data):
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = bpy.data.images.load(os.path.join(WORK, name + ".png"))
        if data:
            t.image.colorspace_settings.name = "Non-Color"
        return t
    nt.links.new(img(png, False).outputs[0], b.inputs["Base Color"])
    s = nt.nodes.new("ShaderNodeSeparateColor")
    nt.links.new(img(w + "_smdi", True).outputs[0], s.inputs[0])
    r = nt.nodes.new("ShaderNodeMath")
    r.operation, r.inputs[0].default_value = "SUBTRACT", 1
    nt.links.new(s.outputs[2], r.inputs[1])
    nt.links.new(r.outputs[0], b.inputs["Roughness"])
    nt.links.new(s.outputs[1], b.inputs["Specular IOR Level"])
    n = img(sel + "_nohq", True)
    sp, inv, c, nm = (nt.nodes.new("ShaderNode" + k) for k in ("SeparateColor", "Math", "CombineColor", "NormalMap"))
    nt.links.new(n.outputs[0], sp.inputs[0])
    inv.operation, inv.inputs[0].default_value = "SUBTRACT", 1     # DirectX -> OpenGL
    nt.links.new(sp.outputs[1], inv.inputs[1])
    nt.links.new(sp.outputs[0], c.inputs[0])
    nt.links.new(inv.outputs[0], c.inputs[1])
    nt.links.new(sp.outputs[2], c.inputs[2])
    nt.links.new(c.outputs[0], nm.inputs["Color"])
    nt.links.new(nm.outputs[0], b.inputs["Normal"])
    return m


def load(name, m=Matrix(), colour="gray", wear="light", show=(), hide=(), turn=None, lod=0):
    """Puts a p3d into the scene. show: the mounts to show; turn: {selection: degrees}."""
    d = mlod.load(os.path.join(DATA, name + ".p3d"))
    vis = [l for l in d["lods"] if l["res"] < 1000]
    L = vis[min(lod, len(vis) - 1)]
    for e in [f for l in d["lods"] for f in l["faces"]] + [q for l in d["lods"] for q in l["points"]]:
        e["sel"] = {n for n, on in e["sel"].items() if on}      # the file lists every selection, 0 = not in it
    mem = {n: rd(p["pos"]) for l in d["lods"] if abs(l["res"] / 1e15 - 1) < .01 for p in l["points"] for n in p["sel"]}
    P = [rd(p["pos"]) for p in L["points"]]
    for s, deg in (turn or {}).items():
        a, b = mem[s + "_axis"], mem[s + "_axis_end"]
        R = Matrix.Translation(a) @ Matrix.Rotation(math.radians(deg), 4, (b - a).normalized()) @ Matrix.Translation(-a)
        for i, p in enumerate(L["points"]):
            if s in p["sel"]:
                P[i] = R @ P[i]
    faces, uvs, mats, slots = [], [], [], []
    for f in L["faces"]:
        if any((s.startswith("mount_") and s not in show) or s in hide for s in f["sel"]):
            continue
        sel = next(s for s in ("lamp", "metal", "case", "cabinet", "radios") if s in f["sel"])
        mt = material(sel, f["tex"], colour, wear)
        if mt not in slots:
            slots.append(mt)
        # stored inwards; the mirrored axes turn that round again
        faces.append([v[0] for v in f["verts"]])
        uvs += [(v[2], 1 - v[3]) for v in f["verts"]]
        mats.append(slots.index(mt))
    me = bpy.data.meshes.new(name)
    me.from_pydata(P, [], faces)
    for s in slots:
        me.materials.append(s)
    me.polygons.foreach_set("material_index", mats)
    me.polygons.foreach_set("use_smooth", [True] * len(faces))
    u = me.uv_layers.new(name="uv")
    u.data.foreach_set("uv", np.array(uvs, "f").ravel())
    me.normals_split_custom_set([rd([-c for c in L["normals"][v[1]]]) for f, keep in
                                 ((f, not any((s.startswith("mount_") and s not in show) or s in hide for s in f["sel"])) for f in L["faces"])
                                 if keep for v in f["verts"]])
    ob = bpy.data.objects.new(name, me)
    ob.matrix_world = m
    bpy.context.scene.collection.objects.link(ob)
    return ob, mem


def radio_in(mem, slot, kind, m=Matrix()):
    """Puts a stand-in into a slot, by the housing's memory points."""
    o, d, u = (mem[f"slot_{slot}_{kind}{s}"] for s in ("", "_dir", "_up"))
    y, z = -(d - o).normalized(), (u - o).normalized()
    x = y.cross(z)
    R = Matrix((x, y, z)).transposed().to_4x4()
    return load("radio_" + kind, m @ Matrix.Translation(o) @ R)


def T(x=0, y=0, z=0, a=0):
    return Matrix.Translation((x, y, z)) @ Matrix.Rotation(math.radians(a), 4, "Z")


def desk(x=0, y=0, a=0, radio="prc117f", colour="gray", wear="light", **kw):
    m = T(x, y, 0, a)
    _, mem = load("desk_station", m, colour, wear, show=[f"mount_1_{radio or 'empty'}"], **kw)
    if radio:
        radio_in(mem, 1, radio, m)


def stage(size=(1800, 1100), eye=(.9, -1.5, .75), at=(0, 0, .16), lens=50, sun=3.6):
    sc = bpy.context.scene
    for o in list(sc.objects):
        bpy.data.objects.remove(o)
    sc.render.resolution_x, sc.render.resolution_y = size
    me = bpy.data.meshes.new("floor")
    me.from_pydata([(-40, -40, 0), (40, -40, 0), (40, 40, 0), (-40, 40, 0)], [], [[0, 1, 2, 3]])
    fl = bpy.data.objects.new("floor", me)
    m = bpy.data.materials.get("floor") or bpy.data.materials.new("floor")
    m.use_nodes = True
    m.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (.085, .080, .074, 1)
    m.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .9
    me.materials.append(m)
    sc.collection.objects.link(fl)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.lens = lens
    cam.location = eye
    cam.rotation_euler = (Vector(at) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    sc.collection.objects.link(cam)
    sc.camera = cam
    for rot, e, ang in (((50, 0, 38), sun, 8), ((60, 0, -60), sun * .3, 40)):
        li = bpy.data.lights.new("sun", "SUN")
        li.energy, li.angle = e, math.radians(ang)
        o = bpy.data.objects.new("sun", li)
        o.rotation_euler = [math.radians(v) for v in rot]
        sc.collection.objects.link(o)


def case(x=0, y=0, a=0, radio="prc117f", colour="black", wear="light", lid=108, **kw):
    m = T(x, y, 0, a)
    _, mem = load("relay_case", m, colour, wear, show=[f"mount_1_{radio or 'empty'}"], turn={"lid": lid}, **kw)
    if radio and lid:
        radio_in(mem, 1, radio, m)


def cabinet(name, x=0, y=0, a=0, radios=("prc117f",), colour="gray", wear="light", door=112, z=0, **kw):
    m = T(x, y, z, a)
    _, mem = load(name, m, colour, wear, show=[f"mount_{i}_{k or 'empty'}" for i, k in enumerate(radios, 1)], turn={"door": door}, **kw)
    for i, k in enumerate(radios, 1):
        if k and door:
            radio_in(mem, i, k, m)


TOWER = ("sem70", "prc117f", "prc77")
SHOTS = {}


def shot(**kw):
    def deco(fn):
        SHOTS[fn.__name__] = (fn, kw)
        return fn
    return deco


@shot(eye=(.62, -1.15, .58), at=(0, 0, .155))
def desk_front():
    desk()


@shot(eye=(0, -1.25, .30), at=(0, 0, .16), size=(1500, 1250))
def desk_straight():
    desk(radio="prc77", colour="olive")


@shot(eye=(-.75, 1.15, .62), at=(0, 0, .155))
def desk_back():
    desk()


@shot(size=(1600, 1100), eye=(.42, -.62, .30), at=(.055, -.20, .085), lens=62)
def desk_handset():
    desk(colour="olive")


@shot(size=(2400, 900), eye=(0, -3.6, 1.0), at=(0, 0, .14), lens=56)
def desk_radios():
    for i, k in enumerate([None, "prc77", "prc117f", "sem70", "prc152", "prc148"]):
        desk(-1.35 + i * .54, radio=k)


@shot(size=(2000, 1500), eye=(0, -3.0, 2.0), at=(0, .42, .10), lens=56)
def desk_looks():
    for i, c in enumerate(("gray", "olive", "black", "sand")):
        for j, w in enumerate(("new", "light", "weathered")):
            desk(-.84 + i * .56, j * .62, colour=c, wear=w, radio=("prc117f", "prc77", "prc152")[j])


@shot(size=(2000, 900), eye=(0, -2.2, .7), at=(0, 0, .14), lens=50)
def desk_lods():
    for i in range(3):
        desk(-.56 + i * .56, lod=i)


@shot(size=(1900, 1200), eye=(.25, -2.15, 1.25), at=(.0, 0, .30), lens=52)
def case_hero():
    case(-.37, .05, 24, lid=0)
    case(.33, 0, 24, radio="prc152")


@shot(size=(1800, 1300), eye=(.28, -.75, 1.25), at=(0, .02, .42), lens=48)
def case_inside():
    case(radio="sem70")


@shot(size=(2000, 1400), eye=(0, -2.6, 2.9), at=(0, .25, .25), lens=50)
def case_radios():
    for i, k in enumerate([None, "prc77", "prc117f", "sem70", "prc152", "prc148"]):
        case(-.78 + (i % 3) * .78, (i // 3) * 1.0, radio=k)


@shot(size=(2000, 1300), eye=(0, -3.4, 1.9), at=(0, .45, .22), lens=52)
def case_looks():
    for i, c in enumerate(("gray", "olive", "black", "sand")):
        for j, w in enumerate(("new", "light", "weathered")):
            case(-.95 + i * .62, j * .8, 18, colour=c, wear=w, lid=0)


@shot(size=(1700, 1200), eye=(-1.35, 1.25, .95), at=(0, 0, .28), lens=50)
def case_back():
    case(lid=0)
    case(-.75, .2, 0)


@shot(size=(910, 512), eye=(.55, -1.75, 1.15), at=(0, .04, .30), lens=50, preview=True)
def preview_relay_case():
    case(a=14)


@shot(size=(1500, 1500), eye=(1.55, -2.9, 1.75), at=(-.02, -.25, .92), lens=50)
def mast_full():
    cabinet("mast_cabinet")


@shot(size=(1800, 1300), eye=(.42, -1.95, 1.62), at=(-.08, -.35, 1.25), lens=50)
def mast_close():
    cabinet("mast_cabinet", radios=("sem70",))


@shot(size=(2000, 1200), eye=(0, -3.6, 1.9), at=(0, 0, 1.12), lens=48)
def mast_looks():
    for i, (c, w) in enumerate((("gray", "new"), ("olive", "light"), ("black", "weathered"), ("sand", "weathered"))):
        cabinet("mast_cabinet", -1.2 + i * .8, 0, -12, colour=c, wear=w, door=0)


@shot(size=(1500, 1300), eye=(-1.35, 1.75, 1.75), at=(0, -.2, 1.15), lens=50)
def mast_back():
    cabinet("mast_cabinet", door=0)


@shot(size=(2200, 1000), eye=(.35, -3.3, 1.7), at=(0, -.3, 1.22), lens=62)
def mast_radios():
    for i, k in enumerate((None, "prc77", "prc152", "prc148")):
        cabinet("mast_cabinet", -1.35 + i * .95, 0, 0, radios=(k,))


@shot(size=(1400, 1600), eye=(1.15, -2.9, 1.55), at=(-.10, -.05, .62), lens=52)
def tower_full():
    cabinet("tower_cabinet", radios=TOWER)


@shot(size=(1700, 1300), eye=(.30, -1.75, 1.15), at=(-.02, 0, .72), lens=48)
def tower_close():
    cabinet("tower_cabinet", radios=("prc117f", "prc152", "prc77"), colour="olive")


@shot(size=(2000, 1300), eye=(0, -4.6, 1.9), at=(0, 0, .62), lens=55)
def tower_looks():
    for i, (c, w) in enumerate((("gray", "weathered"), ("olive", "light"), ("black", "light"), ("sand", "new"))):
        cabinet("tower_cabinet", -1.35 + i * .9, 0, -14, colour=c, wear=w, door=0, radios=TOWER)


@shot(size=(2200, 1300), eye=(0, -4.2, 2.1), at=(0, 0, .62), lens=48)
def all_housings():
    desk(-1.55, -.25, 12)
    case(-.85, -.25, 14, radio="prc77")
    cabinet("mast_cabinet", .10, 0)
    cabinet("tower_cabinet", 1.25, -.1, radios=TOWER)


@shot(size=(910, 512), eye=(.95, -2.5, 1.75), at=(-.04, -.25, 1.02), lens=44, preview=True)
def preview_mast_cabinet():
    cabinet("mast_cabinet")


@shot(size=(910, 512), eye=(.95, -2.7, 1.45), at=(-.10, -.05, .64), lens=44, preview=True)
def preview_tower_cabinet():
    cabinet("tower_cabinet", radios=TOWER)


# the editor's preview pictures go straight into the addon
@shot(size=(910, 512), eye=(.80, -1.40, .60), at=(0, 0, .155), lens=60, preview=True)
def preview_desk_station():
    desk()


def main():
    os.makedirs(OUT, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "BLENDER_EEVEE"
    w = sc.world = bpy.data.worlds.new("world")
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = (.62, .65, .70, 1)
    w.node_tree.nodes["Background"].inputs[1].default_value = .9
    sc.eevee.use_raytracing = True
    sc.eevee.taa_render_samples = 64
    sc.view_settings.view_transform = "AgX"
    sc.view_settings.look = "AgX - Medium High Contrast"
    for n, (fn, kw) in SHOTS.items():
        if ONLY and not any(n.startswith(o) for o in ONLY):
            continue
        kw = dict(kw)
        preview = kw.pop("preview", False)
        stage(**kw)
        fn()
        sc.render.filepath = os.path.join(OUT, n + ".png")
        bpy.ops.render.render(write_still=True)
        if preview:
            im = bpy.data.images.load(sc.render.filepath)
            im.scale(455, 256)
            im.file_format, im.filepath_raw = "JPEG", os.path.join(DATA, n + ".jpg")
            im.save()
        print("SHOT", n)


main()
