# Headless Workbench stills of exported GLBs for silhouette review.
from __future__ import annotations

import math
import os
import sys

import bpy
from mathutils import Vector

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
MODELS = os.path.join(ROOT, "assets", "models")
OUT = os.environ.get("MODEL_SHOTS", "/tmp/model_shots")

SHOTS = [
	("landmarks/honey_jar.glb", "honey_jar"),
	("landmarks/wristwatch.glb", "wristwatch"),
	("landmarks/bottle_cap.glb", "bottle_cap"),
	("landmarks/toy_blocks.glb", "toy_blocks"),
	("ants/ant_hero.glb", "ant_hero"),
	("creatures/jumping_spider.glb", "jumping_spider"),
	("creatures/rhino_beetle.glb", "rhino_beetle"),
	("creatures/boss_orchid_mantis.glb", "boss_orchid_mantis"),
	("creatures/boss_pond_frog.glb", "boss_pond_frog"),
	("ants/ant_guard.glb", "ant_guard"),
	("ants/ant_red_rival.glb", "ant_red_rival"),
	("creatures/wasp.glb", "wasp"),
	("creatures/snail.glb", "snail"),
	("props/mushroom_cluster.glb", "mushroom_cluster"),
]


def reset():
	bpy.ops.wm.read_factory_settings(use_empty=True)


def bounds():
	mn = Vector((1e9, 1e9, 1e9))
	mx = Vector((-1e9, -1e9, -1e9))
	for obj in bpy.context.scene.objects:
		if obj.type != "MESH":
			continue
		for corner in obj.bound_box:
			w = obj.matrix_world @ Vector(corner)
			mn.x, mn.y, mn.z = min(mn.x, w.x), min(mn.y, w.y), min(mn.z, w.z)
			mx.x, mx.y, mx.z = max(mx.x, w.x), max(mx.y, w.y), max(mx.z, w.z)
	return mn, mx


def render_one(rel: str, name: str) -> None:
	reset()
	path = os.path.join(MODELS, rel)
	bpy.ops.import_scene.gltf(filepath=path)
	mn, mx = bounds()
	center = (mn + mx) * 0.5
	size = (mx - mn).length
	cam_data = bpy.data.cameras.new("Cam")
	cam = bpy.data.objects.new("Cam", cam_data)
	bpy.context.scene.collection.objects.link(cam)
	bpy.context.scene.camera = cam
	dist = max(size * 1.35, 1.2)
	cam.location = center + Vector((dist * 0.95, -dist * 1.15, dist * 0.38))
	direction = center - cam.location
	cam.rotation_euler = direction.to_track_quat("-Z", "Y").to_euler()
	light_data = bpy.data.lights.new("Sun", "SUN")
	light_data.energy = 3.0
	light = bpy.data.objects.new("Sun", light_data)
	bpy.context.scene.collection.objects.link(light)
	light.rotation_euler = (math.radians(45), math.radians(15), math.radians(30))
	scene = bpy.context.scene
	scene.render.engine = "BLENDER_WORKBENCH"
	scene.display.shading.light = "STUDIO"
	scene.display.shading.color_type = "MATERIAL"
	scene.render.resolution_x = 960
	scene.render.resolution_y = 540
	scene.render.filepath = os.path.join(OUT, name + ".png")
	scene.render.image_settings.file_format = "PNG"
	scene.render.film_transparent = False
	world = bpy.data.worlds.new("World")
	scene.world = world
	world.color = (0.18, 0.22, 0.16)
	bpy.ops.render.render(write_still=True)
	print("SHOT", scene.render.filepath)


def main():
	os.makedirs(OUT, exist_ok=True)
	for rel, name in SHOTS:
		render_one(rel, name)


if __name__ == "__main__":
	main()
