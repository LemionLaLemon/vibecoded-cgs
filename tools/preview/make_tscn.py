"""Writes mcr/equipment/<name>/<name>.tscn: the .blend instanced as the scene root with the equipment
script, plus a PickBody with a box collider. Usage: python3 tools/preview/make_tscn.py name w h d"""
import sys

name, w, h, d = sys.argv[1], float(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4])
open(f"mcr/equipment/{name}/{name}.tscn", "w").write(f'''[gd_scene load_steps=4 format=3]

[ext_resource type="PackedScene" path="res://mcr/equipment/{name}/{name}.blend" id="1_model"]
[ext_resource type="Script" path="res://mcr/equipment/{name}/{name}.gd" id="2_script"]

[sub_resource type="BoxShape3D" id="BoxShape3D_pick"]
size = Vector3({w}, {h}, {d})

[node name="{name}" instance=ExtResource("1_model")]
script = ExtResource("2_script")

[node name="PickBody" type="StaticBody3D" parent="."]

[node name="CollisionShape3D" type="CollisionShape3D" parent="PickBody"]
transform = Transform3D(1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, {d / 2})
shape = SubResource("BoxShape3D_pick")
''')
