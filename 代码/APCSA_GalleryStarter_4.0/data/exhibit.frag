#define PROCESSING_TEXTURE_SHADER
uniform sampler2D texture;
uniform vec2 canvasSize;
uniform vec3 source,beamAxis;
uniform vec2 cone;
uniform float throw2;
varying vec4 vertColor;
varying vec4 vertTexCoord;

void main() {
  vec2 point=(vertTexCoord.st-0.5)*canvasSize;
  vec3 toLamp=source-vec3(point,0.0);
  vec3 dir=normalize(toLamp);
  float falloff=throw2/max(dot(toLamp,toLamp),1.0);
  float spot=smoothstep(cone.x,cone.y,-dot(dir,beamAxis))*falloff*max(dir.z,0.0);
  vec4 ink=texture2D(texture,vertTexCoord.st);
  // Meter the papers locally to retain the lightest values in the prints.
  float exposure=mix(1.0,0.66+0.44*sqrt(spot),0.70);
  gl_FragColor=vec4(ink.rgb*vertColor.rgb*exposure*vec3(1.0,0.989,0.966),ink.a);
}
