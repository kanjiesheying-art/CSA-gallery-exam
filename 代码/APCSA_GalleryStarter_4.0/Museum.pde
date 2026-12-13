// Compose the visitor, lighting, collection and architectural passes here.
class Museum {
  final MuseumPlan plan = new MuseumPlan();
  final MuseumView view = new MuseumView();
  final MuseumArchitecture building = new MuseumArchitecture(plan);
  final MuseumLighting lighting = new MuseumLighting();
  final MuseumDetails details = new MuseumDetails(plan,lighting);
  final MuseumCollection collection = new MuseumCollection(lighting);
  final ExhibitLights tracks=new ExhibitLights(collection.works);
  final MuseumTour tour = new MuseumTour(plan);
  final MuseumMaterials materials;
  final MuseumHUD hud;
  final String windowName="Chord Museum 2.1   /   AP CSA + AP 2D Art";
  float fieldOfView=68,targetFov=68;
  int previous;
  boolean photo,capture;

  Museum() {
    lighting.bake(plan);
    materials = new MuseumMaterials(lighting,tracks);
    hud=new MuseumHUD(this);
  }

  void enter() {
    visit(0);
    engine.showControlsHelp=false;
    previous=millis();
  }

  void leave() {
    photo=capture=false;
    fieldOfView=targetFov=68;
    tour.cancel();
    engine.showControlsHelp=true;
    surface.setTitle(windowName);
  }

  int zone() {return plan.zone(engine.camX,engine.camZ,engine.elevation);}

  void visit(int location) {
    tour.cancel();
    engine.releaseMovementKeys();
    if(location==0){
      engine.teleportVisitor(-65,755,-HALF_PI,"");
      engine.pitch=-0.16f;
    }
    if(location==1) engine.teleportVisitor(-1070,511,-1.94f,"");
    if(location==2) engine.teleportVisitor(1180,492,-1.48f,"");
    if(location==3) {
      engine.teleportVisitor(-1000,352,-2.01f,"");
      engine.elevation=MuseumPlan.RISE;
      engine.camY=-15-engine.elevation;
    }
    if(location==4) {
      engine.teleportVisitor(639,-1905,1.98f,"");
      engine.pitch=-0.18f;
    }
  }

  void zoom(float step) {targetFov=constrain(targetFov+step*3,26,86);}

  void handle(char k,int code) {
    char c=Character.toLowerCase(k);
    if("wasdc ".indexOf(c)>=0 || (k==CODED && (code==LEFT || code==RIGHT || code==UP || code==DOWN))) tour.cancel();
    if(c>='0' && c<='4') visit(c-'0');
    if(c=='g') {
      if(tour.running) tour.cancel();
      else tour.start();
    }
    if(c=='m') hud.showMap=!hud.showMap;
    if(c=='t') {
      lighting.nextSky();
      engine.showToast(lighting.sky.names[lighting.sky.mode],100);
    }
    if(c=='f') {
      photo=!photo;
      targetFov=68;
      engine.showControlsHelp=false;
      engine.toastTimer=0;
      surface.setTitle(photo ? "Photo Mode    /    滚轮变焦    Enter 保存    F 返回" : windowName);
    }
    if(photo && (c==ENTER || c==RETURN)) capture=true;
    if(c=='i' || c=='l' || "[-]=+".indexOf(c)>=0) {
      int area=zone();
      boolean east=area==2 || area==5,west=area==1 || area==3;
      boolean preset=c=='i'||c=='l';
      if(preset && lightKeyHeld) return;
      if(preset) lightKeyHeld=true;
      for(int wing=1;wing<=2;wing++) {
        if((east && wing==1) || (west && wing==2)) continue;
        GalleryLight rig=wing==1?room1.getRoomLight():room2.getRoomLight();
        if(preset) rig.cyclePreset();
        else rig.adjustIntensity(c=='['||c=='-'?-0.05f:0.05f);
      }
      GalleryLight chosen=east?room2.getRoomLight():room1.getRoomLight();
      engine.showLightToast(chosen,east?"东翼":west?"西翼":"全馆",125);
    }
  }

  void display() {
    int now=millis();
    float dt=constrain((now-previous)*0.001f,0,0.1f);
    previous=now;
    fieldOfView=lerp(fieldOfView,targetFov,1-exp(-14*dt));
    engine.updateCamera(currentRoomId,room1,room2);
    tour.update();
    int area=zone();
    if(area==1 || area==2) currentRoomId=area;
    view.update(fieldOfView);
    collection.prepare();
    engine.begin3DScene();
    materials.draw(building,details);
    collection.display();
    lighting.precipitation();
    materials.glass(building,details);
    if(capture) {
      capture=false;
      String name="Chord-"+System.currentTimeMillis()+".png";
      try {
        boolean ok=get().save(sketchPath("photos/"+name));
        surface.setTitle(ok?"已保存    /    photos/"+name+"     ·     F 返回":"保存失败    /    F 返回");
      } catch(RuntimeException failed) {
        surface.setTitle("无法写入 photos 文件夹    /    F 返回");
        println(failed.getMessage());
      }
    }
    if(!photo) hud.display();
  }
}

// A conservative horizontal frustum shared by meshes, cases and framed work.
// Expand it as the camera tilts so high and low objects never pop at the edge.
class MuseumView {
  float lookX,lookZ,coneSide,coneFront;

  void update(float angle) {
    float fov=radians(angle)/2;
    float halfAngle=atan2(tan(fov)*width/height,cos(engine.pitch)-abs(sin(engine.pitch))*tan(fov));
    coneSide=cos(halfAngle);coneFront=sin(halfAngle);
    lookX=cos(engine.yaw);lookZ=sin(engine.yaw);
  }

  boolean includes(float x,float z,float radius) {
    if(coneSide<=0) return true;
    float dx=x-engine.camX,dz=z-engine.camZ;
    return abs(dx*lookZ-dz*lookX)*coneSide-(dx*lookX+dz*lookZ)*coneFront<=radius;
  }
}
