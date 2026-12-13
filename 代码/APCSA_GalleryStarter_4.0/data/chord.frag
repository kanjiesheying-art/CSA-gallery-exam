#define PROCESSING_COLOR_SHADER
uniform vec3 eye;
uniform sampler2D opaqueScene;
uniform vec2 resolution;
uniform bool resolved;
uniform vec3 glassOptics, rightAxis, upAxis;
uniform vec3 westFill, westSpot, eastFill, eastSpot;
uniform sampler2D grain;
uniform sampler2D lightField;
uniform sampler2D spotAtlas;
uniform float day, night;
uniform float seconds;
uniform vec3 sun;
uniform float cloudCover,wet,mist;
uniform vec2 wind;
varying vec3 world;
varying vec3 base;
varying float finish;
varying vec3 axis;

const vec3 warm = vec3(1.0,0.823,0.661);
const vec3 cool = vec3(0.72,0.86,1.0);
float saturate(float a){return clamp(a,0.0,1.0);}
float square(float a){return a*a;}
float mineral(vec2 uv){return texture2D(grain,fract(uv)).r-0.5;}
float grid(vec2 coords, float size){
  vec2 edge=abs(fract(coords+0.5)-0.5);
  vec2 width=max(fwidth(coords),vec2(0.0001));
  vec2 seam=1.0-smoothstep(vec2(0.0),vec2(size)+width,edge);
  seam*=min(vec2(1.0),vec2(size)/width);
  return max(seam.x,seam.y);
}

vec3 sky(vec3 dir){
  float altitude=saturate(dir.y*-1.85);
  vec2 uv=dir.xz/(0.18+abs(dir.y))*vec2(0.19,0.29);
  vec2 advected=uv-wind*seconds*0.000036;
  float cloud=mineral(advected)+0.52*mineral(advected*3.7)+0.23*mineral(advected*11.0);
  float overcast=smoothstep(0.56,1.0,cloudCover);
  float density=smoothstep(0.31,0.61,cloud+cloudCover*0.91);
  float facingSun=max(0.0,dot(dir,normalize(sun)));
  vec3 evening=mix(mix(vec3(0.69,0.67,0.69),vec3(0.99,0.72,0.52),facingSun),vec3(0.27,0.36,0.53),smoothstep(0.0,0.48,altitude));
  evening=mix(evening,vec3(0.063,0.115,0.21),smoothstep(0.35,1.0,altitude));
  vec3 noon=mix(vec3(0.96,0.95,0.88),vec3(0.36,0.59,0.79),sqrt(altitude));
  vec3 haze=mix(vec3(0.73,0.63,0.62),vec3(1.0),day);
  vec3 result=mix(mix(evening,noon,day),haze,density*0.68);
  result+=vec3(1.0,0.89,0.69)*(0.35*pow(facingSun,20.0)+smoothstep(0.99983,0.99998,facingSun))
      *(1.0-density)*(1.0-overcast);
  vec3 blanket=mix(vec3(0.40,0.445,0.51),vec3(0.76,0.805,0.85),day);
  result=mix(result,blanket*(1.02-0.18*altitude+0.45*cloud-0.16*wet),overcast);
  float ridge=0.038+0.077*mineral(dir.xz*1.05)+0.013*mineral(dir.xz*10.0);
  float peak=0.071+0.11*mineral(dir.xz*0.56+0.6);
  result=mix(vec3(0.37,0.385,0.47)+day*0.27,result,smoothstep(peak-0.025,peak+0.003,-dir.y));
  result=mix(vec3(0.14,0.20,0.237)+day*0.19,result,smoothstep(ridge-0.006,ridge,-dir.y));
  if(night>0.002) {
    vec3 deep=mix(vec3(0.106,0.162,0.26),vec3(0.014,0.029,0.086),sqrt(altitude));
    vec2 cells=uv*732.0;
    float stars=texture2D(grain,fract(floor(cells)*0.097)).g;
    deep+=0.035*cloud+step(0.991,stars)*0.44*(1.0-smoothstep(0.025,0.26,length(fract(cells)-0.5)))*altitude;
    deep=mix(deep,vec3(0.095,0.117,0.158)+cloud*0.05,overcast);
    result=mix(result,mix(vec3(0.025,0.043,0.066),deep,smoothstep(ridge-0.002,ridge+0.006,-dir.y)),night);
  }
  return mix(result,vec3(0.73,0.77,0.80)*(1.0-0.81*night),mist*0.82);
}

