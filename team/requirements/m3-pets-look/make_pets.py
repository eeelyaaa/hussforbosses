"""Art-director block-outs for the 7 pets (M3-F9-1). Writes pet_*.json in the voxel builder's format to OUTDIR.
python make_pets.py OUTDIR
Source of team/requirements/m3-pets-look/pet_*.json (art-director, 2026-11-27). Cube indices; see build_boss.py for the fill format."""
import json, os, sys

CUBE = 0.25
INK, WHITE = "#14151C", "#F2F5F8"

def box(g, b, c, **kw):
    f = {"g": g, "box": list(b), "c": c if isinstance(c, list) else [c]}
    f.update(kw); return f

def rbox(g, b, c):
    """Box with its 12 edges trimmed one cube (rounded block)."""
    x0, y0, z0, x1, y1, z1 = b
    return [box(g, (x0, y0 + 1, z0 + 1, x1, y1 - 1, z1 - 1), c),
            box(g, (x0 + 1, y0, z0 + 1, x1 - 1, y1, z1 - 1), c),
            box(g, (x0 + 1, y0 + 1, z0, x1 - 1, y1 - 1, z1), c)]

def paint(g, b, c, mirror=False):
    f = box(g, b, c, paint=True)
    if mirror: f["mirror"] = True
    return f

def eyes(yf, z, x=1, glint=True):
    """Family eye: 2x2 ink, one white glint cube top-outer, on the front layer yf."""
    out = [paint("Head", (x, yf, z, x + 2, yf + 1, z + 2), "ink", True)]
    if glint: out.append(paint("Head", (x + 1, yf, z + 1, x + 2, yf + 1, z + 2), "white", True))
    return out

def patch_eyes(yf, z, x=1):
    """Eye on a dark patch (badger band, panda patch): reversed, white 2x2 with one ink pupil bottom-inner."""
    return [paint("Head", (x, yf, z, x + 2, yf + 1, z + 2), "white", True),
            paint("Head", (x, yf, z, x + 1, yf + 1, z + 1), "ink", True)]

def smile(yf, z):
    """Family smile: 2 ink cubes centred at z, corners up at z+1."""
    return [paint("Head", (-1, yf, z, 1, yf + 1, z + 1), "ink"),
            paint("Head", (1, yf, z + 1, 2, yf + 1, z + 2), "ink", True)]

def pet(pid, name, doc, palette, groups, fills):
    pal = {"ink": INK, "white": WHITE}; pal.update(palette)
    return {"_doc": "%s (%s). Art-director block-out M3-F9-1, %s" % (name, pid, doc), "id": pid, "cube": CUBE,
            "palette": pal, "groups": groups, "fills": fills}

P = []

# 1 Muscle Mole: pet_power. Plum fur, big pink nose, red sweatband, both arms up in a double-biceps flex.
f = []
f += [box("Body", (1, -3, 0, 3, 0, 1), "pink", mirror=True)]
f += rbox("Body", (-4, -3, 1, 4, 3, 5), ["fur", "fur", "fur2"])
f += [paint("Body", (-2, -3, 2, 2, -2, 4), "belly")]
f += rbox("Head", (-5, -4, 5, 5, 3, 12), ["fur", "fur", "fur2"])
f += [paint("Head", (-5, -4, 10, 5, 3, 11), "band")]
f += eyes(-4, 8)
f += [paint("Head", (-1, -4, 6, 1, -3, 7), "ink"), paint("Head", (1, -4, 7, 2, -3, 8), "ink", True)]
f += [paint("Head", (3, -4, 7, 4, -3, 8), "blush", True)]
f += [box("Head", (-1, -5, 7, 1, -4, 9), ["pink"])]
f += [box("FistL", (4, -1, 3, 7, 1, 5), ["fur", "fur2"], mirror=True, mirror_group="FistR"),
      box("FistL", (6, -1, 5, 8, 1, 8), ["fur", "fur2"], mirror=True, mirror_group="FistR"),
      box("FistL", (5, -2, 8, 9, 1, 11), ["pink", "pink2"], mirror=True, mirror_group="FistR")]
P.append(pet("pet_power", "Muscle Mole", "hop. Benefit 2x Power: both arms raised in a flex, red sweatband (Huss red = your punch).",
             {"fur": "#6B5A7A", "fur2": "#7B6A8C", "belly": "#E9D2C0", "pink": "#F4A3B4", "pink2": "#EE93A6",
              "band": "#E02A2A", "blush": "#E98AA6"},
             {"Body": {"pivot": [0, 0, 0]}, "Head": {"pivot": [0, 0, 5]},
              "FistL": {"pivot": [4, 0, 4]}, "FistR": {"pivot": [-4, 0, 4]}}, f))

