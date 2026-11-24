"""Export the add-on's pixel icons (i_lists.py: outfit and loadout, each with a plus and a minus version) into the
add-on's own 42/media/textures/ZeD/wheel/<size>/zw_<id>.png, and each marked icon's zw_<id>_mk.png, exactly as ZeD's
wheelpx/export.py --game writes ZeD's own: 16 and 24 drawn, 32 and 48 the same doubled pixel for pixel, white on clear.

The drawing kit is ZeD's (ZeDUI/tools/wheelpx: kit.py, marks.py), so ZeD-GUI's repo must be at hand:
    set ZED_ROOT to the ZeD-UI folder (else it is looked for beside this mod: ../ZeD-UI)
    python tools/wheelpx/export_lists.py            write the pictures (unchanged pixels keep their files)
    python tools/wheelpx/export_lists.py --check    write nothing; exit 1 when a picture differs from the drawing
Pillow is the only need.

The marks' colors (the plus blue, the minus red) are set in the game by ZeD_ListsMenu.lua (ZeD.PxIcon.addMark);
MARKS below must say the same."""
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ADDON = os.path.normpath(os.path.join(HERE, "..", ".."))
ZED_ROOT = os.environ.get("ZED_ROOT") or os.path.normpath(os.path.join(ADDON, "..", "ZeD-UI"))
ZED_WHEELPX = os.path.join(ZED_ROOT, "ZeDUI", "tools", "wheelpx")
if not os.path.isfile(os.path.join(ZED_WHEELPX, "kit.py")):
    raise SystemExit("ZeD's wheelpx kit not found at " + ZED_WHEELPX + ": set ZED_ROOT to the ZeD-UI folder")
sys.path.insert(0, ZED_WHEELPX)
sys.path.insert(0, HERE)

from PIL import Image  # noqa: E402
import allicons  # noqa: E402,F401  (ZeD's whole set: the kit's badges and the rest)
import marks as MK  # noqa: E402
import i_lists  # noqa: E402,F401  (the add-on's six drawings, registered into kit.ICONS)

IDS = ["outfit", "outfit_add", "outfit_remove", "loadout", "loadout_add", "loadout_remove"]
MARKS = {"outfit_add": MK.ADD, "outfit_remove": MK.REMOVE, "loadout_add": MK.ADD, "loadout_remove": MK.REMOVE}
MK.MARKS.update(MARKS)   # (mark_image reads the mark layer of an icon MARKS names)

OUT = os.path.join(ADDON, "42", "media", "textures", "ZeD", "wheel")


def same_pixels(path, im):
    if not os.path.exists(path): return False
    old = Image.open(path).convert("RGBA")
    return old.size == im.size and old.getchannel("A").tobytes() == im.getchannel("A").tobytes()


def main(check=False):
    differ, written = [], 0

    def save(id_, a, b):
        nonlocal written
        for im, sz in ((a, 16), (b, 24), (a.resize((32, 32), Image.NEAREST), 32), (b.resize((48, 48), Image.NEAREST), 48)):
            path = os.path.join(OUT, str(sz), "zw_" + id_ + ".png")
            if same_pixels(path, im): continue
            differ.append(path)
            if not check:
                os.makedirs(os.path.dirname(path), exist_ok=True)
                im.save(path, optimize=True); written += 1
    for id_ in IDS:
        save(id_, MK.base_image(id_, 16), MK.base_image(id_, 24))
    for id_ in MARKS:
        save(id_ + "_mk", MK.mark_image(id_, 16), MK.mark_image(id_, 24))
    if check:
        for p in differ: print("differs:", p)
        print(len(differ), "pictures differ from the drawings")
        return 1 if differ else 0
    print(len(IDS), "icons,", len(MARKS), "marks,", written, "files written")
    return 0


if __name__ == "__main__":
    sys.exit(main(check="--check" in sys.argv))