vec3 pond(vec3 view) {
  vec2 ripples=world.xz*vec2(0.004,0.038);
  float wave=mineral(ripples+vec2(0.0,seconds*0.061))+mineral(ripples*2.3-seconds*0.036)*0.38;
  vec3 ray=reflect(-view,normalize(vec3(0.032*wave,-1.0,(0.061+wet*0.053)*wave)));
  vec3 reflected=sky(ray);
  // Reflect the two glazed bays, transoms and interior light coves on the north elevation.
  if(ray.z>0.001) {
    vec3 hit=world+ray*((-850.0-world.z)/ray.z);
    float y=130.0-hit.y;
    if(abs(hit.x)<1760.0 && y>0.0 && y<865.0) {
      float floorY=mod(y,410.0);
      float mullion=abs(fract(hit.x/146.0+0.5)-0.5);
      float open=smoothstep(0.016,0.046,mullion)*smoothstep(31.0,56.0,floorY)*(1.0-smoothstep(362.0,402.0,floorY));
      float lamp=0.29+0.35*smoothstep(0.0,380.0,floorY)+0.17*sin(hit.x*0.012);
      float bay=1.0-smoothstep(702.0,767.0,abs(hit.x));
      float stair=1.0-smoothstep(104.0,130.0,abs(hit.x-190.0));
      lamp+=bay*0.27-stair*(1.0-smoothstep(312.0,382.0,y))*0.43;
      reflected=mix(vec3(0.071,0.089,0.113),mix(warm,vec3(0.89,0.90,0.94),0.74*day)*lamp,open);
      reflected+=warm*exp(-abs(y-394.0)*0.12);
      reflected+=warm*exp(-abs(floorY-357.0)*0.04)*0.38*open;
      reflected*=0.56+0.44*smoothstep(1.5,45.0,y);
    }
  }
  // The sculpture is made of four tilted hoops. Test the reflected ray against
  // their planes and measure its radial distance in the two ellipse axes.
  vec3 centre=vec3(-87.0,-26.0,-1510.0);
  float nearest=10000.0;
  for(int i=0;i<4;i++) {
    float a=float(i)*0.72;
    vec3 u=vec3(cos(a),0.0,sin(a));
    vec3 v=vec3(-sin(a)*0.287,0.958,sin(a+1.5707963)*0.287);
    vec3 n=cross(u,v);
    float denom=dot(ray,n);
    if(abs(denom)>0.0001) {
      float t=dot(centre-world,n)/denom;
      if(t>0.0 && t<nearest) {
        vec3 point=world+t*ray-centre;
        vec2 st=vec2(dot(point,u)/(72.0+float(i)*9.0),dot(point,v)/148.0);
        if(abs(length(st)-1.0)<0.054) {
          reflected=warm*(0.39+0.55*abs(st.x));
          nearest=t;
        }
      }
    }
  }
  vec2 poolUV=(world.xz+vec2(1903.0,2103.0))/vec2(4608.0,6720.0);
  float contact=texture2D(lightField,poolUV).b;
  vec3 water=mix(vec3(0.036,0.105,0.126),reflected,0.47+0.36*pow(1.0-abs(view.y),3.0))+0.046*wave;
  return water*(1.0-contact*0.62);
}

