"""
The items and models of the housings. Sizes in metres, axes as in geo.py (front = -y, viewer's right = +x).

Atlases: metal (desk station, the front plates for radios), case (the plastic relay case), cabinet (mast and tower
cabinet with their trays), radios (stand-ins), box (the connector box at a radio tower).
"""

import json
import math

from mathutils import Matrix, Vector

import cable
from geo import Item, place, rrect

RADIOS = ["prc77", "prc117f", "sem70", "prc152", "prc148"]
# width, height, depth of the radios as they stand on their own (handhelds upright)
SIZE = {"prc117f": (.27, .085, .31), "prc77": (.292, .10, .30), "sem70": (.333, .114, .323), "prc152": (.075, .23, .05),
        "prc148": (.07, .21, .042)}
HANDHELD = ("prc152", "prc148")

PLATE = (.37, .135)      # front plate of a radio slot
RECESS = .05             # depth of the hole behind it
# the hole for ACRE2's own models, cut to their fronts (measured): no gap beside the radio. The SEM 70 is wider on the left
WINDOW = {"prc77": (-.1475, .1475, -.0505, .0505), "sem70": (-.1675, .1555, -.0500, .0500)}
SINK = {"prc77": .020, "sem70": .014}   # these two have a guard frame around the front, it may stand out a little less

items = {}


def item(name, atlas, density=1.0):
    it = items[name] = Item(name, atlas, density)
    return it


# ---------- small shared parts ----------

def small_parts(atlas):
    """Screws, knobs and sockets, once per atlas (an item can only use its own atlas' texture)."""
    s = item(f"screw_{atlas}", atlas, 1.6)          # pan head with a slot, on a washer
    s.cyl(.0050, .0026, (0, -.0013, 0), "galv", "-y", 8, .0040, "+")
    s.quad([(-.0030, -.00275, -.0026), (-.0021, -.00275, -.0033), (.0030, -.00275, .0026), (.0021, -.00275, .0033)], (0, -1, 0), "dark")
    k = item(f"knob_{atlas}", atlas, 1.3)
    k.cyl(.0130, .0025, (0, -.00125, 0), "black", "-y", 16, .0125, "+")
    k.cyl(.0108, .0135, (0, -.0092, 0), "black", "-y", 16, .0098, "+")
    k.cyl(.0070, .0010, (0, -.0163, 0), "black", "-y", 12, None, "+")
    for a in range(0, 360, 45):                     # grip ribs
        with k.at((0, 0, 0), (0, a, 0)):
            k.box((.0022, .0115, .0016), (0, -.0090, .0106), "black", skip=("+y", "-z"))
    k.box((.0016, .0012, .0060), (0, -.0166, .0072), "white", skip=("+y",))
    c = item(f"socket_{atlas}", atlas, 1.3)
    c.cyl(.013, .004, (0, -.002, 0), "galv", "-y", 12, .0125, "+")
    c.cyl(.0095, .009, (0, -.0085, 0), "galv", "-y", 12, None, "+")
    c.cyl(.0058, .0012, (0, -.0133, 0), "dark", "-y", 8, None, "+")
    t = item(f"toggle_{atlas}", atlas, 1.3)
    t.cyl(.0088, .0030, (0, -.0015, 0), "galv", "-y", 6, None, "+")
    t.cyl(.0060, .0060, (0, -.0045, 0), "galv", "-y", 12, .0055, "+")
    t.cyl(.0020, .016, (0, -.013, .003), "galv", "-y", 8, .0030, "+", rot=(70, 0, 0))
    f = item(f"flange_{atlas}", atlas, 1.5)         # round connector on a square flange
    f.box((.030, .0025, .030), (0, -.00125, 0), "galv", .0008, skip=("+y",), lod=2)
    for x in (-.0112, .0112):
        for z in (-.0112, .0112):
            f.cyl(.0021, .0012, (x, -.0030, z), "dark", "-y", 8, .0018, "+")
    f.cyl(.0112, .013, (0, -.0090, 0), "galv", "-y", 16, None, "+", lod=2)
    f.cyl(.0118, .0025, (0, -.0140, 0), "galv", "-y", 16, None, "+-")
    f.cyl(.0088, .0006, (0, -.0158, 0), "dark", "-y", 14, None, "+")
    for a in range(6):
        q = math.radians(60 * a)
        f.cyl(.0009, .0014, (.0050 * math.cos(q), -.0166, .0050 * math.sin(q)), "galv", "-y", 6, None, "+")
    n = item(f"nsocket_{atlas}", atlas, 1.5)        # antenna socket with its thread
    n.box((.026, .0025, .026), (0, -.00125, 0), "galv", .0008, skip=("+y",), lod=2)
    for x in (-.0095, .0095):
        for z in (-.0095, .0095):
            n.cyl(.0020, .0012, (x, -.0030, z), "dark", "-y", 8, .0017, "+")
    n.cyl(.0080, .0165, (0, -.0107, 0), "galv", "-y", 16, None, "+", lod=2)
    for j in range(4):
        n.cyl(.0086, .0012, (0, -.0085 - j * .0027, 0), "galv", "-y", 16, None, "+-")
    n.cyl(.0060, .0005, (0, -.0192, 0), "dark", "-y", 12, None, "+")
    n.cyl(.0016, .0030, (0, -.0205, 0), "galv", "-y", 8, None, "+")
    w = item(f"fuse_{atlas}", atlas, 1.5)           # fuse holder
    w.cyl(.0090, .0030, (0, -.0015, 0), "black", "-y", 6, None, "+")
    w.cyl(.0070, .0110, (0, -.0085, 0), "black", "-y", 14, .0064, "+")
    w.box((.0090, .0005, .0014), (0, -.0142, 0), "dark", skip=("+y",))
    e = item(f"earth_{atlas}", atlas, 1.5)          # earth stud with a wing nut
    e.cyl(.0100, .0016, (0, -.0008, 0), "galv", "-y", 14, None, "+")
    e.cyl(.0028, .0240, (0, -.0120, 0), "galv", "-y", 8, None, "+")
    e.cyl(.0062, .0070, (0, -.0070, 0), "galv", "-y", 12, .0050, "+")
    for s_ in (-1, 1):
        e.box((.0110, .0022, .0085), (s_ * .0090, -.0095, .0012), "galv", .0008, (0, s_ * -20, 0))


def screws(it, w, h, inset=.009, y=0.0, z=0.0):
    for x in (-1, 1):
        for s in (-1, 1):
            it.use(items["screw_" + it.atlas], (x * (w / 2 - inset), y, z + s * (h / 2 - inset)))


def data_plate(name, atlas, lines, w=.072, h=.036, mat="alu", density=2.2):
    """A riveted plate with text, the first line larger."""
    p = item(name, atlas, density)
    p.box((w, .0012, h), (0, -.0006, 0), mat, .0004, skip=("+y",), lod=2)
    if mat == "alu":
        for x in (-1, 1):
            p.cyl(.0017, .0010, (x * (w / 2 - .0040), -.0017, 0), "galv", "-y", 8, .0012, "+")
    step = (h - .006) / len(lines)
    for k, s in enumerate(lines):
        p.text(s, (0, -.0012, h / 2 - .003 - step * (k + .5)), min(step * .74, .0085 if k == 0 else .0062, (w - .014) / len(s) / .47))
    return p


def plate_with_window(it, win, depth, mat="plate", back="dark", lod=3):
    """The slot's front plate at y = 0 with a hole win = (x0, x1, z0, z1) that goes in by depth."""
    w, h = PLATE
    b = .0012
    o = [(-w / 2 + b, 0, -h / 2 + b), (w / 2 - b, 0, -h / 2 + b), (w / 2 - b, 0, h / 2 - b), (-w / 2 + b, 0, h / 2 - b)]
    e = [(-w / 2, .004, -h / 2), (w / 2, .004, -h / 2), (w / 2, .004, h / 2), (-w / 2, .004, h / 2)]
    i = [(win[0], 0, win[2]), (win[1], 0, win[2]), (win[1], 0, win[3]), (win[0], 0, win[3])]
    r = [(p[0], depth, p[2]) for p in i]
    out = ((0, 0, -1), (1, 0, 0), (0, 0, 1), (-1, 0, 0))
    for k in range(4):
        j = (k + 1) % 4
        it.quad([o[k], o[j], i[j], i[k]], (0, -1, 0), mat, lod)
        it.quad([o[k], o[j], e[j], e[k]], out[k], mat, 1)
        # the hole's walls: painted in front, so there's no black gap around a radio that is a little smaller
        f = [(p[0], min(.014, depth), p[2]) for p in (i[k], i[j])]
        it.quad([i[k], i[j], f[1], f[0]], tuple(-c for c in out[k]), mat, lod)
        it.quad([f[0], f[1], r[j], r[k]], tuple(-c for c in out[k]), back, lod)
    it.quad(r, (0, -1, 0), back, lod)
    screws(it, w, h)


# ---------- slot mounts: one front plate per radio, all the same size ----------

def slot_mounts():
    e = item("mount_empty", "metal", 1.5)
    plate_with_window(e, (-.1665, .1665, -.056, .056), RECESS)
    for x in (-.12, .12):
        e.box((.016, RECESS - .004, .008), (x, RECESS / 2, -.052), "galv", .001, skip=("+y", "-z"), lod=2)
    e.box((.09, .02, .03), (0, RECESS - .01, 0), "black", .002, skip=("+y",), lod=2)
    e.cyl(.006, .006, (-.03, RECESS - .023, 0), "galv", "-y", 10, None, "+")
    e.cyl(.006, .006, (.03, RECESS - .023, 0), "galv", "-y", 10, None, "+")
    for k in ("prc77", "prc117f", "sem70"):
        w, h, _ = SIZE[k]
        m = item("mount_" + k, "metal", 1.5)
        plate_with_window(m, WINDOW.get(k, (-w / 2 - .002, w / 2 + .002, -h / 2 - .002, h / 2 + .002)), RECESS)
        if k != "sem70":   # wing nuts that hold the radio
            for x in (-1, 1):
                m.cyl(.007, .012, (x * (w / 2 + .017), -.006, 0), "galv", "-y", 10, .006, "+", lod=2)
                m.box((.004, .009, .024), (x * (w / 2 + .017), -.013, 0), "galv", .001)
        m.box((.05, .018, .022), (w * .2, RECESS - .009, 0), "black", .002, skip=("+y",))
    for k in HANDHELD:
        w, h = SIZE[k][1] + .05, SIZE[k][0] + .014
        cx = -.028
        m = item("mount_" + k, "metal", 1.5)
        plate_with_window(m, (cx - w / 2, cx + w / 2, -h / 2, h / 2), .035)
        for s in (-1, 1):   # clips above and below the battery
            m.box((.034, .026, .006), (cx + .07, -.006, s * (SIZE[k][0] / 2 + .0035)), "black", .0015, lod=2)
        # short antenna cable from the radio's top (on the left) into the plate
        x = cx + .018 - SIZE[k][1] / 2
        m.tube([(x - .012, .009, .024), (x - .024, .006, .020), (x - .027, .004, .0), (x - .022, .012, -.018), (x - .020, .034, -.022)], .0032, "cable", 6, 3)
        m.use(items["knob_metal"], (.148, 0, .028))
        m.use(items["flange_metal"], (.148, 0, -.028))
        m.ticks((.148, 0, .028), .0165)
        m.text("VOLUME", (.148, 0, .051), .0070)
        m.text("DATA", (.148, 0, -.006), .0070)


