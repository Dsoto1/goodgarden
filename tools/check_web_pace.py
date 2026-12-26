"""Run tools/guardian_probe.tscn inside an exported game in Chromium.

The export must keep tools/ (take "tools/*" out of the Web preset's
exclude_filter in a throwaway copy). Times every picture the browser asks for
from outside the game as well, and counts what goes to the graphics card.

  python3 tools/check_web_pace.py build/web -- --only=walk,garden
  --draw    let the software renderer draw too. Without it the drawing calls
            are counted and left out, so that what remains is the game's own
            work. Neither says how fast a real tablet is.
  --slow=4  slow the processor down, as a modest tablet's would be
"""

import argparse
import functools
import http.server
import json
import os
from pathlib import Path
import sys
import threading
import time

from playwright.sync_api import sync_playwright

WATCH = """
(() => {
    const draw = %s;
    const counts = window.guard = {frames: [], calls: 0, programs: 0, uploads: 0, up: 0, began: performance.now()};
    const gl = WebGL2RenderingContext.prototype;
    for (const name of ["drawElements", "drawArrays", "drawElementsInstanced", "drawArraysInstanced"]) {
        const real = gl[name];
        gl[name] = function (...args) { counts.calls++; if (draw) return real.apply(this, args); };
    }
    for (const [name, key] of [["linkProgram", "programs"], ["texImage2D", "uploads"], ["compressedTexImage2D", "uploads"]]) {
        const real = gl[name];
        gl[name] = function (...args) { counts[key]++; return real.apply(this, args); };
    }
    const ask = window.requestAnimationFrame.bind(window);
    window.requestAnimationFrame = (step) => ask((now) => {
        const began = performance.now();
        const calls = counts.calls, programs = counts.programs;
        step(now);
        counts.frames.push([performance.now() - began, counts.calls - calls, counts.programs - programs]);
    });
})()
"""


def middle(numbers, share=0.5):
    numbers = sorted(numbers)
    return numbers[min(len(numbers) - 1, int(len(numbers) * share))] if numbers else 0


def check(url, args, extra, seconds):
    rows = []
    with sync_playwright() as playwright:
        browser = playwright.chromium.launch(
            executable_path=os.getenv("CHROMIUM"),
            args=["--use-gl=angle", "--use-angle=swiftshader", "--enable-unsafe-swiftshader", "--ignore-gpu-blocklist",
                  "--js-flags=--expose-gc", "--enable-precise-memory-info"])
        page = browser.new_page(viewport={"width": args.width, "height": args.height}, has_touch=True)
        if args.slow > 1:
            page.context.new_cdp_session(page).send("Emulation.setCPUThrottlingRate", {"rate": args.slow})
        page.add_init_script(WATCH % ("true" if args.draw else "false"))
        errors = []
        page.on("pageerror", lambda e: errors.append(str(e)))
        said = []
        # Read back in one go: asking the page anything during the run would
        # disturb what is being timed.
        page.add_init_script("""
            window.said = [];
            const log = console.log.bind(console);
            console.log = (...a) => {
                const line = a.join(" ");
                if (line.startsWith("GUARD ")) window.said.push([line.slice(6), window.guard.frames.length, performance.now(),
                    performance.memory ? performance.memory.usedJSHeapSize : 0]);
                log(...a);
            };
        """)
        page.on("console", lambda m: errors.append(m.text) if m.type == "error" else None)

        def serve(route):
            text = route.fetch().text()
            wanted = json.dumps(["res://tools/guardian_probe.tscn", "--", *extra])
            assert '"args":[]' in text
            route.fulfill(body=text.replace('"args":[]', '"args":' + wanted), content_type="text/html")
        page.route("**/index.html", serve)
        page.goto(url)
        end = time.time() + seconds
        while time.time() < end:
            time.sleep(1)
            if page.evaluate("""window.said.some(s => s[0].includes('"done"'))"""):
                break
        said = page.evaluate("window.said")
        frames = page.evaluate("window.guard.frames")
        browser.close()
    since = 0
    for text, at, when, heap in said:
        row = json.loads(text)
        if row["kind"] == "begin":
            since = at
            continue
        if row["kind"] in ("first", "steady"):
            part = frames[since:at] or [[0, 0, 0]]
            row["page"] = {"ms": round(middle([f[0] for f in part]), 2), "p95": round(middle([f[0] for f in part], .95), 2),
                           "max": round(max(f[0] for f in part), 1), "calls": middle([f[1] for f in part]),
                           "programs": sum(f[2] for f in part), "over_33": sum(f[0] > 33.3 for f in part)}
        row["at_s"] = round(when / 1000, 1)
        row["heap_mb"] = round(heap / 1048576, 1)
        rows.append(row)
        print("GUARD", json.dumps(row), flush=True)
    for e in dict.fromkeys(errors):
        if "Parameter" not in e:
            print("page:", e[:300], file=sys.stderr)
    if not rows or rows[-1]["kind"] != "done":
        sys.exit("The probe did not finish in time.")


if __name__ == "__main__":
    own, _, extra = " ".join(sys.argv[1:]).partition(" -- ")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folder", type=Path)
    parser.add_argument("--draw", action="store_true")
    parser.add_argument("--slow", type=float, default=1)
    parser.add_argument("--width", type=int, default=1180)
    parser.add_argument("--height", type=int, default=820)
    parser.add_argument("--seconds", type=int, default=240)
    options = parser.parse_args(own.split())

    class Quiet(http.server.SimpleHTTPRequestHandler):
        def log_message(self, *_):
            pass

    with http.server.ThreadingHTTPServer(("127.0.0.1", 0), functools.partial(Quiet, directory=str(options.folder))) as server:
        threading.Thread(target=server.serve_forever, daemon=True).start()
        check(f"http://127.0.0.1:{server.server_port}/index.html", options, extra.split(), options.seconds)
