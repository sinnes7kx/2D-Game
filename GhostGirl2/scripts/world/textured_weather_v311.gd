@tool
extends RefCounted
## Static instance seeds and transforms, GPU-driven animation. No redraw loops.
const SHADER=preload("res://assets/effects/v311/weather_instances.gdshader")
const RAIN=preload("res://assets/effects/v311/rain_streak.png")
const GLINT=preload("res://assets/effects/v311/water_glint.png")
const MOTE=preload("res://assets/effects/v311/spectral_mote.png")
const PETAL=preload("res://assets/effects/v311/drifting_petal.png")

static func make_batch(parent: Node2D,mode: int,capacity: int,bounds: Rect2) -> MultiMeshInstance2D:
	var batch: MultiMeshInstance2D=MultiMeshInstance2D.new()
	var mesh: QuadMesh=QuadMesh.new()
	mesh.size=Vector2.ONE
	var instances: MultiMesh=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_2D
	instances.use_custom_data=true
	instances.mesh=mesh
	instances.instance_count=capacity
	instances.visible_instance_count=0
	instances.custom_aabb=AABB(Vector3(bounds.position.x,bounds.position.y,-1.0),Vector3(bounds.size.x,bounds.size.y,2.0))
	batch.multimesh=instances
	batch.texture=[RAIN,GLINT,MOTE,PETAL][clampi(mode,0,3)]
	batch.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
	var mat: ShaderMaterial=ShaderMaterial.new()
	mat.shader=SHADER
	mat.set_shader_parameter("effect_mode",mode)
	batch.material=mat
	parent.add_child(batch)
	return batch

static func seed_instance(batch: MultiMeshInstance2D,index: int,at: Vector2,seed: Color) -> void:
	batch.multimesh.set_instance_transform_2d(index,Transform2D(0.0,at))
	batch.multimesh.set_instance_custom_data(index,seed)

static func show_count(batch: MultiMeshInstance2D,count: int) -> void:
	batch.multimesh.visible_instance_count=clampi(count,0,batch.multimesh.instance_count)
	batch.visible=count>0
