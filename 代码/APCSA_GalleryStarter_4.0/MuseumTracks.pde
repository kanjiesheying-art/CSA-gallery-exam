// A fixed six-lamp museum rig. Bake indirect fill and direct irradiance in separate
// lightmap channels; preset changes can then recolour either component every frame.
class MuseumTracks {
  private final int tileW = 480, tileH = 360;
  private final PVector[] lamps = new PVector[6], axes = new PVector[6];
  private final Painting[] art;
  private final Statue[] stands;
  private PShape shell, lampHead;
  private PShader surfaceShader, canvasShader;
  private PImage atlas;
  private final boolean steamRoom;
  private final PMatrix3D eyeToRoom = new PMatrix3D();

  private final StudyShadow[] shadows = new StudyShadow[2];

  MuseumTracks(Painting west, Painting east, Painting north, Painting fourth, Statue a, Statue b) {
    art = new Painting[]{west, east, north, fourth};
    stands = new Statue[]{a, b};
    steamRoom = "CAST_IRON".equals(a.getPedestalType());
    for (int i = 0; i < 6; i++) {
      float x = i < 4 ? art[i].getX() : stands[i-4].getX();
      float z = i < 4 ? art[i].getZ() : stands[i-4].getZ();
      boolean side = abs(x) > 480;
      float lx = i < 4 ? (side ? x * 0.70f : x + 22) : x * 0.55f;
      float lz = i < 4 ? (side ? z + 26 : z * 0.74f) : z + 95;
      // Throw light over the visitor's shoulder onto the entrance-facing metalwork.
      if (i >= 4 && "CAST_IRON".equals(stands[i-4].getPedestalType())) lz = z + 295;
      if (!steamRoom && i >= 4) {
        lx = x * 0.44f;
        lz = z + (i==4 ? 196 : 225);
      }
      lamps[i] = new PVector(lx, -219, lz);
      axes[i] = new PVector(x-lx, (i < 4 ? -28 : 6) + 219, z-lz).normalize();
    }
    if (!steamRoom) {
      for (int j=0; j<2; j++) shadows[j]=new StudyShadow(stands[j],axes[j+4]);
    }
    surfaceShader = loadShader("museum_surface.glsl");
    surfaceShader.set("studyFinishes", !steamRoom);
    surfaceShader.set("tilePixels", (float)tileW, (float)tileH);
    canvasShader = loadShader("museum_canvas.glsl");
    lampHead = createShape();
    lampHead.beginShape(QUAD_STRIP);
    lampHead.noStroke();
    lampHead.fill(57, 55, 50);
    for (int k = 0; k <= 16; k++) {
      float a0 = TWO_PI*k/16, c = cos(a0), s = sin(a0);
      lampHead.normal(c,s,0);
      lampHead.vertex(7*c,7*s,-13); lampHead.vertex(10*c,10*s,4);
    }
    lampHead.endShape();
  }

  void drawFixtures(GalleryLight light) {
    for (int i=0; i<6; i++) {
      PVector p=lamps[i], d=axes[i];
      pushMatrix(); translate(p.x,-236,p.z);
      noStroke(); fill(66,63,58); box(5,28,5);
      translate(0,17,0); rotateY(atan2(d.x,d.z)); rotateX(-asin(d.y));
      shape(lampHead);
      translate(0,0,4.3f);
      if (steamRoom) {
        emissive(180,158,122); fill(252,232,199);
      } else {
        emissive(light.getSpotRed(),light.getSpotGreen(),light.getSpotBlue());
        fill(light.getSpotRed(),light.getSpotGreen(),light.getSpotBlue());
      }
      ellipse(0,0,17,17); emissive(0); popMatrix();
    }
  }

  void updateStudyShadows() {
    for (int i=0; i<stands.length; i++) {
      Statue study = stands[i];
      if (study.getObjModel()!=null) shadows[i].update(study);
    }
  }

  void drawStudyShadow(Statue statue, float top, float floorY) {
    int index=statue==stands[0] ? 0 : 1;
    shadows[index].display(top, floorY);
  }

  void enableSpots(GalleryLight l) {
    float k = l.getIntensity() * 1.5f;
    lightFalloff(0.68f, 0.0009f, 0.000004f);
    lightSpecular(75,67,55);
    for (int i=0; i<6; i++) {
      PVector p=lamps[i], d=axes[i];
      spotLight(min(255,k*l.getSpotRed()),min(255,k*l.getSpotGreen()),min(255,k*l.getSpotBlue()),
        p.x,p.y,p.z,d.x,d.y,d.z,0.76f,5);
    }
    lightSpecular(0,0,0);
    lightFalloff(1,0,0);
  }

