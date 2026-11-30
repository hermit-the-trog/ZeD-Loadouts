"""Stage ZeD-GUI: Loadouts for the Workshop (Nov 30 2026). Modeled on Multi-Slot's tools/stage_workshop.py.

usage: py -I tools/stage_workshop.py [ZeD-GUI 1.0 item id] [--dry-run]

What it does:
  1. copies the mod (42/ and common/, plus LICENSE.txt into 42/) to
     %USERPROFILE%/Zomboid/Workshop/ZeD-Loadouts/Contents/mods/ZeD-Loadouts/ (the old staged copy is replaced;
     nothing else in Zomboid/Workshop is touched);
  2. writes workshop.txt beside it: the title, the page text, the tags and the visibility, keeping the item id once
     Steam has given one (a new upload without it would make a second item);
  3. copies the cover (ZeD.UI's ZeDUI/workshop/thumbnail/addons/loadouts_512.png) beside it as preview.png.
With --dry-run it checks everything and reports the file count and size, and writes nothing (not even the
repo copies of the page and cover).

The page text is written in ZeD.UI with the other add-ons' pages (Hermit-reviewed, Nov 29 2026):
ZeDUI/workshop/addons/loadouts_description_1.0.bbcode. Staging reads it fresh from there and keeps a copy in
workshop/description.bbcode; with no ZeD.UI checkout, the copy is used. Its two placeholders:
  ZEDGUI_LINK   the new ZeD-GUI 1.0 item's page. Filled from the id given on the command line, or else from
                Workshop/ZeD-GUI/workshop.txt once ZeD-GUI 1.0 has been uploaded.
  LOADOUTS_ID   this item's own number. Steam gives it at the first Upload, so it can only be filled after that.

The two steps (all on Hermit's go, with ZeD-GUI 1.0 and Multi-Slot; the order is ZeD.UI's
ZeDUI/tools/release/RELEASE_1_0_MAP.md, and its release_1_0.py stages and fills this item the same way):
  1. Before the first Upload: py -I tools/stage_workshop.py <ZeD-GUI id>
     Visibility is "private" (Hidden; Steam's visibility 2). The game's Workshop window uploads it (SteamCMD can't set
     a new item's tags) and writes the new id into workshop.txt.
  2. After the first Upload: run the same line again. It keeps the new id and fills LOADOUTS_ID, so the page is
     complete; paste it in on the item page (Edit title and description) or Upload once more from the game.
     The item turns Public on its page after the check, and the next staging keeps whatever visibility it has.

Steam's description limit is 8,000 characters, and the game adds a "Workshop ID" and a "Mod ID" line, so the page
text must stay under about 7,900.
"""
import os
import re
import sys
import shutil

TITLE = "ZeD-GUI: Loadouts"                  # the mod's name= in 42/mod.info
FOLDER = "ZeD-Loadouts"
TAGS = "Build 42;Interface;QoL"
NEW_VISIBILITY = "private"                    # Hidden for the first upload; after that the item's own setting is kept
LIMIT = 7900
LINK = "https://steamcommunity.com/sharedfiles/filedetails/?id="
NOT_OURS = {"3824968485": "the ZeD-GUI beta", "3841153250": "Multi-Slot"}

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(HERE)
WS_ROOT = os.path.join(os.path.expanduser("~"), "Zomboid", "Workshop")
WORKSHOP = os.path.join(WS_ROOT, FOLDER)
ZED_WS = os.path.join(os.path.expanduser("~"), "Zomboid", "mods", "ZeD-UI", "ZeDUI", "workshop")
ZED_DESC = os.path.join(ZED_WS, "addons", "loadouts_description_1.0.bbcode")
ZED_COVER = os.path.join(ZED_WS, "thumbnail", "addons", "loadouts_512.png")


def field(folder, key):
    p = os.path.join(WS_ROOT, folder, "workshop.txt")
    if not os.path.isfile(p):
        return None
    for line in open(p, encoding="utf8"):
        if line.startswith(key + "="):
            return line.strip()[len(key) + 1:] or None
    return None


