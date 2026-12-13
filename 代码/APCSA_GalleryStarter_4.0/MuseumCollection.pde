// A placement links a student's local artwork and its label to a world-space wall.
class MuseumWork {
  float x,y,z,angle,w,h;
  String title,artist,medium,form,context;
  PImage image,caption;
  Statue statue;
  ExhibitSpot spot;
  int level;
  boolean outdoor;

  MuseumWork(Painting art,float origin) {
    title=art.getTitle(); artist=art.getArtist(); medium=art.getYearAndMedium();
    form=art.getFormAndContent(); context=art.getHistoricalContext();
    x=origin+art.getX(); y=art.getY(); z=art.getZ();
    w=art.getFrameWidth(); h=art.getFrameHeight();
    image=art.getCanvasImage();
    String side=art.getWallSide();
    if(side.equals("WEST")) angle=HALF_PI;
    if(side.equals("EAST")) angle=-HALF_PI;
    if(side.equals("SOUTH")) angle=PI;
    level=1;
  }

  MuseumWork(Statue work,float origin) {
    statue=work;
    x=origin+work.getX(); y=43-work.getModelHalfHeight(); z=work.getZ();
    level=1;
    image=work.getPreviewImage();
    title=work.getTitle(); artist=work.getSculptor(); medium=work.getYearAndMedium();
    form=work.getFormAndContent(); context=work.getHistoricalContext();
  }

  MuseumWork(String name, String description, String notes, PImage img, int floorIndex,
             float x,float z,float angle,float w) {
    title=name; form=description; context=notes;
    artist="弦馆 · Chord Museum";
    medium="2026 · AI 生成影像";
    image=img;
    level=floorIndex;
    this.x=x; this.z=z; this.angle=angle; this.w=w;
    y=level==1?-25:-440;
    if(img!=null) h=w*img.height/img.width;
  }

  boolean framed() {return statue==null && !outdoor;}

  float distance() {return dist(engine.camX,engine.camZ,x,z);}

  boolean visibleSide() {
    return !framed() || (engine.camX-x)*sin(angle)+(engine.camZ-z)*cos(angle)>0;
  }

  boolean focused() {
    float limit=outdoor?500:statue==null?250:195;
    return level==(engine.elevation>205?2:1) && distance()<limit && visibleSide()
      && engine.inView(engine.camX,engine.camZ,x,y,z);
  }

  void label(SteamPlacard card,boolean open) {
    boolean right=-(x-engine.camX)*sin(engine.yaw)+(z-engine.camZ)*cos(engine.yaw)<-12;
    card.display(title,artist,medium,form,context,image,distance(),open,right,
                 x<0?room1.getRoomLight():room2.getRoomLight());
  }
}

class MuseumCollection {
  final ArrayList<MuseumWork> works=new ArrayList<MuseumWork>();
  final PImage halo;
  final MuseumMesh fittings=new MuseumMesh();
  final PShader canvas=loadShader("exhibit.frag");
  final MuseumSigns signs=new MuseumSigns();
  final SteamPlacard card=engine.placard;
  MuseumWork shown,active;
  int seenAt;
  boolean westVisible,eastVisible;
  boolean caseInCone(float origin,Statue model) {
    return museum.view.includes(origin+model.getX(),model.getZ(),98);
  }

  // Reject a whole collection of animated meshes when the solid wall hides both cases.
  boolean canSeeCases(int side) {
    if (engine.elevation>220) return false;
    float sx=side*engine.camX;
    if (sx>710) return true;
    if (sx< -750 && abs(engine.camZ)<1200) return false;
    float dx=1250*side-engine.camX,dz=40-engine.camZ;
    if(dx*cos(engine.yaw)+dz*sin(engine.yaw)<-405) return false;
    for (int end : new int[]{-1,1}) {
      float t=(735-sx)/(1250+end*312-sx);
      float nearZ=lerp(engine.camZ,-150,t),farZ=lerp(engine.camZ,178,t);
      if(nearZ< -124 || farZ>124) return true;
    }
    return false;
  }

