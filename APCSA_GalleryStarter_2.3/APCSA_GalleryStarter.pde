// ============================================================================
// 百骸机生 | Biomorphic Mechanisms — Single-room Virtual Gallery
// Preserves the original GalleryEngine / Painting / Statue class structure.
// ============================================================================

GalleryEngine engine;

// Room 1 contains the new exhibit; room 2 remains null for single-room mode.
Room1_Mythology room1;
Room2_StudentTemplate room2;

// Legacy doorway references retained for compatibility with the starter layout.
Doorway room1NorthDoor;
Doorway room2SouthDoor;

// Current active room number (1 or 2)
int currentRoomId = 1;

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

  println("[APCSA Gallery] Running as a single-room exhibition.");
  room2 = null;

  room1NorthDoor = null;

  room2SouthDoor = null;

  println("[APCSA Gallery] Setup complete! Walk near the artworks and floor sculptures to explore the first gallery.");
}

void draw() {
  // 1. Update visitor movement & check wall + statue pedestal collision
  engine.updateCamera(currentRoomId, room1, room2);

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

  // 3. Render the active room.
  if (currentRoomId == 1) {
    // Draw Room 1 at local (0, 0, 0)
    room1.display(engine);
    room1.drawSouthEntranceWall(engine);
    room1.drawNorthClosedWall(engine);

    room1.selectVisibleExhibit(engine.camX, engine.camZ, engine.yaw, 90.0f, engine);
    activePainting = engine.getSelectedPainting();
    activeStatue = engine.getSelectedStatue();
    activeRoomTitle = room1.getRoomTitle();
    activeCurators = room1.getCuratorNames();
    s1 = room1.getWestFloorStatue();
    s2 = room1.getEastFloorStatue();
    currentLight = room1.getRoomLight();

    activeDoorway = null;

  }

  // 4. Draw 2D Curator HUD (displays activeStatue if closer, or activePainting)
  engine.drawHUD(currentRoomId, activeRoomTitle, activeCurators, activePainting, activeStatue, activeDoorway, s1, s2, currentLight);
}

void keyPressed() {
  engine.handleKeyPressed(key, keyCode);

  GalleryLight activeLight = room1.getRoomLight();
  if (activeLight != null) {
    if (key == 'l' || key == 'L') {
      activeLight.cyclePreset();
      engine.showToast("Light Preset -> " + activeLight.getFormattedSummary(), 140);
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

  if (key == '1' || key == '2') {
    currentRoomId = 1;
    engine.teleportVisitor(0, 260, -HALF_PI, "Entered " + room1.getRoomTitle());
  }
}

void keyReleased() {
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
