// Two north-up map layers are cached at double density. The visitor and focus
// marker are the only moving pieces. Map lines come from the actual barriers.
class MuseumHUD {
  final Museum site;
  final PFont body=createFont("Microsoft YaHei UI",18,true);
  final PFont heading=createFont("Microsoft YaHei UI Bold",23,true);
  final PFont numerals=createFont("Segoe UI Semibold",30,true);
  final int ink=#FCF7EE,muted=#C8CAC6,gold=#F3CC91,jade=#A2D7C9;
  final int mapW=206,mapH=158;
  final PImage[] layers=new PImage[2];
  final String[] cn={"中央大厅","自然机械","蒸汽朋克","微观构造","中庭回廊","观景廊","主楼梯","水庭","入口前廊","观景露台"};
  final String[] en={"Atrium","Gallery 01","Gallery 02","Gallery 03","Mezzanine","Garden Lookout","Staircase","Water Court","Entrance","Terrace"};
  boolean showMap=true;

  MuseumHUD(Museum site) {
    this.site=site;
    layers[0]=makeMap(1);
    layers[1]=makeMap(2);
  }

  float unit(int floorIndex) {return floorIndex==1?0.043f:0.051f;}
  float mx(int level,float x) {return (level==1?88:103)+x*unit(level);}
  float mz(int level,float z) {return (level==1?98:85)+z*unit(level);}

  void patch(PGraphics pg,int level,float x,float z,float w,float h,int col) {
    pg.fill(col);
    pg.rect(mx(level,x),mz(level,z),w*unit(level),h*unit(level));
  }

