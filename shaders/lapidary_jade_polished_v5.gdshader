shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back, depth_prepass_alpha;
#define POLISHED_WINDOW
#include "res://shaders/lapidary_jade_optics_v5.gdshaderinc"
