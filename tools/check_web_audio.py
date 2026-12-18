"""Check the exported game's actual Web Audio output in an isolated browser."""

import functools
import http.server
import os
from pathlib import Path
import sys
import threading

from playwright.sync_api import sync_playwright

# A disconnected browser mixer can still report running players and healthy
# native buses. Meter only the nodes that feed the browser's speakers. Leave
# the original routing intact, without connecting the meters to the output.
METER = """
window.gardenPeak = 0;
const connect = AudioNode.prototype.connect;
AudioNode.prototype.connect = function (...args) {
    const result = connect.apply(this, args);
    if (args[0] === this.context.destination) {
        const meter = this.context.createAnalyser();
        connect.call(this, meter);
        const samples = new Float32Array(meter.fftSize);
        setInterval(() => {
            meter.getFloatTimeDomainData(samples);
            for (const v of samples) {
                window.gardenPeak = Math.max(window.gardenPeak, Math.abs(v));
            }
        }, 50);
    }
    return result;
};
"""


def check(url):
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(executable_path=os.getenv("CHROMIUM"))
        page = browser.new_page(viewport={"width": 800, "height": 450}, has_touch=True)
        page.add_init_script(METER)
        page.goto(url)
        page.wait_for_selector("#canvas", timeout=90000)
        page.wait_for_selector("#status", state="detached", timeout=90000)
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
    folder = Path(sys.argv[1]) if len(sys.argv) > 1 else Path("build/web")
    if not (folder / "index.html").is_file():
        raise SystemExit(f"Missing Web export in {folder}")
    handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=str(folder))
    with http.server.ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            check(f"http://127.0.0.1:{server.server_port}/index.html")
        finally:
            server.shutdown()