# ---------- desk station ----------

DESK = (.40, .36, .304)   # without the feet
DESK_FEET = .012


def desk_items():
    W, D, H = DESK
    data_plate("desk_plate", "metal", ["RADIO SET, DESK STATION", "SUPPLY  24 V DC  6 A", "WEIGHT  25 KG", "SERIAL NO.  0417"], .080, .042)
    data_plate("desk_warning", "metal", ["CAUTION", "DISCONNECT POWER BEFORE OPENING"], .120, .024, "yellow")
    b = item("desk_body", "metal", 1.0)
    b.hollow((W, D, H), .0140, .014, (0, 0, 0), "paint", "dark", .003)
    for s, r in ((1, (0, 0, 0)), (-1, (0, 0, 180))):
        with b.at((0, 0, 0), (0, 0, 0)):
            x = s * W / 2
            b.box((.0025, .176, .036), (x + s * .00125, .180, .205), "paint", .0010, lod=2)       # grip on its plate
            b.tube([(x, .115, .205), (x + s * .022, .121, .205), (x + s * .028, .135, .205), (x + s * .028, .225, .205),
                    (x + s * .022, .239, .205), (x, .245, .205)], .0058, "black", 8, 3, lod=2)
            b.hands((x + s * .02, .180, .205), .06)
            for y in (.115, .245):
                b.box((.008, .020, .024), (x + s * .0060, y, .205), "galv", .0015, lod=2)
            for y in (.100, .260):
                b.use(items["screw_metal"], (x + s * .0025, y, .205), (0, 0, s * 90))
            b.box((.0006, .122, .102), (x + s * .0002, .18, .096), "dark", lod=1)
            for j in range(9):   # cooling slots
                b.box((.0052, .13, .0070), (x + s * .0013, .18, .050 + j * .0115), "paint", .0014, (0, s * 32, 0), lod=2)
            for y in (.030, D / 2, D - .030):       # the cover's screws, and the fold where it sits on the frame
                b.use(items["screw_metal"], (x, y, H - .018), (0, 0, s * 90))
                b.use(items["screw_metal"], (x, y, .014), (0, 0, s * 90))
            b.box((.0008, D - .008, .0016), (x + s * .0002, D / 2, .0270), "dark")
            if s > 0:
                b.use(items["desk_plate"], (x, .070, .105), (0, 0, 90), lod=2)
                b.use(items["earth_metal"], (x, .310, .050), (0, 0, 90))
                b.text("GND", (x + .0002, .310, .070), .0080, (90, 0, 90))
    # back: power, antenna, fuse, a plate
    y = D
    b.box((.30, .004, .084), (0, y + .002, .062), "plate", .001, skip=("-y",), lod=2)
    with b.at((0, y + .004, .062), (0, 0, 180)):
        b.use(items["nsocket_metal"], (-.112, 0, -.006), lod=2)
        b.use(items["flange_metal"], (-.056, 0, -.006), lod=2)
        b.use(items["flange_metal"], (.002, 0, -.006), lod=2)
        for x in (.048, .076):
            b.use(items["fuse_metal"], (x, 0, -.006))
        b.use(items["toggle_metal"], (.112, 0, -.006))
        screws(b, .30, .084, .007)
        for x, t in ((-.112, "ANTENNA"), (-.056, "DC 24 V"), (.002, "REMOTE"), (.062, "FUSE 6A"), (.112, "POWER")):
            b.text(t, (x, 0, .022), .0080)
    b.box((.26, .006, .118), (0, y + .003, .200), "black", .0015, skip=("-y",), lod=2)          # heat sink
    for j in range(13):
        b.box((.0034, .022, .112), (-.120 + j * .020, y + .016, .200), "black", .0007, skip=("-y",), lod=2)
    with b.at((0, y, 0), (0, 0, 180)):
        b.use(items["desk_warning"], (0, 0, .122), lod=2)
    # rails behind the front plates, with their row of holes
    for s in (-1, 1):
        b.box((.016, .0025, H - .03), (s * (W / 2 - .0215), .0105, H / 2), "galv", .0006, skip=("+y",), lod=2)

    f = item("foot", "metal", .7)
    f.cyl(.0150, .012, (0, 0, .006), "rubber", "-z", 14, .0125, "", lod=2)

    # fixed unit below: speaker on the left, two knobs and the lamp, the handset's cradle on the right
    c = item("desk_comm", "metal", 1.5)
    w, h = PLATE
    c.box((w, .004, h), (0, .002, 0), "plate", .0012, skip=("+y",), lod=3)
    screws(c, w, h)
    sx = -.118
    c.cyl(.0560, .0035, (sx, -.00175, 0), "plate", "-y", 28, .0545, "", lod=2)
    for a in (45, 135, 225, 315):
        q = math.radians(a)
        c.use(items["screw_metal"], (sx + .0605 * math.cos(q), 0, .0605 * math.sin(q)))
    c.cyl(.049, .001, (sx, -.0008, 0), "dark", "-y", 24, None, "+", lod=3)
    for i in range(7):
        z = -.036 + i * .012
        c.box((2 * (.051 ** 2 - z * z) ** .5, .0035, .0046), (sx, -.003, z), "plate", .0008, skip=("+y",), lod=2)
    c.use(items["knob_metal"], (-.040, 0, .026))
    c.ticks((-.040, 0, .026), .0165)
    c.use(items["toggle_metal"], (-.040, 0, -.014))
    c.text("VOLUME", (-.040, 0, .050), .0078)
    c.text("SPEAKER", (-.040, 0, .0005), .0068)
    c.text("OFF", (-.040, 0, -.0285), .0064)
    c.cyl(.0070, .004, (-.040, -.0020, -.045), "galv", "-y", 14, .0060, "", lod=1)
    c.text("ON", (-.0565, 0, -.045), .0064)
    c.hands((-.040, 0, .015), .030)
    c.hands((.078, -.02, .022), .060)
    # cradle: a flat base with raised cheeks at both ends, open in the middle for the fingers
    with c.at((.078, 0, .022)):
        c.box((.191, .010, .053), (0, -.005, 0), "black", .0018, skip=("+y",), lod=3)
        for q in (-1, 1):
            for z in (-1, 1):
                c.prism([(q * .032, -.009), (q * .050, -.0235), (q * .0955, -.0235), (q * .0955, -.009)],
                        *sorted((z * .0235, z * .0265)), "black", lod=2)
            c.box((.003, .012, .047), (q * .094, -.0145, 0), "black", skip=("+y",), lod=2)
    c.use(items["flange_metal"], (-.006, 0, -.046))

    hs = item("handset", "metal", 1.2)
    hs.hands((.078, -.045, .022), .060)
    with hs.at((.078, 0, .022)):
        # a flat slab with bevelled edges: the back slopes down to both ends, the ends reach into the cradle.
        # stations along it: x, how far the back and the inside stand off the plate, half width
        st = [(.0915, .0285, .0150, .0205), (.0895, .0315, .0115, .0225), (.0480, .0450, .0115, .0225), (.0400, .0450, .0280, .0225)]
        loops = []
        for x, f, b, hw in [(-x, f, b, hw) for x, f, b, hw in st] + st[::-1]:
            loops.append([(x, -b, -hw + .002), (x, -b - .002, -hw), (x, -f + .0095, -hw), (x, -f, -hw + .0085),
                          (x, -f, hw - .0085), (x, -f + .0095, hw), (x, -b - .002, hw), (x, -b, hw - .002)][::-1])
        hs.loft(loops, "black", True, True, False, 3)
        hs.cyl(.0052, .012, (.0965, -.0215, 0), "rubber", "x", 8, .0040, "+")                        # cord relief
    # coiled cord from the handset's end down and back to the socket
    hs.cyl(.0105, .010, (-.006, -.0205, -.046), "galv", "-y", 14, .0098, "+")
    hs.cyl(.0062, .010, (-.006, -.0285, -.046), "rubber", "-y", 10, .0045, "+")
    n, turns, x0, x1 = 6, 13, .016, .146
    coil = [(x0 + (x1 - x0) * q / (n * turns), -.0235 + .0068 * math.sin(2 * math.pi * q / n), -.0505 - .0068 * math.cos(2 * math.pi * q / n))
            for q in range(n * turns + 1)]
    hs.tube([(-.006, -.031, -.046), (-.004, -.037, -.0475), (.004, -.036, -.054), (.011, -.029, -.057), coil[0]], .0025, "cable", 5, 3)
    hs.tube(coil, .0027, "cable", 5, 1)
    hs.tube([coil[-1], (.155, -.0235, -.0565), (.168, -.0225, -.048), (.1795, -.022, -.022), (.1825, -.0215, .006), (.1800, -.0215, .020), (.1745, -.0215, .022)],
            .0025, "cable", 5, 3)


def mounts_at(model, slot, m, kinds, prefix="mount_", empty=True):
    """Puts all mounts of one slot into the model, each with its own selection (shown by an animation)."""
    for k in (["empty"] if empty else []) + kinds:
        model["parts"].append((prefix + k, m, [f"mount_{slot}_{k}"]))


