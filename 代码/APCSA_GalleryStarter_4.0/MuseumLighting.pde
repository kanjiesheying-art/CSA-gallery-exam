// The two floors share an atlas: occlusion, warm pools, and local shadow.
// Each emitter paints a small footprint once, independent of camera motion.
class MuseumLighting {
  final int w=768, h=560;
  final float spacing=6;
  final float[] occlusion=new float[2*w*h], light=new float[2*w*h], shade=new float[2*w*h];
  PImage field;
  final ShanghaiSky sky = new ShanghaiSky();
  boolean daylight,nighttime;
  float day,night,lastUpdate,cloud,wet,snow,fog;
  final PVector sun = new PVector();
  final PVector[] previews={null,new PVector(0.41f,-0.82f,0.4f),
      new PVector(-0.35f,0.87f,0.35f),new PVector(-0.93f,0.012f,0.37f)};

  void nextSky() {
    sky.mode=(sky.mode+1)%sky.names.length;
    daylight=sky.mode==1;
    nighttime=sky.mode==2;
  }

  void pool(int level,float x,float z,float radiusX,float radiusZ,float intensity) {
    stamp(level,x,z,radiusX,radiusZ,intensity,light);
  }

  // Radial alpha is composited into the blue plane of the floor atlas.
  // A compact core grounds the object and a wider lobe softens the edge.
  void contact(int level,float x,float z,float halfWidth,float halfDepth) {
    shadow(level,x,z,halfWidth*1.32f+15,halfDepth*1.32f+15,0.78f);
    shadow(level,x,z,halfWidth*1.45f+46,halfDepth*1.45f+46,0.42f);
  }

  void shadow(int level,float x,float z,float radiusX,float radiusZ,float intensity) {
    stamp(level,x,z,radiusX,radiusZ,intensity,shade);
  }

  private void stamp(int level,float x,float z,float rx,float rz,float strength,float[] channel) {
    float cx=(x+1900)/spacing, cz=(z+2100)/spacing;
    int x1=max(0,floor(cx-rx/spacing)), x2=min(w-1,ceil(cx+rx/spacing));
    int z1=max(0,floor(cz-rz/spacing)), z2=min(h-1,ceil(cz+rz/spacing));
    for (int j=z1;j<=z2;j++) {
      float dy=sq((j-cz)*spacing/rz);
      for (int i=x1;i<=x2;i++) {
        float d=sq((i-cx)*spacing/rx)+dy;
        if (d<1) channel[((level-1)*h+j)*w+i]+=strength*sq(1-d);
      }
    }
  }

  void bake(MuseumPlan plan) {
    for (Boundary e:plan.barriers) {
      // The nearly invisible vitrine glass casts no hard stripe on the floor.
      if (e.radius<1.1f) continue;
      float extra=e.radius+95;
      int left=max(0,floor((min(e.x,e.endX)-extra+1900)/spacing));
      int right=min(w-1,ceil((max(e.x,e.endX)+extra+1900)/spacing));
      int top=max(0,floor((min(e.z,e.endZ)-extra+2100)/spacing));
      int bottom=min(h-1,ceil((max(e.z,e.endZ)+extra+2100)/spacing));
      for(int j=top;j<=bottom;j++) for(int i=left;i<=right;i++) {
        float d=max(0,sqrt(e.distanceSq(i*spacing-1900,j*spacing-2100))-e.radius);
        int index=((e.level-1)*h+j)*w+i;
        occlusion[index]=max(occlusion[index],0.45f*exp(-d/11)+0.26f*exp(-d/54));
      }
    }
    // The plan registers columns at their centres on both levels.
    for(Boundary column:plan.barriers) {
      if(column.length2==0 && column.radius>=28 && column.radius<=43)
        contact(column.level,column.x,column.z,column.radius*0.8f,column.radius*0.8f);
    }
    contact(1,-87,-1510,142,106);
    for (int i=0;i<12;i++) shadow(1,190,-465+i*71,239,149,0.38f);
    shadow(1,-294,268,299,135,0.4f);
    field=createImage(w,h*2,RGB);
    field.loadPixels();
    for(int i=0;i<field.pixels.length;i++) {
      int r=round(255*min(1,occlusion[i])), g=round(255*min(1,light[i])), b=round(255*min(1,shade[i]));
      field.pixels[i]=0xff000000 | r<<16 | g<<8 | b;
    }
    field.updatePixels();
  }