float tapLight(vec2 coord,float index){
  vec2 tile=vec2(mod(index,8.0),floor(index/8.0));
  return texture2D(spotAtlas,(tile+coord)/vec2(8.0,4.0)).r;
}
float spotAt(vec3 pos,float above,bool upper){
  vec2 coord=(pos.xz+vec2(1907.0,2107.0))/vec2(4480.0,3360.0);
  if(any(lessThan(coord,vec2(0.002))) || any(greaterThan(coord,vec2(0.998))))return 0.0;
  float slice=clamp(above/28.0,0.0,14.999)+(upper?16.0:0.0);
  float i=floor(slice);
  return mix(tapLight(coord,i),tapLight(coord,i+1.0),fract(slice))*(255.0/96.0);
}

// Foot traffic changes the finish more than the colour. Short offset ovals
// break up a broad polished path with occasional dull heel scuffs.
float traffic(vec2 floorPos,float side){
  float lane=side<720.0?-80.0:sign(floorPos.x)*1240.0;
  vec2 p=floorPos-vec2(lane+39.0*sin(floorPos.y/180.0),0.0);
  float strip=exp(-square(p.x/111.0));
  float row=floor(p.y/64.0);
  p.x-=mod(row,2.0)*19.0-9.5+mineral(vec2(row*0.186,0.234))*128.0;
  p.y=mod(p.y,64.0)-32.0;
  p.x+=0.09*p.y;
  float scuff=1.0-smoothstep(0.2,1.0,length(p/vec2(6.0,13.5)));
  return strip*(0.6+0.4*scuff);
}

