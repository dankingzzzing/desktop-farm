shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back, depth_prepass_alpha;
#define JADE_THIN_FINISHED
#include "res://shaders/lapidary_jade_optics_v4.gdshaderinc"
