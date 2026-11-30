"""M6 AU-0: search the public Creator Store (toolbox API, no sign-in) for free Music; save every record found.
Usage: python tools/audio/m6_store_search.py <slot> <query> [<query> ...]   -> assets-src/audio/m6/store/<slot>_raw.json
Keeps Music from verified creators with price 0. A record proves the id is listed free; it is NOT a load test (G1 runs PreloadAsync)."""
import json, sys, urllib.request, urllib.parse, pathlib
OUT = pathlib.Path(__file__).resolve().parents[2] / "assets-src/audio/m6/store"
def get(q, token=None):
    u = "https://apis.roblox.com/toolbox-service/v2/assets:search?searchCategoryType=Audio&maxPageSize=30&query=" + urllib.parse.quote(q)
    if token: u += "&pageToken=" + urllib.parse.quote(token)
    r = urllib.request.Request(u, headers={"User-Agent": "Mozilla/5.0"})
    return json.load(urllib.request.urlopen(r, timeout=30))
slot, queries = sys.argv[1], sys.argv[2:]
found = {}
for q in queries:
    try: d = get(q)
    except Exception as e: print("ERR", q, e); continue
    for it in d.get("creatorStoreAssets", []):
        a, c = it["asset"], it["creator"]
        price = it.get("creatorStoreProduct", {}).get("purchasePrice", {}).get("quantity", {}).get("significand", -1)
        if a.get("audioType") != "Music" or price != 0 or not c.get("verified"): continue
        found[a["id"]] = {"id": a["id"], "title": a["title"], "artist": a.get("artist"), "album": a.get("album"), "genre": a.get("genre"),
            "durationSeconds": a.get("durationSeconds"), "creator": c["name"], "creatorId": c["userId"], "verified": c["verified"],
            "price": price, "updateTime": a.get("updateTime"), "query": q}
(OUT / f"{slot}_raw.json").write_text(json.dumps(list(found.values()), indent=1), encoding="utf-8")
for v in found.values(): print(v["id"], "|", v["title"], "|", v["artist"], "|", v["album"], "|", v["genre"], "|", v["durationSeconds"], "s |", v["creator"])
print(len(found), "records")