def slot_points(model, slot, m, frames):
    """Memory points for the radio of each kind in this slot: its origin, plus one point ahead and one above it, so a
    script can turn the radio the same way. frames: {kind: matrix relative to m}."""
    for k, f in frames.items():
        t = m @ f
        name = f"slot_{slot}_{k}"
        o = t.translation
        model["points"][name] = o
        model["points"][name + "_dir"] = o + t.to_3x3() @ Vector((0, -.1, 0))
        model["points"][name + "_up"] = o + t.to_3x3() @ Vector((0, 0, .1))


def plate_frames(sink=True):
    """Where a radio sits relative to its front plate."""
    fr = {k: place((0, -.004 + (SINK.get(k, 0) if sink else 0), 0)) for k in ("prc77", "prc117f", "sem70")}
    for k in HANDHELD:
        fr[k] = place((-.010, -.014, 0), (0, -90, 0))
    return fr


def new_model(name, **kw):
    return dict(name=name, parts=[], points={}, geo=[], shadow=[], mass=10, **kw)


def desk_model():
    W, D, H = DESK
    m = new_model("desk_station")
    base = place((0, -D / 2, DESK_FEET))
    p = m["parts"]
    p.append(("desk_body", base, []))
    for x in (-.16, .16):
        for y in (.04, D - .04):
            p.append(("foot", base @ place((x, y, -DESK_FEET)), []))
    comm = base @ place((0, .003, .0140 + .0010 + PLATE[1] / 2))
    slot = base @ place((0, .003, H - .0140 - .0010 - PLATE[1] / 2))
    p.append(("desk_comm", comm, []))
    p.append(("handset", comm, ["handset"]))
    p.append(("lamp", comm @ place((-.040, -.004, -.045)), ["lamp"]))
    mounts_at(m, 1, slot, RADIOS)
    slot_points(m, 1, slot, plate_frames())
    pt = m["points"]
    for name, q in {"speaker": (-.118, -.02, 0), "handset_point": (.078, -.055, .022), "switch": (-.040, -.02, -.014), "lamp_point": (-.040, -.006, -.045)}.items():
        pt[name] = comm @ Vector(q)
    pt["antenna"] = base @ Vector((.112, D + .025, .056))
    pt["action"] = base @ Vector((0, 0, H / 2))
    m["geo"] = [((W, D, H + DESK_FEET), (0, 0, (H + DESK_FEET) / 2), "")]
    m["shadow"] = [((W - .02, D - .02, H - .02), (0, 0, H / 2 + DESK_FEET), "")]
    m["mass"] = 25
    return m


# ---------- relay case ----------

CASE = (.49, .215, .405)     # body without feet and lid
CASE_FEET, CASE_LID, CASE_WALL, CASE_R = .012, .058, .012, .032
CASE_PANEL = .030            # the panel with the slot lies this far below the rim: high enough to read the radio standing
CASE_OPEN = cable.OPEN       # degrees
CASE_LINER = CASE_LID - .016 # the lid's inside, above the rim
TALK, TALK_X, TALK_SINK = .88, .100, .012    # the handset in the lid: size against the desk station's, place, how deep it is
#                              sunk into the lid: less, and the handles of the AN/PRC-117F hit it
SPEAKER_X, CARD_X = -.140, -.034


def case_items():
    W, D, H = CASE
    data_plate("case_plate", "case", ["RADIO STATION", "SUPPLY  24 V DC  10 A", "WEIGHT  12 KG", "SERIAL NO.  0082"], .078, .044)
    T, R = CASE_WALL, CASE_R

    def loop(extra, z, inner=False):
        return rrect(W + extra, D + extra, (R - T if inner else R) + (0 if inner else extra / 2), z, 4)

    b = item("case_body", "case", 1.0)
    # from the floor up the outside, over the rim and down the inside
    b.loft([loop(-.040, 0), loop(-.016, .012), loop(0, H - .056), loop(.012, H - .053), loop(.012, H - .029), loop(.024, H - .026),
            loop(.024, H - .003), loop(.018, H), loop(-2 * T, H, True), loop(-2 * T, H - .080, True)], "plastic", True, False)
    for s in (-1, 1):
        for x in (-.2, -.115, .115, .2):
            b.box((.016, .016, H - .075), (x, s * (D / 2 - .004), (H - .075) / 2 + .012), "plastic", .004, skip=("-y" if s > 0 else "+y",), lod=2)
        for x in (-.17, .17):
            b.box((.05, .03, .014), (x, s * .068, -.005), "rubber", .003, skip=("+z",), lod=2)
    # front: fan grille, carry handle, lower half of the latches, power socket
    with b.at((0, -D / 2 + .003, H * .46)):
        b.box((.105, .014, .105), (0, -.003, 0), "black", .004, skip=("+y",), lod=3)
        b.cyl(.044, .001, (0, -.0102, 0), "dark", "-y", 20, None, "+", lod=2)
        for q in (.016, .029, .042):
            n = 20 if q > .02 else 12
            b.tube([(q * math.cos(2 * math.pi * k / n), -.0125, q * math.sin(2 * math.pi * k / n)) for k in range(n + 1)], .0017, "black", 4, 1)
        for a in (0, 45, 90, 135):
            b.box((.088, .003, .003), (0, -.0125, 0), "black", rot=(0, a, 0), lod=2)
        b.cyl(.012, .005, (0, -.0125, 0), "black", "-y", 12, .011, "+", lod=2)
        screws(b, .105, .105, .008, -.010)
    y, z = -D / 2, H - .088
    b.tube([(-.066, y, z), (-.064, y - .020, z - .002), (-.050, y - .027, z - .004), (.050, y - .027, z - .004), (.064, y - .020, z - .002), (.066, y, z)],
           .0075, "black", 8, 3, lod=2)
    for x in (-.066, .066):
        b.box((.026, .010, .030), (x, y - .003, z), "black", .003, skip=("+y",), lod=2)
    for x in (-.155, .155):
        b.box((.042, .014, .052), (x, y - .016, H - .030), "black", .003, lod=2)
        b.box((.034, .008, .020), (x, y - .025, H - .045), "black", .002)
    b.use(items["flange_case"], (.160, y + .003, H * .30), lod=2)
    b.text("DC 24 V", (.160, y + .0030, H * .30 + .026), .0095)
    b.cyl(.0115, .006, (.160, y, H * .56), "black", "-y", 12, .0105, "+", lod=2)       # pressure valve
    b.cyl(.0070, .003, (.160, y - .0045, H * .56), "galv", "-y", 6, None, "+")
    b.use(items["case_plate"], (-.160, y + .0015, H * .42), lod=2)
    b.hands((0, y - .02, z), .07)
    b.splash = (0, .16)
    for x in (-.155, .155):
        b.hands((x, y - .02, H - .04), .035)
    for x in (-.045, .045):      # eyes for padlocks
        b.box((.020, .020, .006), (x, y - .016, H - .012), "plastic", .0015, skip=("+y",), lod=2)
        b.cyl(.0038, .0005, (x, y - .019, H - .0152), "dark", "-z", 8, None, "+")
    # left side: two antenna sockets, two spare ones under caps
    with b.at((-W / 2 + .003, 0, 0), (0, 0, -90)):
        b.box((.130, .006, .150), (0, -.003, .215), "black", .003, skip=("+y",), lod=2)
        for x, z in ((-.032, .250), (.032, .250)):
            b.use(items["nsocket_case"], (x, -.006, z), lod=2)
        for x, z in ((-.032, .175), (.032, .175)):
            b.box((.036, .018, .036), (x, -.014, z), "rubber", .005, skip=("+y",), lod=2)
        screws(b, .130, .150, .008, -.006, .215)
        for x, t in ((-.032, "ANT 1"), (.032, "ANT 2")):
            b.text(t, (x, -.006, .274), .0100)
        b.text("SPARE", (0, -.006, .200), .0085)
    # back: hinge
    for x in (-.13, .13):
        b.box((.070, .012, .030), (x, D / 2 + .010, H - .018), "black", .002, lod=2)
        b.cyl(.0075, .070, (x, D / 2 + .016, H), "black", "x", 10)

    # the panel around the slot, with the service strip on the right
    q = item("case_panel", "case", 1.3)
    iw, idp = W - 2 * T, D - 2 * T
    mx, (mw, mh) = -iw / 2 + PLATE[0] / 2 + .008, PLATE
    x0, x1 = mx - mw / 2 + .002, mx + mw / 2 - .002
    with q.at((0, 0, H - CASE_PANEL), (-90, 0, 0)):
        for a0, a1, c0, c1 in ((-iw / 2, x0, -idp / 2, idp / 2), (x1, iw / 2, -idp / 2, idp / 2), (x0, x1, -idp / 2, -mh / 2 + .002), (x0, x1, mh / 2 - .002, idp / 2)):
            q.quad([(a0, .0045, c0), (a1, .0045, c0), (a1, .0045, c1), (a0, .0045, c1)], (0, -1, 0), "plate", 3)
        sx = (x1 + iw / 2) / 2 + .001
        with q.at((sx, 0, 0)):
            q.box((.076, .004, .175), (0, .002, 0), "plate", .001, skip=("+y",), lod=2)
            screws(q, .076, .175, .007)
            q.text("VOLUME", (0, 0, .0800), .0085)
            q.use(items["knob_case"], (0, 0, .0555))
            q.ticks((0, 0, .0555), .0165)
            q.text("SPEAKER", (0, 0, .0290), .0085)
            q.use(items["toggle_case"], (0, 0, .0120))
            q.text("ON", (.0205, 0, .0150), .0080)
            q.text("POWER", (0, 0, -.0110), .0085)
            q.use(items["toggle_case"], (0, 0, -.0290))
            q.cyl(.0062, .003, (.024, -.0015, -.0290), "black", "-y", 10, .0055, "")
            for x, t in ((-.017, "F1"), (.017, "F2")):
                q.use(items["fuse_case"], (x, 0, -.0580))
                q.text(t, (x, 0, -.0755), .0085)
    items["case_panel"].slot, items["case_panel"].strip = mx, sx

    # lid, made closed, its z = 0 on the rim
    h = CASE_LID
    d = item("case_lid", "case", 1.0)
    d.loft([loop(-2 * T, h - .012, True), loop(-2 * T, 0, True), loop(.018, 0), loop(.024, .003), loop(.024, .018), loop(0, .021), loop(-.012, h - .012),
            loop(-.036, h)], "plastic", True, True)
    d.splash = None
    for x in (-.155, .155):
        d.hands((x, -D / 2 - .02, .01), .035)
    # rubber seal in the lid's rim
    for s in (-1, 1):
        d.box((W - .070, .006, .003), (0, s * (D / 2 - .0005), -.0008), "rubber", .0010, skip=("+z",))
        d.box((.006, D - .070, .003), (s * (W / 2 - .0005), 0, -.0008), "rubber", .0010, skip=("+z",))
    for x in (-.2, -.115, .115, .2):
        d.box((.016, D - .05, .006), (x, 0, h + .001), "plastic", .002, skip=("-z",), lod=2)
    for x in (-.155, .155):
        d.box((.042, .014, .024), (x, -D / 2 - .016, .016), "black", .003, lod=2)
        d.box((.036, .004, .050), (x, -D / 2 - .0255, -.004), "black", .0015, lod=2)
    for x in (-.13, .13):
        d.box((.060, .012, .022), (x, D / 2 + .010, .014), "black", .002, lod=2)
    z = h - .012
    d.box((W - .07, D - .07, .004), (0, 0, z - .002), "liner", .001, skip=("+z",), lod=2)
    for x in (-.19, .19):
        for yy in (-.055, .055):
            d.cyl(.005, .003, (x, yy, z - .0055), "galv", "-z", 8, .0045, "+")


