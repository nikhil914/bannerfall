class_name VisualDef
extends Resource
## Look and feel numbers of the 3D field, kept in data/visuals.tres next to the balance data.
## Nothing here changes the rules. Per-level arrays run High, Medium, Low.

@export_group("Clay")
@export var roughness: float = 0.9
@export var ground_roughness: float = 1.0
@export var wrap: float = 0.35
@export var rim_color: Color = Color.WHITE
@export var edge_darken: float = 0.3
@export var color_variation: float = 0.04

@export_group("Light")
@export var key_color: Color = Color.WHITE
## The Compatibility renderer adds a sun with shadows in its own pass, which looks dimmer or
## brighter than the same sun without, so each case has its own energy.
@export var key_energy_shadow: float = 1.0
@export var key_energy_plain: float = 1.0
@export var fill_sky: Color = Color.WHITE
@export var fill_ground: Color = Color.WHITE
@export var fill_energy: float = 0.5
@export var shadow_opacity: float = 0.5
@export var contact_shadow: float = 0.5

@export_group("Unit pictures")
## Side of the whole picture in cells, and how much each star adds.
@export var picture_size: float = 0.92
@export var picture_star: float = 0.04
## How far a picture moves towards the camera, so the plinth never cuts off the feet. The
## camera is orthographic, so nothing moves on screen. Rows are 0.84 apart in depth.
@export var picture_push: float = 0.3
@export var picture_shadow: float = 0.55

@export_group("Juice")
@export var hop_time: float = 0.3
@export var hop_height: float = 0.38
@export var lunge_time: float = 0.34
@export var lunge_reach: float = 0.24
@export var lunge_windup: float = 0.07
@export var lunge_tilt: float = 0.16
@export var fall_tilt: float = 1.25
@export var merge_time: float = 0.42
@export var merge_squash: float = 0.3
@export var merge_glow: float = 1.0
@export var hit_flash: float = 0.9
@export var hit_squash: float = 0.1
@export var rally_time: float = 0.9
@export var idle_amount: float = 0.012

@export_group("Unit life")
## Breaths a second times TAU, then how far a standing unit sways, nods and turns its head.
@export var breath_speed: float = 2.6
@export var idle_sway: float = 0.022
@export var idle_nod: float = 0.007
@export var idle_turn: float = 0.05
@export var look_aside: float = 0.022
## Seconds between two acts of the same unit, about.
@export var act_every: float = 5.0
## A hit pushes a unit back this far, in cells, and turns its head.
@export var recoil_reach: float = 0.09
@export var recoil_turn: float = 0.22
@export var recoil_time: float = 0.28
@export var cast_lift: float = 0.1
@export var merge_hop: float = 0.2
@export var drag_swing: float = 0.16

@export_group("Quality levels")
@export var shadows: Array[bool] = [true, false, false]
@export var msaa: Array[bool] = [true, true, false]
@export var render_scale: Array[float] = [1.0, 0.85, 0.7]
@export var particles: Array[float] = [1.0, 0.7, 0.4]
@export var idle: Array[float] = [1.0, 1.0, 0.7]
@export var rim: Array[float] = [0.4, 0.25, 0.0]
