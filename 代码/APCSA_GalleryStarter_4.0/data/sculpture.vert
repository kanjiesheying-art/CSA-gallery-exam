#define PROCESSING_TEXLIGHT_SHADER
uniform mat4 modelviewMatrix;
uniform mat4 transformMatrix;
uniform mat3 normalMatrix;
uniform mat4 texMatrix;
attribute vec4 position;
attribute vec3 normal;
attribute vec2 texCoord;
varying vec3 eyePosition,eyeNormal;
varying vec2 atlasUV;

void main(){
  gl_Position=transformMatrix*position;
  eyePosition=(modelviewMatrix*position).xyz;
  eyeNormal=normalMatrix*normal;
  atlasUV=(texMatrix*vec4(texCoord,1.0,1.0)).xy;
}