def case_lid_items():
    """What is in the lid: speaker, card and handset, and the cable from the case. y = away from the lid, z = up when the lid
    is open; only the cable is in the lid's own axes. Not part of case_lid, as the carried case is always closed."""
    s = item("case_speaker", "case", 1.2)        # flat: it lies above the radio's left handle
    s.cyl(.0600, .0035, (0, -.00175, 0), "black", "-y", 36, .0585, "", lod=3)
    s.cyl(.0585, .0005, (0, -.0034, 0), "black", "-y", 36, None, "+", lod=3)
    s.cyl(.0490, .0005, (0, -.0040, 0), "dark", "-y", 28, None, "+", lod=2)
    for i in range(7):
        z = -.0366 + i * .0122
        s.box((2 * (.0505 ** 2 - z * z) ** .5, .0030, .0046), (0, -.0050, z), "black", .0008, skip=("+y",), lod=2)
    for a in (45, 135, 225, 315):
        q = math.radians(a)
        s.use(items["screw_case"], (.0538 * math.cos(q), -.0036, .0538 * math.sin(q)))

    k = item("case_card", "case", 3.0)           # more texture than the rest, so it can be read
    k.box((.072, .001, .092), (0, -.0005, 0), "white", skip=("+y",), lod=2)
    for i, (t, size) in enumerate((("RADIO STATION", .0082), ("1 CONNECT ANTENNA", .0056), ("2 FIT RADIO", .0056), ("3 SET CHANNEL", .0056), ("4 SWITCH ON", .0056))):
        k.text(t, (0 if i == 0 else -.031, -.001, .032 - i * .0155 - (.002 if i else 0)), size, (90, 0, 0), "CENTER" if i == 0 else "LEFT")

    f = -TALK_SINK / TALK                        # the lid's inside in the handset's measures
    c = item("case_cradle", "case", 1.3)
    c.xf = Matrix.Scale(TALK, 4)
    c.box((.200, .003, .064), (0, f - .0005, 0), "black", .0012, skip=("+y",), lod=2)
    c.box((.191, .010, .053), (0, -.005, 0), "black", .0018, skip=("+y",), lod=3)
    for q in (-1, 1):
        for z in (-1, 1):
            c.prism([(q * .032, -.009), (q * .050, -.0235), (q * .0955, -.0235), (q * .0955, -.009)], *sorted((z * .0235, z * .0265)), "black", lod=2)
        c.box((.003, .012, .047), (q * .094, -.0145, 0), "black", skip=("+y",), lod=2)
    c.cyl(.0130, .006, (-.088, f - .003, -.0480), "galv", "-y", 14, .0125, "+")

    h = item("case_handset", "case", 1.2)        # the desk station's shape (desk_items), with a strap
    h.hands((0, -.045 * TALK, 0), .060)
    h.xf = Matrix.Scale(TALK, 4)
    st = [(.0915, .0285, .0150, .0205), (.0895, .0315, .0115, .0225), (.0480, .0450, .0115, .0225), (.0400, .0450, .0280, .0225)]
    loops = []
    for x, o, b, hw in [(-x, o, b, hw) for x, o, b, hw in st] + st[::-1]:
        loops.append([(x, -b, -hw + .002), (x, -b - .002, -hw), (x, -o + .0095, -hw), (x, -o, -hw + .0085),
                      (x, -o, hw - .0085), (x, -o + .0095, hw), (x, -b - .002, hw), (x, -b, hw - .002)][::-1])
    h.loft(loops, "black", True, True, False, 3)
    h.cyl(.0052, .012, (.0965, -.0215, 0), "rubber", "x", 8, .0040, "+")
    for z in (-1, 1):
        h.box((.020, .0320, .0014), (0, -.0300, z * .0240), "rubber", lod=2)
    h.box((.020, .0012, .0490), (0, -.0458, 0), "rubber", .0004, lod=2)
    h.box((.024, .0110, .0030), (0, f - .012, .0252), "galv", .0008, lod=2)
    h.cyl(.0105, .010, (-.088, f - .011, -.0480), "galv", "-y", 14, .0098, "+")
    h.cyl(.0062, .008, (-.088, f - .019, -.0480), "rubber", "-y", 10, .0045, "+")
    n, turns, x0, x1 = 6, 13, -.062, .072
    coil = [(x0 + (x1 - x0) * q / (n * turns), f - .0105 + .0068 * math.sin(2 * math.pi * q / n), -.0480 - .0068 * math.cos(2 * math.pi * q / n))
            for q in range(n * turns + 1)]
    h.tube([(-.088, f - .0215, -.048), (-.086, f - .0250, -.0485), (-.078, f - .0240, -.053), (-.069, f - .016, -.0555), coil[0]], .0025, "cable", 5, 3)
    h.tube(coil, .0027, "cable", 5, 1)
    h.tube([coil[-1], (.082, f - .0095, -.0535), (.095, f - .009, -.046), (.1050, f - .008, -.024), (.1075, -.0215, -.008), (.1060, -.0215, 0), (.1000, -.0215, 0)],
           .0025, "cable", 5, 3)

    g = item("case_gland", "case", 1.3)          # z = out of the surface
    g.cyl(.0105, .004, (0, 0, .002), "galv", "z", 6, None, "+", lod=2)
    g.cyl(.0085, .009, (0, 0, .0085), "black", "z", 14, .0070, "+", lod=2)
    g.cyl(.0052, .010, (0, 0, .0180), "rubber", "z", 10, .0042, "+")
    with open(cable.FILE) as fh:
        shapes = json.load(fh)
    for i, pts in enumerate(shapes):             # the shapes of the moving lid are only seen for a moment
        rest = i in (0, len(shapes) - 1)
        item(f"case_cable_{i}", "case", 1.0).tube(pts if rest else pts[::2], cable.RADIUS, "cable", 6, 1, lod=2 if rest else 1)


def case_model():
    """Selections: lid, handset (hangs on the lid), mount_1_<radio>, and cable_<n>: the cable's shape for that position of the
    lid, 0 = closed. The ones that don't fit it are moved down into the closed part of the case."""
    W, D, H = CASE
    m = new_model("relay_case")
    base = place((0, 0, CASE_FEET))
    p = m["parts"]
    p.append(("case_body", base, []))
    p.append(("case_panel", base, []))
    panel = base @ place((0, 0, H - CASE_PANEL), (-90, 0, 0))
    strip = panel @ place((items["case_panel"].strip, 0, 0))
    p.append(("lamp", strip @ place((.024, -.003, -.029)), ["lamp"]))
    slot = panel @ place((items["case_panel"].slot, 0, 0))
    mounts_at(m, 1, slot, RADIOS)
    slot_points(m, 1, slot, plate_frames(False))    # not deeper: the rim would hide the front
    lid = base @ place((0, 0, H))
    p.append(("case_lid", lid, ["lid"]))
    pt = m["points"]
    hinge = lid @ Vector((0, D / 2 + .016, 0))
    pt["lid_axis"], pt["lid_axis_end"] = hinge + Vector((.2, 0, 0)), hinge - Vector((.2, 0, 0))
    pt["lid_grip"] = lid @ Vector((0, -D / 2, .02))
    def inside(x, y=0, up=0.0):      # a place on the lid's inside, turned as case_lid_items has it
        return lid @ place((x, y, CASE_LINER + up), (90, 0, 0))
    p.append(("case_speaker", inside(SPEAKER_X), ["lid"]))
    p.append(("case_card", inside(CARD_X, -.008), ["lid"]))
    talk = inside(TALK_X, -.016, TALK_SINK)
    p.append(("case_cradle", talk, ["lid"]))
    p.append(("case_handset", talk, ["handset"]))
    p.append(("case_gland", lid @ place(cable.ON_LID, (180, 0, 0)), ["lid"]))
    p.append(("case_gland", lid @ place(cable.ON_PANEL), []))
    last = cable.STEPS - 1
    m["shown"] = {}
    for i in range(cable.STEPS):
        p.append((f"case_cable_{i}", lid, [f"cable_{i}"]))
        m["shown"][f"cable_{i}"] = ("lid", (i - .5) / last if i else None, (i + .5) / last if i < last else None)
    pt["cable_axis"] = Vector((0, 0, 0))
    pt["cable_axis_end"] = Vector((0, -.08, -.28))     # into the case, below the panel
    pt["speaker"] = inside(SPEAKER_X) @ Vector((0, -.02, 0))
    pt["handset_point"] = talk @ Vector((0, -.055 * TALK, 0))
    m["psel"] = {"lid_grip": ["lid"], "speaker": ["lid"], "handset_point": ["handset"]}
    m["child"] = {"handset": "lid"}
    m["turn"] = {"lid": CASE_OPEN}
    pt["switch"] = strip @ Vector((0, -.02, -.029))
    pt["lamp_point"] = strip @ Vector((.024, -.006, -.029))
    pt["antenna"] = base @ Vector((-W / 2 - .03, .032, .250))
    pt["antenna_2"] = base @ Vector((-W / 2 - .03, -.032, .250))
    pt["action"] = base @ Vector((0, 0, H * .6))
    body = ((W + .02, D + .02, H + CASE_FEET), (0, 0, (H + CASE_FEET) / 2), "")
    top = ((W + .02, D + .02, CASE_LID), (0, 0, CASE_FEET + H + CASE_LID / 2), "lid")
    m["geo"] = [body, top]
    # inside the visible shape, else the case shades itself
    m["shadow"] = [((W - .02, D - .02, H - .01), (0, 0, CASE_FEET + H / 2), ""), ((W - .02, D - .02, CASE_LID - .012), (0, 0, CASE_FEET + H + CASE_LID / 2 - .003), "lid")]
    m["mass"], m["fire"] = 12, "fire_plastic"
    return m


