// Work and fixture share one optical axis, from the bronze baffle to the
// label's subject. World coordinates are centimetres; +Y points down.
class ExhibitSpot {
  final MuseumWork work;
  final PVector origin,axis;
  final float distance2,angle,outer,inner;
  final float penumbra=0.60f;
  final float range;

  ExhibitSpot(MuseumWork target) {
    work=target;
    float x=target.x,y=target.y,z=target.z;
    float railY=target.level==1?-185:-645;
    if(target.outdoor) {
      origin=new PVector(x+112,96,z+86);
      y=-46;
      angle=radians(39);
    } else if(target.framed()) {
      float reach=target.level==1?185:214;
      origin=new PVector(x+sin(target.angle)*reach,railY,z+cos(target.angle)*reach);
      y-=min(target.h*0.15f,30);
      angle=constrain(atan2(max(target.w,target.h)*0.79f+18,dist(x,y,z,origin.x,origin.y,origin.z)),
                      radians(31),radians(44));
    } else {
      float offset=target.statue.getX()>0?-68:68;
      origin=new PVector(x+offset,railY,z+(x>0?210:180));
      angle=radians(26);
    }
    axis=new PVector(x-origin.x,y-origin.y,z-origin.z);
    distance2=axis.magSq();
    axis.normalize();
    outer=cos(angle);
    inner=cos(angle*(1-penumbra));
    range=sqrt(distance2)+(target.framed()?192:238);
  }

  float smooth(float t) {
    t=constrain(t,0,1);
    return t*t*(3-2*t);
  }

  float irradiance(float x,float y,float z) {
    float dx=x-origin.x,dy=y-origin.y,dz=z-origin.z;
    float d2=dx*dx+dy*dy+dz*dz;
    if(d2>=range*range || d2<25) return 0;
    float d=sqrt(d2), alignment=(dx*axis.x+dy*axis.y+dz*axis.z)/d;
    if(alignment<=outer) return 0;
    float cone=smooth((alignment-outer)/(inner-outer));
    if(work.framed()) {
      // Keep the back of the panel in shade.
      float front=(x-work.x)*sin(work.angle)+(z-work.z)*cos(work.angle);
      cone*=smooth((front+35)/21);
    }
    float decay=distance2/max(0.18f*distance2,d2);
    return cone*decay*smooth((range-d)/92)*smooth((d-12)/60);
  }
}

class ExhibitLights extends MuseumMesh {
  final PShader modelShader=loadShader("sculpture.frag","sculpture.vert");
  final ArrayList<ExhibitSpot> heads=new ArrayList<ExhibitSpot>();
  // 16 slices per level in an 8x4 array. Bilinear XY + linear Z in chord.frag.
  final int tileW=320,tileH=240,levels=16;
  final float cell=14;
  final PImage irradiance=createImage(8*tileW,4*tileH,RGB);

  ExhibitLights(ArrayList<MuseumWork> works) {
    irradiance.loadPixels();
    java.util.Arrays.fill(irradiance.pixels,0xff000000);
    for(MuseumWork work:works) {
      ExhibitSpot head=new ExhibitSpot(work);
      work.spot=head;
      heads.add(head);
      fixture(head);
      bake(head);
    }
    irradiance.updatePixels();
    finish();
  }

  void bake(ExhibitSpot head) {
    MuseumWork work=head.work;
    int x1=max(0,floor((head.origin.x-head.range+1900)/cell));
    int x2=min(tileW-1,ceil((head.origin.x+head.range+1900)/cell));
    int z1=max(0,floor((head.origin.z-head.range+2100)/cell));
    int z2=min(tileH-1,ceil((head.origin.z+head.range+2100)/cell));
    for(int layer=0;layer<levels;layer++) {
      int index=(work.level-1)*levels+layer;
      int base=(index%8)*tileW+(index/8)*tileH*irradiance.width;
      float y=(work.level==1?MuseumPlan.F1:MuseumPlan.F2)-layer*28;
      for(int j=z1;j<=z2;j++) {
        int row=base+j*irradiance.width;
        for(int i=x1;i<=x2;i++) {
          float power=head.irradiance(i*cell-1900,y,j*cell-2100);
          if(power<=0) continue;
          int light=min(255,(irradiance.pixels[row+i]&255)+round(96*power));
          irradiance.pixels[row+i]=0xff000000 | (light*0x010101);
        }
      }
    }
  }

