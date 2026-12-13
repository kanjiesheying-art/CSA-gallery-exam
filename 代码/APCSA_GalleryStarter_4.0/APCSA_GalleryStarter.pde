// ============================================================================
// AP CSA (Units 1-3) + AP 2D Art — Virtual Museum Starter Project
// Main Sketch: Teacher Integration, Wall Paintings, 3D Floor Statues & Doorways
// ============================================================================

GalleryEngine engine;
Museum museum;
final VisitorLook look = new VisitorLook();
boolean modern = true;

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
  // Set -Dchord.large=true for a 1440 x 900 presentation window.
  if (Boolean.getBoolean("chord.large")) size(1440,900,P3D);
  else size(1280,800,P3D);
  smooth(2);
}

void setup() {
  surface.setTitle("Chord Museum 2.1   /   AP CSA + AP 2D Art");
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

  museum = new Museum();
  museum.collection.uploadExhibits();
  museum.enter();
  frameRate(60);
  println("[APCSA Gallery] Setup complete! Look at a nearby exhibit to read its label.");
}

// Let Processing pace the frame loop. Waiting for another vertical blank on
// slightly late frames can otherwise cap the entire east gallery at 30 Hz.
// This affects only this sketch's OpenGL context, never the system driver.
void configureFramePacing() {
  if (Boolean.getBoolean("chord.vsync")) return;
  PGL context=beginPGL();
  try {
    if(context instanceof PJOGL) ((PJOGL)context).gl.setSwapInterval(0);
  } catch (RuntimeException unsupported) {
    println("Using the renderer's default swap interval.");
  } finally {
    endPGL();
  }
}

void draw() {
  if(frameCount==1) configureFramePacing();
  look.capture();
  if (modern) museum.display();
  else drawClassroom();
}

void drawClassroom() {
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
  if (keyEvent != null && keyEvent.isAutoRepeat() && "VvFfPpHhMmGgTtIiLl01234Cc \t".indexOf(key)>=0) return;
  if (key == TAB) { look.toggle(); return; }
  if (key == 'v' || key == 'V') {
    museum.leave();
    modern = !modern;
    engine.releaseMovementKeys();
    currentRoomId = 1;
    if (modern) museum.enter();
    else engine.teleportVisitor(0,525,-HALF_PI,"Classroom");
    return;
  }
  if (modern) museum.handle(key,keyCode);
  engine.handleKeyPressed(key, keyCode);
  if (modern) return;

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

void mouseMoved() { look.motion(mouseX, mouseY); }

void mouseDragged() { mouseMoved(); }

void mousePressed() {
  if (look.paused) look.toggle();
}

void mouseWheel(processing.event.MouseEvent event) {
  if(modern && museum.photo) museum.zoom(event.getCount());
}

void focusLost() {
  super.focusLost();
  look.release();
  lightKeyHeld=false;
  if(museum!=null) museum.tour.cancel();
  if (engine != null) engine.stopInput();
}
