// The room banner, lighting feedback and north-up floor plan share one palette.
class GalleryHUD {
  private PFont body = createFont("Microsoft YaHei UI", 14, true);
  private PFont heading = createFont("Microsoft YaHei UI Bold", 18, true);
  private int accent, surface, border;
  private final int ink = #FAF5EB, secondary = #D0CBC1, sculptureInk = #A3C7C1;
  private final float inset = 18;
  private final float mapCardW = 186;

  private void theme(GalleryLight light) {
    float r = light == null ? 142 : light.getSpotRed();
    float g = light == null ? 120 : light.getSpotGreen();
    float b = light == null ? 96 : light.getSpotBlue();
    float high = max(1, max(r, max(g,b)));
    // Preserve contrast while following the light's actual interpolated colour.
    accent = color(242*r/high, 235*g/high, 219*b/high);
    surface = lerpColor(#161A1C, accent, 0.045f);
    border = lerpColor(surface, accent, 0.38f);
  }

  private void panel(float x,float y,float w,float h) {
    stroke(border); strokeWeight(1);
    fill(surface, 247); rect(x,y,w,h,7);
    noStroke();
  }

  private String wrap(String value, float limit) {
    if (textWidth(value) <= limit) return value;
    StringBuilder result = new StringBuilder();
    int start = 0;
    while (start < value.length()) {
      int end = start + 1, space = -1;
      while (end < value.length() && textWidth(value.substring(start,end+1)) <= limit) {
        if (value.charAt(end) == ' ') space = end;
        end++;
      }
      if (end < value.length() && space > start) end = space;
      if (result.length() > 0) result.append('\n');
      result.append(value.substring(start,end).trim());
      start = end;
      while (start < value.length() && value.charAt(start) == ' ') start++;
    }
    return result.toString();
  }

  public void display(int id, String roomTitle, String curators, GalleryLight light,
                      String message, String lightAction, Painting painting, Statue statue,
                      Statue firstStand, Statue secondStand, GalleryEngine camera) {
    pushStyle();
    rectMode(CORNER); ellipseMode(CENTER); textAlign(LEFT,BASELINE);
    theme(light);
    textFont(heading,18);
    float roomW = min(width * 0.43f, max(305, textWidth(roomTitle)+40));
    textFont(body,13);
    roomW = min(width * 0.43f, max(roomW, textWidth(curators)+40));
    String level = light == null ? "" : round(light.getIntensity()*100)+"%";
    String lighting = light == null ? "" : light.getLightName()+"   ·   "+level;
    roomW = min(width * 0.43f, max(roomW, textWidth(lighting)+54));
    textFont(heading,18);
    String title = wrap(roomTitle,roomW-36);
    int extra = 23*(split(title,'\n').length-1);
    panel(inset,inset,roomW,86+extra);
    fill(ink); textLeading(23); text(title,inset+18,inset+26);
    textFont(body,13); fill(secondary);
    text(curators,inset+18,inset+48+extra);
    fill(accent); ellipse(inset+21,inset+68+extra,7,7);
    text(lighting,inset+33,inset+73+extra);

    if (message != null || (lightAction != null && light != null)) {
      boolean changingLight = lightAction != null && light != null;
      String value = changingLight ? light.getLightName() : message;
      textFont(heading,19);
      float padding = changingLight ? 82 : 38;
      float labelWidth = textWidth(value);
      if (changingLight) {
        labelWidth = max(labelWidth,max(textWidth("Dramatic Chiaroscuro Spotlight"),
                                        textWidth("Soft Archival Conservation Light")));
        labelWidth = max(labelWidth,textWidth("Uffizi Warm Conservation Light"));
      }
      float w = min(width - 2*inset, max(changingLight ? 300 : 220, labelWidth+padding));
      String label = wrap(value,w-padding);
      int rows = split(label,'\n').length;
      float h = (changingLight ? 72 : 46) + (rows-1)*24;
      float x = round((width-w)/2), y = inset;
      if (x < inset+roomW+14 || x+w > width-inset-mapCardW-14) y += 100+extra;
      panel(x,y,w,h);
      if (changingLight) {
        drawLamp(x+31,y+36);
        textFont(body,13); fill(secondary); text(lightAction,x+58,y+24);
        textAlign(RIGHT,BASELINE); fill(accent); text(level,x+w-19,y+24);
        textAlign(LEFT,BASELINE);
      }
      textFont(heading,19); textLeading(24); fill(ink);
      text(label,x+(changingLight ? 58 : 19),y+(changingLight ? 52 : 29));
    }
    drawMap(id,painting,statue,firstStand,secondStand,camera);
    popStyle();
  }

  private void drawLamp(float x,float y) {
    noStroke(); fill(lerpColor(surface,accent,0.13f)); ellipse(x,y,38,38);
    stroke(accent); strokeWeight(1.5f); noFill(); ellipse(x,y,10,10);
    for (int i=0; i<8; i++) {
      float a=i*QUARTER_PI;
      line(x+8*cos(a),y+8*sin(a),x+11*cos(a),y+11*sin(a));
    }
    noStroke();
  }

  private void drawMap(int id, Painting painting, Statue statue, Statue a, Statue b, GalleryEngine camera) {
    float x=width-inset-mapCardW, y=inset, w=130, h=156;
    float left=x+(mapCardW-w)/2, top=y+48;
    panel(x,y,mapCardW,247);
    textFont(heading,16); fill(ink); text("Floor plan",x+14,y+25);
    textFont(body,12); textAlign(RIGHT,BASELINE); fill(secondary); text("N",x+mapCardW-14,y+24);
    stroke(secondary); strokeWeight(1.3f);
    float nx=x+mapCardW-30;
    line(nx,y+25,nx,y+14); line(nx-3,y+18,nx,y+14); line(nx+3,y+18,nx,y+14);
    noStroke(); textAlign(LEFT,BASELINE);

    fill(lerpColor(surface,accent,0.085f)); rect(left,top,w,h);
    stroke(lerpColor(surface,accent,0.54f)); strokeWeight(1.5f); strokeCap(SQUARE);
    line(left,top,left,top+h); line(left+w,top,left+w,top+h);
    float mid=left+w/2, gap=w*0.09f;
    float doorY=id==1?top:top+h, closedY=id==1?top+h:top;
    line(left,closedY,left+w,closedY);
    line(left,doorY,mid-gap,doorY); line(mid+gap,doorY,left+w,doorY);
    stroke(accent); strokeWeight(2.7f);
    line(mid-gap,doorY,mid-gap,doorY+(id==1?-5:5));
    line(mid+gap,doorY,mid+gap,doorY+(id==1?-4:4));
    noStroke(); textFont(body,12); textAlign(CENTER,BASELINE); fill(secondary);
    text(id==1?"To II":"To I",mid,doorY+(id==1?-6:15));
    pushMatrix(); translate(left,top);
    if (id==1) {
      markPainting(room1.getWestPainting(),painting,w,h); markPainting(room1.getEastPainting(),painting,w,h);
      markPainting(room1.getNorthLeftPainting(),painting,w,h); markPainting(room1.getNorthRightPainting(),painting,w,h);
    } else {
      markPainting(room2.getWestPainting(),painting,w,h); markPainting(room2.getEastPainting(),painting,w,h);
      markPainting(room2.getNorthLeftPainting(),painting,w,h); markPainting(room2.getSouthRightPainting(),painting,w,h);
    }
    markStand(a,statue,w,h); markStand(b,statue,w,h);

    float vx=constrain((camera.camX+500)*w/1000,0,w);
    float vz=constrain((camera.camZ+600)*h/1200,0,h);
    noStroke(); fill(accent,65);
    beginShape(TRIANGLE_FAN); vertex(vx,vz);
    float halfView=atan(tan(PI/6)*width/height);
    for(int i=0;i<=14;i++) {
      float angle=camera.yaw+lerp(-halfView,halfView,i/14f);
      float dx=cos(angle), dz=sin(angle), len=28;
      if (abs(dx)>0.0001f) len=min(len,((dx>0?w:0)-vx)/dx);
      if (abs(dz)>0.0001f) len=min(len,((dz>0?h:0)-vz)/dz);
      vertex(vx+len*dx,vz+len*dz);
    }
    endShape();
    translate(vx,vz); rotate(camera.yaw);
    fill(surface,226); noStroke(); ellipse(0,0,17,17);
    fill(ink); stroke(surface); strokeWeight(1.5f);
    beginShape(); vertex(8,0); vertex(-5,4.8f); vertex(-3,0); vertex(-5,-4.8f); endShape(CLOSE);
    popMatrix();
    noStroke(); fill(accent); rect(x+14,y+229,11,3,1);
    textAlign(LEFT,BASELINE); textFont(body,12); fill(secondary); text("Paintings",x+30,y+235);
    diamond(x+101,y+230,4); fill(secondary); text("Sculptures",x+111,y+235);
  }

  private void markPainting(Painting p, Painting active, float w,float h) {
    boolean side = abs(p.getX())>480;
    float x=(p.getX()+500)*w/1000, y=(p.getZ()+600)*h/1200;
    float barW=side?4:p.getFrameWidth()*w/1000;
    float barH=side?p.getFrameWidth()*h/1200:4;
    noStroke();
    if(p==active) {
      fill(ink); rect(x-barW/2-2,y-barH/2-2,barW+4,barH+4,2);
    }
    fill(accent); rect(x-barW/2,y-barH/2,barW,barH,1);
  }

  private void diamond(float x,float y,float radius) {
    noStroke(); fill(sculptureInk);
    quad(x,y-radius,x+radius,y,x,y+radius,x-radius,y);
  }

  private void markStand(Statue s,Statue active,float w,float h) {
    if(s==null)return;
    float x=(s.getX()+500)*w/1000, y=(s.getZ()+600)*h/1200;
    if(s==active) {
      noFill(); stroke(ink); strokeWeight(1.3f); ellipse(x,y,17,17);
    }
    diamond(x,y,5);
  }
}
