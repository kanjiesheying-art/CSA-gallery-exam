// ============================================================================
// 百骸机生 | Biomorphic Mechanisms — Single-room Virtual Gallery
// Preserves the original GalleryEngine / Painting / Statue class structure.
// ============================================================================

GalleryEngine engine;

// Two connected galleries retain their own exhibits and lighting.
Room1_Mythology room1;
Room2_StudentTemplate room2;

// Legacy doorway references retained for compatibility with the starter layout.
Doorway room1NorthDoor;
Doorway room2SouthDoor;

// Current active room number (1 or 2)
int currentRoomId = 1;
final float roomSpacing = 1208.0f;
boolean lightKeyHeld = false;

// Procedural spotlight textures (no external PNG files).
PImage coneTex;
PImage poolTex;

void createSpotlightTextures() {
  coneTex = createImage(64, 256, ARGB);
  coneTex.loadPixels();
  for (int y = 0; y < coneTex.height; y++) {
    float v = y / (float) (coneTex.height - 1);
    float av = pow(1.0f - v, 1.8f);
    for (int x = 0; x < coneTex.width; x++) {
      float u = x / (float) (coneTex.width - 1);
      float eu = 0.5f - 0.5f * cos(TWO_PI * u);
      int a = (int) (160.0f * av * eu);
      coneTex.pixels[y * coneTex.width + x] = color(255, 230, 180, a);
    }
  }
  coneTex.updatePixels();

  poolTex = createImage(128, 128, ARGB);
  poolTex.loadPixels();
  for (int y = 0; y < poolTex.height; y++) {
    for (int x = 0; x < poolTex.width; x++) {
      float dx = (x + 0.5f) / poolTex.width * 2.0f - 1.0f;
      float dy = (y + 0.5f) / poolTex.height * 2.0f - 1.0f;
      float dist = sqrt(dx * dx + dy * dy);
      int a = (dist > 1.0f) ? 0 : (int) (18.0f * (1.0f - dist));
      poolTex.pixels[y * poolTex.width + x] = color(255, 230, 180, a);
    }
  }
  poolTex.updatePixels();
}

void settings() {
  size(1440, 900, P3D);
  smooth(4);
}

void setup() {
  surface.setTitle("百骸机生 | Biomorphic Mechanisms — Virtual Gallery");
  createSpotlightTextures();
  println("[APCSA Gallery] Initializing GalleryEngine...");

  engine = new GalleryEngine(this);

  println("[APCSA Gallery] Loading Room 1 (百骸机生)...");
  room1 = new Room1_Mythology(engine);

  println("[APCSA Gallery] Loading Room 2 (Steampunk)...");
  room2 = new Room2_StudentTemplate(engine);
  room1NorthDoor = new Doorway("NORTH", 1, 2, room2.getRoomTitle(), 0, 470, -HALF_PI);
  room2SouthDoor = new Doorway("SOUTH", 2, 1, room1.getRoomTitle(), 0, -470, HALF_PI);

  println("[APCSA Gallery] Setup complete! Walk near the artworks and floor sculptures to explore the first gallery.");
}

