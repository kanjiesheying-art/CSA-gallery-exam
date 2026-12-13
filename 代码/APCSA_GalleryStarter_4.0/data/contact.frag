#define PROCESSING_COLOR_SHADER
uniform sampler2D depthMap;
uniform vec2 resolution;
uniform float focal;

// Invert perspective(near = 4, far = 15000) into camera-space centimetres.
float distanceAt(vec2 uv) {
  float z=texture2D(depthMap,uv).r;
  return 4.0/(1.0-z*(1.0-4.0/15000.0));
}

// Symmetric horizon samples cancel on tilted, flat surfaces. A depth
// discontinuity beyond the local radius cannot darken the distant background.
vec2 horizon(vec2 uv,vec2 axis,float z,float radius){
  vec2 tap=axis*radius/resolution;
  vec2 delta=z-vec2(distanceAt(uv+tap),distanceAt(uv-tap));
  vec2 slope=delta/max(0.01,radius*z/focal);
  vec2 local=1.0-smoothstep(vec2(9.0),vec2(42.0),abs(delta));
  vec2 cosine=slope*inversesqrt(1.0+slope*slope);
  float valley=dot(local,cosine);
  return vec2(max(0.0,valley-0.055),max(0.0,-valley-0.13)*local.x*local.y);
}

void main() {
  vec2 uv=gl_FragCoord.xy/resolution;
  float z=distanceAt(uv);
  if(z>3200.0){gl_FragColor=vec4(0.0);return;}
  float spread=clamp(focal*12.0/z,2.0,24.0);
  vec2 a=horizon(uv,vec2(1.0,0.0),z,1.0);
  vec2 b=horizon(uv,vec2(0.0,1.0),z,1.0);
  vec2 c=horizon(uv,vec2(0.707,0.707),z,spread*0.49);
  vec2 d=horizon(uv,vec2(-0.707,0.707),z,spread*0.49);
  vec2 e=horizon(uv,vec2(0.94,0.342),z,spread);
  vec2 f=horizon(uv,vec2(-0.342,0.94),z,spread);
  float contact=0.70*min(0.49,dot(a+b+c+d+e+f,vec2(0.123,0.0)));
  float edge=min(0.075,(a.y+b.y)*0.061);
  float fade=1.0-smoothstep(1350.0,3200.0,z);
  gl_FragColor=vec4(edge>contact?vec3(0.97,0.94,0.87):vec3(0.038,0.035,0.03),abs(contact-edge)*fade);
}
