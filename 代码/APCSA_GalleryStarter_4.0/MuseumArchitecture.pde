class MuseumArchitecture extends MuseumMesh {
  final MuseumPlan plan;
  final float ground=MuseumPlan.F1, upper=MuseumPlan.F2, roof=MuseumPlan.ROOF;
  final float clearHeight=366;

  MuseumArchitecture(MuseumPlan layout) {
    plan=layout;
    groundFloor();
    mezzanine();
    stair();
    facade();
    skylight();
    courtyard();
    finish();
  }

  // Recess bevelled ends one centimetre into the floor and soffit.
  void wall(int level,float x1,float z1,float x2,float z2,float w,int col,int mat) {
    float base=level==1?ground:upper;
    rail(x1,z1,x2,z2,base+1,w,level==1?clearHeight+2:422,col,mat);
    plan.block(level,x1,z1,x2,z2,w/2);
  }

  void bend(int level,float x,float z,float radius,float a,float b,float thickness,int col,int mat) {
    int count=max(8,ceil(abs(a-b)*14));
    arc(x,z,radius,a,b,(level==1?ground:upper)+1,thickness,level==1?clearHeight+2:422,col,mat,count);
    for(int i=0;i<count;i++) {
      float u=lerp(a,b,i/(float)count), v=lerp(a,b,(i+1f)/count);
      plan.block(level,x+radius*cos(u),z+radius*sin(u),x+radius*cos(v),z+radius*sin(v),thickness/2);
    }
  }

  void groundFloor() {
    floorPanel(-735,-850,735,850,ground,#B0ADA6,STONE);
    floorPanel(-1750,-850,-735,850,ground,#807871,STONE);
    floorPanel(735,-850,1750,850,ground,#99816D,PARQUET);
    for (int side : new int[]{-1,1}) {
      int inner=side<0 ? #987461 : #353539;
      int finish=side<0 ? PLASTER : CONCRETE;
      wall(1,side*735,-850,side*735,-587,30,ash,CONCRETE);
      wall(1,side*735,575,side*735,850,30,walnut,TIMBER);
      wall(1,side*735,-142,side*735,142,30,inner,finish);
      // Curved reveals at the two thresholds lead away from the central hall.
      float a=side<0?0:PI;
      for (int end : new int[]{-1,1}) {
        bend(1,side*843,end*142,108,a,a-side*end*HALF_PI,30,inner,finish);
        wall(1,side*843,end*250,side*946,end*250,30,inner,finish);
      }
      wall(1,side*735,-864,side*811,-864,28,steel,CONCRETE);
      wall(1,side*735,864,side*1764,864,28,walnut,TIMBER);
    }
    wall(1,-1764,-850,-1764,850,28,#776B62,CONCRETE);
    wall(1,1764,-850,1764,-550,28,steel,CONCRETE);
    wall(1,1764,-300,1764,850,28,steel,CONCRETE);
    // Offset print bays. Open ends keep a passage behind the hanging walls.
    wall(1,-1710,-615,-1380,-615,30,#937360,PLASTER);
    bend(1,-1380,-512,103,-HALF_PI,-0.12f,30,#937360,PLASTER);
    wall(1,-1120,-615,-770,-615,30,#575C62,PLASTER);
    wall(1,788,-615,1130,-615,30,#443C3C,PLASTER);
    bend(1,1130,-510,105,-HALF_PI,-0.16f,30,#443C3C,PLASTER);
    wall(1,1390,615,1720,615,30,#55443B,PLASTER);
    // Reception island.
    block(-294,ground,268,310,100,78,walnut,TIMBER);
    plan.block(1,-449,268,-139,268,39);
  }

  void deck(float x1,float z1,float x2,float z2,int col,int mat) {
    floorPanel(x1,z1,x2,z2,upper,col,mat);
    floorPanel(x1,z1,x2,z2,upper+44,abs(x1+x2)>1150 ? #655A50 : chalk,PLASTER);
  }

  void guard(float x1,float z1,float x2,float z2) {
    rail(x1,z1,x2,z2,upper+44,9,45,ivory,PLASTER);
    rail(x1,z1,x2,z2,upper+9,11,4,led,LAMP);
    rail(x1,z1,x2,z2,upper,6,7,bronze,BRONZE);
    face(p(x1,upper-6,z1),p(x2,upper-6,z2),99,clear,GLASS);
    rail(x1,z1,x2,z2,upper-103,5,4,steel,METAL);
    int n=ceil(dist(x1,z1,x2,z2)/135);
    for(int i=0;i<=n;i++) {
      float t=i/(float)n;
      block(lerp(x1,x2,t),upper,lerp(z1,z2,t),2,104,2,#65757A,METAL);
    }
  }

  void mezzanine() {
    deck(-1750,-850,-735,850,#B5A28B,PARQUET);
    deck(735,-850,1750,850,#BCB7AA,STONE);
    deck(-735,-850,-530,850,chalk,STONE);
    deck(530,-850,735,850,chalk,STONE);
    deck(-530,-850,530,-500,chalk,STONE);
    deck(-530,500,530,850,chalk,STONE);
    guard(-320,500,320,500);
    guard(-320,-500,72,-500);
    guard(308,-500,320,-500);
    for(int sx:new int[]{-1,1}) {
      guard(sx*530,-290,sx*530,290);
      for(int sz:new int[]{-1,1}) {
        float x=sx*320,z=sz*290;
        for(int i=0;i<24;i++) {
          float a=i*HALF_PI/24,b=(i+1)*HALF_PI/24;
          for(int k=0;k<2;k++) {
            float y=upper+44*k;
            PVector corner=p(sx*530,y,sz*500);
            quad(corner,p(x+sx*210*cos(a),y,z+sz*210*sin(a)),
              p(x+sx*210*cos(b),y,z+sz*210*sin(b)),corner,chalk,k==0?STONE:PLASTER);
          }
        }
        float angle=atan2(sz,sx)-QUARTER_PI;
        arc(x,z,210,angle,angle+HALF_PI,upper+44,9,45,ivory,PLASTER,24);
        arc(x,z,210,angle,angle+HALF_PI,upper+9,11,4,led,LAMP,24);
        arc(x,z,210,angle,angle+HALF_PI,upper,6,7,bronze,BRONZE,24);
        arc(x,z,210,angle,angle+HALF_PI,upper-103,5,4,steel,METAL,24);
        for(int j=0;j<6;j++) {
          float a=angle+j*HALF_PI/6, b=a+HALF_PI/6;
          float ax=x+210*cos(a),az=z+210*sin(a);
          face(p(ax,upper-6,az),p(x+210*cos(b),upper-6,z+210*sin(b)),99,clear,GLASS);
          block(ax,upper,az,1.6f,104,1.6f,#65757A,METAL);
        }
      }
    }
    wall(2,-1764,-850,-1764,850,28,#696560,CONCRETE);
    wall(2,-738,-370,-738,285,32,#C3B4A1,PLASTER);
    bend(2,-890,-370,152,-HALF_PI,0,32,#C3B4A1,PLASTER);
    bend(2,-890,285,152,0,HALF_PI,32,#C3B4A1,PLASTER);
    wall(2,-1764,864,-730,864,28,walnut,TIMBER);
    wall(2,730,864,1764,864,28,steel,CONCRETE);
    wall(2,815,20,815,440,38,walnut,TIMBER);
    wall(2,815,-510,815,-270,38,walnut,TIMBER);
    wall(2,-1510,-404,-1120,-404,32,#403C3A,PLASTER);
    wall(2,-1460,300,-1140,350,32,ivory,PLASTER);
  }

  void stair() {
    float left=MuseumPlan.STAIR_L, right=MuseumPlan.STAIR_R, top=MuseumPlan.TOP, foot=MuseumPlan.FOOT;
    int count=26;
    float rise=(ground-upper)/count, run=(foot-top)/count;
    for(int i=0;i<count;i++) {
      float y=ground-i*rise, z=foot-i*run;
      block((left+right)/2,y+13,z-run/2,right-left,rise+13,run,#AE9B86,STONE);
      block((left+right)/2,y-rise+2,z-run/2+1,right-left+1,3,run+2,#E4DACA,STONE);
      block((left+right)/2,y-rise+5,z+0.5f,right-left-12,2,1.5f,led,LAMP);
    }
    beam(p(190,ground+36,foot),p(190,upper+36,top),236,28,ivory,PLASTER);
    for(float x:new float[]{left,right}) {
      beam(p(x,ground+39,foot),p(x,upper+39,top),12,55,ivory,PLASTER);
      beam(p(x,ground-102,foot),p(x,upper-102,top),7,6,walnut,TIMBER);
      beam(p(x,ground-98,foot),p(x,upper-98,top),5,3,led,LAMP);
      for(int j=0;j<7;j++) {
        float y=lerp(ground,upper,j/7f),z=lerp(foot,top,j/7f);
        face(p(x,y-16,z),p(x,y-16-410/7f,z-884/7f),85,clear,GLASS);
        block(x,y-15,z,2,88,2,steel,METAL);
      }
      plan.block(1,x,foot,x,top,5);
    }
    plan.block(1,left,top,right,top,4);
    // A dark folded support closes the underside toward the service core.
    for (float x:new float[]{left+17,right-17}) {
      quad(p(x,ground,foot-62),p(x,upper+28,top),p(x,ground,top),p(x,ground,top),#99836F,TIMBER);
    }
    block(190,ground,top,204,380,12,walnut,TIMBER);
  }

  void curtain(int level,float x1,float z1,float x2,float z2) {
    float base=level==1?ground:upper, h=level==1?clearHeight:420;
    int count=ceil(dist(x1,z1,x2,z2)/160);
    face(p(x1,base,z1),p(x2,base,z2),h,clear,GLASS);
    for(int i=0;i<=count;i++) {
      float f=i/(float)count;
      block(lerp(x1,x2,f),base,lerp(z1,z2,f),8,h,8,steel,METAL);
    }
    rail(x1,z1,x2,z2,base,12,9,steel,METAL);
    rail(x1,z1,x2,z2,base-h+9,12,9,steel,METAL);
    plan.block(level,x1,z1,x2,z2,4);
  }

  void facade() {
    for(int s:new int[]{-1,1}) {
      curtain(1,s*160,-850,s*735,-850);
      curtain(1,s*811,-850,s*1750,-850);
      curtain(1,s*145,850,s*735,850);
      block(s*735,ground,-850,55,830,70,ash,CONCRETE);
      block(s*735,ground,850,55,830,70,ash,CONCRETE);
      block(s*1745,ground,-850,48,830,54,steel,CONCRETE);
      for(int level=1;level<=2;level++) {
        plan.block(level,s*735,570,s*735,570,28);
        plan.block(level,s*735,-594,s*735,-594,28);
        plan.block(level,s*735,850,s*735,850,43);
        plan.block(level,s*735,-850,s*735,-850,43);
        plan.block(level,s*1745,-850,s*1745,-850,36);
      }
      block(s*735,ground,570,43,830,43,walnut,TIMBER);
      block(s*735,ground,-594,43,830,43,ash,CONCRETE);
      block(0,upper+44,s*850,3550,48,32,steel,METAL);
      block(0,roof+20,s*850,3660,50,110,steel,METAL);
      block(0,upper+35,s*869,3520,3,4,led,LAMP);
      block(0,ground-274,s*850,320,92,12,steel,METAL);
    }
    curtain(2,-1750,-850,1080,-850);
    curtain(2,1410,-850,1750,-850);
    // An open terrace projects above the east garden walk. Keep its threshold level.
    deck(890,-1140,1480,-850,#A49D91,PAVING);
    guard(890,-1140,1480,-1140);
    guard(890,-850,890,-1140);
    guard(1480,-850,1480,-1140);
    plan.block(2,890,-1140,1480,-1140,5);
    plan.block(2,890,-850,890,-1140,5);
    plan.block(2,1480,-850,1480,-1140,5);
    block(1185,upper+39,-1138,590,3,4,led,LAMP);
    curtain(2,-735,850,735,850);
    curtain(2,1750,-850,1750,850);
    block(1750,upper+44,0,34,48,1700,steel,METAL);
    block(1750,roof+20,0,100,50,1740,steel,METAL);
    block(0,ground-284,990,1410,26,295,walnut,TIMBER);
    floorPanel(-720,850,720,1180,ground,#918B7F,PAVING);
    for (int s:new int[]{-1,1}) {
      wall(1,s*720,850,s*720,1180,12,ash,CONCRETE);
    }
    lowWall(-720,1180,720,1180);
  }

  void skylight() {
    // Cover the small wedges between radial samples at the four parapet corners.
    for(int sx:new int[]{-1,1}) for(int sz:new int[]{-1,1}) {
      floorPanel(sx*1610,sz*745,sx*1790,sz*890,roof-0.5f,ivory,PLASTER);
    }
    // Sweep from the oval light well to a rectangular parapet.
    for(int i=0;i<96;i++) {
      float a=TWO_PI*i/96, b=TWO_PI*(i+1)/96;
      float ca=cos(a),sa=sin(a),cb=cos(b),sb=sin(b);
      float ra=1/max(abs(ca)/1790,abs(sa)/890),rb=1/max(abs(cb)/1790,abs(sb)/890);
      PVector a1=p(-60+365*ca,roof,490*sa),b1=p(-60+365*cb,roof,490*sb);
      quad(a1,b1,p(rb*cb,roof,rb*sb),p(ra*ca,roof,ra*sa),ivory,PLASTER);
      face(a1,b1,76,ivory,PLASTER);
      face(p(a1.x,roof+3,a1.z),p(b1.x,roof+3,b1.z),5,led,LAMP);
      PVector a2=p(-60+380*ca,roof+19,505*sa),b2=p(-60+380*cb,roof+19,505*sb);
      quad(a1,b1,b2,a2,ivory,PLASTER);
      face(a2,b2,20,chalk,PLASTER);
    }
    for(int j=-9;j<=9;j++) {
      float x=j*36, span=490*sqrt(1-sq(x/365));
      block(x-60,roof-39,0,5,32,span*2,ivory,METAL);
    }
  }

  void lowWall(float x1,float z1,float x2,float z2) {
    plan.block(1,x1,z1,x2,z2,12);
    rail(x1,z1,x2,z2,ground,24,95,ash,CONCRETE);
    rail(x1,z1,x2,z2,ground-95,27,5,chalk,STONE);
  }

  void courtyard() {
    floorPanel(-1750,-2060,2430,-1810,ground,ash,PAVING);
    floorPanel(-1750,-1210,2430,-850,ground,ash,PAVING);
    floorPanel(-1750,-1810,-790,-1210,ground,ash,PAVING);
    floorPanel(790,-1810,2430,-1210,ground,ash,PAVING);
    floorPanel(1750,-850,2430,20,ground,ash,PAVING);
    floorPanel(-790,-1810,790,-1210,ground+3,#395C70,WATER);
    for(int s:new int[]{-1,1}){
      block(0,ground+5,-1510+s*300,1600,9,20,#BAB6AC,STONE);
      block(s*790,ground+5,-1510,20,9,600,#BAB6AC,STONE);
    }
    lowWall(-1750,-850,-1750,-2060);
    lowWall(-1750,-2060,2430,-2060);
    lowWall(2430,-2060,2430,20);
    lowWall(1750,20,2430,20);
  }
}