def case_item_model():
    """The closed case as an item in the inventory or on the ground: nothing inside, nothing that moves. An item has no
    animation sources, the game would write a line into its log for every animation of the model."""
    W, D, H = CASE
    m = new_model("relay_case_item")
    base = place((0, 0, CASE_FEET))
    m["parts"] += [("case_body", base, []), ("case_lid", base @ place((0, 0, H)), [])]
    height = H + CASE_LID
    m["geo"] = [((W + .02, D + .02, height + CASE_FEET), (0, 0, (height + CASE_FEET) / 2), "")]
    m["shadow"] = [((W - .02, D - .02, height - .012), (0, 0, CASE_FEET + height / 2 - .003), "")]
    m["mass"], m["fire"] = 12, "fire_plastic"
    return m


# ---------- radio cabinet: 1 to 5 racks in one model ----------

RIM, TRAY = .024, .030       # frame around the opening; height of a tray's floor above its shelf
DOOR_OPEN = 112              # degrees
# width, depth, height of the box, heights of the shelves (a slot each, counted from below), by the number of racks:
# the sizes only differ in height, 30 cm per rack, and grow upwards: one model holds them all, the game shows one
CABINETS = {n: (.56, .42, .60 if n == 1 else .52 + .30 * (n - 1), tuple(.170 + .30 * i for i in range(n))) for n in range(1, 6)}
MAST_GAP = .09               # from the box's back to the axis of the mast it hangs on
CABINET_LEG = .10
POST_LIFT = .85              # how much higher the box hangs on its own post than it stands on its feet


def trays():
    """Shock mounts that stand on a shelf, one per radio. Front edge at y = 0, the shelf at z = 0."""
    for k in [None, "prc77", "prc117f", "sem70"]:
        w, h, _ = SIZE[k] if k else (.30, .10, 0)
        t = item("tray_" + (k or "empty"), "cabinet", 1.5)
        for x in (-.11, .11):
            for y in (.05, .27):
                t.cyl(.015, .018, (x, y, .009), "rubber", "z", 10, None, "", lod=2)
        t.box((w + .046, .315, .012), (0, .1675, TRAY - .006), "galv", .002, lod=3)
        for s in (-1, 1):
            t.box((.005, .300, .034), (s * (w / 2 + .0075), .170, TRAY + .015), "galv", .001, skip=("-z",), lod=2)
            x = s * w * .36      # front clamps
            t.box((.020, .012, .026), (x, .001, TRAY + .003), "galv", .002, lod=2)
            t.cyl(.0085, .014, (x, -.012, TRAY + .002), "black", "-y", 10, .0075, "+")
        if not k:
            t.box((.09, .03, .035), (0, .300, TRAY + .0175), "black", .002, skip=("-z",), lod=2)
            for x in (-.026, .026):
                t.cyl(.006, .006, (x, .282, TRAY + .020), "galv", "-y", 10, None, "+")
    for k in HANDHELD:           # amplifier with a cradle beside it
        w, h, d = SIZE[k]
        t = item("tray_" + k, "cabinet", 1.5)
        for x in (-.12, .12):
            for y in (.05, .25):
                t.cyl(.015, .018, (x, y, .009), "rubber", "z", 10, None, "", lod=2)
        t.box((.310, .280, .012), (0, .150, TRAY - .006), "galv", .002, lod=3)
        t.box((.190, .235, .110), (-.055, .155, TRAY + .055), "plate", .004, skip=("-z",), lod=3)
        with t.at((-.055, .0375, TRAY)):
            for j in range(6):
                t.box((.085, .003, .005), (-.040, -.001, .045 + j * .009), "dark", skip=("+y",))
            t.use(items["knob_cabinet"], (.060, 0, .078))
            t.use(items["socket_cabinet"], (.060, 0, .030))
            t.text("VOL", (.060, 0, .095), .012)
            t.text("AMPLIFIER", (-.040, 0, .018), .013)
        cx = .100
        t.box((w + .024, .018, h * .66), (cx, .030 + d + .012, TRAY + h * .33), "black", .003, skip=("-z",), lod=2)
        for s in (-1, 1):
            t.box((.007, .046, .060), (cx + s * (w / 2 + .0055), .030 + d / 2, TRAY + .030), "black", .002, skip=("-z",), lod=2)
        t.box((w + .018, .006, .022), (cx, .0225, TRAY + .011), "black", .002, skip=("-z",), lod=2)
        z = TRAY + h
        t.tube([(cx + .024, .030 + d / 2, z + .010), (cx + .026, .080, z + .012), (cx + .008, .115, z - .010), (cx - .030, .140, z - .060), (cx - .045, .150, TRAY + .105)],
               .0032, "cable", 6, 3)


def tray_frames():
    fr = {k: place((0, .012, TRAY + .001 + SIZE[k][1] / 2)) for k in ("prc77", "prc117f", "sem70")}
    for k in HANDHELD:
        fr[k] = place((.100, .030, TRAY + .001 + SIZE[k][1] / 2))
    return fr


def breakers():
    """Circuit breakers and terminals on a rail at the back wall."""
    r = item("breakers", "cabinet", 1.7)
    r.box((.34, .007, .035), (0, -.0035, 0), "galv", .0010, skip=("+y",), lod=2)
    for k in range(5):
        x = -.125 + k * .0185
        r.box((.0178, .044, .080), (x, -.028, 0), "panel", .0015, skip=("+y",), lod=2)
        r.box((.0178, .022, .045), (x, -.060, 0), "panel", .0015, skip=("+y",), lod=2)
        r.box((.0085, .010, .012), (x, -.074, .004), "keys", .0012, (25, 0, 0))
        for z in (-.030, .030):
            r.cyl(.0036, .0010, (x, -.0503, z), "galv", "-y", 8, None, "+")
        r.text(f"F{k + 1}", (x, -.0712, .0165), .0080)
    for k in range(9):           # terminals with their wires
        x = .005 + k * .0105
        r.box((.0098, .036, .048), (x, -.024, 0), "keys", .0010, skip=("+y",), lod=2)
        r.cyl(.0030, .0008, (x, -.0424, .012), "galv", "-y", 8, None, "+")
        if k % 2 == 0:
            r.tube([(x, -.036, -.022), (x, -.037, -.040), (x + .004, -.028, -.058), (.120, -.016, -.066)], .0018, "cable", 4, 2)
    r.box((.030, .032, .200), (.150, -.016, -.050), "keys", .0015, skip=("+y",), lod=2)      # cable duct
    for j in range(8):
        r.box((.0302, .020, .0030), (.150, -.020, -.130 + j * .020), "dark", skip=("+y",))


def power_unit():
    u = item("power_unit", "cabinet", 2.6)
    u.box((.25, .20, .095), (0, .10, .0475), "plate", .003, skip=("-z",), lod=3)
    u.use(items["cab_warning"], (.066, .0, .076), lod=1)
    with u.at((0, 0, .050)):
        u.use(items["toggle_cabinet"], (-.095, 0, .006))
        u.cyl(.0062, .003, (-.060, -.0015, .006), "black", "-y", 10, .0055, "")
        u.use(items["flange_cabinet"], (-.014, 0, -.006))
        u.use(items["flange_cabinet"], (.028, 0, -.006))
        for x in (.075, .102):
            u.use(items["fuse_cabinet"], (x, 0, -.006))
        for x, s in ((-.095, "POWER"), (.007, "DC 24 V"), (.0885, "FUSE 10A")):
            u.text(s, (x, 0, -.033), .0098)
        screws(u, .25, .095, .007, 0, -.0025)


def gland_x(w, i):
    return w / 2 - .08 - i * .06