# 2 Penny Pig: pet_cash. Round pink pig, wide snout, two cash-green bill wings; floats.
f = []
f += [box("Body", (2, -1, 0, 4, 1, 1), "pink", mirror=True), box("Body", (2, 3, 0, 4, 5, 1), "pink", mirror=True)]
f += rbox("Body", (-4, -1, 1, 4, 6, 7), ["pink", "pink", "pink2"])
f += [box("Body", (0, 6, 4, 1, 7, 5), "pink2"), box("Body", (0, 7, 5, 1, 8, 6), "pink2"), box("Body", (-1, 7, 6, 0, 8, 7), "pink2")]
f += rbox("Head", (-5, -4, 3, 5, 2, 11), ["pink", "pink", "pink2"])
f += eyes(-4, 8)
f += [paint("Head", (3, -4, 6, 4, -3, 7), "blush", True)]
f += [box("Head", (-2, -5, 4, 2, -4, 7), "snout"), paint("Head", (1, -5, 5, 2, -4, 6), "nostril", True)]
f += [box("Head", (3, -3, 11, 5, -1, 12), "pink2", mirror=True), box("Head", (4, -3, 12, 5, -2, 13), "pink2", mirror=True)]
f += [box("WingL", (4, 1, 6, 7, 2, 9), "cash", mirror=True, mirror_group="WingR"),
      box("WingL", (6, 1, 9, 8, 2, 11), "cash", mirror=True, mirror_group="WingR"),
      paint("WingL", (5, 1, 7, 7, 2, 8), "cash2", True),
      paint("WingL", (6, 1, 9, 7, 2, 10), "cashDark", True)]
P.append(pet("pet_cash", "Penny Pig", "float. Benefit 2x Cash: wings made of cash-green bills (cash green = earned cash).",
             {"pink": "#F6A5C0", "pink2": "#EE93B2", "snout": "#FFC7D8", "nostril": "#B4527A", "blush": "#E5708F",
              "cash": "#2FB341", "cash2": "#7FD88A", "cashDark": "#1F8A30"},
             {"Body": {"pivot": [0, 2, 0]}, "Head": {"pivot": [0, -1, 6]},
              "WingL": {"pivot": [4, 1, 7]}, "WingR": {"pivot": [-4, 1, 7]}}, f))

# 3 Rocket Duck: pet_zoom. Turquoise duck, long orange bill, goggles up on the brow, a white rocket on its back.
f = []
f += [box("Body", (1, -5, 0, 3, -1, 1), "bill", mirror=True)]
f += rbox("Body", (-4, -3, 1, 4, 4, 6), ["teal", "teal", "teal2"])
f += [paint("Body", (-2, -3, 2, 2, -2, 5), "belly")]
f += [box("Body", (4, -1, 2, 5, 3, 5), "teal2", mirror=True), box("Body", (4, 2, 4, 5, 4, 6), "teal2", mirror=True)]
f += rbox("Head", (-4, -4, 6, 4, 2, 12), ["teal", "teal", "teal3"])
f += [box("Head", (-3, -7, 7, 3, -4, 8), "bill2"), box("Head", (-3, -7, 8, 3, -4, 9), "bill")]
f += eyes(-4, 9)
f += [paint("Head", (-4, -4, 11, 4, 2, 12), "ink")]
f += [box("Head", (1, -5, 11, 3, -4, 13), "lens", mirror=True), paint("Head", (2, -5, 12, 3, -4, 13), "white", True)]
f += [box("Head", (0, -1, 12, 1, 1, 13), "teal3", mirror=True), box("Head", (0, 0, 13, 1, 1, 14), "teal3")]
f += [box("Sig", (-2, 4, 3, 2, 6, 9), "rocket"), box("Sig", (-1, 4, 9, 1, 6, 10), "rocket"),
      box("Sig", (2, 4, 3, 3, 6, 5), "ink", mirror=True), box("Sig", (-2, 4, 2, 2, 6, 3), "ink"),
      box("Sig", (-1, 4, 0, 1, 6, 2), ["flame", "flame", "flameCore"])]
P.append(pet("pet_zoom", "Rocket Duck", "float with a forward lean. Benefit speed: rocket on the back, goggles. 'flame' and 'flameCore' are Neon at Studio setup.",
             {"teal": "#2FC4B8", "teal2": "#27AFA4", "teal3": "#4ED6CA", "belly": "#E3F7F3", "bill": "#FFA53A",
              "bill2": "#E88E2A", "lens": "#9FD8F5", "rocket": "#F3F5FA", "flame": "#FF8A1F", "flameCore": "#FFD84A"},
             {"Body": {"pivot": [0, 0, 0]}, "Head": {"pivot": [0, -1, 6]}, "Sig": {"pivot": [0, 4, 6]}}, f))

