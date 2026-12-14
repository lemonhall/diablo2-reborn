"""Zoomed preview of a few character sprites for visual QA."""
import json, os, sys
from PIL import Image
from art_common import GEN, ROOT, load_manifest

def main():
    m = load_manifest()
    names = sys.argv[1:] or list(m.get("chars", {}).keys())[:1]
    fw = 104; fh = 120
    picks = [("idle", 0, 0), ("walk", 1, 0), ("walk", 2, 1), ("attack", 1, 0), ("attack", 2, 0), ("cast", 1, 0), ("hit", 0, 0), ("walk", 2, 4),
             ("idle", 0, 1), ("attack", 1, 1), ("attack", 2, 1), ("idle", 0, 2), ("walk", 2, 2), ("attack", 1, 2), ("attack", 2, 2), ("cast", 1, 2)]
    scale = 2
    per_row = 8
    rows_per_char = 2
    out = Image.new("RGBA", (per_row * fw * scale, len(names) * rows_per_char * fh * scale), (40, 36, 44, 255))
    for i, name in enumerate(names):
        meta = m["chars"][name]
        sheet = Image.open(os.path.join(GEN, meta["file"]))
        for j, (anim, fr, d) in enumerate(picks):
            a = meta["anims"][anim]
            if fr >= a["n"]:
                fr = 0
            row = a["start"] + d
            tile = sheet.crop((fr * fw, row * fh, fr * fw + fw, row * fh + fh))
            tile = tile.resize((fw * scale, fh * scale), Image.NEAREST)
            ox = (j % per_row) * fw * scale
            oy = (i * rows_per_char + j // per_row) * fh * scale
            out.alpha_composite(tile, (ox, oy))
    out.save(os.path.join(ROOT, "shots", "preview_chars_zoom.png"))
    print("saved", out.size)

if __name__ == "__main__":
    main()
