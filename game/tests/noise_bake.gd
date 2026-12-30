extends SceneTree
## Draws the ground shader's random lattice once and saves it as a texture.
## Run in a window after changing it: --script res://tests/noise_bake.gd
const SIDE:=100
const CODE:="shader_type canvas_item;
float hash(vec2 a){return fract(sin(dot(mod(a,100.),vec2(41.3,289.1)))*4375.17);}
void fragment(){COLOR=vec4(vec3(hash(floor(UV*100.))),1.);}"

func _initialize():bake.call_deferred()

func bake():
	if DisplayServer.get_name()=="headless":
		print("SKIPPED ground noise needs a window")
		quit()
		return
	var view:=SubViewport.new()
	view.size=Vector2i(SIDE,SIDE)
	view.use_hdr_2d=true
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	var shader:=Shader.new()
	shader.code=CODE
	var ink:=ShaderMaterial.new()
	ink.shader=shader
	var sheet:=ColorRect.new()
	sheet.material=ink
	view.add_child(sheet)
	root.add_child(view)
	sheet.size=Vector2(SIDE,SIDE)
	for i in 10:await process_frame
	await RenderingServer.frame_post_draw
	var picture:=view.get_texture().get_image()
	picture.convert(Image.FORMAT_RH)
	var levels:={}
	for x in SIDE:levels[picture.get_pixel(x,7).r]=true
	if levels.size()<SIDE/2:
		print("FAILED ground noise came out flat")
		quit(1)
		return
	var result:=picture.save_exr("res://terrain/ground_noise.exr",true)
	print("BAKED ground noise ",picture.get_size()," ",picture.get_format()," ",error_string(result))
	quit()
