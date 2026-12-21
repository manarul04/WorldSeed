shader_type canvas_item;
render_mode unshaded;
uniform float seconds;

void fragment(){
	vec2 px=floor(UV/TEXTURE_PIXEL_SIZE);
	vec4 base=texture(TEXTURE,UV);
	vec3 col=base.rgb;
	if(base.a<0.75){
		float t=seconds;
		float bend=sin(px.x*0.062+t*0.61)+0.65*sin(px.y*0.12-px.x*0.04+t);
		float swell=sin(px.y*0.29+bend*1.8-t*1.85)+0.58*sin(px.x*0.14+px.y*0.4-t*1.28);
		float light=0.5+0.5*sin(px.y*0.07+px.x*0.046+bend+t*0.4);
		col=mix(vec3(0.105,0.36,0.49),vec3(0.19,0.56,0.61),floor(light*5.0)*0.14+0.1);
		col=mix(col,vec3(0.28,0.68,0.66),base.a*1.2);
		col+=vec3(0.015,0.038,0.04)*floor(swell*1.55);
		if(swell>1.43){col+=vec3(0.16,0.22,0.19);}
		if(base.a>0.2){
			vec2 q=mod(px,6.0)+0.5;
			vec2 dx=vec2(6.,0.)*TEXTURE_PIXEL_SIZE;
			vec2 dy=vec2(0.,6.)*TEXTURE_PIXEL_SIZE;
			float d=8.;
			if(texture(TEXTURE,UV-dx).a>0.9){d=min(d,q.x);}
			if(texture(TEXTURE,UV+dx).a>0.9){d=min(d,6.-q.x);}
			if(texture(TEXTURE,UV-dy).a>0.9){d=min(d,q.y);}
			if(texture(TEXTURE,UV+dy).a>0.9){d=min(d,6.-q.y);}
			if(texture(TEXTURE,UV-dx-dy).a>0.9){d=min(d,length(q));}
			if(texture(TEXTURE,UV+dx+dy).a>0.9){d=min(d,length(6.-q));}
			if(texture(TEXTURE,UV+dx-dy).a>0.9){d=min(d,length(vec2(6.-q.x,q.y)));}
			if(texture(TEXTURE,UV-dx+dy).a>0.9){d=min(d,length(vec2(q.x,6.-q.y)));}
			float surf=2.15+sin(t*1.65+bend)*1.32+0.45*swell;
			col=mix(col,vec3(0.46,0.76,0.68),0.74*(1.-smoothstep(surf,surf+2.3,d)));
			col=mix(col,vec3(0.86,0.94,0.86),(0.47+0.33*light)*(1.-smoothstep(surf-0.5,surf+0.54,d)));
			col=mix(col,vec3(0.84,0.75,0.54),0.5*(1.-smoothstep(0.,1.4,d)));
		}
		float edge=min(min(px.x,899.-px.x),min(px.y,599.-px.y));
		if(base.a<0.15) col=mix(vec3(0.141,0.427,0.529),col,smoothstep(0.,30.,edge));
	}
	COLOR=vec4(col,1.);
}
