// Walking distances are in cm. Each stop can fix the gaze on a work or a sight line.
// Automatic movement shares the same collision tests and stair slope as the visitor.
class MuseumTour {
  final MuseumPlan plan;
  final ArrayList<float[]> route=new ArrayList<float[]>();
  boolean running;
  int index, lastTick;
  float pause, speed;

  MuseumTour(MuseumPlan plan) {
    this.plan=plan;
    look(-65,755,-90,-0.16f,1.8f);
    go(-65,474);
    look(-1000,474,-121,0,1.2f);
    look(-1240,633,90,0,3.5f);
    go(-1060,473);go(-1080,315);
    look(-1130,214,-51,0.12f,2.6f);
    look(-1340,202,-139,0.14f,3.5f);
    go(-1295,-191);
    look(-1510,-396,-100,0,3.6f);
    look(-953,-394,-90,0,2.8f);
    go(-108,-407);
    look(-88,-1095,-90,-0.06f,3.6f);
    go(934,-1060);
    look(934,-1882,123,-0.17f,3.2f);
    go(934,-945); go(1972,-945); go(1972,-414);
    look(1530,-414,125,0.04f,1.6f);
    go(1484,-240);go(1265,-225);
    look(1157,-28,139,0.16f,3.1f);
    go(1240,159);
    look(1462,125,-84,0.18f,3.8f);
    look(1455,395,69,0,3.1f);
    go(1175,461);
    look(190,467,-90,-0.32f,1.1f);
    go(190,-625);
    look(32,-684,-100,0.35f,2.0f);
    go(1204,-673);
    look(1218,-981,-153,0.32f,2.6f);
    go(1204,-683); go(-1009,-682); go(-1009,-234);
    look(-1265,-160,-103,0,3.6f);
    go(-1001,174);go(-1001,564);
    look(-1300,575,-92,0,3.0f);
    go(-1001,762);
    look(-60,758,-92,0.2f,2.7f);
    go(628,693);go(628,-618);
    look(190,-628,90,0.32f,1.45f);
    go(190,506);
    look(-65,749,-90,-0.16f,1.4f);
  }

  void go(float x,float z) { look(x,z,0,0,0); }
  void look(float x,float z,float degreesYaw,float pitch,float seconds) {
    route.add(new float[]{x,z,radians(degreesYaw),pitch,seconds});
  }

  void start() {
    engine.releaseMovementKeys();
    engine.teleportVisitor(-65,755,-HALF_PI,"");
    engine.pitch=-0.16f;
    lastTick=millis();
    speed=pause=0;
    index=0;
    running=true;
  }

  void cancel() {
    if(running) {
      running=false;
      engine.releaseMovementKeys();
    }
  }

  void update() {
    if(!running) return;
    int now=millis();
    float dt=constrain((now-lastTick)*0.001f,0,0.1f);
    lastTick=now;
    float[] stop=route.get(index);
    float dx=stop[0]-engine.camX,dz=stop[1]-engine.camZ;
    float remaining=sqrt(dx*dx+dz*dz);
    float gaze=atan2(dz,dx), tilt=0;
    boolean arriving=remaining<0.01f;
    if(plan.onStairs(engine.camX,engine.camZ)) tilt=dz<0?-0.31f:0.36f;
    if(stop[4]>0 && remaining<235) {
      float s=constrain(1-remaining/235,0,1);
      gaze+=angleTo(gaze,stop[2])*s;
      tilt=lerp(tilt,stop[3],s);
    }
    float turn=angleTo(engine.yaw,gaze);
    float blend=1-exp(-4.15f*dt);
    if(!arriving || stop[4]>0) {
      engine.yaw+=constrain(turn*blend,-dt*1.95f,dt*1.95f);
      engine.pitch=lerp(engine.pitch,tilt,blend);
    }
    if(arriving) {
      pause+=dt;
      if(pause>=stop[4]){
        pause=0;
        if(++index==route.size()){
          cancel();
          engine.showToast("导览结束    /    回到中央大厅",140);
        }
      }
      return;
    }
    // Slow down before corners. Face the new path before accelerating again.
    float target=min(227,sqrt(2*414*remaining));
    if(remaining>235 || stop[4]==0) target*=constrain(1.62f-abs(turn),0.22f,1);
    speed+=constrain(target-speed,-dt*520,dt*390);
    float step=min(remaining,speed*dt);
    int count=max(1,ceil(step/3));
    float ax=engine.camX,az=engine.camZ;
    for(int j=1;j<=count;j++) {
      float d=step*j/count/remaining;
      float nx=ax+d*dx,nz=az+d*dz;
      if(!plan.canStep(nx,nz,engine.elevation)) {
        cancel();
        engine.showToast("导览暂停    /    已切回自由行走",150);
        return;
      }
      engine.elevation=plan.heightAt(nx,nz,engine.elevation);
      engine.camX=nx;engine.camZ=nz;
      engine.camY=-15-engine.elevation;
    }
  }

  float angleTo(float a,float b) {return atan2(sin(b-a),cos(b-a));}
}
