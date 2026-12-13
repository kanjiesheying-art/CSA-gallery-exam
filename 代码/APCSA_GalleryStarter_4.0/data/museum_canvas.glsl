#ifdef GL_ES
precision mediump float;
#endif
#define PROCESSING_TEXTURE_SHADER
uniform sampler2D texture;
uniform vec3 source;
uniform vec3 beamAxis;
uniform vec2 canvasSize;
uniform float shapedWash;
varying vec4 vertColor;
varying vec4 vertTexCoord;
void main() {
  vec3 toLamp = source - vec3((vertTexCoord.st - 0.5) * canvasSize, 0.0);
  vec3 direction = normalize(toLamp);
  float cone = smoothstep(0.73, 0.96, -dot(direction, beamAxis));
  float direct = cone * max(direction.z, 0.0) / (0.45 + dot(toLamp,toLamp) / 80000.0);
  vec2 offset = (vertTexCoord.st - vec2(0.5,0.43)) * canvasSize;
  vec2 radii = canvasSize * vec2(0.65,0.68) + vec2(30.0,25.0);
  vec2 uv = offset / radii;
  direct *= mix(1.0, 1.35 * exp(-0.9 * dot(uv,uv)), shapedWash);
  vec4 paint = texture2D(texture, vertTexCoord.st);
  gl_FragColor = vec4(paint.rgb * vertColor.rgb * (0.77 + 0.36 * sqrt(direct)), paint.a);
}