  void enableSteelLight(GalleryLight light) {
    // The steel sees four bright patches of reflected light below the track heads.
    float power=light.getIntensity();
    float r=light.getSpotRed()*power, g=light.getSpotGreen()*power, b=light.getSpotBlue()*power;
    noLights();
    ambientLight(0.83f*light.getAmbientRed()*power,0.83f*light.getAmbientGreen()*power,0.83f*light.getAmbientBlue()*power);
    lightSpecular(0,0,0);
    directionalLight(47*power,48*power,49*power,0.25f,0.8f,-0.35f);
    lightSpecular(0.72f*r,0.72f*g,0.72f*b);
    lightFalloff(0.85f,0.0009f,0.0000018f);
    for (Painting work : art) {
      pointLight(0.13f*r,0.13f*g,0.13f*b,work.getX(),work.getY()-50,work.getZ());
    }
    lightSpecular(0,0,0);
    lightFalloff(1,0,0);
  }

  void lightSculpture(Statue statue, GalleryLight light) {
    int i = statue == stands[0] ? 4 : 5;
    PVector p = lamps[i], d = axes[i];
    float power = light.getIntensity();
    noLights();
    ambientLight(light.getAmbientRed()*power, light.getAmbientGreen()*power, light.getAmbientBlue()*power);
    if (!steamRoom) {
      // Broad key for fibre and paper, with a cooler edge on the wire and hinges.
      boolean wings = statue==stands[0];
      lightFalloff(0.39f, 0.0006f, 0);
      lightSpecular(95,88,75);
      spotLight(light.getSpotRed()*power, light.getSpotGreen()*power,
                light.getSpotBlue()*power, p.x,p.y,p.z,d.x,d.y,d.z,0.48f,5);
      lightFalloff(1,0,0);
      lightSpecular(100,109,118);
      directionalLight(0.78f*light.getSpotRed()*power, 0.88f*light.getSpotGreen()*power,
                       light.getSpotBlue()*power, wings ? 0.76f : -0.76f,0.34f,0.57f);
      lightSpecular(0,0,0);
      return;
    }
    // Meter the dedicated head for the dark iron and copper at its working distance.
    boolean engineHead = statue == stands[1];
    lightFalloff(engineHead ? 0.15f : 0.24f, 0.00045f, 0);
    lightSpecular(engineHead ? 184 : 75, engineHead ? 158 : 69, engineHead ? 119 : 60);
    spotLight(light.getSpotRed()*1.65f*power, light.getSpotGreen()*1.65f*power,
              light.getSpotBlue()*1.65f*power, p.x,p.y,p.z, d.x,d.y,d.z,
              engineHead ? 0.30f : 0.51f, engineHead ? 10 : 5);
    lightFalloff(1,0,0);
    lightSpecular(0,0,0);
    directionalLight(62*power, 64*power, 66*power, -d.x, 0.45f, -d.z);
    if (engineHead) {
      // A grazing light from behind the wheel picks out its rim against the wall.
      lightSpecular(152, 145, 130);
      directionalLight(0.98f*light.getSpotRed()*power, light.getSpotGreen()*power,
                       1.12f*light.getSpotBlue()*power, -0.83f, 0.22f, 0.52f);
      lightSpecular(0,0,0);
    }
  }

  void drawSurfaces(GalleryLight light, int floorCol, int ceilCol, int sideCol, int endCol, PMatrix3D view) {
    if (shell == null) buildShell(floorCol,ceilCol,sideCol,endCol);
    noLights();
    if (!steamRoom) {
      // Includes the doorway translation when this room is seen from Room II.
      eyeToRoom.set(view);
      eyeToRoom.invert();
      surfaceShader.set("viewer",eyeToRoom.m03,eyeToRoom.m13,eyeToRoom.m23);
    }
    surfaceShader.set("ambientTint", light.getAmbientRed()/255f,light.getAmbientGreen()/255f,light.getAmbientBlue()/255f);
    surfaceShader.set("beamTint", light.getSpotRed()/255f,light.getSpotGreen()/255f,light.getSpotBlue()/255f);
    surfaceShader.set("power", light.getIntensity());
    shader(surfaceShader);
    shape(shell);
    resetShader();
  }