def cabinet_items(name, size):
    w, d, h, shelves = size
    b = item(name + "_body", "cabinet", 1.0)
    b.hollow((w, d, h), RIM, d - .012, (0, 0, 0), "paint", "paint", .003)
    # rain roof: a base and a tilted sheet that hangs over on all sides
    x, y0, y1, tilt = w / 2 - .025, .05, d - .05, math.tan(math.radians(7))
    b.loft([[(-x, y0, h - .004), (x, y0, h - .004), (x, y1, h - .004), (-x, y1, h - .004)],
            [(u, v, h + .042 + (v - d / 2 + .015) * tilt) for u, v in ((-x, y0), (x, y0), (x, y1), (-x, y1))]], "paint", smooth=False, lod=2)
    with b.at((0, d / 2 - .015, h + .045), (7, 0, 0)):
        b.box((w + .10, d + .10, .008), (0, 0, 0), "paint", .002, lod=3)
        b.box((w + .10, .006, .016), (0, -d / 2 - .047, -.006), "paint", .002, lod=2)
        for s in (-1, 1):
            b.box((.006, d + .08, .016), (s * (w / 2 + .047), 0, -.006), "paint", .002, lod=2)
    b.splash = (0, .22)
    b.use(items["breakers"], (-.02, d - .012, h - .115), lod=2)
    b.use(items["earth_cabinet"], (w / 2, d * .80, .050), (0, 0, 90))
    b.text("GND", (w / 2 + .0002, d * .80, .072), .011, (90, 0, 90))
    for s in (-1, 1):            # screws along the edges, and the fold of the side walls
        for y in (.030, d / 2, d - .030):
            for z in (.016, h - .030):
                b.use(items["screw_cabinet"], (s * w / 2, y, z), (0, 0, s * 90))
        b.box((.0008, .0016, h - .006), (s * (w / 2 + .0002), d - .014, h / 2), "dark")
        b.box((.0006, d * .48, .132), (s * (w / 2 + .0002), d / 2, h - .132), "dark")
    with b.at((0, d / 2 - .015, h + .045), (7, 0, 0)):
        for x in (-w / 2 + .05, 0, w / 2 - .05):
            for y in (-d / 2 + .03, d / 2 - .03):
                if y < 0:            # the glands are at the back
                    b.use(items["screw_cabinet"], (x, y, .004), (-90, 0, 0))
    for s in (-1, 1):
        for i in range(7):
            b.box((.006, d * .5, .011), (s * (w / 2 + .0015), d / 2, h - .075 - i * .019), "paint", .0015, (0, s * 30, 0), lod=2)
    for z in shelves:
        b.box((w - 2 * RIM, d - .030, .006), (0, .012 + (d - .030) / 2, z - .003), "galv", .001, skip=("+x", "-x"), lod=3)
        b.box((w - 2 * RIM, .004, .018), (0, .012, z - .009), "galv", .001, skip=("+x", "-x"), lod=2)
    for z in ((.09, h - .09) if h < 1 else (.10, h / 2, h - .10)):
        b.cyl(.007, .070, (-w / 2 - .004, -.008, z), "galv", "z", 10)
        b.box((.004, .016, .060), (-w / 2 - .001, .004, z), "galv", .001, lod=1)
    # rubber seal around the opening, latch plate
    for s in (-1, 1):
        b.box((.006, .004, h - 2 * RIM + .012), (s * (w / 2 - RIM + .003), -.001, h / 2), "rubber", .001, skip=("+y",), lod=1)
    for z in (RIM - .003, h - RIM + .003):
        b.box((w - 2 * RIM, .004, .006), (0, -.001, z), "rubber", .001, skip=("+y",), lod=1)
    # cables along the right wall, from the power unit past every shelf
    x, y = w / 2 - RIM - .012, d - .030
    b.tube([(.10, .20, .075), (.16, .22, .060), (x - .02, y - .05, .070), (x, y, .11), (x, y, .20), (x, y, h - .10), (x, y, h - RIM)], .006, "cable", 6, 3, lod=2)
    for i in range(len(shelves)):    # glands on the roof, one antenna cable per radio
        b.cyl(.016, .030, (gland_x(w, i), d - .075, h + .067), "black", "z", 10, .012, "+", lod=2)

    # the door, hinged on the left: x from 0 to w, its outside at y = -.014
    q = item(name + "_door", "cabinet", 1.1)
    q.box((w - .002, .012, h - .002), (w / 2, -.009, h / 2), "paint", .003, lod=3)
    q.box((w - .075, .010, h - .075), (w / 2, .002, h / 2), "paint", .002, skip=("-y",), lod=2)
    q.box((w * .48, .0006, .150), (w / 2, -.0151, .152), "dark", skip=("+y",))
    # hasp for a padlock, stiffeners and the lock's rod inside
    q.box((.040, .004, .030), (w - .026, -.017, h * .52 - .100), "galv", .0010, skip=("+y",), lod=2)
    q.box((.012, .014, .018), (w - .022, -.024, h * .52 - .100), "galv", .0015, skip=("+y",), lod=2)
    q.hands((w - .040, -.03, h * .51), .085)
    for z in (.10, h - .10):
        q.box((w - .16, .012, .022), (w / 2, .012, z), "paint", .0020, skip=("-y",), lod=2)
    q.cyl(.0045, h - .16, (w - .060, .013, h / 2), "galv", "z", 8, None, "+-", lod=2)
    q.box((.030, .012, .050), (w - .055, .013, h * .52), "galv", .0015, skip=("-y",), lod=2)
    for z in (h * .25, h * .78):
        q.box((.016, .014, .012), (w - .060, .013, z), "black", .0010, skip=("-y",))
    q.splash = (0, .20)
    q.use(items["cab_plate"], (.085, -.015, h * .52), lod=2)
    for i in range(8):
        q.box((w * .5, .006, .011), (w / 2, -.0165, .085 + i * .019), "paint", .0015, (30, 0, 0), lod=2)
    with q.at((w - .040, -.015, h * .52)):
        q.box((.030, .008, .130), (0, -.004, 0), "black", .002, skip=("+y",), lod=2)
        q.cyl(.010, .014, (0, -.014, .030), "black", "-y", 10, None, "", lod=2)
        q.box((.022, .010, .110), (0, -.024, -.012), "black", .003, lod=2)
        q.cyl(.007, .003, (0, -.0095, -.050), "galv", "-y", 10, None, "+")
    q.use(items["door_sign"], (w / 2, -.015, h - .105), lod=2)
    q.use(items["door_log"], (w / 2, .007, h * .60), lod=2)


def bracket_item(name, size):
    """What holds a cabinet of this size to a mast: two rails over the back wall and two clamps. Placed like its body."""
    w, d, h, shelves = size
    k = item(name + "_bracket", "cabinet", 1.0)
    low = .12 if h < .7 else .20
    with k.at((0, d, 0)):
        for z in (low, h - low):
            k.box((w - .06, .014, .060), (0, .007, z), "galv", .002, skip=("-y",), lod=3)
            for s in (-1, 1):
                k.cyl(.010, .008, (s * (w / 2 - .065), .018, z), "galv", "y", 6, None, "+")
            k.box((.24, MAST_GAP - .044, .045), (0, (MAST_GAP - .044) / 2, z), "galv", .003, skip=("-y",), lod=3)
            k.box((.24, .022, .045), (0, MAST_GAP + .060, z), "galv", .003, lod=3)
            for s in (-1, 1):
                k.cyl(.006, .140, (s * .10, MAST_GAP + .015, z), "galv", "y", 8, None, "+", lod=2)
                k.cyl(.011, .009, (s * .10, MAST_GAP + .0755, z), "galv", "y", 6, None, "+")


def feet_item():
    w, d, h, shelves = CABINETS[1]
    g = item("cabinet_feet", "cabinet", 1.0)
    for x in (-w / 2 + .035, w / 2 - .035):
        for y in (.035, d - .035):
            g.box((.04, .04, CABINET_LEG), (x, y, -CABINET_LEG / 2), "galv", .002, skip=("+z",), lod=3)
            g.box((.07, .07, .006), (x, y, -CABINET_LEG + .003), "galv", .001, lod=1)


def post_item(name, size):
    """The cabinet's own post. Origin: its axis on the ground."""
    top = CABINET_LEG + POST_LIFT + size[2] + .20
    p = item(name + "_post", "cabinet", .45)
    p.splash = (0, .30)
    p.cyl(.050, top, (0, 0, top / 2), "galv", "z", 16, None, "", lod=3)
    p.cyl(.053, .012, (0, 0, top + .004), "black", "z", 16, .046, "+", lod=3)
    p.box((.24, .24, .012), (0, 0, .006), "galv", .002, skip=("-z",), lod=3)
    for a in (45, 135, 225, 315):
        with p.at((0, 0, 0), (0, 0, a)):
            p.box((.055, .006, .060), (.075, 0, .042), "galv", .001, (0, 0, 0), skip=("-z",), lod=2)
            p.cyl(.011, .010, (.128, 0, .017), "galv", "z", 6, None, "+")


def door_papers():
    """The sign outside and the log sheet inside, with more texture than the doors, so they can be read."""
    data_plate("cab_plate", "cabinet", ["RADIO CABINET, OUTDOOR", "SUPPLY  24 V DC  10 A", "SERIAL NO.  0236"], .090, .038, "alu", 4.5)
    q = item("door_sign", "cabinet", 4.0)
    q.box((.170, .0015, .060), (0, -.0007, 0), "white", .0005, skip=("+y",), lod=2)
    q.text("RADIO RELAY", (0, -.0016, .001), .020)
    q.text("KEEP DOOR CLOSED", (0, -.0016, -.020), .012)
    q = item("door_log", "cabinet", 3.0)
    q.box((.170, .0012, .220), (0, .0006, 0), "white", skip=("-y",), lod=2)
    for s, x, z, size in (("STATION LOG", 0, .083, .015), ("DATE", .055, .060, .010), ("CHANNEL", .005, .060, .010), ("NAME", -.050, .060, .010)):
        q.text(s, (x, .0014, z), size, (90, 0, 180))
    for j in range(8):
        q.box((.150, .0004, .0012), (0, .0014, .045 - j * .018), "dark", skip=("-y",))


