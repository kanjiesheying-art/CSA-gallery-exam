// ============================================================================
// Room1_Mythology.pde — Room 1: 百骸机生 | Biomorphic Mechanisms
// Four wall works and two floor sculptures, in the existing room interface.
// ============================================================================

class Room1_Mythology {
  private String roomTitle;
  private String curatorNames;
  private Painting westPainting;
  private Painting eastPainting;
  private Painting northLeftPainting;
  private Painting northRightPainting;
  private Statue westFloorStatue;
  private Statue eastFloorStatue;
  private GalleryLight roomLight;
  private final Painting[] paintings;

  public Room1_Mythology(GalleryEngine engine) {
    this.roomTitle = "百骸机生 | Biomorphic Mechanisms";
    this.curatorNames = "Curated by: AP CSA & AP 2D Art";
    this.roomLight = new GalleryLight("Gallery White",
      153, 154, 156, 252, 253, 255, -80, -219, 240, 1.04f);

    this.westPainting = new Painting(engine,
      "薄翼起拍 | First Wingbeat", "数字图像 · Digital Image", "Digital intaglio style",
      "M01_first_wingbeat.jpg", "WEST", -492.0f, -15.0f, 0.0f, 230.0f, 153.0f, false,
      "透明膜里的翅脉从翼尖散开，最粗的主脉在翼根接入铰链。靛蓝刻线与琥珀套印把蜻蜓的轻盈和机械关节并置。",
      "作品以蜻蜓振翅为起点，邀请观众观察转轴如何融入生物骨架。数字凹版风格模拟靛蓝刻线与琥珀色套印。"
    );
    this.northLeftPainting = new Painting(engine,
      "摆尾成弧 | A Turn through Water", "数字图像 · Digital Image", "Digital woodcut style",
      "M02_turning_koi.jpg", "NORTH", -295.0f, -15.0f, -592.0f, 234.0f, 156.0f, false,
      "锦鲤转身时，一侧鱼鳞接成带销孔的连杆。尾端支点牵出薄鳍，水纹在鱼腹旁断开。",
      "深靛与朱红的套色木刻质感，将鱼尾摆动转译成连杆运动，呈现自然形态与机械结构的连续性。"
    );
    this.northRightPainting = new Painting(engine,
      "裂荚之轴 | Pod Hinge", "数字图像 · Digital Image", "Digital relief print",
      "M03_pod_hinge.jpg", "NORTH", 297.0f, -15.0f, -592.0f, 210.0f, 158.0f, false,
      "五瓣干荚从同一处张开，壳瓣底部可见金属接头。留在荚内与散落的种子标出开合中的瞬间。",
      "数字拼版拓印模拟果皮纤维和金属压痕；铰链与推杆让植物的裂开过程显出机械节奏。"
    );
    this.eastPainting = new Painting(engine,
      "壳里一圈 | Coil Within the Shell", "数字图像 · Digital Image", "Digital cut-paper collage",
      "M04_coiled_shell.jpg", "EAST", 492.0f, -15.0f, 0.0f, 200.0f, 200.0f, false,
      "海螺外壳一圈圈卷向中心，壳纹在开口处接成钢片发条。横向伸出的软足与盘起的钢片形成相反运动。",
      "珠母质与石墨般的剪纸拼贴，让螺壳的生长曲线与发条的储能结构彼此映照。"
    );
    this.westFloorStatue = new Statue(engine,
      "四翼同轴 | Four Wings, One Shaft", "数字雕塑 · Digital sculpture", "Wire, paper membrane, thread and wood",
      "M05_wing_shaft.obj", -230.0f, 80.0f, "ROTATING", 12.0f,
      "四只弯丝翅膀围绕胸节共用转轴，纸膜只覆盖部分翅面。红线把薄膜扎在翼骨上，轴下推杆连接各翼。",
      "沿侧上方观看，可见薄膜剪边、镂空翅格与转轴关系；作品以可见的连接结构表现振翼机制。", null, true
    );
    this.eastFloorStatue = new Statue(engine,
      "开荚时刻 | The Opening Hour", "数字雕塑 · Digital sculpture", "Fiber pod shell, wood and metal sleeve",
      "M06_pod_linkage.obj", 230.0f, 80.0f, "BLOCK", -9.0f,
      "五瓣果荚向不同角度卷开，一瓣边缘留有裂口，另一瓣内侧仍粘着种子。推杆在铰点处接上滑套。",
      "雕塑把果荚开裂定格在一个瞬间，沿荚壳向下追踪推杆、铰点与滑套的动力传递。", null, true
    );
    paintings = new Painting[]{westPainting,eastPainting,northLeftPainting,northRightPainting};
    roomLight.fitTracks(westPainting, eastPainting, northLeftPainting, northRightPainting, westFloorStatue, eastFloorStatue);
  }

