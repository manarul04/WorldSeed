shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D scene : hint_screen_texture, filter_nearest, repeat_disable;
uniform sampler2D canopy : repeat_enable, filter_linear;
uniform float power;
uniform float wind;
uniform vec3 ambient;
uniform vec3 direct;
uniform float night;
uniform vec2 center;
uniform vec2 across;
uniform vec2 down;
uniform float foreshortening;

void fragment() {
	vec2 uv = SCREEN_UV;
	vec3 c = textureLod(scene,uv,0.0).rgb;
	vec2 st = uv - vec2(0.5);
	// Inverse projection of the horizontal plane. Cloud shade stays with the land on pan and yaw.
	vec2 world = center + (st.x*across+st.y*down)/max(0.12,1.0+foreshortening*st.y);
	vec2 drift = vec2(wind*0.014,wind*0.006);
	vec2 cover = texture(canopy,world/735.0+drift).rg;
	float sun = smoothstep(0.05,0.87,cover.x*0.76+cover.y*0.24);
	float leaf = smoothstep(0.40,0.76,cover.y);
	float value=dot(c,vec3(0.26,0.62,0.12));
	float rim=clamp(1.0-2.3*dot(st,st),0.0,1.0);
	vec3 tint=mix(ambient,direct,sun);
	vec3 lit=(mix(vec3(value),c,0.94)*tint)*(0.93+0.09*rim+0.052*leaf);
	lit+=vec3(0.04,0.055,0.075)*(1.0-value)*(1.0-sun*0.75);
	// Fine haze in shafts of light. Keep dark outlines, faces and highlights legible.
	
	float axis=dot(world,vec2(0.0023,-0.00118))+wind*0.0013;
	float shaft=texture(canopy,vec2(axis,0.27)).r;
	lit+=direct*0.067*pow(smoothstep(0.39,0.95,shaft),2.0)*(0.85-st.y)*(1.0-night);
	lit=mix(lit,lit+vec3(0.025,0.046,0.09),night*(1.0-value));
	// Keep candlelight bright at night, without lighting green foliage.
	float gold=smoothstep(0.81,1.0,c.r)*smoothstep(0.12,0.40,c.g-c.b)*smoothstep(0.03,0.17,c.r-c.g);
	lit=mix(lit,c*vec3(1.05,0.94,0.69),night*gold*0.88);
	COLOR=vec4(mix(c,lit,power),1.0);
}

