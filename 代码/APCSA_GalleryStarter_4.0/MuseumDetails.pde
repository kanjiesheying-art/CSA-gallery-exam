class MuseumDetails extends MuseumMesh {
  final MuseumPlan plan;
  final MuseumLighting lights;
  final float ground=MuseumPlan.F1, upper=MuseumPlan.F2;
  final java.util.Random rng = new java.util.Random(80223);

  MuseumDetails(MuseumPlan plan, MuseumLighting lamps) {
    this.plan=plan;
    lights=lamps;

    reception();
    galleries();
    landscape();
    // Draw the sky after the depth buffer contains all opaque architecture.
    block(0,2400,0,13500,8200,12500,#7A99BA,SKY);
    finish();
  }

  void reception() {
    // Timber tambour wrapped around the two ends of a stone-topped reception island.
    float cx=-294,z=268;
    for(int s:new int[]{-1,1}){
      float x=cx+s*155;
      float a=s==1?-HALF_PI:HALF_PI;
      arc(x,z,20,a,a+PI,ground,39,101,walnut,TIMBER,24);
      arc(x,z,22,a,a+PI,31,43,6,ivory,STONE,24);
      arc(x,z,40,a,a+PI,119,3,3,led,LAMP,24);
      for(int j=0;j<18;j++) {
        float t=a+PI*j/18;
        block(x+40*cos(t),116,z+40*sin(t),3,85,3,oak,TIMBER);
      }
    }
    for(int j=-150;j<=150;j+=6) block(cx+j,116,z+40,3.6f,85,3.5f,oak,TIMBER);
    block(cx,31,z,310,6,87,ivory,STONE);
    block(cx,99,z+42,244,50,2.8f,#373430,PLASTER);
    block(cx,119,z+40,310,3,3,led,LAMP);
    block(cx-90,25,z,29,2,19,steel,METAL);
    block(cx-90,23,z,5,14,5,steel,METAL);
    block(cx-90,13,z,54,31,3,#35383A,METAL);
    block(cx+66,25,z,68,3,36,#C9B49E,STONE);
    block(cx+85,22,z,14,4,18,steel,METAL);
    lights.pool(1,cx,340,305,120,0.66f);
    lights.pool(1,190,490,200,265,0.42f);

    // Suspended ribbons echo the plan of the oculus.
    for(int i=0;i<3;i++) {
      float y=-222-i*54;
      loop(-217,y,60,163-21*i,142-15*i,0.18f+i*0.3f,0.18f+i*0.13f,6,bronze,BRONZE);
      loop(-217,y+4,60,163-21*i,142-15*i,0.18f+i*0.3f,0.18f+i*0.13f,2.1f,led,LAMP);
      float x=-217+(163-21*i)*cos(0.18f+i*0.3f);
      float pz=60+(163-21*i)*sin(0.18f+i*0.3f);
      block(x,y,pz,0.85f,y+736,0.85f,steel,METAL);
    }
    for(int s:new int[]{-1,1}) {
      for(int j=0;j<3;j++) {
        int x=s*(175+152*j);
        block(x,-233,676,10,3,10,led,LAMP);
        lights.pool(1,x,670,162,197,0.38f);
      }
      for(int j=0;j<12;j++) {
        float z0=-660+j*120;
        block(s*617,-230,z0,7,6,81,led,LAMP);
        lights.pool(1,s*615,z0,125,115,0.27f);
      }
      block(s*568,-696,0,8,6,1190,led,LAMP);
    }
    for (int i=0;i<18;i++) {
      float x=-585+i*23;
      block(x,-229,682,7,8,308,oak,SLAT);
    }
    // A floating bench with a recessed foot at the upper overlook.
    bench(2,-435,653,270,false);
    bench(2,1230,-435,310,false);
    lights.pool(2,1170,-956,365,246,0.48f);
  }

  void galleries() {
    // Slats and service channels. ExhibitLights attaches the adjustable heads.
    for(int i=0;i<53;i++){
      float x=751+19*i;
      block(x,-215,0,9,20,1680,i%3==0?oak:walnut,SLAT);
      if(i%11==2) block(x+9,-222,0,3,6,1520,led,LAMP);
    }
    for(int side:new int[]{-1,1}) {
      float cx=side*1250;
      for(int s:new int[]{-1,1}){
        block(cx+s*274,-210,0,7,14,1530,steel,METAL);
        for(int j=-3;j<=3;j++) {
          float z=j*205;
          lights.pool(1,cx+s*310,z,191,179,0.17f);
        }
      }
      for(int j=0;j<7;j++) {
        float z=j*227-670;
        block(cx,-677,z,755,12,10,steel,METAL);
        for (int i=-1;i<=1;i++){
          lights.pool(2,cx+i*287,z,188,201,0.21f);
        }
      }
      for(int s:new int[]{-1,1}) {
        float x=cx+230*s;
        float z=side==-1?80:(s==-1?89:-52);
        for(int edge:new int[]{-1,1}) {
          plan.block(1,x-61,z+edge*61,x+61,z+edge*61,1);
          plan.block(1,x+edge*61,z-61,x+edge*61,z+61,1);
        }
        plan.block(1,x,z,x,z,46);
        lights.contact(1,x,z,side<0?40:49,36);
        lights.pool(1,x,z+36,188,184,0.39f);
        // The recessed shadow line and brass reveal support the glass on the original plinth.
        block(x,51,z,124,4,124,side<0?#57514B:#342F2B,CONCRETE);
        block(x,47,z,125,2,125,#97754B,BRONZE);
        block(x,45,z,123,1.8f,123,side<0?#A39781:#464238,STONE);
        // Clear low-iron glass with metal reveals at the top and corners.
        for (int k:new int[]{-1,1}) {
          face(p(x-61,45,z+k*61),p(x+61,45,z+k*61),131,clear,VITRINE);
          face(p(x+k*61,45,z-61),p(x+k*61,45,z+61),131,clear,VITRINE);
          block(x,-86,z+k*61,123,1.6f,1.7f,bronze,BRONZE);
          block(x+k*61,-86,z,1.7f,1.6f,123,bronze,BRONZE);
          for(int m:new int[]{-1,1}) block(x+k*61,45,z+m*61,0.75f,132,0.75f,#586163,METAL);
        }
        floorPanel(x-61,z-61,x+61,z+61,-86,clear,VITRINE);
      }
    }
    bench(1,-1280,384,255,false);
    bench(1,1260,-347,256,false);
    bench(2,-1530,-56,234,true);
    // Additional rounded screen at the south end of the print gallery.
    arc(-1480,518,180,HALF_PI,PI,ground,30,326,#B4A595,PLASTER,32);
    arc(-1480,518,164,HALF_PI,PI,119,2,3,led,LAMP,32);
    for(int i=0;i<16;i++){
      float a=HALF_PI+HALF_PI*i/16,b=a+HALF_PI/16;
      plan.block(1,-1480+180*cos(a),518+180*sin(a),-1480+180*cos(b),518+180*sin(b),15);
    }
    for(int j=0;j<20;j++) {
      block(836,upper,48+j*19,6,416,7,oak,TIMBER);
    }
    // A crescent seat leaves the central sight line to the courtyard open.
    float cx=1485,cz=289;
    arc(cx,cz,153,HALF_PI,PI+0.11f,upper,27,38,steel,METAL,44);
    arc(cx,cz,153,HALF_PI,PI+0.11f,upper-35,59,2,led,LAMP,44);
    arc(cx,cz,153,HALF_PI,PI+0.11f,upper-37,66,7,walnut,TIMBER,44);
    arc(cx,cz,153,HALF_PI,PI+0.11f,upper-44,68,4,oak,TIMBER,44);
    for(int i=0;i<18;i++){
      float a=lerp(HALF_PI,PI+0.11f,i/18f),b=lerp(HALF_PI,PI+0.11f,(i+1)/18f);
      float x=cx+153*cos(a),z=cz+153*sin(a);
      plan.block(2,x,z,cx+153*cos(b),cz+153*sin(b),34);
      if(i%4==0) lights.contact(2,x,z,26,26);
    }
    // A rippling acoustic wall catches the concealed wash at the window end.
    for(int i=0;i<57;i++) {
      float x=830+i*14.8f;
      float bottom=upper-147+53*sin(i*0.19f+0.5f)+16*sin(i*0.36f);
      float top=upper-283+50*sin(i*0.167f+1.81f)+10*sin(i*0.29f);
      float depth=10+15*sq(sin(i*0.167f));
      block(x,bottom,848-depth/2,6.8f,bottom-top,depth,i%7==0?bronze:oak,i%7==0?BRONZE:TIMBER);
    }
    block(1244,upper-8,837,898,5,7,led,LAMP);
    for(int i=0;i<4;i++) lights.pool(2,917+i*214,801,205,188,0.76f);
    plan.block(2,820,835,1670,835,13);
    // A soffit and illuminated jamb mark the east entrance from the sculpture walk.
    block(1834,-154,-426,175,18,350,walnut,TIMBER);
    block(1914,-151,-426,4,4,342,led,LAMP);
    for(int s:new int[]{-1,1}) {
      block(1778,ground,-425+s*131,9,282,5,led,LAMP);
      lights.pool(1,1804,-425+s*137,152,198,0.68f);
    }
    // Walnut acoustic baffles across the upper east reading room.
    for(int j=0;j<29;j++) block(1275,-672,225+j*21,927,25,11,oak,SLAT);
  }

  void bench(int level,float x,float z,float span,boolean vertical) {
    float y=level==1?ground:upper;
    float dx=vertical?0:span/2, dz=vertical?span/2:0;
    plan.block(level,x-dx,z-dz,x+dx,z+dz,28);
    rail(x-dx*0.69f,z-dz*0.69f,x+dx*0.69f,z+dz*0.69f,y,24,33,steel,METAL);
    rail(x-dx,z-dz,x+dx,z+dz,y-33,54,10,walnut,TIMBER);
    rail(x-dx,z-dz,x+dx,z+dz,y-43,56,4,oak,TIMBER);
    rail(x-dx*0.91f,z-dz*0.91f,x+dx*0.91f,z+dz*0.91f,y-31,48,2,led,LAMP);
    lights.contact(level,x,z,dx*0.76f+17,dz*0.76f+17);
    lights.pool(level,x,z,dx+102,dz+102,0.53f);
  }

  void loop(float x,float y,float z,float rx,float rz,float turn,float tilt,float thickness,int col,int mat) {
    // A closed swept section avoids end caps and light leaks along the ribbon.
    PVector[] prev=null;
    float r=thickness/2;
    PVector[] section=profile(p(0,r,0),1,0,thickness,thickness,min(0.62f,thickness*0.11f));
    for(int i=0;i<=128;i++){
      float a=TWO_PI*i/128;
      PVector[] cross=new PVector[section.length];
      for(int k=0;k<section.length;k++) {
        float offset=section[k].x;
        float lift=section[k].y;
        float u=(rx+offset)*cos(a),v=(rz+offset)*sin(a);
        float depth=v*cos(tilt)-lift*sin(tilt);
        cross[k]=p(x+u*cos(turn)-depth*sin(turn),y+v*sin(tilt)+lift*cos(tilt),
                   z+u*sin(turn)+depth*cos(turn));
      }
      if(prev!=null) connect(prev,cross,col,mat);
      prev=cross;
    }
  }

  void landscape() {
    block(-87,ground+6,-1510,284,20,213,#393B40,CONCRETE);
    for(int i=0;i<4;i++){
      loop(-87,-26,-1510,72+i*9,148,i*0.72f,1.28f,11,i%2==0?bronze:#C0AD8C,BRONZE);
    }
    for(int side:new int[]{-1,1}) {
      bench(1,side*1090,-1510,270,true);
      for (int i=0;i<7;i++) {
        int x=side*(184+225*i);
        block(x,ground,-901,9,5,46,led,LAMP);
        lights.pool(1,x,-899,156,195,0.92f);
      }
    }
    for(int j=0;j<8;j++) {
      float x=-1520+j*526;
      bollard(x,-1940);
    }
    for(int j=0;j<5;j++) bollard(2165,-220-j*340);
    for(int i=0;i<6;i++) {
      int x=i<3 ? -1490 : (i==3 ? 1720 : 1600);
      planter(x,-1100-(i%3)*375,113,300+rng.nextFloat()*130);
    }
    planter(2225,-833,124,422);
    planter(2230,-202,112,340);
    planter(-516,1036,98,327);
    planter(516,1036,98,347);
    for(int i=0;i<14;i++) tree(-2070+i*361,-2270-rng.nextFloat()*270,355+rng.nextFloat()*265);
    for(int i=0;i<7;i++) tree(2660,-1890+i*370,389+rng.nextFloat()*198);
    for(int i=0;i<9;i++) tree(-1470+i*375,1510+rng.nextFloat()*210,365+rng.nextFloat()*178);
    // Layered perimeter planting keeps the garden legible from both eye heights.
    for(int i=0;i<30;i++) {
      grove(-2450+i*198,-2350-rng.nextFloat()*510,212+rng.nextFloat()*176);
      grove(-2310+i*188,-2130-rng.nextFloat()*85,123+rng.nextFloat()*93);
    }
    for(int i=0;i<19;i++) {
      grove(2610+rng.nextFloat()*160,-2180+i*184,141+rng.nextFloat()*162);
      grove(-1970-rng.nextFloat()*260,-2190+i*184,223+rng.nextFloat()*182);
      grove(-1710+i*176,1430+rng.nextFloat()*240,142+rng.nextFloat()*180);
    }
    floorPanel(-6200,-5900,6200,5900,148,#374B40,LEAF);
  }

  void grove(float x,float z,float h) {
    int tint=lerpColor(#1D3434,#5D7241,rng.nextFloat());
    float w=h*(0.51f+0.49f*rng.nextFloat());
    if(z< -2060) z=min(z,-2090-w*1.16f);
    if(z>1180) z=max(z,1215+w*1.16f);
    if(x>2430) x=max(x,2460+w*1.16f);
    if(x< -1750) x=min(x,-1785-w*1.16f);
    beginPlanting(x,z);
    // A low, irregular canopy with folded leaves breaking the skyline.
    for(int j=0;j<10;j++) {
      float a=j*TWO_PI/10,b=(j+1)*TWO_PI/10;
      float dx=cos(a)*w,dz=sin(a)*w,ex=cos(b)*w,ez=sin(b)*w;
      PVector u=p(x+dx*0.84f,ground-h*0.69f,z+dz*0.84f);
      PVector v=p(x+ex*0.84f,ground-h*0.69f,z+ez*0.84f);
      quad(p(x+dx,ground+27,z+dz),p(x+ex,ground+27,z+ez),v,u,tint,LEAF);
      PVector crown=p(x,ground-h,z);
      quad(u,v,crown,crown,tint,LEAF);
    }
    for(int j=0;j<64;j++) {
      float a=rng.nextFloat()*TWO_PI,r=sqrt(rng.nextFloat());
      float px=x+w*r*cos(a),pz=z+w*r*sin(a),py=ground-h*(1-0.37f*r+0.19f*rng.nextFloat());
      float size=h*(0.043f+0.094f*rng.nextFloat());
      float dx=size*cos(a),dz=size*sin(a);
      quad(p(px-dx,py+size,pz-dz),p(px-dz,py,pz+dx),p(px+dx,py-size,pz+dz),
           p(px+dz,py,pz-dx),lerpColor(tint,#8A924F,0.28f*rng.nextFloat()),LEAF);
    }
    endPlanting();
  }

  void bollard(float x,float z) {
    plan.block(1,x,z,x,z,8);
    lights.contact(1,x,z,8,8);
    block(x,ground,z,13,51,13,steel,METAL);
    block(x,ground-51,z,12,9,12,led,LAMP);
    block(x,ground-60,z,14,4,14,steel,METAL);
    lights.pool(1,x,z,135,135,0.89f);
  }

  void planter(float x,float z,float r,float h) {
    plan.block(1,x,z,x,z,r);
    arc(x,z,r-6,0,TWO_PI,ground,12,31,#837C70,CONCRETE,32);
    arc(x,z,r*0.5f,0,TWO_PI,ground,r-10,23,#383628,LEAF,32);
    arc(x,z,r+0.3f,0,TWO_PI,ground-7,1,2,led,LAMP,32);
    for(int i=0;i<260;i++){
      float a=rng.nextFloat()*TWO_PI, rad=r*sqrt(rng.nextFloat())*0.90f;
      float px=x+cos(a)*rad,pz=z+sin(a)*rad;
      float size=15+rng.nextFloat()*36;
      PVector start=p(px,ground-22,pz), tip=p(px+cos(a)*size/2,ground-22-size,pz+sin(a)*size/2);
      quad(start,p(px+6,ground-22-size/2,pz+3),tip,p(px-6,ground-22-size/2,pz-3),i%2==0?#64723B:#374C34,LEAF);
    }
    tree(x,z,h);
    lights.pool(1,x,z,241,241,0.88f);
  }

  // Tapered branches and small, individually tilted leaves keep the canopy porous.
  void tree(float x,float z,float h) {
    beginPlanting(x,z);
    PVector base=p(x,ground,z);
    PVector fork=p(x+h*0.036f,ground-h*0.45f,z-9);
    branch(base,fork,h*0.032f,h*0.018f);
    for(int i=0;i<8;i++) {
      float a=i*2.4f, reach=h*(0.12f+rng.nextFloat()*0.23f);
      PVector b=p(fork.x+cos(a)*reach*0.53f,fork.y-h*0.19f,fork.z+sin(a)*reach*0.53f);
      branch(fork,b,h*0.013f,h*0.008f);
      for(int j=0;j<3;j++) {
        float u=a+(j-1)*0.54f;
        PVector tip=p(x+cos(u)*reach,ground-h*(0.72f+rng.nextFloat()*0.32f),z+sin(u)*reach);
        branch(b,tip,h*0.0075f,0.8f);
        int tone=lerpColor(#213C37,#84905A,rng.nextFloat()*0.9f);
        for(int k=0;k<29;k++) {
          float angle=rng.nextFloat()*TWO_PI,r=h*0.175f*sqrt(rng.nextFloat());
          float px=tip.x+cos(angle)*r,pz=tip.z+sin(angle)*r;
          float py=tip.y+(rng.nextFloat()-0.5f)*0.2f*h;
          float size=h*(0.015f+0.035f*rng.nextFloat());
          float dx=size*cos(angle), dz=size*sin(angle);
          quad(p(px-dx,py+size*0.6f,pz-dz),p(px-dz*0.64f,py,pz+dx*0.64f),
            p(px+dx,py-size*0.55f,pz+dz),p(px+dz*0.73f,py+size*0.2f,pz-dx*0.73f),tone,LEAF);
        }
      }
    }
    endPlanting();
  }

  void branch(PVector a,PVector b,float bottom,float top) {
    for(int j=0;j<5;j++) {
      float t=j*TWO_PI/5,u=(j+1)*TWO_PI/5;
      quad(p(a.x+bottom*cos(t),a.y,a.z+bottom*sin(t)),p(a.x+bottom*cos(u),a.y,a.z+bottom*sin(u)),
           p(b.x+top*cos(u),b.y,b.z+top*sin(u)),p(b.x+top*cos(t),b.y,b.z+top*sin(t)),#574235,TIMBER);
    }
  }
}
