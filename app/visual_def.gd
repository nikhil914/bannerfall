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

@export_group("Juice")
@export var merge_time: float = 0.42
@export var merge_squash: float = 0.3
@export var merge_glow: float = 1.0
@export var hit_flash: float = 0.9
@export var hit_squash: float = 0.1
@export var rally_time: float = 0.9
@export var idle_amount: float = 0.018

@export_group("Quality levels")
@export var shadows: Array[bool] = [true, false, false]
@export var msaa: Array[bool] = [true, true, false]
@export var render_scale: Array[float] = [1.0, 0.85, 0.7]
@export var particles: Array[float] = [1.0, 0.7, 0.4]
@export var idle: Array[float] = [1.0, 0.6, 0.0]
@export var rim: Array[float] = [0.4, 0.25, 0.0]
