"""Builds Sources/prayers.json from the Sefaria API. The liturgy is copied verbatim, never typed here."""
import json, re, urllib.parse, urllib.request
from pathlib import Path

REFS = {
    "ashkenaz": "Siddur Ashkenaz, Berachot, Tefillat HaDerech",
    "sefard": "Siddur Sefard, Blessings After Eating, Traveler's Prayer",
    "edot": "Siddur Edot HaMizrach, Assorted Blessings and Prayers, Traveler's Prayer",
}


def fetch(ref):
    url = "https://www.sefaria.org/api/v3/texts/" + urllib.parse.quote(ref.replace(" ", "_")) + "?version=hebrew&return_format=text_only"
    with urllib.request.urlopen(urllib.request.Request(url, headers={"User-Agent": "generic-client"}), timeout=40) as r:
        v = json.load(r)["versions"][0]
    return v["text"], v["versionTitle"], v["license"]


def split_return(blessing):
    """Cuts the bracketed 'if returning' instruction out of the blessing: before / condition / phrase / after."""
    m = re.search(r"[(\[](אם [^)\]]*?(?:אומר:?|מוסיף)) ([^)\]]+)[)\]](,?) ?", blessing)
    assert m, "return instruction not found"
    condition = re.sub(r" (אומר:?|מוסיף)$", "", m.group(1))
    return {"before": blessing[:m.start()], "condition": condition,
            "phrase": m.group(2) + m.group(3), "after": blessing[m.end():]}


def line(text):
    note = text.startswith(("ואומר", "סימן", "ויכוין", "ויש מוסיפים"))
    return {"text": text, "note": note}


out = {}
for key, ref in REFS.items():
    seg, version, lic = fetch(ref)
    if key == "ashkenaz":
        blessing, extras, when = seg[0], seg[1:], ""
        # editorial initials note inside the Jacob verse, not part of the prayer
        extras = [s.replace(' ר"ת רפאל אוריאל מיכאל', "") for s in extras]
    elif key == "sefard":
        end = seg.index("(וילך לדרכו לשלום:)")
        when, blessing, extras = seg[1], seg[2], seg[3:end]
    else:
        when, blessing, extras = seg[1], seg[2], seg[3:]
    out[key] = {"ref": ref, "version": version, "license": lic, "when": when,
                **split_return(blessing), "extras": [line(s) for s in extras]}

dst = Path(__file__).resolve().parent.parent / "Sources/prayers.json"
dst.write_text(json.dumps(out, ensure_ascii=False, indent=1) + "\n", encoding="utf-8", newline="\n")
for k, v in out.items():
    print(k, v["version"], v["license"], "| cond:", v["condition"], "| phrase:", v["phrase"], "| extras:", len(v["extras"]))