# 4 Brawl Badger: pet_brawler. Silver badger, white face, dark eye bands, two big red boxing gloves up in guard.
f = []
f += [box("Body", (1, -3, 0, 3, 0, 1), "dark", mirror=True)]
f += rbox("Body", (-4, -3, 1, 4, 3, 6), ["fur", "fur", "fur2"])
f += [paint("Body", (-2, -3, 2, 2, -2, 5), "belly")]
f += rbox("Head", (-5, -4, 6, 5, 2, 12), ["fur", "fur", "fur2"])
f += [paint("Head", (-4, -4, 7, 4, -3, 11), "face"), paint("Head", (-1, -4, 7, 1, 2, 12), "face")]
f += [paint("Head", (1, -4, 8, 4, -3, 11), "dark", True)]
f += patch_eyes(-4, 9)
f += [paint("Head", (-2, -4, 7, 2, -3, 8), "ink")]
f += [box("Head", (3, -1, 12, 5, 1, 13), "dark", mirror=True)]
f += [box("FistL", (2, -4, 3, 6, -3, 7), "cuff", mirror=True, mirror_group="FistR"),
      box("FistL", (2, -7, 3, 6, -4, 7), ["glove", "glove", "glove2"], mirror=True, mirror_group="FistR"),
      paint("FistL", (2, -7, 6, 3, -6, 7), "gloveHi", True)]
P.append(pet("pet_brawler", "Brawl Badger", "hop. Benefit 1.5x fight damage: red boxing gloves up in guard (Huss red = your punch).",
             {"fur": "#948A7E", "fur2": "#857B70", "face": "#F2F5F8", "dark": "#2B303C", "belly": "#E8DFCF",
              "glove": "#E02A2A", "glove2": "#C92424", "gloveHi": "#F25555", "cuff": "#F2F5F8"},
             {"Body": {"pivot": [0, 0, 0]}, "Head": {"pivot": [0, -1, 6]},
              "FistL": {"pivot": [4, -3, 5]}, "FistR": {"pivot": [-4, -3, 5]}}, f))

# 5 Heart Hedgehog: pet_guard. Low dome of brown spikes, tan face and snout, a red cube heart standing on its back.
f = []
f += [box("Body", (2, -3, 0, 4, -1, 1), "face2", mirror=True), box("Body", (2, 2, 0, 4, 4, 1), "face2", mirror=True)]
f += rbox("Body", (-5, -3, 1, 5, 6, 7), ["spike", "spike", "spike2", "spikeTip"])
f += [box("Body", (-4, -2, 7, 4, 5, 8), ["spike", "spike2", "spikeTip"])]
for x, y, z in [(1, -1, 8), (3, 0, 8), (2, 2, 8), (4, 3, 7), (0, 4, 8), (3, 5, 6), (5, 1, 5), (5, 4, 4), (2, 6, 5), (0, 6, 3)]:
    f.append(box("Body", (x, y, z, x + 1, y + 1, z + 1), "spikeTip", mirror=True))
f += rbox("Head", (-4, -5, 1, 4, 0, 7), ["face", "face", "face2"])
f += eyes(-5, 4)
f += [box("Head", (-1, -7, 2, 1, -5, 4), "face2"), box("Head", (-1, -8, 3, 1, -7, 4), "ink")]
f += [paint("Head", (2, -5, 2, 3, -4, 3), "blush", True)]
for z, x0, x1 in [(0, 0, 1), (1, 0, 2), (2, 0, 3), (3, 0, 3), (4, 1, 3)]:
    f.append(box("Sig", (x0, 2, 8 + z, x1, 4, 9 + z), "heart", mirror=True))
f += [paint("Sig", (-3, 2, 11, -1, 3, 12), "heartHi"), paint("Sig", (-3, 2, 10, -2, 3, 11), "heartHi")]
P.append(pet("pet_guard", "Heart Hedgehog", "hop, low. Benefit +2 hearts: a red cube heart on its back (Huss red = the hearts).",
             {"spike": "#8A5A3C", "spike2": "#9C6A47", "spikeTip": "#6E4630", "face": "#F0D3A8", "face2": "#E2C092",
              "blush": "#E98AA6", "heart": "#E02A2A", "heartHi": "#F25555"},
             {"Body": {"pivot": [0, 0, 0]}, "Head": {"pivot": [0, -2, 3]}, "Sig": {"pivot": [0, 3, 8]}}, f))

