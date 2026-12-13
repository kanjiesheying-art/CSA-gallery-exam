// Rasterize text once. In the scene every sign is a small, depth-tested surface.
class MuseumSigns {
  final PFont regular=createFont("Microsoft YaHei UI",32,true);
  final PFont display=createFont("Segoe UI Semibold",50,true);
  final PImage logo=wordmark();
  final PImage west=directory("01","自然机械","Biomorphic Mechanisms");
  final PImage east=directory("02","蒸汽朋克","Steampunk");
  final PImage special=directory("03","微观构造","Studies in Structure");
  final PImage terrace=directory("04","观景廊","Garden Lookout");
  final PImage north=plate("水庭    Courtyard    ↑","01    ←     Gallery      /      Gallery     →    02");
  final PImage south=plate("主入口    Entrance","弦馆    /    CHORD   MUSEUM");
  final PImage entry=plate("一层    01    自然机械        02    蒸汽朋克","二层    03    微观构造        04    观景廊");

  void fit(PGraphics pg,String value,float x,float y,float size,float limit) {
    pg.textFont(regular,size);
    if(pg.textWidth(value)>limit) pg.textSize(size*limit/pg.textWidth(value));
    pg.text(value,x,y);
  }

  PImage plate(String title,String credit) {
    PGraphics pg=createGraphics(588,132,JAVA2D);
    pg.beginDraw();
    pg.background(#282623);
    pg.noStroke();
    pg.fill(#D3AA70); pg.rect(0,0,6,132);
    pg.fill(#FFFAF1);
    fit(pg,title,27,54,34,542);
    pg.fill(#E0D3C0);
    fit(pg,credit,27,102,26,542);
    pg.endDraw();
    return pg.get();
  }

  PImage wordmark() {
    PGraphics pg=createGraphics(920,160,JAVA2D);
    pg.beginDraw();
    pg.clear();
    pg.noFill();pg.stroke(#FFF0D2);pg.strokeWeight(5);
    pg.pushMatrix();pg.translate(85,80);
    for (int j=0;j<3;j++) {
      pg.rotate(-0.45f);
      pg.ellipse(0,0,64,138);
    }
    pg.popMatrix();
    pg.fill(#FFF4DC);
    fit(pg,"弦馆",195,111,87,201);
    pg.textFont(display,69);
    pg.text("Chord Museum",409,108);
    pg.endDraw();
    return pg.get();
  }

  PImage directory(String number,String title,String english) {
    PGraphics pg=createGraphics(728,420,JAVA2D);
    pg.beginDraw();
    pg.clear();
    pg.fill(number.equals("03")?#5E4431:#FFE4B9);
    pg.textFont(display,178);
    pg.text(number,36,174);
    pg.noStroke();pg.rect(46,217,614,4);
    pg.fill(number.equals("03")?#493F35:#FFF4E3);fit(pg,title,43,314,68,650);
    pg.textFont(display,39);
    pg.text(english,45,380);
    pg.endDraw();
    return pg.get();
  }

  void print(PImage img,float x,float y,float z,float w,float h,int brightness) {
    if(img==null) return;
    float l=x-w/2,r=x+w/2,t=y-h/2,b=y+h/2;
    tint(brightness);
    textureMode(NORMAL);
    beginShape(QUADS);
    texture(img);
    vertex(l,t,z,0,0);vertex(r,t,z,1,0);
    vertex(r,b,z,1,1);vertex(l,b,z,0,1);
    endShape();
    noTint();
  }

  void place(PImage img,float x,float y,float z,float a,float w) {
    if ((engine.camX-x)*sin(a)+(engine.camZ-z)*cos(a)<0) return;
    pushMatrix();
    translate(x,y,z);rotateY(a);
    print(img,0,0,0,w,w*img.height/img.width,255);
    popMatrix();
  }

  void draw() {
    hint(DISABLE_DEPTH_MASK);
    place(logo,-294,74,312,0,224);
    place(logo,0,-189,-859,PI,247);
    place(logo,0,-185,859,0,247);
    place(north,0,-185,-842,0,192);
    place(south,0,-185,842,PI,198);
    place(west,-718,-35,0,HALF_PI,192);
    place(east,718,-35,0,-HALF_PI,192);
    place(special,-720,-451,-35,HALF_PI,222);
    place(terrace,794,-446,228,-HALF_PI,218);
    place(east,1779,-24,-689,HALF_PI,164);
    place(special,-1296,-445,303,PI-atan2(50,320),231);
    place(entry,-735+25,-33,711,HALF_PI,161);
    hint(ENABLE_DEPTH_MASK);
  }
}