  PImage makeMap(int level) {
    PGraphics pg=createGraphics(mapW*2,mapH*2,JAVA2D);
    pg.beginDraw();pg.clear();pg.scale(2);pg.noStroke();
    patch(pg,level,-1750,-850,3500,1700,#615E56);
    patch(pg,level,-1750,-850,1015,1700,#755C4C);
    patch(pg,level,735,-850,1015,1700,level==1?#464B53:#465956);
    if(level==1){
      patch(pg,1,-1750,-2060,4180,1210,#394A45);
      patch(pg,1,1750,-850,680,870,#394A45);
      patch(pg,1,-720,850,1440,330,#464744);
      patch(pg,1,-790,-1810,1580,600,#243B47);
    } else {
      patch(pg,2,890,-1140,590,290,#465956);
      pg.fill(#1C2021);
      pg.rect(mx(2,-530),mz(2,-500),1060*unit(2),1000*unit(2),210*unit(2));
    }
    for(Boundary e:site.plan.barriers) {
      if(e.level!=level) continue;
      pg.stroke(e.radius>24?#ABA18C:#D0C9B9);
      pg.strokeWeight(max(0.84f,e.radius*1.5f*unit(level)));
      pg.line(mx(level,e.x),mz(level,e.z),mx(level,e.endX),mz(level,e.endZ));
    }
    pg.stroke(#E0D1B8);pg.strokeWeight(0.72f);
    for(int j=0;j<13;j++)pg.line(mx(level,75),mz(level,-499+j*70),mx(level,304),mz(level,-499+j*70));
    pg.noStroke();
    for(MuseumWork w:site.collection.works) {
      if(w.level!=level) continue;
      float x=mx(level,w.x),z=mz(level,w.z);
      pg.pushMatrix();pg.translate(x,z);pg.rotate(-w.angle);
      if(w.framed()) {
        pg.fill(gold);float len=max(w.w*unit(level),5);
        pg.rect(-len/2,-1.2f,len,2.4f);
      } else {
        pg.fill(jade);pg.rotate(QUARTER_PI);
        pg.rect(-2.2f,-2.2f,4.4f,4.4f);
      }
      pg.popMatrix();
    }
    pg.endDraw();return pg.get();
  }

  void panel(float x,float y,float w,float h) {
    stroke(248,233,202,46);strokeWeight(1);
    fill(21,24,25,222);rect(x,y,w,h,11);
    noStroke();
  }

  void lineText(String value,float x,float y,float size,int col) {
    textFont(body,size);fill(col);text(value,x,y);
  }

  void display() {
    hint(DISABLE_DEPTH_TEST);camera();ortho();noLights();
    pushStyle();
    noStroke();noTint();
    imageMode(CORNER);rectMode(CORNER);textAlign(LEFT,BASELINE);
    int level=engine.elevation>205?2:1;
    int area=site.zone();
    if(area==7 && engine.camZ>850) area=8;
    if(area==5 && engine.camZ< -850) area=9;
    ShanghaiSky sky=site.lighting.sky;
    panel(24,24,213,101);
    fill(255,244,218,36);rect(42,90,176,1);
    lineText(sky.mode==0?sky.status:sky.names[sky.mode]+"    ·    T",42,112,13,muted);
    fill(gold);textFont(numerals,28);
    text(level+"F",42,68);
    fill(255,244,218,67);rect(88,41,1,36);
    textFont(heading,19);fill(ink);
    text(cn[area],106,55);
    textFont(numerals,13);fill(muted);text(en[area],106,77);
    if(showMap) drawMap(level);
    MuseumCollection c=site.collection;
    if(c.shown!=null) c.shown.label(c.card,engine.showCuratorCard);
    if(engine.toastTimer>0) notice();
    if(site.tour.running) {
      int n=site.tour.index,total=site.tour.route.size();
      panel(width/2-120,24,240,56);
      lineText("自动导览",width/2-101,53,15,ink);
      lineText("G  结束",width/2+48,53,14,gold);
      fill(230,225,204,54);rect(width/2-101,64,202,2);
      fill(gold);rect(width/2-101,64,202*(n+1f)/total,2);
    }
    if(engine.showControlsHelp) help();
    else if(c.shown==null && !site.tour.running) {
      String hint=look.paused ? "Tab   或点击画面继续环视" : "WASD   移动      鼠标   环视      Tab   光标      G   导览      F   摄影      H   帮助";
      textFont(body,14);float w=textWidth(hint)+40;
      panel((width-w)/2,height-62,w,38);
      fill(ink);text(hint,(width-w)/2+20,height-37);
    }
    popStyle();hint(ENABLE_DEPTH_TEST);
  }

  void drawMap(int level) {
    pushMatrix();translate(width-mapW-24,24);
    panel(0,0,mapW,mapH+30);
    textFont(numerals,12);fill(muted);text("CHORD   /   0"+level,14,22);
    text("N",mapW-24,22);
    fill(gold);triangle(mapW-35,22,mapW-31,12,mapW-27,22);
    translate(0,27);
    image(layers[level-1],0,0,mapW,mapH);
    MuseumWork w=site.collection.active;
    if(w!=null) {
      stroke(ink);strokeWeight(1.2f);noFill();
      ellipse(mx(level,w.x),mz(level,w.z),12,12);noStroke();
    }
    translate(mx(level,engine.camX),mz(level,engine.camZ));
    rotate(engine.yaw);
    fill(255,233,177,52);arc(0,0,43,43,-0.72f,0.72f,PIE);
    fill(#FFFAF0);stroke(#191B1D);strokeWeight(1.1f);
    triangle(7,0,-4.5f,-4,-4.5f,4);
    noStroke();popMatrix();
  }

  void notice() {
    String s=engine.toastMessage;
    GalleryLight rig=engine.toastLight;
    int accent=gold;
    if(rig!=null){
      s=engine.lightAction+"     "+rig.getLightName()+"     "+round(rig.getIntensity()*100)+"%";
      accent=lerpColor(ink,color(rig.getSpotRed(),rig.getSpotGreen(),rig.getSpotBlue()),0.46f);
    }
    if(s==null || s.length()==0) return;
    textFont(body,16);
    if(textWidth(s)>width-570) textSize(16*(width-570)/textWidth(s));
    float w=textWidth(s)+62,x=(width-w)/2,y=site.tour.running?94:32;
    panel(x,y,w,45);
    fill(accent);ellipse(x+23,y+23,8,8);
    fill(ink);text(s,x+40,y+29);
  }

  void help() {
    String[] keys={"WASD  /  方向键","鼠标  /  Tab","空格  /  C","P  /  M","I  /  L     −  +","T","G","F","0  /  1  /  2","3  /  4","V"};
    String[] action={"行走、转向","环视、释放或锁定光标","跳跃、静止蹲起或移动滑铲","开合展签、显示或隐藏地图","切换灯光、调整亮度","日光、夜景、暮色、上海实况","从大厅开始导览，移动可接管","摄影模式，滚轮变焦，回车保存","大厅、自然机械、蒸汽朋克","二层专题厅、水庭","切换原版双展厅"};
    pushMatrix();translate(width/2-235,height/2-244);
    panel(0,0,470,488);
    textFont(heading,23);fill(ink);text("参观指南",29,48);
    lineText("H    关闭",381,47,14,gold);
    fill(255,255,255,55);rect(29,69,412,1);
    for(int j=0;j<keys.length;j++) {
      lineText(keys[j],30,104+j*33,15,gold);
      lineText(action[j],190,104+j*33,15,ink);
    }
    lineText("上海    "+site.lighting.sky.times,30,466,13,muted);
    popMatrix();
  }
}
