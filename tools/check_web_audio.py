"""Check the exported game's actual Web Audio output in an isolated browser."""

import argparse
import functools
import http.server
import os
from pathlib import Path
import threading

from playwright.sync_api import sync_playwright

# A disconnected browser mixer can still report running players and healthy
# native buses. Meter only the nodes that feed the browser's speakers. Leave
# the original routing intact, without connecting the meters to the output.
METER = """
window.gardenPeak = 0;
window.gardenSound = null;
const connect = AudioNode.prototype.connect;
AudioNode.prototype.connect = function (...args) {
    const result = connect.apply(this, args);
    if (args[0] === this.context.destination) {
        window.gardenSound = this.context;
        const meter = this.context.createAnalyser();
        // Keep short attacks in view across a slow software-rendered frame.
        meter.fftSize = 32768;
        connect.call(this, meter);
        const samples = new Float32Array(meter.fftSize);
        // While the sound rests, the meter still shows its last moment.
        const clock = Object.getOwnPropertyDescriptor(BaseAudioContext.prototype, "currentTime").get;
        let last = -1;
        setInterval(() => {
            const now = clock.call(this.context);
            if (now === last) return;
            last = now;
            meter.getFloatTimeDomainData(samples);
            for (const v of samples) {
                window.gardenPeak = Math.max(window.gardenPeak, Math.abs(v));
            }
        }, 50);
    }
    return result;
};
"""


# A disposable browser starts on the low C. Silence everything except the
# child's instruments in the real Godot 4.3 settings file. Otherwise the
# weather alone can pass every output check, even with a broken piano.
PIANO_GARDEN = """
() => new Promise((resolve, reject) => {
    localStorage.setItem("the-good-garden:garden_1", JSON.stringify({
        schema_version: 2, revision: 1, days: {current_day: 77},
        invitations: {pending_id: ""}, journal: [], observations: [],
        discovery: {home: 1, garden: 2, village: 2},
        player: {position: [-21.24, 0.2, 2.78], facing: 0},
        world: {"player.name": "Fern", "player.gender": "girl"}
    }));
    const req = indexedDB.open("/userfs", 21);
    req.onerror = () => reject(req.error);
    req.onupgradeneeded = () => {
        req.result.createObjectStore("FILE_DATA").createIndex("timestamp", "timestamp");
    };
    req.onsuccess = () => {
        const db = req.result;
        const tx = db.transaction("FILE_DATA", "readwrite");
        const contents = new TextEncoder().encode(JSON.stringify({
            volume_ambience: 0, volume_effects: 0, volume_music: 0
        }));
        const files = tx.objectStore("FILE_DATA");
        let path = "/userfs";
        for (const dir of ["godot", "app_userdata", "The Good Garden"]) {
            path += "/" + dir;
            files.put({timestamp: new Date(), mode: 16895}, path);
        }
        files.put({timestamp: new Date(), mode: 33206, contents}, path + "/settings.json");
        tx.onabort = () => reject(tx.error);
        tx.oncomplete = () => { db.close(); resolve(); };
    };
})
"""


# What Safari does to a page that was away, on the game's own AudioContext.
# "interrupted": resume() is ignored outside a touch (WebKit 273511, 281955).
# "frozen": it says "running" and its clock stands (WebKit 263627, 276016).
FAULT = """
(kind) => {
    const sound = window.gardenSound;
    const browser = Object.getPrototypeOf(AudioContext.prototype);
    const mend = () => {
        for (const part of ["state", "currentTime", "resume", "suspend"]) delete sound[part];
        return browser.resume.call(sound);
    };
    const own = (part, get) => Object.defineProperty(sound, part, {configurable: true, get});
    let touched = false;
    let rested = false;
    addEventListener("touchend", () => { touched = true; setTimeout(() => { touched = false; }); }, true);
    browser.suspend.call(sound);
    if (kind === "interrupted") {
        own("state", () => "interrupted");
        sound.suspend = () => Promise.resolve();
        sound.resume = () => touched ? mend() : new Promise(() => {});
    } else {
        const still = sound.currentTime;
        own("state", () => rested ? "suspended" : "running");
        own("currentTime", () => still);
        sound.suspend = () => { rested = true; return Promise.resolve(); };
        sound.resume = () => rested ? mend() : Promise.resolve();
    }
}
"""

