import processing.core.*;
import java.io.File;
import java.util.ArrayDeque;
import java.util.HashSet;

// Drives the compiled Processing sketch. It needs a real P3D context.
public class MuseumChecks extends APCSA_GalleryStarter {
  private int clockMs=12000;
  private File output;
  public int millis() { return clockMs; }

  void check(boolean ok,String message) {
    if(!ok) throw new AssertionError(message);
  }

  void press(char c) {
    key=c;
    keyCode=Character.toUpperCase(c);
    keyPressed();
    keyReleased();
  }

  void position(float x,float z,float yaw,float h) {
    engine.releaseMovementKeys();
    engine.teleportVisitor(x,z,yaw,"");
    engine.elevation=h;
    engine.camY=-15-h;
    check(museum.plan.canStep(x,z,h),"Blocked start "+x+", "+z);
  }

  void tick() {
    clockMs+=17;
    currentRoomId=engine.updateCamera(currentRoomId,room1,room2);
    museum.tour.update();
  }

  void walk(int frames) {
    engine.handleKeyPressed('w',87);
    for(int i=0;i<frames;i++){
      float prev=engine.elevation;
      tick();
      check(abs(engine.elevation-prev)<3.2f,"Height discontinuity");
      check(museum.plan.canStep(engine.camX,engine.camZ,engine.elevation),"Invalid foot position");
    }
    engine.handleKeyReleased('w',87);
  }

  void movement() {
    position(190,620,-HALF_PI,0);
    walk(256);
    check(engine.elevation==410 && engine.camZ< -570,"Upstairs");
    engine.yaw=HALF_PI;
    walk(264);
    check(engine.elevation==0 && engine.camZ>480,"Downstairs");
    position(0,-668,HALF_PI,410);walk(70);check(engine.camZ< -519,"Guard");
    position(0,-582,-HALF_PI,0);walk(180);
    check(engine.camZ< -1150 && engine.camZ>=-1190,"Pool");
    position(1560,-410,0,0);walk(80);check(engine.camX>1800,"East door");
    for(int side:new int[]{-1,1}){
      position(0,460,side<0?PI:0,0);walk(209);
      check(side*engine.camX>900,"Gallery door");
    }
    position(0,700,-HALF_PI,0);
    walk(20);
    float start=engine.camZ;
    press('c');
    for(int i=0;i<5;i++)tick();
    check(engine.camY>0 && start-engine.camZ>26,"Slide impulse");
    press(' ');
    for(int i=0;i<6;i++)tick();
    check(engine.camY<0 && start-engine.camZ>54,"Slide jump");
    position(0,700,-HALF_PI,0);
    press('c');
    walk(23);
    check(engine.camY>30 && engine.camZ<665 && engine.camZ>630,"Crouch walk");
    press('c');
    for(int i=0;i<19;i++)tick();
    check(abs(engine.camY+15)<1,"Stand");
    engine.handleKeyPressed('q',81);
    for(int i=0;i<10;i++)tick();
    engine.handleKeyReleased('q',81);
    engine.handleKeyPressed('e',69);
    tick();
    engine.handleKeyReleased('e',69);
    check(engine.yaw==-HALF_PI,"QE disabled");
    look.captured=true;
    mouseX=600;mouseY=300;mouseMoved();
    mouseX+=50;mouseY+=12;mouseMoved();tick();
    check(engine.yaw> -1.45f && engine.pitch>0,"FPS motion");
    press(TAB);check(!look.captured,"Cursor release");press(TAB);
    press(' ');
    for(int i=0;i<22;i++)tick();
    check(engine.camY< -80,"Jump apex");
    for(int sign:new int[]{-1,1}){
      position(190,0,sign>0?0:PI,museum.plan.heightAt(190,0,0));
      press(' ');
      engine.handleKeyPressed('w',87);
      for(int i=0;i<80;i++){
        float prev=engine.camY;tick();
        check(abs(prev-engine.camY)<15,"Stair fall snap");
      }
      check(engine.elevation==0 && abs(engine.camY+15)<1 &&
            (engine.camX-190)*sign>145 && museum.plan.canStep(engine.camX,engine.camZ,0),"Stair jump at "+engine.camX+" "+engine.camY+" "+engine.elevation);
    }
    for(int sign:new int[]{-1,1}){
      position(190,-324,-HALF_PI,museum.plan.heightAt(190,-324,0));
      char side=sign<0?'a':'d';
      engine.handleKeyPressed(side,Character.toUpperCase(side));
      press(' ');
      for(int frame=0;frame<105;frame++) tick();
      check(engine.elevation==0 && (engine.camX-190)*sign>145 &&
            museum.plan.canStep(engine.camX,engine.camZ,0),"Side jump off upper treads");
      engine.handleKeyReleased(side,Character.toUpperCase(side));
    }
    println("PASS crouch/stand, free mouse, no QE, jump height and stair jumps on both sides");
    println("PASS walking, both stairs directions, rails, pool, doors and slide jump");
  }