  MuseumCollection(MuseumLighting lamps) {
    float west=-MuseumPlan.WING, east=MuseumPlan.WING;
    works.add(new MuseumWork(room1.getWestPainting(),west));
    works.add(new MuseumWork(room1.getNorthLeftPainting(),west));
    works.add(new MuseumWork(room1.getNorthRightPainting(),west));
    works.add(new MuseumWork(room1.getEastPainting(),west));
    works.add(new MuseumWork(room1.getWestFloorStatue(),west));
    works.add(new MuseumWork(room1.getEastFloorStatue(),west));
    works.add(new MuseumWork(room2.getSouthRightPainting(),east));
    works.add(new MuseumWork(room2.getEastPainting(),east));
    works.add(new MuseumWork(room2.getNorthLeftPainting(),east));
    works.add(new MuseumWork(room2.getWestPainting(),east));
    works.add(new MuseumWork(room2.getEastFloorStatue(),east));
    works.add(new MuseumWork(room2.getWestFloorStatue(),east));
    PImage sheet=loadImage("natural_mechanics.png");
    int w=sheet.width/2,h=sheet.height/2;
    works.add(new MuseumWork("翼上露珠 | Dew on a Wing","透过一滴水，细密的翅脉像一扇被放大的窗。",
      "与《薄翼起拍》对看，寻找翅脉中最粗的承重线。",sheet.get(2,2,w-4,h-4),1,-1250,842,PI,278));
    works.add(new MuseumWork("水中转身 | Turning Tide","锦鲤摆尾的弧线把悬浮的微粒分成了两层。",
      "画面捕捉尾鳍张开的一瞬，与对面版画里的连杆相呼应。",sheet.get(w+2,2,w-4,h-4),1,-933,842,PI,250));
    works.add(new MuseumWork("裂隙 | After Ripening","逆光勾出果荚的纤维，裂缝从中心向外延伸。",
      "当果皮失去水分，弯曲的外壳逐渐释放裹在里面的种子。",sheet.get(2,h+2,w-4,h-4),2,-1315,-380,0,290));
    works.add(new MuseumWork("回旋 | Inner Chamber","去掉色彩后，壳内的分隔和生长线显得格外清晰。",
      "沿着内壁向外看，连续扩大的腔室为同一条曲线留下不同尺度的记录。",sheet.get(w+2,h+2,w-4,h-4),2,-1304,350,-atan2(50,320),256));
    // The upper collection pairs enlarged details with the original plate downstairs.
    detail(0,-1742,-222,HALF_PI,178,0.36f,0.46f,"翼脉");
    detail(1,-1742,0,HALF_PI,178,0.50f,0.45f,"鳞片");
    detail(3,-1742,222,HALF_PI,178,0.53f,0.52f,"螺线");
    detail(8,845,238,HALF_PI,225,0.52f,0.48f,"浮力");
    MuseumWork sculpture=new MuseumWork("共轨 | Shared Orbit","四条金属弧带穿过同一个中心，水面把它们接成另一组曲线。",
      "从水池边走向二层，观察重叠的轮廓如何分开。",null,1,-87,-1510,0,0);
    sculpture.outdoor=true;
    sculpture.medium="2026 · 数字雕塑";
    works.add(sculpture);
    applyReplacements();
    for(MuseumWork work:works) {
      if(work.statue!=null) pedestal(work);
      if(!work.framed()) continue;
      frameLayer(work,14,0,11,#282626,MuseumMesh.METAL);
      frameLayer(work,7,5.8f,1.4f,#B49A74,MuseumMesh.BRONZE);
      frameLayer(work,4,7.0f,1.2f,#242424,MuseumMesh.METAL);
      work.caption=signs.plate(work.title,work.artist+"   /   "+work.medium);
      float nx=sin(work.angle),nz=cos(work.angle);
      lamps.pool(work.level,work.x+nx*71,work.z+nz*71,145+53*abs(nz),145+53*abs(nx),0.31f);
    }
    fittings.finish();
    halo=makeHalo();
  }

  void frameLayer(MuseumWork work,float extra,float offset,float thickness,int colour,int mat) {
    float nx=sin(work.angle),nz=cos(work.angle);
    float x=work.x+nx*offset,z=work.z+nz*offset;
    float half=(work.w+extra)*0.5f, height=work.h+extra;
    fittings.rail(x-nz*half,z+nx*half,x+nz*half,z-nx*half,work.y+height/2,thickness,height,colour,mat);
  }

  void pedestal(MuseumWork work) {
    String kind=work.statue.getPedestalType();
    float x=work.x,z=work.z;
    if(kind.equals("CAST_IRON")) {
      fittings.block(x,130,z,98,10,68,#353D3C,MuseumMesh.METAL);
      fittings.block(x,122,z,88,74,58,#666B66,MuseumMesh.CONCRETE);
      fittings.block(x,48,z,98,5,68,#575951,MuseumMesh.METAL);
    } else if(kind.equals("ROTATING")) {
      float layer=82/16f;
      for(int i=0;i<16;i++) {
        float a=i*PI/48, dx=33*cos(a),dz=-33*sin(a);
        fittings.rail(x-dx,z-dz,x+dx,z+dz,130-i*layer,66,layer+0.1f,#737881,MuseumMesh.STONE);
      }
    } else {
      fittings.block(x,130,z,80,14,80,#5A5D62,MuseumMesh.STONE);
      fittings.block(x,116,z,68,68,68,#8B8E91,MuseumMesh.STONE);
    }
  }

  // Names remain stable when the JSON rows are reordered. Blank entries keep
  // the original image, label and credit together as a single fallback.
  void applyReplacements() {
    String[] slots={"dew","tide","seed","shell","wing-detail","scale-detail","spiral-detail","lift-detail"};
    File manifest=dataFile("exhibit_overrides.json");
    if(!manifest.isFile()) return;
    try {
      JSONArray entries=loadJSONArray(manifest);
      for(int i=0;i<entries.size();i++) {
        try {
          JSONObject row=entries.getJSONObject(i);
          int slot=java.util.Arrays.asList(slots).indexOf(row.getString("slot",""));
          String file=row.getString("file","").trim();
          if(slot<0 || file.isEmpty()) continue;
          File source=dataFile(file).getCanonicalFile();
          if(!source.toPath().startsWith(dataFile("").getCanonicalFile().toPath()) || !source.isFile())
            throw new java.io.IOException("Missing image "+file);
          PImage photo=engine.loadSafeArtworkImage(source,source.getPath());
          if(photo==null || photo.width<1 || photo.height<1) throw new java.io.IOException(file);
          MuseumWork work=works.get(12+slot);
          float fit=min(work.w/photo.width,work.h/photo.height);
          String title=row.getString("title","").trim();
          String artist=row.getString("artist","").trim(), medium=row.getString("medium","").trim();
          String form=row.getString("form","").trim(), context=row.getString("context","").trim();
          work.image=photo;
          work.w=photo.width*fit;
          work.h=photo.height*fit;
          work.title=title.isEmpty()?source.getName():title;
          work.artist=artist.isEmpty()?"待署名":artist;
          work.medium=medium.isEmpty()?"媒介待定":medium;
          work.form=form;
          work.context=context;
        } catch(Exception badEntry) {
          println("[Exhibits] Row "+(i+1)+": "+badEntry.getMessage());
        }
      }
    } catch(RuntimeException badFile) {
      println("[Exhibits] "+badFile.getMessage());
    }
  }

  void detail(int index,float x,float z,float a,float w,float u,float v,String name) {
    MuseumWork original=works.get(index);
    PImage src=original.image;
    int size=min(src.width,src.height)/2;
    PImage crop=src.get(round(u*src.width)-size/2,round(v*src.height)-size/2,size,size);
    MuseumWork work=new MuseumWork(name+" · 局部研究",original.title+" 的局部放大。","一层原作的细节在这里成为独立构图。近看刻线，再退后观察轮廓。",crop,2,x,z,a,w);
    work.artist=original.artist;
    work.medium="原作局部 · Detail";
    works.add(work);
  }

  PImage makeHalo() {
    PImage map=createImage(384,288,ARGB);
    map.loadPixels();
    for(int j=0;j<map.height;j++) for(int i=0;i<map.width;i++) {
      float dx=max(0,abs(i-192)-136),dy=max(0,abs(j-144)-98);
      float d=sqrt(dx*dx+dy*dy);
      map.pixels[j*map.width+i]=color(255,210,160,84*exp(-d/11));
    }
    map.updatePixels();
    return map;
  }

  // P3D tessellates a retained OBJ on the first draw. Upload the four
  // articulated models beyond the far plane during setup, before movement.
  void uploadExhibits() {
    PGraphicsOpenGL renderer=(PGraphicsOpenGL)g;
    pushStyle();
    pushMatrix();
    translate(0,0,-30000);
    for(MuseumWork work:works) {
      if(work.image!=null) renderer.getTexture(work.image);
      if(work.caption!=null) renderer.getTexture(work.caption);
      if(work.statue==null || work.statue.getObjModel()==null) continue;
      GalleryLight rig=work.x<0?room1.getRoomLight():room2.getRoomLight();
      museum.tracks.models(rig,work.statue);
      work.statue.drawModel(g,0);
      resetShader();
    }
    noLights();
    popMatrix();
    popStyle();
  }

  void prepare() {
    westVisible=canSeeCases(-1);
    eastVisible=canSeeCases(1);
    if (westVisible && (caseInCone(-MuseumPlan.WING,room1.getWestFloorStatue()) ||
                        caseInCone(-MuseumPlan.WING,room1.getEastFloorStatue()))) room1.getRoomLight().tracks.updateStudyShadows();
    MuseumWork nearest=null;
    for(MuseumWork w:works) {
      if(w.focused() && (nearest==null || w.distance()<nearest.distance())) nearest=w;
    }
    active=nearest;
    int now=millis();
    boolean same=shown!=null && shown==active;
    if(same) seenAt=now;
    boolean linger=shown!=null && active==null && now-seenAt<220;
    card.advance(engine.showCuratorCard && (same||linger),now);
    if(!same && !linger && card.isClosed()){
      shown=active; seenAt=now;
    }
  }

  void display() {
    pushStyle();
    noStroke();
    noLights();
    for(MuseumWork work:works) {
      if(!work.framed() || !work.visibleSide()) continue;
      if(!museum.view.includes(work.x,work.z,0.72f*(work.w+14)) || work.distance()>2570) continue;
      drawFrame(work);
    }
    signs.draw();
    if(engine.elevation<220) {
      if(westVisible) stands(-MuseumPlan.WING,room1.getRoomLight(),room1.getWestFloorStatue(),room1.getEastFloorStatue());
      if(eastVisible) stands(MuseumPlan.WING,room2.getRoomLight(),room2.getWestFloorStatue(),room2.getEastFloorStatue());
    }
    popStyle();
    noLights();
  }

  void stands(float offset,GalleryLight light,Statue first,Statue second) {
    pushMatrix();
    translate(offset,0,0);
    light.display(engine);
    if(caseInCone(offset,first)) first.display(engine);
    if(caseInCone(offset,second)) second.display(engine);
    popMatrix();
    noLights();
  }

  void drawFrame(MuseumWork work) {
    pushMatrix();
    translate(work.x,work.y,work.z);
    rotateY(work.angle);
    float w=work.w,h=work.h;
    hint(DISABLE_DEPTH_MASK);
    signs.print(halo,0,0,-5.5f,(w+13)*1.405f,(h+13)*1.463f,255);
    hint(ENABLE_DEPTH_MASK);
    translate(0,0,7.0f);
    ExhibitSpot head=work.spot;
    PVector axis=head.axis;
    float nx=sin(work.angle),nz=cos(work.angle);
    canvas.set("source",0.0f,head.origin.y-work.y,(head.origin.x-work.x)*nx+(head.origin.z-work.z)*nz-7.82f);
    canvas.set("beamAxis",0.0f,axis.y,axis.x*nx+axis.z*nz);
    canvas.set("canvasSize",w,h);
    canvas.set("cone",head.outer,head.inner);
    canvas.set("throw2",head.distance2);
    shader(canvas);
    GalleryLight lamp=work.x<0?room1.getRoomLight():room2.getRoomLight();
    float exposure=constrain(lamp.getIntensity()*lamp.getCanvasExposure(),0.29f,1);
    signs.print(work.image,0,0,0.82f,w,h,round(255*exposure));
    resetShader();
    signs.print(work.caption,w/2-43,h/2+23,-5,98,22,240);
    popMatrix();
  }
}