  private void drawShell(GalleryEngine engine) {
    engine.drawStandardRoomWalls(true, false,
      #3C3C3C,
      #BABEC2,
      #F2F3F5,
      #F2F3F5);
    drawLeafMotifs();
    engine.drawStudyCeiling();
    for (int side = -1; side <= 1; side += 2) engine.drawRivetStrip(side * 232);
  }

  private void drawLeafMotifs() {
    pushStyle();
    noStroke();
    for (int i = 0; i < 12; i++) {
      float x = (i % 4 - 1.5f) * 210.0f;
      float z = (i / 4 - 1.0f) * 330.0f;
      pushMatrix();
      translate(x, 127.4f, z);
      rotateY((i % 2 == 0) ? 0.35f : -0.35f);
      fill(133, 169, 142, 105);
      for (int leaf = 0; leaf < 3; leaf++) {
        pushMatrix();
        rotateY((leaf - 1) * 0.48f);
        translate(0, 0, (leaf - 1) * 21.0f);
        beginShape();
        vertex(-8, 0, 0); vertex(-2, -0.4f, -17); vertex(0, 0, -26);
        vertex(3, -0.4f, -17); vertex(8, 0, 0); vertex(0, 0, 4);
        endShape(CLOSE);
        popMatrix();
      }
      stroke(112, 151, 122, 130);
      strokeWeight(1.2f);
      line(0, -0.2f, -24, 0, -0.2f, 24);
      noStroke();
      popMatrix();
    }
    popStyle();
  }

  public void display(GalleryEngine engine) {
    if (this.roomLight != null) this.roomLight.display(engine);
    drawShell(engine);
    this.westPainting.display(engine);
    this.eastPainting.display(engine);
    this.northLeftPainting.display(engine);
    this.northRightPainting.display(engine);
    this.westFloorStatue.display(engine);
    this.eastFloorStatue.display(engine);
  }

  public void drawSouthEntranceWall(GalleryEngine engine) {
    engine.drawClosedDoorwayPanel("SOUTH", "百骸机生 · 展厅入口");
  }

  public Painting getActivePainting(float x, float z) {
    for (Painting work : paintings) {
      if (work.isVisitorNear(x, z)) return work;
    }
    return null;
  }

  public Statue getActiveStatue(float x, float z) {
    if (eastFloorStatue.isVisitorNear(x, z)) return eastFloorStatue;
    if (westFloorStatue.isVisitorNear(x, z)) return westFloorStatue;
    return null;
  }

  public boolean canMoveTo(float nextX, float nextZ) {
    boolean insideEastWestWalls = (nextX > -445.0f && nextX < 445.0f);
    boolean insideNorthSouthWalls = (nextZ > -545.0f && nextZ < 545.0f);
    boolean inNorthDoorwayRecess = (nextX > -80.0f && nextX < 80.0f && nextZ <= -545.0f && nextZ > -roomSpacing / 2 - 12);

    boolean insideRoomOrDoor = (insideEastWestWalls && insideNorthSouthWalls) || inNorthDoorwayRecess;

    // Prevent visitor from walking through either floor statue pedestal!
    boolean hitsStatue = this.westFloorStatue.collidesWithVisitor(nextX, nextZ)
                      || this.eastFloorStatue.collidesWithVisitor(nextX, nextZ);

    return insideRoomOrDoor && !hitsStatue;
  }

  // --- REQUIRED DOORWAY INTERFACE METHODS FOR TEACHER INTEGRATION ---
  public boolean isEnteringNorthDoor(float visitorX, float visitorZ) {
    return (visitorX > -80.0f && visitorX < 80.0f && visitorZ < -roomSpacing / 2);
  }

  public boolean isEnteringSouthDoor(float visitorX, float visitorZ) {
    return (visitorX > -80.0f && visitorX < 80.0f && visitorZ > roomSpacing / 2);
  }

  public String getRoomTitle() { return this.roomTitle; }
  public String getCuratorNames() { return this.curatorNames; }
  public Painting getWestPainting() { return westPainting; }
  public Painting getEastPainting() { return eastPainting; }
  public Painting getNorthLeftPainting() { return northLeftPainting; }
  public Painting getNorthRightPainting() { return northRightPainting; }
  public Statue getWestFloorStatue() { return this.westFloorStatue; }
  public Statue getEastFloorStatue() { return this.eastFloorStatue; }
  public GalleryLight getRoomLight() { return this.roomLight; }
}