  // Locate the picture's track head and express the source in canvas coordinates.
  void beginCanvas(float x, float y, float z, float rotation, float w, float h) {
    int nearest = 0;
    for (int i=1; i<art.length; i++) {
      if (art[i].distanceToVisitor(x,z) < art[nearest].distanceToVisitor(x,z)) nearest=i;
    }
    PVector lamp=lamps[nearest], axis=axes[nearest];
    float c=cos(rotation), s=sin(rotation), dx=lamp.x-x, dz=lamp.z-z;
    canvasShader.set("source", dx*c-dz*s, lamp.y-y, dx*s+dz*c);
    canvasShader.set("beamAxis", axis.x*c-axis.z*s, axis.y, axis.x*s+axis.z*c);
    canvasShader.set("canvasSize", w, h);
    canvasShader.set("shapedWash", 1f);
    shader(canvasShader);
  }

  // Faces 0/1 are west/east, 2/3 north/south, 4/5 floor/ceiling.
  private void buildShell(int floorCol,int ceilCol,int sideCol,int endCol) {
    atlas = createImage(tileW*2,tileH*3,RGB);
    atlas.loadPixels();
    for (int face=0; face<6; face++) {
      for (int row=0; row<tileH; row++) {
        float v=row/(tileH-1.0f);
        for (int col=0; col<tileW; col++) {
          float u=col/(tileW-1.0f);
          float x=face<2 ? (face==0?-500:500) : lerp(-500,500,u);
          float y=face<4 ? lerp(-250,130,v) : (face==4?130:-250);
          float z=face<2 ? lerp(-604,604,u) : (face<4 ? (face==2?-600:600) : lerp(-604,604,v));
          int index=((face/2)*tileH+row)*atlas.width+(face%2)*tileW+col;
          atlas.pixels[index]=sampleLight(face,x,y,z);
        }
      }
    }
    atlas.updatePixels();
    shell=createShape(GROUP);
    for (int face=0;face<6;face++) {
      PShape panel=createShape();
      panel.beginShape(QUADS); panel.noStroke(); panel.textureMode(NORMAL); panel.texture(atlas);
      panel.tint(face<2?sideCol:face<4?endCol:face==4?floorCol:ceilCol);
      if (face==2 || face==3) {
        panelQuad(panel,face,0,0,0.405f,1);
        panelQuad(panel,face,0.595f,0,1,1);
        panelQuad(panel,face,0.405f,0,0.595f,130/380f);
      } else panelQuad(panel,face,0,0,1,1);
      panel.endShape(); shell.addChild(panel);
    }
  }

  private void panelQuad(PShape panel,int face,float u0,float v0,float u1,float v1) {
    for (int i=0;i<4;i++) {
      float u=(i==1 || i==2)?u1:u0, v=i>=2?v1:v0;
      float x=face<2?(face==0?-500:500):lerp(-500,500,u);
      float y=face<4?lerp(-250,130,v):(face==4?130:-250);
      float z=face<2?lerp(-604,604,u):face<4?(face==2?-600:600):lerp(-604,604,v);
      panel.vertex(x,y,z,((face%2)*tileW+0.5f+u*(tileW-1))/atlas.width,
                         ((face/2)*tileH+0.5f+v*(tileH-1))/atlas.height);
    }
  }