def cabinet_model():
    """All sizes in one model. Selections: size_<racks> (the box), door_<racks>, bracket_<racks>, post_<racks>, ground (the
    feet) and the trays of every slot; which of them show is up to the game (acrex_housings_fnc_setRacks). Everything but the
    feet and the posts hangs on the bone lift, which raises the cabinet when it is on its post. The slots' memory points stay
    down: acrex_housings_fnc_placeRadio adds the lift itself, so it needn't wait for the animation."""
    w, d, _, shelves = CABINETS[5]
    m = new_model("cabinet")
    base = place((0, -d / 2, CABINET_LEG))
    p, pt = m["parts"], m["points"]
    unit = base @ place((-w / 2 + RIM + .145, .060, RIM))
    p.append(("power_unit", unit, ["lift"]))
    p.append(("lamp", unit @ place((-.060, -.003, .056)), ["lamp", "lift"]))
    for i, z in enumerate(shelves, 1):
        t = base @ place((0, .030, z))
        mounts_at(m, i, t, RADIOS, "tray_")
        slot_points(m, i, t, tray_frames())
        pt["antenna" + (f"_{i}" if i > 1 else "")] = base @ Vector((gland_x(w, i - 1), d - .075, CABINETS[i][2] + .085))
    p.append(("cabinet_feet", base, ["ground"]))
    pt["mast"] = base @ Vector((0, d + MAST_GAP, CABINETS[1][2] / 2))     # on the axis of the mast in the bracket
    hinge = base @ Vector((-w / 2 - .004, -.008, CABINETS[1][2] / 2))
    pt["door_axis"], pt["door_axis_end"] = hinge + Vector((0, 0, .2)), hinge - Vector((0, 0, .2))
    pt["switch"] = unit @ Vector((-.095, -.02, .056))
    pt["lamp_point"] = unit @ Vector((-.060, -.006, .056))
    pt["action"] = base @ Vector((0, 0, CABINETS[1][2] / 2))
    m["turn"], m["hide"] = {}, {}
    m["psel"] = {k: ["lift"] for k in pt if not k.startswith(("slot_", "door_axis"))}
    pt["lift_axis"], pt["lift_axis_end"] = Vector((0, 0, 0)), Vector((0, 0, POST_LIFT))
    m["parent"] = ("lift", ("ground", "post_"))      # the bone everything hangs on, and what doesn't
    T = .03

    def at(size, loc, sel=""):
        return size, tuple(base @ Vector(loc)), sel
    for n, (w, d, h, shelves) in CABINETS.items():
        size, name = f"size_{n}", f"door_{n}"
        p.append((f"cabinet_{n}_body", base, [size]))
        door = base @ place((-w / 2, 0, 0))
        p.append((f"cabinet_{n}_door", door, [name]))
        p.append((f"cabinet_{n}_bracket", base, [f"bracket_{n}"]))
        pt[f"door_grip_{n}"] = door @ Vector((w - .040, -.045, h * .50))
        m["psel"][f"door_grip_{n}"] = [name]
        m["turn"][name] = ("door", DOOR_OPEN)
        m["hide"][name] = size
        axis = place((0, d / 2 + MAST_GAP, 0))
        p.append((f"cabinet_{n}_post", axis, [f"post_{n}"]))
        high = CABINET_LEG + POST_LIFT + h + .20
        m["geo"].append(((.10, .10, high), (0, d / 2 + MAST_GAP, high / 2), f"post_{n}"))
        m["shadow"].append(((.07, .07, high - .02), (0, d / 2 + MAST_GAP, high / 2 - .01), f"post_{n}"))
        # an open box, so the inside can be reached: back, sides, bottom, top, shelves, door
        m["geo"] += [at((w, T, h), (0, d - T / 2, h / 2), size), at((T, d - T, h), (-w / 2 + T / 2, (d - T) / 2, h / 2), size),
                     at((T, d - T, h), (w / 2 - T / 2, (d - T) / 2, h / 2), size),
                     at((w - 2 * T, d - T, T), (0, (d - T) / 2, T / 2), size), at((w + .10, d + .10, .05), (0, d / 2 - .015, h + .035), size)]
        m["geo"] += [at((w - 2 * T, d - .05, .02), (0, d / 2, z - .01), size) for z in shelves]
        m["geo"].append(at((w, .025, h), (0, -.014, h / 2), name))
        m["shadow"] += [at((w - .01, d - .02, h - .01), (0, d / 2 + .005, h / 2), size),
                        at((w + .07, d + .07, .008), (0, d / 2 - .015, h + .003), size), at((w - .02, .008, h - .02), (0, -.009, h / 2), name)]
    for k in ("geo", "shadow"):      # the power unit, also so that these LODs have the bone lift
        m[k].append(((.24, .19, .09), tuple(unit @ Vector((0, .10, .0475))), "lift"))
    for x in (-w / 2 + .035, w / 2 - .035):
        for y in (.035, d - .035):
            m["geo"].append(at((.04, .04, CABINET_LEG), (x, y, -CABINET_LEG / 2), "ground"))
            # in the shadow too: both LODs have to hold the same bones, or the game warns about their numbers
            m["shadow"].append(at((.03, .03, CABINET_LEG - .01), (x, y, -CABINET_LEG / 2), "ground"))
    # the memory LOD has to hold these bones too, against the same warning: a point for each that has none yet
    has = {b for sels in m["psel"].values() for b in sels}
    for b in sorted({sel for _, _, sel in m["geo"]} - has):
        pt["bone_" + b] = Vector((0, 0, 0))
        m["psel"]["bone_" + b] = [b]
    m["mass"] = 90
    return m


# ---------- radios: simple stand-ins, own work, real proportions ----------

def radio_items():
    for k in RADIOS:
        w, h, d = SIZE[k]
        it = item("radio_" + k, "radios", 1.0)
        c = {"prc117f": "radio_dark", "prc152": "radio_green", "prc148": "radio_black"}.get(k, "radio_olive")
        knob, sock, screw = (items[n + "_radios"] for n in ("knob", "socket", "screw"))
        if k not in HANDHELD:
            it.box((w, d, h), (0, d / 2, 0), c, .004, lod=3)
        if k == "prc117f":
            it.box((.108, .012, h * .95), (-.036, -.006, 0), "panel", .002, skip=("+y",), lod=3)
            it.box((.082, .002, .026), (-.036, -.0128, .022), "lcd", .0005, skip=("+y",), lod=3)
            for i in range(5):
                for j in range(3):
                    it.box((.0125, .003, .008), (-.068 + i * .016, -.0132, -.006 - j * .0115), "keys", .001, skip=("+y",))
            for x, z in ((-.114, .022), (-.114, -.020), (.085, -.020)):
                it.use(sock, (x, 0, z))
            it.use(knob, (.046, 0, -.012))
            it.use(knob, (.116, 0, .020))
            it.use(sock, (.085, 0, .021))
            for s in (-1, 1):
                x = s * (w / 2 - .0045)
                it.tube([(x, .002, .032), (x, -.026, .032), (x, -.031, .026), (x, -.031, -.026), (x, -.026, -.032), (x, .002, -.032)], .003, "black", 6, 1, lod=2)
        if k == "prc77":
            for x in (-.058, .028):
                it.cyl(.027, .012, (x, -.006, -.010), c, "-y", 16, .026, "+", lod=2)
                it.cyl(.021, .010, (x, -.017, -.010), c, "-y", 12, .019, "+", lod=2)
                it.box((.034, .009, .008), (x, -.026, -.010), c, .002, skip=("+y",))
            it.box((.034, .005, .018), (-.015, -.0025, .032), "galv", .001, skip=("+y",), lod=2)
            it.box((.026, .001, .010), (-.015, -.0055, .032), "white", skip=("+y",))
            for x in (.085, .122):
                it.use(sock, (x, 0, .024))
            it.use(knob, (.085, 0, -.024))
            it.use(knob, (.122, 0, -.024))
            it.cyl(.014, .022, (-.122, -.011, .022), "galv", "-y", 12, .013, "+", lod=2)
            it.use(knob, (-.118, 0, -.026))
            for x, s in ((-.058, "MC"), (.028, "KC")):
                it.text(s, (x, 0, .0235), .009)
        if k == "sem70":
            it.box((.15, .004, .040), (-.063, -.002, .029), "radio_dark", .001, skip=("+y",), lod=3)
            it.box((.052, .0015, .015), (-.090, -.0045, .031), "lcd", .0004, skip=("+y",), lod=3)
            for i in range(4):
                it.use(knob, (-.126 + i * .038, 0, -.022))
            it.use(knob, (.052, 0, -.022))
            for x in (.052, .093, .134):
                it.use(sock, (x, 0, .029))
            it.use(sock, (.098, 0, -.026))
            it.cyl(.0105, .016, (.139, -.008, -.027), "galv", "-y", 12, .0095, "+", lod=2)
            for z in (.0535, -.0535):
                it.box((w * .97, .010, .0045), (0, -.005, z), c, .001, skip=("+y",), lod=2)
            it.text("SEM 70", (-.026, -.004, .0265), .013)
        if k in HANDHELD:
            s = w / .075
            it.box((w, d, h * .62), (0, d / 2, h * .19), c, .005, lod=3)
            it.box((w * .99, d * .98, h * .365), (0, d / 2, -h * .315), c, .005, lod=3)    # battery
            it.box((w * .90, .004, h * .56), (0, -.002, h * .185), c, .002, skip=("+y",), lod=2)
            it.box((.051 * s, .0015, .017), (0, -.0047, h * .155), "lcd", .0004, skip=("+y",), lod=3)
            for i in range(4):
                for j in range(4):
                    it.box((.0098 * s, .0025, .0078), ((-.0195 + i * .013) * s, -.005, h * .085 - j * .0112), "keys", .0008, skip=("+y",))
            for j in range(6):
                it.box((.040 * s, .0012, .0028), (0, -.0045, h * .26 + j * .0068), "dark", skip=("+y",))
            top = h / 2
            it.cyl(.0095, .020, (-.021 * s, d * .5, top + .010), "black", "z", 10, .0088, "+", lod=2)
            it.cyl(.0085, .015, (.003 * s, d * .5, top + .0075), "black", "z", 10, .0078, "+", lod=2)
            it.cyl(.0068, .013, (.024 * s, d * .5, top + .0065), "galv", "z", 10, None, "+", lod=2)


def radio_models():
    out = []
    for k in RADIOS:
        w, h, d = SIZE[k]
        m = new_model("radio_" + k)
        m["parts"].append(("radio_" + k, Matrix(), []))
        m["geo"] = [((w, d, h), (0, d / 2, 0), "")]
        m["shadow"] = [((w - .01, d - .01, h - .01), (0, d / 2, 0), "")]
        m["mass"] = {"prc152": 1.2, "prc148": 1}.get(k, 6)
        out.append(m)
    return out


# ---------- connector box ----------

BOX = (.36, .15, .34)        # at the foot of a radio tower: racks are connected to the tower's antenna here
BOX_Z = .72                  # its lower edge above the ground
BOX_PLACES, BOX_STEP = 6, .050
BOX_SKIRT = .042             # the walls go down this far below the floor with the sockets: they stay dry
BOX_POST_GAP = .045          # from its back to the axis of its own post
BOX_SOCKET_Y = .004


def box_x(i):
    """Place i, from 0: the sockets hang in a row, the first one on the viewer's left."""
    return (i - (BOX_PLACES - 1) / 2) * BOX_STEP


