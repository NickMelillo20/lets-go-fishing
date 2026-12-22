# hook raws -> tintable 512 px icons: neutral grey, bright metal, dark outline, trimmed, 90% fill
import sys
import numpy as np
from PIL import Image, ImageDraw
S, FILL = 512, 0.90
def prep(src):
    im = Image.open(src).convert("RGBA")
    a = np.asarray(im.getchannel("A")).copy(); a[a < 10] = 0
    L = np.asarray(im.convert("L")).astype("float32")
    L = np.interp(L, [0, 40, 90, 150, 200, 255], [0, 22, 122, 192, 230, 255])  # outline stays dark, metal goes light
    g = Image.fromarray(L.astype("uint8"))
    im = Image.merge("RGBA", [g, g, g, Image.fromarray(a)])
    im = im.crop(im.getbbox())
    k = S * FILL / max(im.size)
    im = im.resize((round(im.width * k), round(im.height * k)), Image.LANCZOS)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.paste(im, ((S - im.width) // 2, (S - im.height) // 2))
    return out
def eyelet(im):  # middle of the hole in the ring: transparent pixels the outside cannot reach
    m = Image.fromarray(((np.asarray(im.getchannel("A")) > 128) * 255).astype("uint8"))
    big = Image.new("L", (S + 2, S + 2), 0); big.paste(m, (1, 1))
    ImageDraw.floodfill(big, (0, 0), 255)
    ys, xs = np.nonzero(np.asarray(big) == 0)
    assert len(xs) > 200, "no eyelet hole found"
    return (xs.mean() - 1) / S, (ys.mean() - 1) / S, (ys.min() - 1) / S
def gold(im):
    L = np.asarray(im.convert("L")).astype("float32")
    stops = [0, 22, 120, 192, 232, 255]
    cols = [(38, 18, 6), (46, 22, 6), (196, 106, 20), (255, 190, 36), (255, 232, 110), (255, 252, 226)]
    ch = [Image.fromarray(np.interp(L, stops, [c[i] for c in cols]).astype("uint8")) for i in range(3)]
    return Image.merge("RGBA", ch + [im.getchannel("A")])
if __name__ == "__main__":
    for src, name in zip(sys.argv[2::2], sys.argv[3::2]):
        im = prep(src); im.save(f"{sys.argv[1]}/{name}.png")
        x, y, top = eyelet(im)
        a = np.asarray(im.getchannel("A")); ring_top = np.nonzero(a.max(1) > 128)[0][0] / S
        print(name, im.size, "bbox", im.getbbox(), f"eyelet hole centre x={x:.3f} y={y:.3f}; ring top edge y={ring_top:.3f}")
        if name == "hook": gold(im).save(f"{sys.argv[1]}/hook_gold.png")
