#ifdef GL_ES
precision highp float;
#endif
#define PROCESSING_TEXTURE_SHADER
uniform sampler2D texture;
uniform vec3 ambientTint;
uniform vec3 beamTint;
uniform float power;
uniform bool studyFinishes;
uniform vec2 tilePixels;
uniform vec3 viewer;
varying vec4 vertColor;
varying vec4 vertTexCoord;

vec3 illumination(vec3 sampleRGB) {
  return power * (0.64 * sampleRGB.r * ambientTint + 4.1 * sampleRGB.g * beamTint);
}

// Roll off the wash before applying the plaster grain, so bright plaster still has detail.
vec3 matteWall(vec3 irradiance) {
  float y = dot(irradiance, vec3(0.2126,0.7152,0.0722));
  float peak = max(y - 0.42, 0.0);
  float mapped = y - peak + peak / (1.0 + peak / 0.57);
  return irradiance * (mapped / max(y,0.0001));
}

// Trace from a floor tile to the actual baked wash on a wall or the ceiling.
vec3 reflectedRoom(vec3 p, vec3 ray) {
  vec2 wallDist = (vec2(500.0,600.0)-sign(ray.xz)*p.xz) / max(abs(ray.xz),vec2(0.0001));
  float ceilDist = 380.0 / max(-ray.y,0.0001);
  float travel = min(ceilDist,min(wallDist.x,wallDist.y));
  vec3 hit = p + travel*ray;
  vec2 tile, uv;
  float reflectance = 0.88;
  if (ceilDist <= min(wallDist.x,wallDist.y)) {
    tile = vec2(1.0,2.0);
    uv = hit.xz/vec2(1000.0,1208.0)+0.5;
    reflectance = 0.50;
  } else if (wallDist.x < wallDist.y) {
    tile = vec2(ray.x<0.0 ? 0.0 : 1.0,0.0);
    uv = vec2(hit.z/1208.0+0.5,(hit.y+250.0)/380.0);
  } else {
    tile = vec2(ray.z<0.0 ? 0.0 : 1.0,1.0);
    uv = vec2(hit.x/1000.0+0.5,(hit.y+250.0)/380.0);
    // The open north arch contributes less reflected light than the plaster.
    if (ray.z<0.0) reflectance *= 1.0-0.65*(1.0-smoothstep(82.0,105.0,abs(hit.x)))*smoothstep(-132.0,-107.0,hit.y);
  }
  vec2 texel = (clamp(uv,0.0,1.0)*(tilePixels-1.0)+0.5)/tilePixels;
  vec3 sampled = texture2D(texture,(tile+texel)/vec2(2.0,3.0)).rgb;
  return reflectance * matteWall(illumination(sampled)) * sampled.b * sampled.b;
}

vec3 stoneFloor(vec2 tileUV, vec3 diffuse, float ambientAccess) {
  vec2 uv = (tileUV*tilePixels-0.5)/(tilePixels-1.0);
  vec2 xz = (uv-0.5)*vec2(1000.0,1208.0);
  vec3 p = vec3(xz.x,130.0,xz.y);
  vec3 eye = normalize(viewer-p);
  vec3 ray = reflect(-eye,vec3(0.0,-1.0,0.0));
  vec3 across = vec3(-ray.z,0.0,ray.x) / max(length(ray.xz),0.001);
  vec3 up = cross(across,ray);
  // A honed finish averages a cone of directions instead of producing a sharp image.
  vec3 reflected = 0.40*reflectedRoom(p,ray);
  reflected += 0.15*(reflectedRoom(p,ray+0.16*across)+reflectedRoom(p,ray-0.16*across)
                   + reflectedRoom(p,ray+0.12*up)+reflectedRoom(p,ray-0.12*up));
  float course = floor((xz.y+604.0)/120.0);
  vec2 size = vec2(180.0,120.0);
  vec2 offset = mod(xz+vec2(600.0+90.0*course,604.0),size);
  vec2 edge = min(offset,size-offset);
  float stone = smoothstep(0.4,3.2,min(edge.x,edge.y));
  float grazing = pow(1.0-clamp(-eye.y,0.0,1.0),3.0);
  float gloss = (0.025+0.10*grazing)*stone*smoothstep(0.16,0.90,ambientAccess);
  return sqrt(mix(diffuse*diffuse,reflected,gloss));
}

void main() {
  vec3 map = texture2D(texture, vertTexCoord.st).rgb;
  vec2 tile = vertTexCoord.st*vec2(2.0,3.0);
  vec3 irradiance = illumination(map);
  if (studyFinishes && tile.y<2.0) irradiance = matteWall(irradiance);
  vec3 surface = vertColor.rgb * map.b * sqrt(irradiance);
  if (studyFinishes && tile.y>=2.0 && tile.x<1.0) surface = stoneFloor(fract(tile),surface,map.r);
  gl_FragColor = vec4(surface,1.0);
}
