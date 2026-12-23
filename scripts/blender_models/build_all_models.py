# Rebuild every Ant Kingdom glTF model. Run from the repo root:
#   blender --background --python scripts/blender_models/build_all_models.py
from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
	sys.path.insert(0, HERE)

import models_ants
import models_creatures
import models_landmarks
import models_props
from meshlib import MODELS


def main() -> None:
	os.makedirs(os.path.join(MODELS, "landmarks"), exist_ok=True)
	os.makedirs(os.path.join(MODELS, "ants"), exist_ok=True)
	os.makedirs(os.path.join(MODELS, "creatures"), exist_ok=True)
	os.makedirs(os.path.join(MODELS, "props"), exist_ok=True)
	built = []
	built += models_landmarks.build_all()
	built += models_ants.build_all()
	built += models_creatures.build_all()
	built += models_props.build_all()
	kept = {os.path.abspath(path) for path in built}
	for dirpath, _dirs, files in os.walk(MODELS):
		for name in files:
			if not name.endswith(".glb"):
				continue
			path = os.path.abspath(os.path.join(dirpath, name))
			if path not in kept:
				os.remove(path)
				print(f"REMOVED stale {os.path.relpath(path, MODELS)}")
	total = 0
	print("---- MODEL PACK ----")
	shipped = []
	for dirpath, _dirs, files in os.walk(MODELS):
		for name in files:
			if name.endswith(".glb"):
				shipped.append(os.path.join(dirpath, name))
	shipped.sort()
	for path in shipped:
		size = os.path.getsize(path)
		total += size
		print(f"{os.path.relpath(path, MODELS):40s} {size:8d} bytes")
	print(f"TOTAL {len(shipped)} files, {total} bytes ({total / 1_000_000:.2f} MB)")
	if total > 5_000_000:
		raise SystemExit("Model pack exceeds 5 MB mobile budget")


if __name__ == "__main__":
	main()