  void tourAndControls() {
    for(int i=0;i<=4;i++){
      press((char)('0'+i));
      check(museum.plan.canStep(engine.camX,engine.camZ,engine.elevation),"Shortcut "+i);
    }
    MuseumTour tour=museum.tour;
    press('g');
    int mask=0,started=clockMs;
    boolean terrace=false;
    for(int i=0;i<18000 && tour.running;i++){
      float x=engine.camX,z=engine.camZ,h=engine.elevation;
      tick();
      mask|=1<<museum.zone();
      if(engine.elevation>400 && engine.camZ< -922)terrace=true;
      check(museum.plan.canStep(engine.camX,engine.camZ,engine.elevation),"Tour collision");
      check(abs(h-engine.elevation)<2.3f && dist(x,z,engine.camX,engine.camZ)<4,"Tour jump");
    }
    check(tour.index==tour.route.size() && !tour.running,"Tour stopped at "+tour.index);
    check(terrace && mask==255,"Incomplete tour");
    println("PASS "+tour.index+" tour stops including terrace in "+(clockMs-started)/1000f+" s");
    press('g');press('w');check(!tour.running,"Manual interruption");
    press('t');check(museum.lighting.daylight,"Day");
    press('t');check(museum.lighting.nighttime,"Night");
    press('t');check(!museum.lighting.nighttime && !museum.lighting.daylight,"Dusk");
    press('t');check(museum.lighting.sky.mode==0,"Shanghai clock");
    press('2');
    GalleryLight light=room2.getRoomLight();
    String old=light.getPresetStyle();
    int initial=light.getSpotRed();
    press('i');
    check(!old.equals(light.getPresetStyle()) && light.getSpotRed()==initial,"Preset fade start");
    clockMs+=900;light.updateFade();
    check(light.getSpotRed()!=initial,"Preset fade end");
    press('m');check(!museum.hud.showMap,"Hide map");press('m');
    press('v');check(!modern,"Classroom");super.draw();
    engine.teleportVisitor(0,-520,-HALF_PI,"");
    engine.handleKeyPressed('w',87);
    for(int i=0;i<36;i++)tick();
    check(currentRoomId==2,"Legacy room crossing");
    engine.handleKeyReleased('w',87);
    engine.teleportVisitor(0,520,HALF_PI,"");
    engine.handleKeyPressed('w',87);
    for(int i=0;i<36;i++)tick();
    check(currentRoomId==1,"Legacy crossing back");
    engine.handleKeyReleased('w',87);
    press('v');check(modern,"Museum");
    println("PASS keyboard, lighting fades, three skies and classroom crossing");
  }

  void environment() {
    ShanghaiSky sky=museum.lighting.sky;
    java.time.LocalDateTime summer=java.time.LocalDateTime.of(2026,6,21,12,0);
    sky.computeSun(summer,null);
    check(sky.sunrise>=280 && sky.sunrise<305 && sky.sunset>1120 && sky.sunset<1150,"Summer daylight");
    check(sky.day==1 && sky.night==0 && sky.sun.y< -0.95f,"Midday sun");
    sky.computeSun(summer.withMonth(12).withHour(0),null);
    check(sky.sunrise>390 && sky.sunset<1030 && sky.night==1,"Winter midnight");
    int rise=sky.sunrise, set=sky.sunset;
    sky.computeSun(summer.withMonth(12).withHour(rise/60).withMinute(rise%60),null);
    check(sky.sun.x>0 && sky.night<0.05f && sky.day<0.1f,"East sunrise");
    sky.computeSun(summer.withMonth(12).withHour(set/60).withMinute(set%60),null);
    check(sky.sun.x<0 && sky.night<0.05f && sky.day<0.1f,"West sunset");
    sky.checkedSecond=-1;sky.update();
    for(MuseumWork art:museum.collection.works) {
      ExhibitSpot spot=art.spot;
      check(spot!=null && spot.irradiance(art.x,art.y,art.z)>0.38f,"Spot aim "+art.title);
      check(spot.irradiance(spot.origin.x,spot.origin.y-2,spot.origin.z)==0,"Behind lamp");
    }
    check(museum.tracks.heads.size()==21,"Track count");
    println("PASS Shanghai seasonal daylight and alignment of 21 exhibit lights");
  }