void draw() {
  // 1. Update visitor movement & check wall + statue pedestal collision
  engine.updateCamera(currentRoomId, room1, room2);

  if (currentRoomId == 1 && room1NorthDoor.isVisitorSteppingThrough(engine.camX, engine.camZ)) {
    currentRoomId = 2;
    engine.camZ = 500.0f;   // 进入 Room2：落在南门内侧的可行走区
  } else if (currentRoomId == 2 && room2SouthDoor.isVisitorSteppingThrough(engine.camX, engine.camZ)) {
    currentRoomId = 1;
    engine.camZ = -500.0f;  // 回到 Room1：落在北门内侧
  }

  // 2. Begin 3D scene rendering
  engine.begin3DScene();

  Painting activePainting = null;
  Statue activeStatue = null;
  Doorway activeDoorway = null;
  String activeRoomTitle = "";
  String activeCurators = "";
  Statue s1 = null;
  Statue s2 = null;
  GalleryLight currentLight = null;

  // 3. 先画当前房间，再预绘制邻室的"外壳"（后移 8 单位，避免共面闪烁）
  boolean first = currentRoomId == 1;
  if (first) {
    room1.display(engine);
    room1NorthDoor.display(engine);
    room1.drawSouthEntranceWall(engine);
    pushMatrix();
    translate(0, 0, -(roomSpacing + 8));
    room2.displayShellOnly(engine);
    popMatrix();
  } else {
    room2.display(engine);
    room2SouthDoor.display(engine);
    room2.drawNorthClosedWall(engine);
    pushMatrix();
    translate(0, 0, roomSpacing + 8);
    room1.displayShellOnly(engine);
    popMatrix();
  }

  float x = engine.camX, z = engine.camZ;
  activePainting = first ? room1.getActivePainting(x, z) : room2.getActivePainting(x, z);
  activeStatue = first ? room1.getActiveStatue(x, z) : room2.getActiveStatue(x, z);
  activeDoorway = first ? room1NorthDoor : room2SouthDoor;
  float doorZ = first ? -600 : 600;
  if (!activeDoorway.isVisitorNearArchway(x, z) || !engine.inView(x, z, 0, engine.camY, doorZ)) activeDoorway = null;
  activeRoomTitle = first ? room1.getRoomTitle() : room2.getRoomTitle();
  activeCurators = first ? room1.getCuratorNames() : room2.getCuratorNames();
  s1 = first ? room1.getWestFloorStatue() : room2.getWestFloorStatue();
  s2 = first ? room1.getEastFloorStatue() : room2.getEastFloorStatue();
  currentLight = first ? room1.getRoomLight() : room2.getRoomLight();

  // 4. Draw 2D Curator HUD (displays activeStatue if closer, or activePainting)
  engine.drawHUD(currentRoomId, activeRoomTitle, activeCurators, activePainting, activeStatue, activeDoorway, s1, s2, currentLight);
}

void keyPressed() {
  engine.handleKeyPressed(key, keyCode);

  GalleryLight activeLight = (currentRoomId == 1) ? room1.getRoomLight() : room2.getRoomLight();
  if (activeLight != null) {
    if (key == 'l' || key == 'L') {
      activeLight.cyclePreset();
      engine.beginLightFade(activeLight);
      engine.showToast("Light Preset -> " + activeLight.getFormattedSummary(), 140);
    } else if (key == 'i' || key == 'I') {
      engine.cycleSpotColor();
      engine.showToast("Spot color -> " + engine.getSpotlightSummary(), 110);
    } else if (key == '[' || key == '-') {
      activeLight.adjustIntensity(-0.05f);
      engine.showToast("Dimmed Light -> " + activeLight.getFormattedSummary(), 110);
    } else if (key == ']' || key == '=' || key == '+') {
      activeLight.adjustIntensity(0.05f);
      engine.showToast("Brightened Light -> " + activeLight.getFormattedSummary(), 110);
    }
  }

  if (key == ',' || key == '<') {
    engine.adjustSpotSpread(-2.0f);
    engine.showToast("Spot Spread -> " + engine.getSpotlightSummary(), 110);
  } else if (key == '.' || key == '>') {
    engine.adjustSpotSpread(2.0f);
    engine.showToast("Spot Spread -> " + engine.getSpotlightSummary(), 110);
  }

  if (key == '1') {
    currentRoomId = 1;
    engine.teleportVisitor(0, 260, -HALF_PI, "Entered " + room1.getRoomTitle());
  } else if (key == '2') {
    currentRoomId = 2;
    engine.teleportVisitor(0, 260, -HALF_PI, "Entered " + room2.getRoomTitle());
  }
}

void keyReleased() {
  if (key == 'l' || key == 'L') lightKeyHeld = false;
  engine.handleKeyReleased(key, keyCode);
}

void mouseDragged() {
  engine.handleMouseDragged();
}

void mousePressed() {
  engine.handleMousePressed();
}

void mouseReleased() {
  engine.handleMouseReleased();
}
