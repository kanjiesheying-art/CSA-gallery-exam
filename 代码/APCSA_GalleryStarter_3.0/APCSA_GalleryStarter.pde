// ============================================================================
// AP CSA (Units 1-3) + AP 2D Art — Virtual Museum Starter Project
// Main Sketch: Teacher Integration, Wall Paintings, 3D Floor Statues & Doorways
// ============================================================================

GalleryEngine engine;

// Student Room Objects (Each team writes one Room class)
Room1_Mythology room1;
Room2_StudentTemplate room2;

// Teacher's Doorway Objects connecting Room 1 <-> Room 2
Doorway room1NorthDoor;
Doorway room2SouthDoor;

// Current active room number (1 or 2)
int currentRoomId = 1;
final float roomSpacing = 1208.0f;
boolean lightKeyHeld = false;

void settings() {
  size(1440, 900, P3D);
  smooth(4);
}

void setup() {
  surface.setTitle("AP CSA & AP 2D Art — Virtual Gallery Starter (Paintings + 3D Statues)");
  println("[APCSA Gallery] Initializing GalleryEngine...");

  engine = new GalleryEngine(this);
  engine.camZ = 525;

  println("[APCSA Gallery] Loading Room 1 (Biomorphic Mechanisms)...");
  room1 = new Room1_Mythology(engine);

  println("[APCSA Gallery] Loading Room 2 (Steampunk)...");
  room2 = new Room2_StudentTemplate(engine);

  room1NorthDoor = new Doorway(
    "NORTH",
    1,
    2,
    room2.getRoomTitle(),
    0.0f,
    470.0f,
    -HALF_PI
  );

  room2SouthDoor = new Doorway(
    "SOUTH",
    2,
    1,
    room1.getRoomTitle(),
    0.0f,
    -470.0f,
    HALF_PI
  );

  frameRate(60);
  println("[APCSA Gallery] Setup complete! Look at a nearby exhibit to read its label.");
}

void draw() {
  // 1. Update visitor movement & check wall + statue pedestal collision
  currentRoomId = engine.updateCamera(currentRoomId, room1, room2);
  if (currentRoomId == 1 || engine.canSeeDoor(600)) room1.getRoomLight().tracks.updateStudyShadows();
  engine.begin3DScene();
  boolean first = currentRoomId == 1;
  pushMatrix();
  if (!first) translate(0, 0, roomSpacing);
  if (first || engine.canSeeDoor(600)) {
    room1.display(engine);
    room1NorthDoor.display(engine);
    room1.drawSouthEntranceWall(engine);
  }
  translate(0, 0, -roomSpacing);
  if (!first || engine.canSeeDoor(-600)) {
    room2.display(engine);
    room2SouthDoor.displaySign(engine);
    room2.drawNorthClosedWall(engine);
  }
  popMatrix();

  float x = engine.camX, z = engine.camZ;
  Painting activePainting = first ? room1.getActivePainting(x, z) : room2.getActivePainting(x, z);
  Statue activeStatue = first ? room1.getActiveStatue(x, z) : room2.getActiveStatue(x, z);
  Doorway activeDoorway = first ? room1NorthDoor : room2SouthDoor;
  float doorZ = first ? -600 : 600;
  if (!activeDoorway.isVisitorNearArchway(x, z) || !engine.inView(x, z, 0, engine.camY, doorZ)) activeDoorway = null;
  String activeRoomTitle = first ? room1.getRoomTitle() : room2.getRoomTitle();
  String activeCurators = first ? room1.getCuratorNames() : room2.getCuratorNames();
  Statue s1 = first ? room1.getWestFloorStatue() : room2.getWestFloorStatue();
  Statue s2 = first ? room1.getEastFloorStatue() : room2.getEastFloorStatue();
  GalleryLight currentLight = first ? room1.getRoomLight() : room2.getRoomLight();

  // 4. Draw 2D Curator HUD (displays activeStatue if closer, or activePainting)
  engine.drawHUD(currentRoomId, activeRoomTitle, activeCurators, activePainting, activeStatue, activeDoorway, s1, s2, currentLight);
}

void keyPressed() {
  engine.handleKeyPressed(key, keyCode);

  GalleryLight activeLight = (currentRoomId == 1) ? room1.getRoomLight() : room2.getRoomLight();
  if (activeLight != null) {
    if (key == 'i' || key == 'I' || key == 'l' || key == 'L') {
      if (lightKeyHeld) return;
      lightKeyHeld = true;
      activeLight.cyclePreset();
      engine.showLightToast(activeLight, "Light preset", 140);
    } else if (key == '[' || key == '-') {
      activeLight.adjustIntensity(-0.05f);
      engine.showLightToast(activeLight, "Brightness", 110);
    } else if (key == ']' || key == '=' || key == '+') {
      activeLight.adjustIntensity(0.05f);
      engine.showLightToast(activeLight, "Brightness", 110);
    }
  }

  if (key == '1') {
    currentRoomId = 1;
    engine.teleportVisitor(0, 260, -HALF_PI, "Teleported to " + room1.getRoomTitle());
  } else if (key == '2') {
    currentRoomId = 2;
    engine.teleportVisitor(0, 260, -HALF_PI, "Teleported to " + room2.getRoomTitle());
  }
}

void keyReleased() {
  if (key == 'i' || key == 'I' || key == 'l' || key == 'L') lightKeyHeld = false;
  engine.handleKeyReleased(key, keyCode);
}

void mouseDragged() {
  engine.handleMouseDragged();
}

void focusLost() {
  super.focusLost();
  if (engine != null) engine.releaseMovementKeys();
}
