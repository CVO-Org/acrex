#!/usr/bin/env python3
"""
Makes everything in addons/housings/data: the models, model.cfg, textures and materials.

    python tools/models/housings/housings.py              # all of it (bakes; about two minutes)
    python tools/models/housings/housings.py --only case  # models, and bake and textures of this atlas (build.py: ATLAS)
    python tools/models/housings/housings.py --models     # only the p3d files, without a new bake - only valid while no
                                                          # shape has changed, as the texture layout follows the shapes
    python tools/models/housings/housings.py --textures   # only the textures, from the last bake
    python tools/models/housings/housings.py --render     # pictures of the finished p3d files

parts.py: the shapes and models. cable.py: the cable of the relay case's lid. geo.py: mesh building. build.py: unwrap, bake and p3d (runs in Blender). textures.py: the
paint. render.py: pictures (runs in Blender). mlod.py: reads and writes p3d files.
Needs Blender, Arma 3 Tools (ImageToPAA) and Python with numpy and Pillow. Working files go to .hemttout/housings.
"""

import os
import subprocess
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
DATA = os.path.join(ROOT, "addons", "housings", "data")
WORK = os.path.join(ROOT, ".hemttout", "housings")
BLENDER = os.environ.get("BLENDER", r"C:\Program Files\Blender Foundation\Blender 5.3\blender.exe")


def blender(script, *args):
    r = subprocess.run([BLENDER, "-b", "--factory-startup", "--python-exit-code", "1", "--python", os.path.join(HERE, script),
                        "--", *args], capture_output=True, text=True, errors="replace")
    keep = ("ATLAS", "BAKED", "MODEL", "SHOT", "WARN")
    print("\n".join(ln for ln in r.stdout.splitlines() if ln.startswith(keep)))
    if r.returncode:
        sys.exit(r.stdout[-3000:] + r.stderr[-3000:])


def main():
    # --no-paa: leave out the conversion (quick look with --render)
    sys.path.insert(0, HERE)
    import textures
    args = sys.argv[1:]
    only = [args.pop(args.index("--only") + 1)] if "--only" in args else []
    everything = not any(a in ("--models", "--textures", "--render", "--items") for a in args)
    if everything or "--models" in args:
        blender("build.py", DATA, WORK, *(["--bake", *only] if everything else []))
    if everything or "--textures" in args:
        textures.write(WORK, DATA, only or None, convert="--no-paa" not in args)
    if "--items" in args:
        blender("render.py", DATA, WORK, "item_")
        textures.items(os.path.join(WORK, "shots"), os.path.join(DATA, "..", "..", "relay_portable", "data"))
    if "--render" in args or "--shots" in args:
        blender("render.py", DATA, WORK, *[a for a in args if not a.startswith("--")])


if __name__ == "__main__":
    main()
