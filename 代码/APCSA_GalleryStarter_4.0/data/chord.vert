#define PROCESSING_COLOR_SHADER
uniform mat4 transform;
attribute vec4 position;
attribute vec4 color;
attribute vec3 normal;
varying vec3 world;
varying vec3 base;
varying float finish;
varying vec3 axis;
void main(){
  world=position.xyz;
  base=color.rgb;
  finish=floor(color.a*255.0+0.5)-200.0;
  axis=normal;
  gl_Position=transform*position;
}