# 6 Zen Panda: pet_focus. Sits cross-legged, eyes closed, a flash-yellow square ring turning slowly at its waist.
f = []
f += [box("Body", (-5, -4, 0, 5, 1, 2), "dark"), paint("Body", (3, -4, 0, 5, -3, 1), "pad", True)]
f += rbox("Body", (-4, -2, 1, 4, 3, 6), ["white", "white", "white2"])
f += [box("Body", (3, -3, 2, 5, 1, 6), "dark", mirror=True), box("Body", (-2, -4, 2, 2, -2, 4), "dark")]
f += rbox("Head", (-5, -3, 6, 5, 3, 12), ["white", "white", "white2"])
f += [paint("Head", (1, -3, 8, 3, -2, 10), "dark", True), paint("Head", (2, -3, 9, 4, -2, 11), "dark", True),
      paint("Head", (2, -3, 9, 3, -2, 10), "white", True)]
f += [paint("Head", (-1, -3, 8, 1, -2, 9), "ink"), paint("Head", (1, -3, 7, 2, -2, 8), "ink", True)]
f += [box("Head", (3, -1, 12, 5, 1, 13), "dark", mirror=True)]
f += [box("Sig", (-7, -6, 4, 7, -5, 5), "ring"), box("Sig", (-7, 5, 4, 7, 6, 5), "ring"),
      box("Sig", (-7, -5, 4, -6, 5, 5), "ring"), box("Sig", (6, -5, 4, 7, 5, 5), "ring")]
P.append(pet("pet_focus", "Zen Panda", "float, seated. Benefit wider perfect zone: a flash-yellow ring at its waist (flash yellow = the timing band and Perfect). 'ring' is Neon at Studio setup.",
             {"white2": "#E2E6EC", "dark": "#22262E", "pad": "#F4A3B4", "ring": "#FFF36B"},
             {"Body": {"pivot": [0, 0, 0]}, "Head": {"pivot": [0, 0, 6]}, "Sig": {"pivot": [0, 0, 4]}}, f))

# 7 Vault Hamster: pet_vault. Sand hamster with a dark back stripe and puffed cheeks, hugging a slate safe.
f = []
f += [box("Body", (1, -3, 0, 3, -1, 1), "pink", mirror=True)]
f += rbox("Body", (-4, -3, 1, 4, 3, 6), ["fur", "fur", "fur2"])
f += [paint("Body", (-1, -3, 1, 1, 3, 6), "stripe")]
f += rbox("Head", (-5, -4, 6, 5, 2, 12), ["fur", "fur", "fur2"])
f += [paint("Head", (-1, -3, 11, 1, 2, 12), "stripe")]
f += [box("Head", (4, -3, 6, 6, 0, 9), ["fur", "fur2"], mirror=True)]
f += [paint("Head", (-2, -4, 7, 2, -3, 9), "cream"), paint("Head", (-1, -4, 8, 1, -3, 9), "pink"),
      paint("Head", (-1, -4, 7, 1, -3, 8), "ink")]
f += eyes(-4, 9)
f += [paint("Head", (3, -4, 8, 4, -3, 9), "blush", True)]
f += [box("Head", (3, -1, 12, 5, 1, 13), "fur2", mirror=True), paint("Head", (3, -1, 12, 4, 0, 13), "pink", True)]
f += [box("Body", (-3, -7, 2, 3, -3, 7), ["safe", "safe", "safe2"]), paint("Body", (-2, -7, 3, 2, -6, 6), "cash"),
      paint("Body", (2, -7, 2, 3, -3, 3), "handle", True), paint("Body", (2, -7, 6, 3, -3, 7), "handle", True),
      box("Body", (3, -6, 4, 5, -3, 6), "fur", mirror=True)]
f += [box("Sig", (-2, -8, 3, 2, -7, 6), "door"), box("Sig", (-1, -9, 4, 1, -8, 6), "dial"),
      paint("Sig", (-1, -9, 4, 0, -8, 5), "ink"), box("Sig", (1, -8, 4, 2, -7, 5), "handle")]
P.append(pet("pet_vault", "Vault Hamster", "hop. Benefit +4 h pad cap: hugs a small safe whose door swings open on cash green.",
             {"fur": "#D4A46E", "fur2": "#C8975F", "stripe": "#7A5A44", "cream": "#F7E9D2", "pink": "#F4A3B4",
              "blush": "#E98AA6", "safe": "#5C6BA8", "safe2": "#53609A", "door": "#3E4A86", "dial": "#F2F5F8", "handle": "#FFC21A",
              "cash": "#2FB341"},
             {"Body": {"pivot": [0, 0, 0]}, "Head": {"pivot": [0, -1, 6]}, "Sig": {"pivot": [-2, -8, 3]}}, f))

if __name__ == "__main__":
    out = sys.argv[1]; os.makedirs(out, exist_ok=True)
    for p in P:
        json.dump(p, open(os.path.join(out, p["id"] + ".json"), "w"), indent=1)
    print("wrote", [p["id"] for p in P])