void main(){
  int mat=int(floor(finish+0.5));
  vec3 view=normalize(eye-world);
  if(mat==9){gl_FragColor=vec4(sky(-view),1.0);return;}
  if(mat==7){gl_FragColor=vec4(pond(view),1.0);return;}
  vec3 n=normalize(axis);
  if(dot(n,view)<0.0)n=-n;
  float fresnel=pow(1.0-saturate(dot(n,view)),3.0);
  vec3 mirror=reflect(-view,n);
  if(mat==15){
    float transmission=glassOptics.x;
    float ior=glassOptics.y;
    float roughness=glassOptics.z;
    float glancing=1.0-saturate(dot(n,view));
    float reflectance=square((ior-1.0)/(ior+1.0));
    reflectance+=(1.0-reflectance)*pow(glancing,5.0);
    vec3 tint=vec3(0.735,0.951,0.868);
    vec3 reflection=mix(sky(mirror),vec3(0.25,0.24,0.22),0.64);
    float strip=abs(fract((world.x+mirror.x*228.0)/209.0)-0.5);
    reflection+=warm*0.57*smoothstep(0.16,0.84,-mirror.y)*(1.0-smoothstep(0.003,0.012+roughness,strip));
    float edge=pow(glancing,2.5);
    if(!resolved) {
      gl_FragColor=vec4(mix(reflection,tint,edge*0.31),1.0-transmission+reflectance);
      return;
    }
    vec3 bent=refract(-view,n,1.0/ior);
    vec3 shift=(bent+view)*5.5;
    vec2 uv=gl_FragCoord.xy/resolution;
    vec2 offset=vec2(dot(shift,rightAxis),dot(shift,upAxis))/resolution;
    vec3 through=texture2D(opaqueScene,uv+offset).rgb;
    vec2 blur=roughness*8.0/resolution;
    through=mix(through,0.5*(texture2D(opaqueScene,uv+offset+blur).rgb+
                             texture2D(opaqueScene,uv+offset-blur).rgb),0.24);
    through*=mix(vec3(1.0),tint,0.055+0.78*edge);
    vec3 result=mix(tint*0.36,through,transmission);
    result=mix(result,reflection,reflectance*(1.0-roughness));
    gl_FragColor=vec4(result,0.83);
    return;
  }
  if(mat==6){
    vec3 reflected=vec3(0.37,0.48,0.56);
    if(abs(world.z)>800.0 || abs(world.x)>1690.0) {
      reflected=mix(reflected,sky(mirror),0.72);
    }
    float glare=smoothstep(0.73,1.0,abs(mirror.x));
    gl_FragColor=vec4(mix(base,reflected,0.69)+glare*0.12,0.046+0.26*fresnel+0.021*glare);
    return;
  }
  if(mat==5){gl_FragColor=vec4(base*1.075,1.0);return;}
  // The thousands of leaf faces need just a sky gradient and a warm rim.
  if(mat==8) {
    float depth=length(eye-world);
    float crown=saturate((125.0-world.y)/470.0);
    float light=0.38+0.40*day-0.19*night+0.25*max(0.0,dot(n,sun));
    vec3 leaves=mix(base,vec3(dot(base,vec3(0.21,0.72,0.07))),0.19)*light*(1.0-0.18*cloudCover)*mix(vec3(0.58,0.64,0.73),vec3(1.24,1.22,1.05),crown);
    leaves+=warm*(1.0-day)*(1.0-night)*0.11*pow(crown,3.0);
    leaves=mix(leaves,vec3(0.33,0.40,0.49)+0.22*day,smoothstep(840.0,6400.0,depth)*0.65);
    leaves=mix(leaves,vec3(0.71,0.75,0.78)*(1.0-0.81*night),mist*smoothstep(45.0,2400.0,depth));
    gl_FragColor=vec4(leaves,1.0);
    return;
  }
  // Slats have a narrow cross-section and can cover one another many times.
  // Use a lengthwise grain and one anisotropic wash for these overhead faces.
  if(mat==14) {
    float underside=abs(n.y);
    vec2 coords=world.y < -650.0 ? world.zx : world.xz;
    float fibres=mineral(coords*vec2(0.034,0.0022)+world.y*0.013);
    float grazing=0.38+0.28*underside+0.19*max(0.0,-n.x);
    vec3 rig=world.x>0.0?eastFill:westFill;
    vec3 beam=base*(rig+warm*0.47+day*cool*0.18)*grazing*(1.0+fibres*0.35);
    float channel=abs(fract((world.x-798.0)/209.0+0.5)-0.5);
    if(world.x>740.0 && world.y> -260.0) beam+=warm*0.18*exp(-channel*19.0);
    gl_FragColor=vec4(beam*(1.0-0.19*night),1.0);
    return;
  }
  bool upper=world.y < -265.0;
  float baseY=upper?-280.0:130.0;
  float above=baseY-world.y;
  float roomHeight=upper?420.0:366.0;
  float side=abs(world.x);
  float outside=smoothstep(832.0,877.0,max(abs(world.z),side-900.0));
  float wing=smoothstep(660.0,825.0,side)*(1.0-outside);
  vec2 mapUV=(world.xz+vec2(1903.0,2103.0))/vec2(4608.0,3360.0);
  vec3 lm=texture2D(lightField,vec2(mapUV.x,(mapUV.y+float(upper))*0.5)).rgb;
  float horizontal=abs(n.y);
  vec2 uv=horizontal>0.6 ? world.xz : vec2(abs(n.x)>abs(n.z)?world.z:world.x,world.y);
  vec3 grains=texture2D(grain,fract(uv/112.0)).rgb-0.5;
  float cloud=mineral(uv/451.0), fine=grains.g;
  vec3 albedo=base;
  float seam=0.0;
  if(mat==2 || mat==10){
    vec2 tile=uv/(mat==2?vec2(125.0,87.5):vec2(148.0,65.0));
    tile.x+=mod(floor(tile.y),2.0)*0.5;
    seam=grid(tile,0.004);
    float tileValue=texture2D(grain,fract(floor(tile)*0.1324)).g-0.5;
    albedo*=1.0+0.10*cloud+0.052*grains.r+0.036*fine+0.052*tileValue-0.26*seam;
  }else if(mat==3 || mat==11){
    vec2 planks=uv/vec2(18.0,207.0);
    planks.y+=floor(planks.x)*0.3819;
    float board=texture2D(grain,fract(floor(planks)*0.084)).g-0.5;
    vec2 wood=uv*vec2(0.063,0.0019);
    float ring=mineral(wood+vec2(0.45*cloud,0.0));
    float line=sin(wood.x*98.0+ring*15.0+cloud*9.0);
    seam=grid(planks,0.005);
    albedo*=1.0+0.16*board+0.24*ring+0.028*line+0.042*fine-0.23*seam;
  }else if(mat==13 || mat==1){
    albedo*=1.0+0.095*cloud+0.062*grains.r+0.032*fine;
    if(mat==13){
      vec2 slab=uv/vec2(190.0,118.0);
      vec2 anchor=(fract(slab*2.0)-0.5)*vec2(95.0,59.0);
      albedo*=1.0-0.31*grid(slab,0.003)-0.28*(1.0-smoothstep(0.8,1.8,length(anchor)))+0.08*fine;
    }
  }
  vec3 fill=world.x<0.0?westFill:eastFill;
  vec3 key=world.x<0.0?westSpot:eastSpot;
  float roofLight=exp(-dot(square(0.00165)*(world.xz+vec2(70,0)),world.xz+vec2(70,0)));
  float facing=dot(n,normalize(sun));
  float window=exp(-abs(abs(world.z)-850.0)/195.0);

  float ceiling=max(0.0,n.y);
  float up=max(0.0,-n.y);
  float wall=1.0-horizontal;
  float gradient=0.80+0.22*saturate(above/roomHeight);
  float kick=1.0-0.45*exp(-abs(above)/17.0)-0.28*exp(-abs(roomHeight-above)/22.0);
  float grazing=0.165+0.15*max(0.0,facing)+0.09*up;
  vec3 ambient=mix(vec3(0.155,0.16,0.17),fill,wing);
  vec3 lighting=ambient*gradient+cool*(0.17+0.24*day)*window;
  lighting+=vec3(0.96,0.961,0.98)*(grazing+0.08)*(1.0-0.65*wing);
  lighting+=mix(vec3(0.97,0.91,0.84),vec3(0.94,0.98,1.0),day)*roofLight*(0.32+0.12*day);
  lighting+=warm*(0.07+0.09*ceiling)*(1.0-wing);
  vec3 sharedRig=(eastFill+westFill)*0.5;
  lighting*=mix(mix(vec3(1.0),sharedRig*6.25,0.4),vec3(1.0),wing);
  lighting+=cool*day*(0.085+0.16*(1.0-cloudCover)*max(facing,0.0));
  float perimeter=length(max(abs(world.xz)-vec2(320,290),vec2(0.0)))-210.0;
  float rim=exp(-abs(perimeter)/89.0)*exp(-abs(world.y+268.0)/85.0);
  lighting+=warm*rim*0.43;
  if(upper) {
    float oval=length((world.xz+vec2(60,0))/vec2(365.0,490.0));
    lighting+=vec3(0.43,0.5,0.59)*exp(-abs(oval-1.0)*2.85)*ceiling;
  }
  // 3300 K white, adapted for the visitor's eye. The local contrast
  // weight is shared with the screen-space occlusion pass.
  vec3 warmSource=mix(warm,key*vec3(1.0,0.90,0.785),0.42*wing);
  float lift=exp(-square(above/244.0));
  float wash=spotAt(world,above,upper);
  lighting+=warmSource*lm.g*(0.80*lift+0.11);
  float incidence=0.82*wall+0.57*up;
  vec3 direct=warmSource*(min(1.57,wash)*incidence);
  lighting=mix(lighting,cool*(0.38+0.52*day)+warm*(max(facing,0.0)*(1.0-cloudCover)*0.28+lm.g*0.88),outside);
  lighting+=0.70*direct;
  // Shadows cast by the oculus fins onto the lobby and by the terrace soffit.
  if(up>0.8 && mat==2 && !upper && wing<0.5) {
    // Back-project onto the actual oculus fins at y=-739. Reject rays
    // that would hit the first-floor soffit before reaching the roof.
    vec2 slope=sun.xz/max(0.15,-sun.y);
    vec2 local=world.xz+slope*(world.y+739.0)-vec2(-60.0,0.0);
    vec2 atDeck=world.xz+slope*(world.y+236.0);
    float aperture=length(max(abs(atDeck)-vec2(320.0,290.0),vec2(0.0)));
    float well=1.0-smoothstep(0.90,1.06,length(local/vec2(365.0,490.0)));
    well*=1.0-smoothstep(195.0,215.0,aperture);
    float slot=abs(fract(local.x/36.0+0.5)-0.5);
    float blades=smoothstep(0.045,0.22,slot);
    lighting+=day*(1.0-cloudCover)*well*(blades*0.42-0.28)*vec3(1.0,0.92,0.81);
  }
  if(mat==10 && world.y>0.0) {
    vec2 edge=abs(world.xz-vec2(1185.0,-971.0));
    float cover=(1.0-smoothstep(242.0,354.0,edge.x))*(1.0-smoothstep(106.0,199.0,edge.y));
    lighting*=1.0-0.29*day*cover;
  }
  if(mat==10) albedo*=1.0-0.21*wet;
  float ao=1.0-lm.r*0.78*up*exp(-abs(above)/60.0);
  ao*=1.0-lm.b*0.86*up*exp(-abs(above)/9.0);
  ao*=mix(1.0,kick,wall);
  lighting*=1.0-night*(0.28+0.25*outside);
  lighting+=night*warm*(0.52*lm.g+rim*0.28+0.17*wash);
  vec3 result=albedo*lighting*max(0.16,ao);
  if(mat==12 || mat==4) {
    float spec=pow(max(0.0,dot(mirror,normalize(vec3(0.43,-0.70,0.33)))),14.0);
    result+=base*(0.14+0.56*abs(mirror.y)+0.48*fresnel+spec*0.73);
    result+=warm*spec*0.25;
  }
  if(up>0.8 && (mat==2 || mat==10 || mat==11)){
    vec2 projected=world.xz+mirror.xz*min(900.0,340.0/max(-mirror.y,0.15));
    vec2 reflectedUV=(projected+vec2(1903,2103))/vec2(4608,3360);
    float glint=texture2D(lightField,vec2(reflectedUV.x,(reflectedUV.y+float(upper))*0.5)).g;
    float line=exp(-abs(abs(projected.x)-620.0)/44.0);
    float wear=traffic(world.xz,side);
    float roughness=clamp((mat==11?0.292:0.253)-0.087*wear+0.056*cloud+
                           0.027*fine+0.048*seam-0.10*wet*outside,0.15,0.35);
    float polish=(0.36-roughness)*4.0;
    float joint=seam*(0.064*grains.r+0.046*polish);
    float lobe=pow(max(0.0,glint),1.0+polish)*0.225;
    result+=warmSource*(lobe+line*0.060+joint)*(0.34+1.28*fresnel)*ao;
    result+=cool*window*fresnel*(0.15+0.11*polish);
    result+=vec3(0.049*polish+0.04*wear)*ao*(0.24+fresnel);
    if(mat==10)result=mix(result,sky(mirror),wet*outside*(0.12+0.36*fresnel));
  }
  result+=warm*(0.024*wash+lm.g*0.032*up+rim*0.13);
  result=mix(result,vec3(0.46,0.52,0.61)*(1.0-0.70*night),min(0.40,pow(length(eye-world)/6400.0,2.0)));
  result=mix(result,vec3(0.71,0.75,0.78)*(1.0-0.81*night),mist*outside*smoothstep(45.0,2400.0,length(eye-world)));
  // A soft shoulder retains texture in the brightest stone and timber.
  vec3 highlight=max(result-0.76,vec3(0.0));
  result=min(result,vec3(0.76))+highlight/(1.0+3.7*highlight);
  gl_FragColor=vec4(result,1.0);
}
