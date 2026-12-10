#ifdef GL_ES
precision mediump float;
#endif
#define PROCESSING_TEXTURE_SHADER
uniform sampler2D texture;
uniform float receiverGap;
uniform vec2 slope;
uniform float mapSpan;
varying vec4 vertTexCoord;
void main() {
  vec2 uv = vertTexCoord.st;
  float projectedHeight = dot((uv-0.5)*mapSpan,slope)/max(dot(slope,slope),0.001);
  float separation = receiverGap+clamp(projectedHeight,0.0,115.0);
  float radius = (0.75+0.043*separation)/mapSpan;
  float opacity = mix(0.55,0.29,smoothstep(0.0,165.0,separation));
  float coverage = 0.0;
  for (int x = -2; x <= 2; ++x) {
    for (int y = -2; y <= 2; ++y) {
      vec2 offset = vec2(float(x),float(y));
      float weight = (3.0-abs(offset.x))*(3.0-abs(offset.y));
      coverage += weight * texture2D(texture,uv+offset*radius*0.5).r;
    }
  }
  gl_FragColor = vec4(0.09,0.085,0.075,opacity*coverage/81.0);
}
