// Room 2 — Steampunk. The south archway connects to Room 1.
// The art team's plan is 100 by 39. In this room X grows east and Z grows south.
class Room2_StudentTemplate {
  private String roomTitle = "Room II  /  蒸汽朋克 · Steampunk";
  private String curatorNames = "AP CSA & AP 2D Art";
  private Painting southRightPainting, eastPainting, northLeftPainting, westPainting;
  private Statue eastFloorStatue, westFloorStatue;
  private GalleryLight roomLight;
  private PImage northDoorSign;

  public Room2_StudentTemplate(GalleryEngine engine) {
    roomLight = new GalleryLight("Fog Harbour · amber white",
      141, 140, 133, 204, 166, 118, -135, -224, 150, 1.04f);
    northDoorSign = engine.createDoorwaySignTexture("预留门位   /   FUTURE ROOM III");

    // A plan unit is 10 across the room and 1200 / 39 along its depth.
    // The canvases keep their native proportions. All four centres are 145 above the floor.
    southRightPainting = new Painting(engine,
      "S01 司炉人的心跳", "OpenAI ImageGen", "2026 · Digital hand-coloured print",
      "S01_boiler_keeper.jpg", "SOUTH", 280, -15, 592, 136, 204, false,
      "The Boiler Keeper’s Heartbeat\n司炉人俯身倾听阀门。铜锅炉充当胸腔，钢制连杆撑起双腿。",
      "The team imagined a human body built from machinery. Look for its heartbeat in the little dial mounted on the keeper’s chest.");
    eastPainting = new Painting(engine,
      "S02 指针未落", "OpenAI ImageGen", "2026 · Digital copperplate etching",
      "S02_held_pressure.jpg", "EAST", 492, -15, 31, 216, 144, false,
      "Pressure Held\n手套碰到阀轮的瞬间，表针仍停在高处。",
      "Trace the copper pipe from the gloved hand to the pale gauge. The needle and the escaping steam make pressure visible.");
    northLeftPainting = new Painting(engine,
      "S03 解缆时刻", "OpenAI ImageGen", "2026 · Digital colour lithograph",
      "S03_cast_off.jpg", "NORTH", -290, -15, -592, 240, 160, false,
      "Casting Off\n巡航艇刚刚离开系泊桅杆，码头仍埋在雾里。",
      "Follow the plume back from the stern. The wooden gondola and its outboard propeller emerge where the smoke thins.");
    westPainting = new Painting(engine,
      "S04 偏心之轮", "OpenAI ImageGen", "2026 · Digital colour woodcut",
      "S04_eccentric_wheel.jpg", "WEST", -492, -15, -46, 148, 148, false,
      "The Eccentric Wheel\n轮缘伸出画框，连杆上的红色偏心销落在画面中心。",
      "Look beside the connecting rod for a faint impression of its previous position. It gives the stationary wheel a direction of travel.");

    eastFloorStatue = new Statue(engine,
      "S05 雾港机心", "OpenAI Codex / Blender", "2026 · Digital sculpture",
      "S05_harbour_engine.obj", 230, -52, "CAST_IRON", 0,
      "Heart of the Fog Harbour\n铜皮的搭接处有两列铆钉。沿连杆看向红色飞轮，轮辋内侧藏着配重。",
      "Walk around the boiler to see its timber lining and the diagonal braces inside the open beam. The extra arc cast into the flywheel balances its weight.",
      "S05_exhibit_view.jpg", true);
    westFloorStatue = new Statue(engine,
      "S06 巡云艇", "OpenAI Codex / Blender", "2026 · Digital sculpture",
      "S06_survey_airship.obj", -230, 89, "CAST_IRON", 0,
      "Cloud Surveyor\n亚麻布囊在束带下收紧，赭色补布的边缘留着一圈缝线。",
      "Follow a strap down from the envelope. The suspension lines fork, meet at a knot and fasten to the gunwale of the wooden gondola.",
      "S06_exhibit_view.jpg", true);
    roomLight.fitTracks(westPainting, eastPainting, northLeftPainting, southRightPainting, westFloorStatue, eastFloorStatue);
  }