  private int sampleLight(int face,float x,float y,float z) {
    float direct=0;
    for (int i=0;i<6;i++) {
      PVector p=lamps[i], axis=axes[i];
      float dx=p.x-x, dy=p.y-y, dz=p.z-z;
      float d2=dx*dx+dy*dy+dz*dz, inv=1/sqrt(d2);
      float cone=-(dx*axis.x+dy*axis.y+dz*axis.z)*inv;
      if (cone<0.73f) continue;
      float nDotL=(face==0?dx:face==1?-dx:face==2?dz:face==3?-dz:face==4?-dy:dy)*inv;
      if (nDotL<=0) continue;
      float edge=constrain((cone-0.73f)/0.23f,0,1);
      float beam=edge*edge*(3-2*edge)*sq(cone)*nDotL/(0.45f+d2/80000);
      if (face==4) {
        if (!steamRoom && i>=4) beam *= 2.1f;
        for (int standIndex=0; standIndex<stands.length; standIndex++) {
          Statue stand=stands[standIndex];
          if (!steamRoom) {
            beam*=shadows[standIndex].plinthVisibility(x-stand.getX(),z-stand.getZ(),dx/-dy,dz/-dy,-dy);
            continue;
          }
          // Sample three points on the emitter for a soft ray/box pedestal shadow.
          float blocked=0;
          for (int s=-1;s<=1;s++) {
            float halfX="CAST_IRON".equals(stand.getPedestalType())?49:40;
            float halfZ="CAST_IRON".equals(stand.getPedestalType())?34:40;
            float rx=dx+s*8, rz=dz-s*5;
            float ax=(stand.getX()-halfX-x)/(abs(rx)<0.001f?0.001f:rx);
            float bx=(stand.getX()+halfX-x)/(abs(rx)<0.001f?0.001f:rx);
            float az=(stand.getZ()-halfZ-z)/(abs(rz)<0.001f?0.001f:rz);
            float bz=(stand.getZ()+halfZ-z)/(abs(rz)<0.001f?0.001f:rz);
            float enter=max(0,max(min(ax,bx),min(az,bz)));
            float leave=min(-87/dy,min(max(ax,bx),max(az,bz)));
            blocked+=constrain((leave-enter)*95,0,1);
          }
          beam*=1-blocked/3;
        }
      } else if (face<4) {
        if (i < 4) {
          Painting target = art[i];
          float along = face < 2 ? z-target.getZ() : x-target.getX();
          float u = along/(target.getFrameWidth()*0.65f+30);
          float v = (y-target.getY()+18)/(target.getFrameHeight()*0.68f+25);
          beam *= steamRoom ? 1.35f*exp(-0.90f*(u*u+v*v))
                           : 1.16f*exp(-0.66f*u*u-0.90f*v*v);
        }
        for (Painting painting : art) {
          boolean same = face==0?painting.getX() < -480:face==1?painting.getX()>480:
                         face==2?painting.getZ() < -580:painting.getZ()>580;
          if (!same) continue;
          float t=10/(face<2?abs(dx):abs(dz));
          float along=face<2?z+t*dz-painting.getZ():x+t*dx-painting.getX();
          float rim=max(abs(along)-painting.getFrameWidth()/2-10,
                        abs(y+t*dy-painting.getY())-painting.getFrameHeight()/2-10);
          beam*=constrain((rim+3)/6,0,1);
        }
      }
      direct+=beam;
    }
    float corner=face<4?min(y+250,130-y):min(500-abs(x),604-abs(z));
    float ambient=0.68f+0.30f*constrain(corner/65,0,1);
    if (face<4) {
      for (Painting painting : art) {
        if (face==0 && painting.getX()>=-480 || face==1 && painting.getX()<=480 ||
            face==2 && painting.getZ()>=-580 || face==3 && painting.getZ()<=580) continue;
        float along=face<2 ? z-painting.getZ() : x-painting.getX();
        float below=y-painting.getY()-painting.getFrameHeight()/2-11;
        if (below>0 && below<19) {
          float edge=constrain((painting.getFrameWidth()/2+13-abs(along))/6,0,1);
          ambient*=1-0.40f*edge*exp(-below/5);
        }
      }
    }
    if (face==4) {
      for (Statue stand : stands) {
        float dx=abs(x-stand.getX())-49, dz=abs(z-stand.getZ())-34;
        if (steamRoom) {
          float outside=sqrt(sq(max(dx,0))+sq(max(dz,0)));
          ambient *= 1-0.72f*exp(-outside/13);
        } else {
          float base="ROTATING".equals(stand.getPedestalType()) ? 33 : 40;
          float outside=dist(0,0,max(0,abs(x-stand.getX())-base),max(0,abs(z-stand.getZ())-base));
          ambient*=1-0.77f*exp(-outside/7.5f);
        }
      }
    }
    float a=face<2?z:x, b=face<4?y:z;
    float grain=0.89f+0.09f*noise(a*0.08f+120,b*0.08f+140)+0.045f*noise(a*0.022f,b*0.022f);
    if (!steamRoom && face<4) {
      // Honed wall panels with a shallow joint and a fine mineral texture.
      float joint=abs((a+1120)%224-112);
      grain *= (0.94f+0.075f*noise(a*0.22f+90,b*0.19f+60))*(0.84f+0.16f*constrain(joint/2.4f,0,1));
      float edge=min(face<2 ? 604-abs(z) : 500-abs(x),corner);
      ambient*=1-0.28f*exp(-max(edge,0)/28);
    }
    if (face==4) {
      float course=floor((z+604)/120);
      float jointX=(x+600+course*90)%180, jointZ=(z+604)%120;
      float seam=min(min(jointX,180-jointX),min(jointZ,120-jointZ));
      grain*=0.83f+0.17f*constrain(seam/2.8f,0,1);
    }
    return color(255*ambient,255*constrain(direct/2.6f,0,1),255*min(1,grain));
  }
}
