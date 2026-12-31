"""Linux diagnostic for two disposable imported checkouts with light_study.
Run once per side. Requires Godot 4.3 and a working OpenGL display.
Pass a source tree and a fresh working directory. Only the copy is instrumented.
"""
import json
import os
from pathlib import Path
import shutil
import statistics
import subprocess
import sys

src, target = map(Path, sys.argv[1:])
target = target.resolve()
project = target/"game"
shutil.copytree(src, project)
script = project/"tools/light_study.gd"
source = script.read_text()
marker = "\t\t\tvar start := Time.get_ticks_usec()"
assert source.count(marker) == 1
source = source.replace(marker, '\t\t\tprint("CPU_FRAME ", id)\n' + marker)
script.write_text(source)
config = dict(os.environ, XDG_DATA_HOME=str(target/"data"), XDG_CONFIG_HOME=str(target/"config"),
              LP_NUM_THREADS="0", LIBGL_ALWAYS_SOFTWARE="1")
godot = os.environ.get("GODOT", "godot")
command = [godot, "--path", str(project), "--audio-driver", "Dummy", "--fixed-fps", "30",
           "--resolution", "1024x640", "--rendering-driver", "opengl3",
           "res://tools/light_study.tscn", "--", "--out="+str(target), "--samples=9"]
rate = os.sysconf("SC_CLK_TCK")
rows = {}
with subprocess.Popen(command, stdout=subprocess.PIPE, text=True, env=config) as p:
    def cpu():
        fields = Path(f"/proc/{p.pid}/stat").read_text().rsplit(")", 1)[1].split()
        return int(fields[11])+int(fields[12])  # utime, stime
    starts = []
    for line in p.stdout:
        if line.startswith('CPU_FRAME '):
            starts.append(cpu())
        elif line.startswith("LIGHT "):
            ends = starts[1:] + [cpu()]
            view = json.loads(line[6:])
            assert len(starts) == len(view["frame_ms"]) == 9
            costs = [(b-a)*1000/rate for a,b in zip(starts,ends)]
            assert min(costs) > 0, "unusable clock or buffered output"
            view["process_ms"] = costs
            rows[view["view"]] = view
            print(view["view"], int(statistics.median(costs)), costs, flush=True)
            starts = []
            (target/"cpu.json").write_text(json.dumps(rows,indent=2)+"\n")
        else:
            print(line, end="", flush=True)
    assert p.wait() == 0 and len(rows) == 10
