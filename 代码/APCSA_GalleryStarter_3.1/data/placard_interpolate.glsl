#ifdef GL_ES
precision highp float;
#endif
#define PROCESSING_TEXTURE_SHADER

uniform sampler2D texture;
uniform sampler2D motionMap;
uniform vec2 firstTile;
uniform vec2 nextTile;
uniform float fraction;
varying vec4 vertTexCoord;

const vec2 grid = vec2(2.0, 7.0);
const vec2 sizePx = vec2(820.0, 510.0);

vec2 motion(vec2 point, float reverse) {
  vec2 margin = 0.5 / vec2(205.0, 128.0);
  vec2 uv = (firstTile + clamp(point, margin, 1.0 - margin)) / grid;
  uv.x = (uv.x + reverse) * 0.5;
  return (texture2D(motionMap, uv).rg * 255.0 - 128.0) * 0.5 / sizePx;
}

vec4 samplePose(vec2 tile, vec2 point, float amount, float reverse) {
  // Trace this output pixel back along the measured motion of the hand-drawn lines.
  vec2 source = point - amount * motion(point, reverse);
  source = point - amount * motion(source, reverse);
  vec2 margin = 0.5 / sizePx;
  vec4 pixel = texture2D(texture, (tile + clamp(source, margin, 1.0 - margin)) / grid);
  return vec4(pixel.rgb * pixel.a, pixel.a);
}

void main() {
  vec2 point = vertTexCoord.st * grid - firstTile;
  vec4 a = samplePose(firstTile, point, fraction, 0.0);
  vec4 b = samplePose(nextTile, point, 1.0 - fraction, 1.0);
  vec4 mixed = mix(a, b, fraction);
  gl_FragColor = vec4(mixed.rgb / max(mixed.a, 0.00001), mixed.a);
}