  void apply(PShader program) {
    float t=millis()/1000f;
    sky.update();
    boolean live=sky.mode==0;
    float blend=lastUpdate==0?1:1-exp(-2.4f*max(0,t-lastUpdate));
    day=lerp(day,live?sky.day:daylight?1:0,blend);
    night=lerp(night,live?sky.night:nighttime?1:0,blend);
    cloud=lerp(cloud,live?sky.clouds:0.30f,blend);
    wet=lerp(wet,live?sky.wet:0,blend);
    snow=lerp(snow,live?sky.snow:0,blend);
    fog=lerp(fog,live?sky.fog:0,blend);
    sun.lerp(live?sky.sun:previews[sky.mode],blend);
    lastUpdate=t;
    program.set("sun",sun.x,sun.y,sun.z);
    program.set("cloudCover",cloud);
    program.set("wet",wet);
    program.set("mist",fog);
    program.set("wind",sky.windX,sky.windZ);
    program.set("day",day);
    program.set("night",night);
    program.set("seconds",t);
    setRig(program,"west",room1.getRoomLight());
    setRig(program,"east",room2.getRoomLight());
  }

  void setRig(PShader program,String name,GalleryLight rig) {
    rig.updateFade();
    float power=rig.getIntensity();
    float fill=0.16f*power/150;
    program.set(name+"Fill",min(0.18f,rig.getAmbientRed()*fill),min(0.18f,rig.getAmbientGreen()*fill),
                min(0.18f,rig.getAmbientBlue()*fill));
    program.set(name+"Spot",rig.getSpotRed()*power/235,rig.getSpotGreen()*power/235,rig.getSpotBlue()*power/235);
  }

  // Stable world-space seeds outside the building. Clip falling particles
  // against the terrace and the east entrance canopy before submitting lines.
  void precipitation() {
    float strength=max(wet,snow);
    if(strength<0.015f) return;
    boolean flakes=snow>0.01f;
    float t=millis()/1000f;
    float speed=flakes?103:895;
    float windX=sky.windX*(flakes?26:12),windZ=sky.windZ*(flakes?26:12);
    pushStyle();
    noLights();
    hint(DISABLE_DEPTH_MASK);
    stroke(220,231,241,flakes?137:70);
    strokeWeight(flakes?2.3f:1.05f);
    beginShape(LINES);
    int drops=round(4600*strength);
    for(int i=0;i<drops;i++) {
      float age=((i*0.618034f+t*speed/1070)%1)*1070/speed;
      float y=-940+age*speed;
      float x=-1970+(i*71.883f+age*windX+4800)%4800;
      float z=-2310+(i*157.533f+age*windZ+3700)%3700;
      if(z>=-850 && z<=850 && x<=1750) continue;
      if(z>850 && abs(x)<740 && z<1150 && y> -179) continue;
      if(z>=-1140 && z<=-850 && x>890 && x<1480 && y> -295) continue;
      if(x>1750 && x<1930 && z> -605 && z< -245 && y> -170) continue;
      if(!museum.view.includes(x,z,30)) continue;
      float exposure=flakes?0.027f:0.024f;
      vertex(x,y,z);
      vertex(x-windX*exposure,y-speed*exposure,z-windZ*exposure);
    }
    endShape();
    hint(ENABLE_DEPTH_MASK);
    popStyle();
  }
}
