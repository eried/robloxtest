#!/usr/bin/env python3
"""Upload sounds and publish Catch an Egg!, reusing tools/roblox.py.

python3 zoo/tools/publish.py audio | refs | ready | grant | publish | restart | name | status | public
The place and universe ids live in zoo/publish.json. While they are 0 only the sounds are uploaded.
"""
import json
import os
import re
import sys

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "..", "tools"))
import roblox  # noqa: E402

roblox.CONFIG = os.path.join(ROOT, "src", "shared", "Config.luau")
roblox.AUDIO = [
    ("SfxId", os.path.join(ROOT, "sounds", "ZooSfx.mp3"), "Catch an Egg sounds"),
    ("MusicId", os.path.join(ROOT, "music", "ZooIsland.mp3"), "Catch an Egg island music"),
    ("PartyId", os.path.join(ROOT, "music", "ZooParty.mp3"), "Catch an Egg party music"),
    ("BeachId", os.path.join(ROOT, "music", "ZooBeach.mp3"), "Catch an Egg beach music"),
    ("SnowId", os.path.join(ROOT, "music", "ZooSnow.mp3"), "Catch an Egg snow music"),
    ("CandyId", os.path.join(ROOT, "music", "ZooCandy.mp3"), "Catch an Egg candy music"),
    ("AmbienceId", os.path.join(ROOT, "music", "ZooAmbience.mp3"), "Catch an Egg waves and birds"),
]
PLACE_FILE = os.path.join(ROOT, "CatchAnEgg.rbxlx")
with open(os.path.join(ROOT, "publish.json")) as f:
    IDS = json.load(f)
if IDS.get("place"):
    os.environ["PLACE_ID"] = str(IDS["place"])
if IDS.get("universe"):
    os.environ["UNIVERSE_ID"] = str(IDS["universe"])


def ready():
    """Prints yes when the game is known, so the workflow knows it can publish. The place id is looked up from the universe"""
    print("yes" if IDS.get("place") or IDS.get("universe") else "no")


def refs():
    """Writes place/Sounds.model.json so the published place holds every sound"""
    with open(roblox.CONFIG) as f:
        ids = re.findall(r"\b(\w+)Id = (\d{6,}),", f.read())
    children = [{"Name": n, "ClassName": "Sound", "Properties": {"SoundId": f"rbxassetid://{a}", "Volume": 0}} for n, a in ids]
    os.makedirs(os.path.join(ROOT, "place"), exist_ok=True)
    with open(os.path.join(ROOT, "place", "Sounds.model.json"), "w") as f:
        json.dump({"ClassName": "Folder", "Children": children}, f, indent=2)
    print("Sounds in the place:", ", ".join(f"{n} {a}" for n, a in ids) or "none yet")


def publish():
    place = roblox.place_id()
    universe = roblox.universe_id(place)
    with open(PLACE_FILE, "rb") as f:
        data = f.read()
    url = f"{roblox.API}/universes/v1/{universe}/places/{place}/versions?versionType=Published"
    res = roblox.call("POST", url, data, {"Content-Type": "application/xml"})
    print("Published version", res.get("versionNumber"))


if __name__ == "__main__":
    actions = {"audio": roblox.audio, "refs": refs, "ready": ready, "grant": roblox.grant, "publish": publish, "restart": roblox.restart,
               "name": roblox.set_name, "status": roblox.status, "public": roblox.make_public}
    actions[sys.argv[1]]()