def fresh(src, copy, what, dry):
    """Read src fresh from ZeD.UI into the repo copy; with no ZeD.UI checkout, use the copy."""
    if os.path.isfile(src) and dry:
        print("%s read from %s" % (what, src))
        return src
    if os.path.isfile(src):
        os.makedirs(os.path.dirname(copy), exist_ok=True)
        shutil.copyfile(src, copy)
        print("%s read fresh from %s" % (what, src))
    elif os.path.isfile(copy):
        print("%s: no ZeD.UI checkout, using the copy %s" % (what, copy))
    else:
        raise SystemExit("STOP: no %s at %s" % (what, src))
    return copy


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    item = field(FOLDER, "id")
    if item in NOT_OURS:
        raise SystemExit("STOP: %s holds %s's id %s" % (WORKSHOP, NOT_OURS[item], item))
    zed_id = args[0] if args and args[0].isdigit() else field("ZeD-GUI", "id")
    if zed_id in NOT_OURS:
        raise SystemExit("STOP: %s is %s, not the new ZeD-GUI 1.0 item" % (zed_id, NOT_OURS[zed_id]))
    visibility = field(FOLDER, "visibility") or NEW_VISIBILITY

    # the mod
    files = [(os.path.join(REPO, "42"), "42"), (os.path.join(REPO, "common"), "common")]
    n = size = 0
    for src, _ in files:
        for p, _, fs in os.walk(src):
            n += len(fs)
            size += sum(os.path.getsize(os.path.join(p, x)) for x in fs)
    lic = os.path.join(REPO, "LICENSE.txt")
    n, size = n + 1, size + os.path.getsize(lic)
    if any(re.search(r"(^|[\\/])(__pycache__|\.git)([\\/]|$)", p) for src, _ in files for p, _, _ in os.walk(src)):
        raise SystemExit("STOP: a __pycache__ or .git folder is inside 42/ or common/")

    # the page
    desc = open(fresh(ZED_DESC, os.path.join(REPO, "workshop", "description.bbcode"), "page text", dry),
                encoding="utf8").read().replace("\r\n", "\n").strip()
    cover = fresh(ZED_COVER, os.path.join(REPO, "workshop", "preview.png"), "cover", dry)
    if zed_id:
        desc = desc.replace("ZEDGUI_LINK", LINK + zed_id)
    if item:
        desc = desc.replace("LOADOUTS_ID", item)
    if len(desc) > LIMIT:
        raise SystemExit("STOP: the page text is %d characters, over %d" % (len(desc), LIMIT))
    if "\u00b7" in desc:
        raise SystemExit("STOP: the page text has a middle dot")
    waits = sorted(set(re.findall(r"\b(ZEDGUI_(?:LINK|ID)|LOADOUTS_(?:LINK|ID))\b", desc)))

    print("%s %d files, %.2f MB (%d bytes)%s" % ("WOULD STAGE" if dry else "STAGED", n, size / 1e6, size,
                                                   "" if dry else " -> " + os.path.join(WORKSHOP, "Contents")))
    if not dry:
        contents = os.path.join(WORKSHOP, "Contents")
        if os.path.isdir(contents):
            shutil.rmtree(contents)                   # only the staging copy this tool made
        dest = os.path.join(contents, "mods", FOLDER)
        for src, name in files:
            shutil.copytree(src, os.path.join(dest, name))
        shutil.copy2(lic, os.path.join(dest, "42", "LICENSE.txt"))
        rows = ["version=1"] + (["id=" + item] if item else []) + ["title=" + TITLE]
        rows += ["description=" + line for line in desc.split("\n")]
        rows += ["tags=" + TAGS, "visibility=" + visibility]
        open(os.path.join(WORKSHOP, "workshop.txt"), "w", encoding="utf8", newline="\n").write("\n".join(rows) + "\n")
        shutil.copy2(cover, os.path.join(WORKSHOP, "preview.png"))
    print("workshop.txt%s: item %s, %s, tags %s, page text %d characters (limit %d)" % (
        " (not written)" if dry else "", item or "new", visibility, TAGS, len(desc), LIMIT))
    if waits:
        print("the page still waits for %s:" % ", ".join(waits))
        if "ZEDGUI_LINK" in waits:
            print("  ZEDGUI_LINK: stage again with the new ZeD-GUI 1.0 item's id: py -I tools/stage_workshop.py <id>")
        if "LOADOUTS_ID" in waits:
            print("  LOADOUTS_ID: filled when this is run again after Loadouts' first Upload (Steam gives the id then)")
    else:
        print("the page is complete")


if __name__ == "__main__":
    main()