  // Snap each adjustable stem to a track, with a short cross-track for
  // off-axis works. The recessed lens and lip follow the actual beam.
  void fixture(ExhibitSpot head) {
    PVector o=head.origin;
    if(head.work.outdoor) {
      block(o.x,116,o.z,13,21,13,steel,METAL);
    } else {
      boolean lower=head.work.level==1;
      float track=lower?-210:-677;
      float cx=o.x<0?-1250:1250;
      if(lower) {
        float line=cx+(o.x<cx?-274:274);
        if(abs(line-o.x)>1) rail(line,o.z,o.x,o.z,track,6,8,steel,METAL);
      } else {
        float line=round((o.z+670)/227)*227-670;
        if(abs(line-o.z)>1) rail(o.x,line,o.x,o.z,track,6,9,steel,METAL);
      }
      block(o.x,track+3,o.z,14,6,14,steel,METAL);
      block(o.x,o.y,o.z,4.2f,o.y-track,4.2f,steel,METAL);
    }
    PVector u=head.axis.cross(p(0,1,0)).normalize(), v=head.axis.cross(u);
    float[] along={-13,-12,7,8,9,9,7};
    float[] radius={7,8,9,9.4f,9,7.6f,7.2f};
    PVector[] prev=null;
    for(int k=0;k<along.length;k++) {
      PVector centre=PVector.add(o,PVector.mult(head.axis,along[k]));
      PVector[] rim=new PVector[16];
      for(int j=0;j<rim.length;j++) {
        float a=TWO_PI*j/rim.length;
        rim[j]=PVector.add(centre,PVector.mult(u,cos(a)*radius[k]));
        rim[j].add(PVector.mult(v,sin(a)*radius[k]));
      }
      if(prev!=null) connect(prev,rim,k==4?bronze:steel,k==4?BRONZE:METAL);
      if(k==0 || k==along.length-1) {
        for(int i=0;i<rim.length;i++)
          quad(centre,rim[i],rim[(i+1)%rim.length],centre,k==0?steel:#FFE4C2,k==0?METAL:LAMP);
      }
      prev=rim;
    }
  }

  // Keep the lamp fixed in the translated wing, even when an OBJ part moves.
  void models(GalleryLight light,Statue statue) {
    boolean east=light==room2.getRoomLight();
    float origin=east?MuseumPlan.WING:-MuseumPlan.WING;
    float power=light.getIntensity();
    noLights();
    float ambient=min(45,42*power);
    ambientLight(ambient,ambient,ambient);
    if(statue==null) {
      directionalLight(138*power,136*power,130*power,0.2f,0.55f,-0.85f);
      return;
    }
    for(ExhibitSpot spot:heads) {
      if(spot.work.statue!=statue) continue;
      PVector p=spot.origin,d=spot.axis;
      float red=lerp(255,light.getSpotRed(),0.46f);
      float green=lerp(219,light.getSpotGreen(),0.46f);
      float blue=lerp(181,light.getSpotBlue(),0.46f);
      // Keep the linen envelope below the highlight knee, but allow the
      // darker copper and cast iron a slightly stronger working exposure.
      float exposure=(east && statue.getX()>0)?0.51f:0.625f;
      lightFalloff(0,0,exposure/spot.distance2);
      spotLight(red*power,green*power,blue*power,
                p.x-origin,p.y,p.z,d.x,d.y,d.z,spot.angle,5);
      lightFalloff(1,0,0);
      directionalLight(109*power,121*power,140*power,-d.x,0.37f,-d.z);
      modelShader.set("cone",spot.outer,spot.inner);
      modelShader.set("metal",east?1.0f:0.25f);
      shader(modelShader);
      return;
    }
  }
}
