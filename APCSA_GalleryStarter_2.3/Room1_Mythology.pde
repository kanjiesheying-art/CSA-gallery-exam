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

  public Room1_Mythology(GalleryEngine engine) {
    this.roomTitle = "百骸机生 | Biomorphic Mechanisms";
    this.curatorNames = "Curated by: AP CSA & AP 2D Art";
    this.roomLight = new GalleryLight("Soft Ivory Daylight", "NATURAL_DAYLIGHT", 1.12f);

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
      "沿侧上方观看，可见薄膜剪边、镂空翅格与转轴关系；作品以可见的连接结构表现振翼机制。"
    );
    this.eastFloorStatue = new Statue(engine,
      "开荚时刻 | The Opening Hour", "数字雕塑 · Digital sculpture", "Fiber pod shell, wood and metal sleeve",
      "M06_pod_linkage.obj", 230.0f, 80.0f, "BLOCK", -9.0f,
      "五瓣果荚向不同角度卷开，一瓣边缘留有裂口，另一瓣内侧仍粘着种子。推杆在铰点处接上滑套。",
      "雕塑把果荚开裂定格在一个瞬间，沿荚壳向下追踪推杆、铰点与滑套的动力传递。"
    );
  }

  // 只画外壳（用于邻室预绘制，不加载展品与灯光）
  public void displayShellOnly(GalleryEngine engine) {
    drawShell(engine);
  }

  private void drawShell(GalleryEngine engine) {
    engine.drawStandardRoomWalls(false, false,
      color(113, 102, 85),
      color(108, 118, 111),
      color(111, 133, 122),
      color(119, 140, 129));
    for (int zPos = -560; zPos <= 560; zPos += 140) engine.drawCeilingBeam(zPos);
    for (int z = -360; z <= 360; z += 360) engine.drawIronRib(z);
    for (int side = -1; side <= 1; side += 2) engine.drawRivetStrip(side * 232);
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

  public void drawNorthClosedWall(GalleryEngine engine) {
    engine.drawClosedDoorwayPanel("NORTH", "百骸机生 · 展厅出口");
  }

  public Painting getActivePainting(float visitorX, float visitorZ) {
    if (this.westPainting.isVisitorNear(visitorX, visitorZ)) return this.westPainting;
    if (this.eastPainting.isVisitorNear(visitorX, visitorZ)) return this.eastPainting;
    if (this.northLeftPainting.isVisitorNear(visitorX, visitorZ)) return this.northLeftPainting;
    if (this.northRightPainting.isVisitorNear(visitorX, visitorZ)) return this.northRightPainting;
    return null;
  }

  public Statue getActiveStatue(float visitorX, float visitorZ) {
    if (this.westFloorStatue.isVisitorNear(visitorX, visitorZ)) return this.westFloorStatue;
    if (this.eastFloorStatue.isVisitorNear(visitorX, visitorZ)) return this.eastFloorStatue;
    return null;
  }

  public void selectVisibleExhibit(float visitorX, float visitorZ, float yaw, float maxDistance,
      GalleryEngine engine) {
    engine.clearSelectedExhibit();
    float centerX = visitorX + cos(yaw) * engine.getExhibitForwardOffset();
    float centerZ = visitorZ + sin(yaw) * engine.getExhibitForwardOffset();
    float radius = engine.getExhibitThresholdRadius();
    considerPainting(this.westPainting, centerX, centerZ, yaw, radius, engine);
    considerPainting(this.eastPainting, centerX, centerZ, yaw, radius, engine);
    considerPainting(this.northLeftPainting, centerX, centerZ, yaw, radius, engine);
    considerPainting(this.northRightPainting, centerX, centerZ, yaw, radius, engine);
    considerStatue(this.westFloorStatue, centerX, centerZ, yaw, radius, engine);
    considerStatue(this.eastFloorStatue, centerX, centerZ, yaw, radius, engine);
  }

  private void considerPainting(Painting artwork, float visitorX, float visitorZ, float yaw,
      float maxDistance, GalleryEngine engine) {
    float actualDistance = artwork.distanceToVisitor(engine.camX, engine.camZ);
    float detectionDistance = artwork.distanceToVisitor(visitorX, visitorZ);
    float angle = angleToArtwork(artwork.getX(), artwork.getZ(), engine.camX, engine.camZ, yaw);
    if ((detectionDistance <= maxDistance || actualDistance <= maxDistance) && angle <= radians(58)) {
      engine.considerPainting(artwork, angle, actualDistance);
    }
  }

  private void considerStatue(Statue artwork, float visitorX, float visitorZ, float yaw,
      float maxDistance, GalleryEngine engine) {
    float actualDistance = artwork.distanceToVisitor(engine.camX, engine.camZ);
    float detectionDistance = artwork.distanceToVisitor(visitorX, visitorZ);
    float angle = angleToArtwork(artwork.getX(), artwork.getZ(), engine.camX, engine.camZ, yaw);
    if ((detectionDistance <= maxDistance || actualDistance <= maxDistance) && angle <= radians(58)) {
      engine.considerStatue(artwork, angle, actualDistance);
    }
  }

  private float angleToArtwork(float targetX, float targetZ, float visitorX, float visitorZ, float yaw) {
    float dx = targetX - visitorX;
    float dz = targetZ - visitorZ;
    float targetYaw = atan2(dz, dx);
    float difference = abs(targetYaw - yaw);
    while (difference > TWO_PI) difference -= TWO_PI;
    if (difference > PI) difference = TWO_PI - difference;
    return difference;
  }

  public boolean canMoveTo(float nextX, float nextZ) {
    boolean insideWalls = (nextX > -445.0f && nextX < 445.0f && nextZ > -545.0f && nextZ < 545.0f);
    boolean inNorthDoorway = (nextX > -80.0f && nextX < 80.0f && nextZ <= -545.0f && nextZ > -585.0f);
    boolean inSouthDoorway = (nextX > -80.0f && nextX < 80.0f && nextZ >= 545.0f && nextZ < 585.0f);
    boolean hitsStatue = this.westFloorStatue.collidesWithVisitor(nextX, nextZ) || this.eastFloorStatue.collidesWithVisitor(nextX, nextZ);
    return (insideWalls || inNorthDoorway || inSouthDoorway) && !hitsStatue;
  }

  public boolean isEnteringNorthDoor(float visitorX, float visitorZ) { return visitorX > -80 && visitorX < 80 && visitorZ <= -562; }
  public boolean isEnteringSouthDoor(float visitorX, float visitorZ) { return visitorX > -80 && visitorX < 80 && visitorZ >= 562; }
  public String getRoomTitle() { return this.roomTitle; }
  public String getCuratorNames() { return this.curatorNames; }
  public Statue getWestFloorStatue() { return this.westFloorStatue; }
  public Statue getEastFloorStatue() { return this.eastFloorStatue; }
  public GalleryLight getRoomLight() { return this.roomLight; }
}