SHOW = """
(hidden) => {
    Object.defineProperty(document, "hidden", {configurable: true, get: () => hidden});
    document.dispatchEvent(new Event("visibilitychange"));
}
"""


def check_away(page):
    """The meadow on the title has to come back after each way of losing it."""
    def quiet(label):
        page.wait_for_timeout(1000)
        page.evaluate("window.gardenPeak = 0")
        page.wait_for_timeout(400)
        if page.evaluate("window.gardenPeak") > 0.0005:
            raise SystemExit(f"Expected silence: {label}")

    def back(label):
        page.wait_for_function("window.gardenPeak > 0.001", timeout=8000)
        print(f"Sound came back {label}")

    page.touchscreen.tap(15, 15)
    back("at the first touch")
    page.evaluate(SHOW, True)
    quiet("another page is in front")
    page.evaluate(SHOW, False)
    back("with the page, without a touch")
    page.evaluate(FAULT, "frozen")
    page.wait_for_timeout(300)
    page.evaluate("window.gardenPeak = 0")
    back("by itself after its clock stood still")
    page.evaluate(FAULT, "interrupted")
    quiet("the tablet holds the sound")
    page.touchscreen.tap(15, 15)
    back("at a touch after the tablet held it")


def check_pianos(page):
    page.keyboard.press("Enter")
    page.wait_for_selector("#gg-garden", state="visible", timeout=90000)
    page.wait_for_selector("#gg-garden", state="hidden", timeout=240000)

    def measure(label, action):
        page.wait_for_timeout(2600)
        page.evaluate("window.gardenPeak = 0")
        page.wait_for_timeout(500)
        if page.evaluate("window.gardenPeak") > 0.002:
            raise SystemExit(f"Expected quiet before {label}")
        action()
        page.wait_for_function("window.gardenPeak > 0.02", timeout=30000)
        print(f"{label} reached the browser output, peak {page.evaluate('window.gardenPeak'):.3f}")

    try:
        measure("Walking on a key", lambda: page.keyboard.down("d"))
    finally:
        page.keyboard.up("d")
    page.touchscreen.tap(538, 328)  # Backpack
    page.wait_for_timeout(1800)
    page.touchscreen.tap(364, 199)  # Music
    measure("Backpack key", lambda: page.touchscreen.tap(137, 230))
    measure("Drum", lambda: page.touchscreen.tap(130, 297))
    measure("Cat", lambda: page.touchscreen.tap(347, 297))


def check(url, piano=False, away=False):
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(
            executable_path=os.getenv("CHROMIUM"), ignore_default_args=["--mute-audio"],
            args=["--enable-gpu", "--ignore-gpu-blocklist", "--use-gl=angle", "--use-angle=gl"]
            if os.getenv("DISPLAY") else [],
        )
        page = browser.new_page(viewport={"width": 640, "height": 360}, has_touch=True)
        page.add_init_script(METER)
        if piano:
            page.goto(url.replace("index.html", "index.png"))
            page.evaluate(PIANO_GARDEN)
        page.goto(url)
        page.wait_for_selector("#canvas", timeout=90000)
        page.wait_for_selector("#status", state="detached", timeout=90000)
        if piano:
            check_pianos(page)
            browser.close()
            return
        if away:
            check_away(page)
            browser.close()
            return
        # Unlock audio on browsers that require a gesture. Stay on the title,
        # where the only sound should be the meadow, with reading switched off.
        page.touchscreen.tap(15, 15)
        page.wait_for_timeout(1500)
        page.evaluate("window.gardenPeak = 0")
        page.wait_for_timeout(3000)
        peak = page.evaluate("window.gardenPeak")
        browser.close()
        if not 0.001 < peak <= 1:
            raise SystemExit(f"Expected audible meadow sounds at the speakers, peak {peak}")
        print(f"Title ambience reached the browser output, peak {peak:.3f}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("folder", type=Path, nargs="?", default=Path("build/web"))
    parser.add_argument("--piano", action="store_true", help="Isolate the two pianos and sound pads")
    parser.add_argument("--away", action="store_true", help="Imitate Safari losing the sound of a page that was away")
    args = parser.parse_args()
    folder = args.folder
    if not (folder / "index.html").is_file():
        raise SystemExit(f"Missing Web export in {folder}")
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(folder))
    with http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            check(f"http://127.0.0.1:{server.server_port}/index.html", args.piano, args.away)
        finally:
            server.shutdown()
