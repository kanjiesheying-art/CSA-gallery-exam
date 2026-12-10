#ifdef GL_ES
precision mediump float;
#endif
#define PROCESSING_TEXTURE_SHADER
uniform sampler2D texture;
uniform bool wingStudy;
varying vec4 vertTexCoord;
void main() {
  vec2 uv = vertTexCoord.st;
  vec4 material = texture2D(texture,uv);
  float coverage = material.a;
  // The two left swatches of M05's middle atlas row contain its hand-cut membranes.
  if (wingStudy && uv.x<0.5 && uv.y>1.0/3.0 && uv.y<2.0/3.0) {
    float fibre = dot(material.rgb,vec3(0.2126,0.7152,0.0722));
    coverage *= mix(0.68,0.36,smoothstep(0.18,0.83,fibre));
  }
  gl_FragColor = vec4(vec3(coverage),1.0);
}
