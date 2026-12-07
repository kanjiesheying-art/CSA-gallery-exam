// ============================================================================
// Room2_StudentTemplate.pde — Room II · 蒸汽朋克 Steampunk
// 房间外壳按照 r2 的设计同步：墙壁/地面/天花板配色、铁肋、铆钉条、横梁。
// 2.3 的射灯系统（engine 内 drawWallSpotlight / drawStatueSpotlight）会自动
// 作用于本房间的展品；展品实例化后即生效，无需额外配置。
// ============================================================================

class Room2_StudentTemplate {
  private String roomTitle = "Room II  /  蒸汽朋克 · Steampunk";
  private String curatorNames = "AP CSA & AP 2D Art";

  private Painting westPainting;
  private Painting eastPainting;
  private Painting northLeftPainting;
  private Painting northRightPainting;
  private Statue westFloorStatue;
  private Statue eastFloorStatue;
  private GalleryLight roomLight;

  public Room2_StudentTemplate(GalleryEngine engine) {
    // 与 r2 同氛围：暗调、琥珀白主光
    this.roomLight = new GalleryLight("Fog Harbour · amber white", "DRAMATIC_CHIAROSCURO", 1.04f);

    // 展品位（接入 r2 素材后在此实例化：S01–S04 画、S05–S06 雕塑）
    this.westPainting = null;
    this.eastPainting = null;
    this.northLeftPainting = null;
    this.northRightPainting = null;
    this.westFloorStatue = null;
    this.eastFloorStatue = null;
  }

  // 只画外壳（用于邻室预绘制，不加载展品与灯光）
  public void displayShellOnly(GalleryEngine engine) {
    drawShell(engine);
  }

  private void drawShell(GalleryEngine engine) {
    engine.drawStandardRoomWalls(false, true,
      color(113, 102, 85),
      color(108, 118, 111),
      color(111, 133, 122),
      color(119, 140, 129));
    for (int z = -360; z <= 360; z += 360) engine.drawIronRib(z);
    for (int side = -1; side <= 1; side += 2) engine.drawRivetStrip(side * 232);
    for (int zPos = -560; zPos <= 560; zPos += 140) engine.drawCeilingBeam(zPos);
  }

  public void display(GalleryEngine engine) {
    if (this.roomLight != null) this.roomLight.display(engine);
    drawShell(engine);

    if (this.westPainting != null) this.westPainting.display(engine);
    if (this.eastPainting != null) this.eastPainting.display(engine);
    if (this.northLeftPainting != null) this.northLeftPainting.display(engine);
    if (this.northRightPainting != null) this.northRightPainting.display(engine);
    if (this.westFloorStatue != null) this.westFloorStatue.display(engine);
    if (this.eastFloorStatue != null) this.eastFloorStatue.display(engine);

    boolean isEmptyRoom = (this.westPainting == null && this.eastPainting == null
                        && this.northLeftPainting == null && this.northRightPainting == null
                        && this.westFloorStatue == null && this.eastFloorStatue == null);
    if (isEmptyRoom) {
      engine.drawUnderConstructionSign(
        "ROOM II · STEAMPUNK",
        "Iron ribs in place — exhibits coming next"
      );
    }
  }

  public void drawNorthClosedWall(GalleryEngine engine) {
    engine.drawClosedDoorwayPanel("NORTH", "FUTURE ROOM 3 CONNECTION");
  }

  public Painting getActivePainting(float visitorX, float visitorZ) {
    if (this.westPainting != null && this.westPainting.isVisitorNear(visitorX, visitorZ)) return this.westPainting;
    if (this.eastPainting != null && this.eastPainting.isVisitorNear(visitorX, visitorZ)) return this.eastPainting;
    if (this.northLeftPainting != null && this.northLeftPainting.isVisitorNear(visitorX, visitorZ)) return this.northLeftPainting;
    if (this.northRightPainting != null && this.northRightPainting.isVisitorNear(visitorX, visitorZ)) return this.northRightPainting;
    return null;
  }

  public Statue getActiveStatue(float visitorX, float visitorZ) {
    if (this.westFloorStatue != null && this.westFloorStatue.isVisitorNear(visitorX, visitorZ)) return this.westFloorStatue;
    if (this.eastFloorStatue != null && this.eastFloorStatue.isVisitorNear(visitorX, visitorZ)) return this.eastFloorStatue;
    return null;
  }

  public boolean canMoveTo(float nextX, float nextZ) {
    boolean insideEastWestWalls = (nextX > -445.0f && nextX < 445.0f);
    boolean insideNorthSouthWalls = (nextZ > -545.0f && nextZ < 545.0f);
    boolean inSouthDoorwayRecess = (nextX > -80.0f && nextX < 80.0f && nextZ >= 545.0f && nextZ < 585.0f);
    boolean insideRoomOrDoor = (insideEastWestWalls && insideNorthSouthWalls) || inSouthDoorwayRecess;
    boolean hitsStatue = (this.westFloorStatue != null && this.westFloorStatue.collidesWithVisitor(nextX, nextZ))
                      || (this.eastFloorStatue != null && this.eastFloorStatue.collidesWithVisitor(nextX, nextZ));
    return insideRoomOrDoor && !hitsStatue;
  }

  // ==== Teacher doorway interface (do not modify) ====
  public boolean isEnteringNorthDoor(float visitorX, float visitorZ) {
    return (visitorX > -80.0f && visitorX < 80.0f && visitorZ <= -562.0f);
  }

  public boolean isEnteringSouthDoor(float visitorX, float visitorZ) {
    return (visitorX > -80.0f && visitorX < 80.0f && visitorZ >= 562.0f);
  }

  public String getRoomTitle() { return this.roomTitle; }
  public String getCuratorNames() { return this.curatorNames; }
  public Painting getWestPainting() { return this.westPainting; }
  public Painting getEastPainting() { return this.eastPainting; }
  public Painting getNorthLeftPainting() { return this.northLeftPainting; }
  public Painting getNorthRightPainting() { return this.northRightPainting; }
  public Statue getWestFloorStatue() { return this.westFloorStatue; }
  public Statue getEastFloorStatue() { return this.eastFloorStatue; }
  public GalleryLight getRoomLight() { return this.roomLight; }
}