def box_items():
    W, D, H = BOX
    f, t = -D / 2, .004
    small_parts("box")
    for k in ("knob", "socket", "toggle", "flange", "fuse"):      # not on this one, they would only take up texture
        del items[f"{k}_box"]
    data_plate("box_plate", "box", ["ANTENNA CONNECTOR BOX", "TOWER LINE  50 OHM", "SERIAL NO.  0311"], .120, .044, "alu", 2.6)
    data_plate("box_warning", "box", ["CAUTION", "DO NOT TOUCH ANTENNA WHILE SENDING"], .230, .032, "yellow", 2.2)
    b = item("box_body", "box", 1.0)
    b.box((W, D, H - BOX_SKIRT), (0, 0, BOX_SKIRT + (H - BOX_SKIRT) / 2), "paint", .004, lod=3)
    for s in (-1, 1):                # the edge around the sockets
        b.box((W, t, BOX_SKIRT + .010), (0, s * (D / 2 - t / 2), BOX_SKIRT / 2), "paint", .001, lod=3)
        b.box((t, D - 2 * t, BOX_SKIRT + .010), (s * (W / 2 - t / 2), 0, BOX_SKIRT / 2), "paint", .001, lod=3)
    b.box((W - 2 * t, D - 2 * t, .004), (0, 0, BOX_SKIRT - .002), "plate", .001, skip=("+z",), lod=2)
    # door
    b.box((W - .030, .006, H - BOX_SKIRT - .034), (0, f - .003, BOX_SKIRT + (H - BOX_SKIRT) / 2 + .006), "paint", .002, skip=("+y",), lod=2)
    for z in (BOX_SKIRT + .055, H - .050):
        b.cyl(.006, .040, (-W / 2 + .012, f - .007, z), "galv", "z", 10)
    b.cyl(.013, .008, (W / 2 - .040, f - .009, H * .60), "galv", "-y", 14, None, "+")
    b.box((.003, .002, .014), (W / 2 - .040, f - .0135, H * .60), "dark")
    b.hands((W / 2 - .040, f - .01, H * .60), .06)
    b.use(items["box_plate"], (0, f - .006, H - .065), lod=2)
    b.text("RADIO TOWER", (0, f - .0060, H - .135), .026)
    b.use(items["box_warning"], (0, f - .006, H - .190), lod=2)
    # roof
    with b.at((0, -.006, H + .012), (6, 0, 0)):
        b.box((W + .05, D + .05, .006), (0, 0, 0), "paint", .0015, lod=3)
        b.box((W + .05, .005, .014), (0, -D / 2 - .0225, -.005), "paint", .0015, lod=2)
    b.box((W - .05, D - .03, .012), (0, 0, H + .002), "paint", lod=2)
    # sides: earth stud, cooling slots, screws
    b.use(items["earth_box"], (W / 2, .010, .075), (0, 0, 90))
    b.text("GND", (W / 2 + .0002, .010, .100), .011, (90, 0, 90))
    for s in (-1, 1):
        b.box((.0006, .074, .066), (s * (W / 2 + .0002), 0, H - .084), "dark", lod=1)
        for j in range(4):
            b.box((.005, .07, .008), (s * (W / 2 + .001), 0, H - .060 - j * .016), "paint", .001, (0, s * 30, 0), lod=2)
        for y in (-D / 2 + .015, D / 2 - .015):
            for z in (BOX_SKIRT + .015, H - .018):
                b.use(items["screw_box"], (s * W / 2, y, z), (0, 0, s * 90))
    # two rails on the back: every mounting is screwed to them
    for z in (.09, H - .07):
        b.box((.16, .012, .035), (0, D / 2 + .006, z), "galv", .002, skip=("-y",), lod=2)
    # where the line to the antenna comes in
    b.box((.050, .030, .050), (.095, D / 2 + .014, .170), "black", .003, lod=2)

    # one place: a socket with its number on the edge in front of it, or a cover. Origin: its middle, on the floor
    for i in range(BOX_PLACES):
        s = item(f"box_socket_{i + 1}", "box", 1.4)
        with s.at((0, 0, 0), (90, 0, 0)):                 # what looks to the front now looks down
            s.use(items["nsocket_box"], (0, 0, 0), lod=2)
        s.box((.020, .0008, .020), (0, f - BOX_SOCKET_Y - .0004, .022 - BOX_SKIRT), "plate", skip=("+y",))
        s.text(str(i + 1), (0, f - BOX_SOCKET_Y - .0008, .022 - BOX_SKIRT), .016)
    c = item("box_cover", "box", 1.0)
    with c.at((0, 0, 0), (90, 0, 0)):
        c.box((.034, .003, .034), (0, -.0015, 0), "plate", .0008, skip=("+y",), lod=2)
        for x in (-.011, .011):
            for z in (-.011, .011):
                c.use(items["screw_box"], (x, -.003, z))

    # mountings, placed like the body. Its own post, with the line going down along it
    py, z0 = D / 2 + BOX_POST_GAP, BOX_Z
    q = item("box_post", "box", .8)
    q.splash = (-z0, .25)
    top = z0 + H - .02
    q.cyl(.030, top, (0, py, top / 2 - z0), "galv", "z", 18, None, "+", lod=3)
    q.cyl(.085, .05, (0, py, .012 - z0), "plate", "z", 20, .075, "+", lod=2)
    for z in (.09, H - .07):
        for s in (-1, 1):
            q.cyl(.004, .090, (s * .052, py, z), "galv", "y", 8, lod=2)
            q.cyl(.009, .007, (s * .052, D / 2 + .092, z), "galv", "y", 6, None, "+")
        q.box((.13, .010, .030), (0, D / 2 + .083, z), "galv", .002, lod=3)
    q.tube([(.095, D / 2 + .020, .150), (.092, D / 2 + .026, 0), (.070, py, .45 - z0), (.060, py, .20 - z0), (.065, py, -.03 - z0)], .013, "cable", 10, 5, lod=3)
    # clamps for a mast that is already there, as on the cabinet; the line goes up along the mast
    k = item("box_clamps", "box", 1.0)
    for z in (.09, H - .07):
        k.box((.15, MAST_GAP - .044, .035), (0, D / 2 + (MAST_GAP - .044) / 2, z), "galv", .003, skip=("-y",), lod=3)
        k.box((.16, .018, .035), (0, D / 2 + MAST_GAP + .058, z), "galv", .003, lod=3)
        for s in (-1, 1):
            k.cyl(.005, .130, (s * .066, D / 2 + MAST_GAP + .012, z), "galv", "y", 8, None, "+", lod=2)
            k.cyl(.010, .008, (s * .066, D / 2 + MAST_GAP + .071, z), "galv", "y", 6, None, "+")
    my = D / 2 + MAST_GAP
    k.tube([(.095, D / 2 + .020, .190), (.098, D / 2 + .030, .30), (.080, my, H + .10), (.060, my, H + .30), (.060, my, H + .95)], .013, "cable", 10, 5, lod=3)
    for z in (H + .30, H + .60, H + .90):                  # cable ties around mast and line
        k.cyl(.060, .010, (.014, my, z), "black", "z", 16, None, "", lod=2)
    # a plate with four ears for a wall, the line goes into it
    a = item("box_wall", "box", .9)
    a.box((W + .07, .012, .20), (0, D / 2 + .018, H / 2 + .010), "galv", .002, lod=3)
    for x in (-1, 1):
        for z in (.095, .265):
            a.cyl(.009, .008, (x * (W / 2 + .020), D / 2 + .009, z), "galv", "-y", 6, None, "+")
    a.tube([(.095, D / 2 + .010, .150), (.095, D / 2 + .012, .06), (.095, D / 2 + .020, .02), (.095, D / 2 + .060, .0)], .013, "cable", 10, 4, lod=2)


def box_model():
    """Selections, shown or hidden in the game (acrex_housings_fnc_setConnectors): socket_<n> or cover_<n> for each place, and one of
    post, clamps, wall."""
    W, D, H = BOX
    m = new_model("connector_box")
    base = place((0, 0, BOX_Z))
    p, pt = m["parts"], m["points"]
    p.append(("box_body", base, []))
    for i in range(BOX_PLACES):
        at = base @ place((box_x(i), BOX_SOCKET_Y, BOX_SKIRT - .004))
        p.append((f"box_socket_{i + 1}", at, [f"socket_{i + 1}"]))
        p.append(("box_cover", at, [f"cover_{i + 1}"]))
        pt[f"connector_{i + 1}"] = at @ Vector((0, 0, -.022))
    for k in ("post", "clamps", "wall"):
        p.append(("box_" + k, base, [k]))
    pt["mast"] = base @ Vector((0, D / 2 + MAST_GAP, H / 2))       # on the axis of the mast in the clamps
    pt["wall_point"] = base @ Vector((0, D / 2 + .024, H / 2))     # on the wall behind the plate
    pt["action"] = base @ Vector((0, 0, H / 2))
    axis = D / 2 + BOX_POST_GAP
    m["geo"] = [((W, D, H), (0, 0, BOX_Z + H / 2), ""), ((.06, .06, BOX_Z + H - .02), (0, axis, (BOX_Z + H - .02) / 2), "post")]
    m["shadow"] = [((W - .02, D - .02, H - .02), (0, 0, BOX_Z + H / 2), ""), ((W + .03, D + .03, .004), (0, -.006, BOX_Z + H + .010), ""),
                   ((.044, .044, BOX_Z + H - .04), (0, axis, (BOX_Z + H - .04) / 2), "post")]
    # every LOD has to hold the bones of the geometry, as in the cabinet
    pt["bone_post"] = Vector((0, 0, 0))
    m["psel"] = {"bone_post": ["post"]}
    m["first"] = ("post", "clamps", "wall")      # all that the last visual LOD has
    m["mass"] = 20
    return m


# ---------- everything ----------

def build_all():
    for a in ("metal", "case", "cabinet", "radios"):
        small_parts(a)
    lamp = item("lamp", "lamp", 1.0)
    lamp.cyl(.005, .003, (0, -.0015, 0), "lcd", "-y", 10, .0035, "+")
    slot_mounts()
    desk_items()
    case_items()
    case_lid_items()
    data_plate("cab_warning", "cabinet", ["CAUTION", "DISCONNECT POWER FIRST"], .084, .020, "yellow", 4.0)
    trays()
    breakers()
    power_unit()
    door_papers()
    for n, size in CABINETS.items():
        cabinet_items(f"cabinet_{n}", size)
        bracket_item(f"cabinet_{n}", size)
        post_item(f"cabinet_{n}", size)
    feet_item()
    radio_items()
    box_items()
    return [desk_model(), case_model(), case_item_model(), cabinet_model()] + radio_models() + [box_model()]
