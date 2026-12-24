"""Usage: python3 measure.py INPUT_VIDEO [OUTPUT_CSV]. Requires numpy, ffmpeg and ffprobe."""
import csv
import subprocess as sp
import sys
from pathlib import Path

import numpy as np

source = sys.argv[1]
target = Path(sys.argv[2]) if len(sys.argv) > 2 else Path(source).with_suffix(".csv")
times = sp.check_output([
    "ffprobe", "-loglevel", "error", "-select_streams", "v", "-show_entries",
    "frame=best_effort_timestamp_time", "-of", "csv=p=0", source
], text=True)
pts = [float(line.split(",")[0]) for line in times.splitlines() if line.strip()]
decode = sp.Popen([
    "ffmpeg", "-loglevel", "error", "-i", source, "-an", "-vf", "scale=192:108",
    "-fps_mode", "passthrough", "-f", "rawvideo", "-pix_fmt", "rgb24", "-"
], stdout=sp.PIPE)
audio = np.frombuffer(sp.check_output([
    "ffmpeg", "-loglevel", "error", "-i", source, "-vn", "-ac", "1", "-ar",
    "16000", "-f", "f32le", "-"
]), dtype="<f4")
groups = {}
for t in pts:
    frame = np.frombuffer(decode.stdout.read(192 * 108 * 3), np.uint8)
    rgb = frame.reshape(108, 192, 3).astype(np.float32)
    light = rgb @ np.array([0.2126, 0.7152, 0.0722], dtype=np.float32)
    view = rgb[27:65, 16:176, :]
    red = np.maximum(0, view[:, :, 0] - view[:, :, 1:].max(axis=2) - 45)
    beam = np.maximum(0, light[38:67, :] - 65).sum(axis=0)
    x = np.average(np.arange(192), weights=beam + 0.001) / 192
    groups.setdefault(int(t * 4), []).append((
        np.mean(light < 26) * 100, np.percentile(light[33:67, :], 95),
        x, red.sum() / 255, light[72:, 45:147].mean()
    ))
assert decode.wait() == 0
with target.open("w", newline="") as out:
    writer = csv.writer(out)
    writer.writerow(["start_seconds", "frames", "dark_percent", "road_p95", "light_x",
                     "red_area_proxy", "dash_mean", "mono_rms_dbfs"])
    for idx, frames in groups.items():
        snd = audio[idx * 4000:(idx + 1) * 4000]
        level = 10 * np.log10(np.mean(snd ** 2) + 1e-10) if len(snd) else -100
        writer.writerow([idx / 4, len(frames), *np.mean(frames, axis=0).round(4), round(level, 2)])
print(len(pts), "frames", len(groups), "slices", pts[-1], "last pts")
print("p10, p50, p90:", np.percentile([np.mean(v, axis=0) for v in groups.values()], [10, 50, 90], axis=0))