  // Flood-fill on both decks from the lobby. A 10 cm step stays below the
  // vertical step limit on the stair, so this never assumes a floor change.
  void collection() {
    MuseumCollection c=museum.collection;
    check(c.works.size()==21 && c.card.isReady(),"Collection resources");
    ArrayDeque<int[]> pending=new ArrayDeque<>();
    HashSet<Long> seen=new HashSet<>();
    HashSet<MuseumWork> found=new HashSet<>();
    pending.add(new int[]{-60,750,0});
    int[][] delta={{10,0},{-10,0},{0,10},{0,-10}};
    while(!pending.isEmpty() && found.size()<c.works.size()) {
      int[] cell=pending.removeFirst();
      int x=cell[0],z=cell[1];
      float h=cell[2]/100f;
      long id=(x+3000L)*10000+z+3000+(h>205?100000000L:0);
      if(!seen.add(id))continue;
      for(MuseumWork w:c.works) {
        if(found.contains(w) || (h>205?2:1)!=w.level)continue;
        float d=dist(x,z,w.x,w.z);
        if(d<130 || d>(w.outdoor?480:w.statue==null?236:190))continue;
        position(x,z,atan2(w.z-z,w.x-x),h);
        engine.pitch=atan2(w.y-engine.camY,d);
        if(!w.focused()) continue;
        c.prepare();
        if(c.active!=w)continue;
        check(w.outdoor || w.image!=null,"Missing image "+w.title);
        if(w.statue!=null) check(w.statue.getObjModel()!=null,"Missing OBJ "+w.title);
        engine.yaw+=PI;
        check(!w.focused(),"Back-facing label "+w.title);
        found.add(w);
      }
      for(int[] d:delta){
        int nx=x+d[0],nz=z+d[1];
        if(museum.plan.canStep(nx,nz,h)){
          float nh=museum.plan.heightAt(nx,nz,h);
          pending.addLast(new int[]{nx,nz,round(100*nh)});
        }
      }
    }
    check(found.size()==c.works.size(),"Reachable labels "+found.size());
    println("PASS connected walking routes and focus tests for "+found.size()+" exhibits");
    c.shown=null;
    clockMs+=3000;c.card.advance(false,clockMs);
  }

  boolean hadDepth;
  void verifyBuffers(int w,int h) {
    MuseumScreen s=museum.materials.screen;
    check(width==w && height==h,"Resize did not settle");
    if(!hadDepth) return; // Keep the unsupported-GPU fallback testable.
    check(s.ready && s.colour.width==g.pixelWidth && s.colour.height==g.pixelHeight
          && s.depth.width==g.pixelWidth && s.depth.height==g.pixelHeight,
          "Stale colour/depth after resize to "+w+"x"+h);
    println("PASS matched colour and depth at "+g.pixelWidth+"x"+g.pixelHeight);
  }

  public void draw() {
    try {
      MuseumCollection c=museum.collection;
      if(frameCount==1) {
        movement();tourAndControls();collection();environment();
        position(1480,121,-HALF_PI,0);engine.pitch=.17f;
      }
      clockMs+=80;
      if(frameCount==19) {check(c.active==c.works.get(10),"Focus");engine.yaw=HALF_PI;}
      if(frameCount==23) check(c.active==null && !c.card.isClosed(),"Linger / reverse");
      if(frameCount==42) {
        check(c.card.isClosed(),"Panel did not close");
        press('0');press('f');museum.zoom(-6);
        check(museum.photo && museum.targetFov==50,"Photo zoom");
        press(ENTER);
      }
      super.draw();
      if(frameCount==18) println("SCREEN depth resolve: "+museum.materials.screen.ready);
      if(frameCount==18) get().save(new File(output,"Exhibit.png").getAbsolutePath());
      if(frameCount==43){
        File[] pics=new File(output,"photos").listFiles((dir,name)->name.endsWith(".png"));
        check(pics!=null && pics.length==1 && pics[0].length()>10000,"Photo file");
        press('f');check(!museum.photo,"Exit photo");
        println("PASS animated panel, reverse, zoom and PNG save");
        hadDepth=museum.materials.screen.ready;
        surface.setSize(1400,861);
      }
      if(frameCount==53) {
        verifyBuffers(1400,861);
        surface.setSize(1024,700);
      }
      if(frameCount==63) {
        verifyBuffers(1024,700);
        exit();
      }
    } catch(Throwable problem) {
      problem.printStackTrace();Runtime.getRuntime().halt(2);
    }
  }

  public static void main(String[] args) {
    MuseumChecks test=new MuseumChecks();
    test.output=new File(args[0]);
    PApplet.runSketch(new String[]{"--sketch-path="+args[0],"MuseumChecks"},test);
  }
}
