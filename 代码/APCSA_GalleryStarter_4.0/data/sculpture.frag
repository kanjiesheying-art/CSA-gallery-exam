#define PROCESSING_TEXLIGHT_SHADER
uniform sampler2D texture;
// P3D uploads the wing rig in camera space. Slot 0 is ambient,
// slot 1 is the exhibit head and slot 2 is the window kicker.
uniform vec4 lightPosition[8];
uniform vec3 lightNormal[8],lightAmbient[8],lightDiffuse[8],lightFalloff[8];
uniform vec2 cone;
uniform float metal;
varying vec3 eyePosition,eyeNormal;
varying vec2 atlasUV;

void main(){
  vec4 pigment=texture2D(texture,atlasUV);
  vec3 view=normalize(-eyePosition);
  vec3 normal=normalize(eyeNormal);
  if(dot(view,normal)<0.0) normal=-normal;
  vec3 ray=lightPosition[1].xyz-eyePosition;
  float d2=max(1.0,dot(ray,ray));
  vec3 toLamp=ray*inversesqrt(d2);
  float penumbra=smoothstep(cone.x,cone.y,-dot(toLamp,lightNormal[1]));
  float direct=penumbra/max(0.25,d2*lightFalloff[1].z);
  float diffuse=max(0.0,dot(normal,toLamp));
  float highlight=max(0.0,dot(normal,normalize(view+toLamp)));
  float rim=pow(1.0-max(0.0,dot(normal,view)),3.0);
  float bevel=pow(highlight,mix(22.0,46.0,metal));
  vec3 reflected=lightDiffuse[2]*max(0.0,-dot(normal,lightNormal[2]));
  vec3 lamp=lightDiffuse[1]*direct;
  vec3 indirect=lightAmbient[0]+reflected+vec3(0.17,0.175,0.19)*max(0.0,normal.y);
  vec3 light=indirect+lamp*(0.17+0.83*diffuse);
  vec3 surface=pigment.rgb*light;
  surface+=lamp*bevel*(0.145+0.122*metal)+vec3(0.15,0.17,0.19)*rim;
  vec3 excess=max(surface-0.72,vec3(0.0));
  surface=min(surface,vec3(0.72))+excess/(1.0+3.65*excess);
  gl_FragColor=vec4(surface,pigment.a);
}