  public void display(GalleryEngine engine) {
    roomLight.display(engine);
    engine.drawStandardRoomWalls(false, true,
      color(113, 102, 85), color(108, 118, 111), color(111, 133, 122), color(119, 140, 129));

    for (int z = -360; z <= 360; z += 360) {
      engine.drawIronRib(z);
    }
    for (int side = -1; side <= 1; side += 2) {
      engine.drawRivetStrip(side * 232);
    }

    southRightPainting.display(engine);
    eastPainting.display(engine);
    northLeftPainting.display(engine);
    westPainting.display(engine);
    eastFloorStatue.display(engine);
    westFloorStatue.display(engine);
  }

  public void drawNorthClosedWall(GalleryEngine engine) {
    engine.drawClosedDoorwayPanel("NORTH", "FUTURE ROOM 3 CONNECTION");
    // Two iron leaves close the reserved bay while keeping its doorway footprint.
    for (int side = -1; side <= 1; side += 2) {
      pushMatrix();
      translate(side * 45.5f, 5, -592.5f);
      fill(72, 84, 80);
      box(90, 244, 2);
      translate(0, 0, 1.5f);
      fill(85, 97, 90);
      box(72, 218, 2);
      popMatrix();
    }
    engine.drawTexturedQuad(northDoorSign, 0, -48, -588, 116, 18, 0);
  }

  public Painting getActivePainting(float visitorX, float visitorZ) {
    if (southRightPainting.isVisitorNear(visitorX, visitorZ)) return southRightPainting;
    if (eastPainting.isVisitorNear(visitorX, visitorZ)) return eastPainting;
    if (northLeftPainting.isVisitorNear(visitorX, visitorZ)) return northLeftPainting;
    if (westPainting.isVisitorNear(visitorX, visitorZ)) return westPainting;
    return null;
  }

  public Statue getActiveStatue(float visitorX, float visitorZ) {
    if (eastFloorStatue.isVisitorNear(visitorX, visitorZ)) return eastFloorStatue;
    if (westFloorStatue.isVisitorNear(visitorX, visitorZ)) return westFloorStatue;
    return null;
  }

  public boolean canMoveTo(float nextX, float nextZ) {
    boolean insideRoom = abs(nextX) < 445 && abs(nextZ) < 545;
    boolean inSouthDoor = abs(nextX) < 80 && nextZ >= 545 && nextZ < roomSpacing / 2 + 12;
    return (insideRoom || inSouthDoor)
        && !eastFloorStatue.collidesWithVisitor(nextX, nextZ)
        && !westFloorStatue.collidesWithVisitor(nextX, nextZ);
  }

  // Teacher doorway and exhibit accessors.
  public boolean isEnteringNorthDoor(float visitorX, float visitorZ) {
    return (visitorX > -80.0f && visitorX < 80.0f && visitorZ < -roomSpacing / 2);
  }

  public boolean isEnteringSouthDoor(float visitorX, float visitorZ) {
    return (visitorX > -80.0f && visitorX < 80.0f && visitorZ > roomSpacing / 2);
  }

  public String getRoomTitle() { return this.roomTitle; }
  public String getCuratorNames() { return this.curatorNames; }
  public Painting getWestPainting() { return this.westPainting; }
  public Painting getEastPainting() { return this.eastPainting; }
  public Painting getNorthLeftPainting() { return this.northLeftPainting; }
  public Painting getNorthRightPainting() { return null; } // This wall slot is empty.
  public Painting getSouthRightPainting() { return this.southRightPainting; }
  public Statue getWestFloorStatue() { return this.westFloorStatue; }
  public Statue getEastFloorStatue() { return this.eastFloorStatue; }
  public GalleryLight getRoomLight() { return this.roomLight; }
}
