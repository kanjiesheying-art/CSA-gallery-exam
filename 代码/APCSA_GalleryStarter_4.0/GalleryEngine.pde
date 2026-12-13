// ============================================================================
// GalleryEngine.pde — Teacher-Provided 3D & HUD Engine (Paintings + 3D Statues)
// ============================================================================

import java.awt.image.BufferedImage;
import java.io.File;
import java.util.Iterator;
import javax.imageio.ImageIO;
import javax.imageio.ImageReadParam;
import javax.imageio.ImageReader;
import javax.imageio.stream.ImageInputStream;

class GalleryEngine {
  private static final long MAX_OBJ_FILE_BYTES = 20L * 1024L * 1024L;
  private static final int MAX_TEXTURE_DIMENSION = 2560;
  static final float STUDY_MODEL_SIZE = 115.0f;
  PApplet app;
  PFont uiFont;

  // Visitor camera state
  float elevation;
  public float camX = 0.0f;
  private static final float STANDING_EYE_Y = -15.0f;
  public float camY = STANDING_EYE_Y;
  public float camZ = 300.0f;
  public float yaw = -HALF_PI; // Facing North (-Z)
  public float pitch = 0.0f;

  // Speeds are in gallery units per second. Walking forward keeps the original 60 fps pace.
  private static final float WALK_SPEED = 300.0f, STRAFE_SPEED = 255.0f, BACK_SPEED = 216.0f;
  private static final float WALK_ACCEL = 1200.0f, WALK_BRAKE = 2000.0f;
  private static final float TURN_SPEED = 1.92f, TURN_ACCEL = 14.0f, TURN_BRAKE = 24.0f;
  private final boolean[] heldKeys = new boolean[128]; // Letter and arrow keys have separate slots.
  private float velocityX, velocityZ, turnRate;
  private static final float JUMP_SPEED = 370, GRAVITY = 1000;
  private static final float SLIDE_DRAG = 290, SLIDE_STOP_SPEED = 12;
  private static final float SLIDE_PUSH_SECONDS = 0.12f, SLIDE_PUSH_FACTOR = 1.35f;
  private float slidePushLeft;
  private float jumpHeight, upwardSpeed, eyeDrop;
  private boolean sliding, airborne, slideJump, jumpRequested;
  private boolean crouched, stairLaunch;
  private int vaultSide;
  private float pendingMouseYaw, pendingMousePitch;
  private int lastWalkMillis;

  // UI toggles & transition toast banner
  private boolean showCuratorCard = true;
  private boolean showControlsHelp = true;
  private GalleryHUD hud;
  private SteamPlacard placard;
  private int plaqueRoomId;
  private GalleryLight toastLight;
  private String lightAction;
  private String toastMessage = "";
  private int toastTimer = 0;
  private GalleryLight activeRoomLight = new GalleryLight();
  private PMatrix3D roomView = new PMatrix3D();
  private StudyFittings studyFittings;
  private PImage underConstructionSignTex;

  public GalleryEngine(PApplet app) {
    this.app = app;
    lastWalkMillis = app.millis();
    hud = new GalleryHUD();
    placard = new SteamPlacard();
    this.uiFont = app.createFont("Microsoft YaHei UI", 18, true);
    app.textFont(this.uiFont);
    app.textureMode(NORMAL);
    studyFittings = new StudyFittings();
  }

  // --------------------------------------------------------------------------
  // 1. CAMERA & MOVEMENT CONTROLLER
  // --------------------------------------------------------------------------
  public synchronized int updateCamera(int roomId, Room1_Mythology room1, Room2_StudentTemplate room2) {
    int now = app.millis();
    float elapsed = constrain((now - lastWalkMillis) * 0.001f, 0, 0.1f);
    lastWalkMillis = now;
    if (toastTimer > 0) toastTimer--;
    if (elapsed == 0) return roomId;

    float forward = (heldKeys['W'] || heldKeys[UP] ? 1 : 0) - (heldKeys['S'] || heldKeys[DOWN] ? 1 : 0);
    float side = (heldKeys['D'] ? 1 : 0) - (heldKeys['A'] ? 1 : 0);
    int turn = (heldKeys[RIGHT] ? 1 : 0) - (heldKeys[LEFT] ? 1 : 0);
    float length = sqrt(forward * forward + side * side);
    if (length > 0) {
      forward /= length;
      side /= length;
    }
    float pace = lerp(STRAFE_SPEED, forward < 0 ? BACK_SPEED : WALK_SPEED, forward * forward);

    if (crouched) pace *= 0.46f;

    // Small steps keep collisions and the shared doorway consistent on slower frames.
    int steps = ceil(elapsed * 120);
    float dt = elapsed / steps;
    for (int i = 0; i < steps; i++) {
      updateLook(turn, dt);
      float facingX = cos(yaw), facingZ = sin(yaw);
      float targetX = (forward * facingX - side * facingZ) * pace;
      float targetZ = (forward * facingZ + side * facingX) * pace;
      if (jumpRequested && !airborne) {
        airborne = true;
        crouched = false;
        stairLaunch = modern && museum.plan.onStairs(camX,camZ);
        slideJump = sliding;
        upwardSpeed = JUMP_SPEED;
        sliding = false;
      }
      jumpRequested = false;

      float previousX = velocityX, previousZ = velocityZ;
      if (sliding) {
        advanceSlide(dt);
      } else if (!airborne || (!slideJump && length > 0)) {
        steerWalk(targetX, targetZ, dt);
      }
      float oldSurface = elevation;
      moveWithinRoom(previousX, previousZ, dt, roomId, room1, room2);
      // Feet follow a ballistic path in world space even when the step below moves.
      if (airborne) jumpHeight += oldSurface - elevation;
      if (sliding && !hasSlideMomentum()) {
        sliding = false;
        velocityX = velocityZ = 0;
      }
      updateEyeHeight(dt);

      if (modern) continue;
      if (roomId == 1 && room1.isEnteringNorthDoor(camX, camZ)) {
        camZ += roomSpacing;
        roomId = 2;
      } else if (roomId == 2 && room2.isEnteringSouthDoor(camX, camZ)) {
        camZ -= roomSpacing;
        roomId = 1;
      }
    }
    return roomId;
  }

  private void updateLook(int turn, float dt) {
    float rateChange = (turn == 0 || turn * turnRate < 0 ? TURN_BRAKE : TURN_ACCEL) * dt;
    float previousRate = turnRate;
    turnRate += constrain(turn * TURN_SPEED - turnRate, -rateChange, rateChange);
    yaw += (previousRate + turnRate) * 0.5f * dt;

    // Apply the full mouse angle with a short filter (95% within 40 ms).
    float decay = exp(-75.0f * dt);
    float yawLeft = pendingMouseYaw * decay, pitchLeft = pendingMousePitch * decay;
    if (abs(yawLeft) < 0.00001f) yawLeft = 0;
    if (abs(pitchLeft) < 0.00001f) pitchLeft = 0;
    yaw += pendingMouseYaw - yawLeft;
    pitch += pendingMousePitch - pitchLeft;
    pendingMouseYaw = yawLeft;
    pendingMousePitch = pitchLeft;
  }

  private boolean hasSlideMomentum() {
    return velocityX * velocityX + velocityZ * velocityZ > SLIDE_STOP_SPEED * SLIDE_STOP_SPEED;
  }

  private void startSlide() {
    float speed = sqrt(velocityX * velocityX + velocityZ * velocityZ);
    float forwardSpeed = velocityX * cos(yaw) + velocityZ * sin(yaw);
    // Include forward diagonals. Sideways and backward slides coast from the outset.
    slidePushLeft = forwardSpeed > 0.5f * speed ? SLIDE_PUSH_SECONDS : 0;
    sliding = true;
  }

  private void advanceSlide(float dt) {
    float speed = sqrt(velocityX * velocityX + velocityZ * velocityZ);
    if (speed == 0) return;
    float pushTime = min(dt, slidePushLeft);
    float nextSpeed = speed;
    if (pushTime > 0) {
      nextSpeed = min(WALK_SPEED * SLIDE_PUSH_FACTOR,
                      speed * pow(SLIDE_PUSH_FACTOR, pushTime / SLIDE_PUSH_SECONDS));
      slidePushLeft -= pushTime;
    }
    // Apply friction for any portion of this step after the push ends.
    nextSpeed = max(0, nextSpeed - SLIDE_DRAG * (dt - pushTime));
    velocityX *= nextSpeed / speed;
    velocityZ *= nextSpeed / speed;
  }

  private void updateEyeHeight(float dt) {
    if (airborne) {
      jumpHeight += upwardSpeed * dt - 0.5f * GRAVITY * dt * dt;
      upwardSpeed -= GRAVITY * dt;
      if (jumpHeight <= 0) {
        jumpHeight = upwardSpeed = 0;
        airborne = slideJump = stairLaunch = false;
      }
    }
    float targetDrop = sliding ? 68 : crouched ? 49 : 0;
    eyeDrop = lerp(eyeDrop, targetDrop, 1 - exp(-16 * dt));
    camY = STANDING_EYE_Y - elevation + eyeDrop - jumpHeight;
  }

  private void steerWalk(float targetX, float targetZ, float dt) {
    float changeX = targetX - velocityX, changeZ = targetZ - velocityZ;
    float change = sqrt(changeX * changeX + changeZ * changeZ);
    // Brake more firmly than we start, including the first half of a reversal.
    boolean slowing = velocityX * changeX + velocityZ * changeZ < 0;
    float maxChange = (airborne ? (stairLaunch ? 1100 : 320) : (slowing ? WALK_BRAKE : WALK_ACCEL)) * dt;
    if (change > maxChange) {
      velocityX += changeX * (maxChange / change);
      velocityZ += changeZ * (maxChange / change);
    } else {
      velocityX = targetX;
      velocityZ = targetZ;
    }

  }

  private void moveWithinRoom(float previousX, float previousZ, float dt, int roomId,
                              Room1_Mythology room1, Room2_StudentTemplate room2) {
    float nextX = camX + (previousX + velocityX) * 0.5f * dt;
    float nextZ = camZ + (previousZ + velocityZ) * 0.5f * dt;
    if (modern) {
      MuseumPlan plan = museum.plan;
      if (crossStairRail(plan,nextX,nextZ,dt)) return;
      if (nextX != camX) {
        if (canMove(plan,nextX,camZ)) camX = nextX;
        else velocityX = 0;
      }
      if (nextZ != camZ) {
        if (canMove(plan,camX,nextZ)) camZ = nextZ;
        else velocityZ = 0;
      }
      elevation = plan.heightAt(camX,camZ,elevation);
      return;
    }
    if (nextX != camX) {
      if (roomId == 1 ? room1.canMoveTo(nextX, camZ) : room2.canMoveTo(nextX, camZ)) camX = nextX;
      else velocityX = 0;
    }
    if (nextZ != camZ) {
      if (roomId == 1 ? room1.canMoveTo(camX, nextZ) : room2.canMoveTo(camX, nextZ)) camZ = nextZ;
      else velocityZ = 0;
    }
  }

  // Only a jump started on a tread can clear the side guard. Between its
  // two collision limits carry the player all the way to a valid landing.
  private boolean crossStairRail(MuseumPlan plan,float nextX,float nextZ,float dt) {
    if (vaultSide == 0) {
      if (!stairLaunch || jumpHeight < 9 || upwardSpeed < -170 ||
          !plan.onStairs(camX,camZ) || camZ < MuseumPlan.TOP + 75) return false;
      if (nextX <= MuseumPlan.STAIR_L + MuseumPlan.RADIUS + 5) vaultSide = -1;
      else if (nextX >= MuseumPlan.STAIR_R - MuseumPlan.RADIUS - 5) vaultSide = 1;
      else return false;
    }
    float rail = vaultSide < 0 ? MuseumPlan.STAIR_L : MuseumPlan.STAIR_R;
    velocityX = vaultSide * max(250, vaultSide * velocityX);
    camX += velocityX * dt;
    camZ=constrain(nextZ,MuseumPlan.TOP+75,MuseumPlan.FOOT);
    if ((camX-rail)*vaultSide >= 0) elevation = 0;
    else elevation=plan.heightAt(camX,camZ,elevation);
    if ((camX-rail)*vaultSide >= MuseumPlan.RADIUS+6) {
      vaultSide = 0;
      stairLaunch = false;
    }
    return true;
  }

  private boolean canMove(MuseumPlan plan,float x,float z) {
    if (airborne && elevation == 0 && jumpHeight + 155 > MuseumPlan.RISE-44) {
      float dx=max(abs(x)-320,0), dz=max(abs(z)-290,0);
      if (dx*dx+dz*dz > sq(210-MuseumPlan.RADIUS)) return false;
    }
    return plan.canStep(x,z,elevation);
  }

  public synchronized void stopInput() {
    java.util.Arrays.fill(heldKeys, false);
    velocityX = velocityZ = turnRate = 0;
    sliding = jumpRequested = false;
    clearMouse();
  }

  private void resetMotion() {
    crouched = stairLaunch = false;
    vaultSide = 0;
    velocityX = velocityZ = turnRate = 0;
    jumpHeight = upwardSpeed = eyeDrop = 0;
    slidePushLeft = 0;
    sliding = airborne = slideJump = jumpRequested = false;
    camY = STANDING_EYE_Y - elevation;
    pendingMouseYaw = pendingMousePitch = 0;
    lastWalkMillis = app.millis();
  }

  public synchronized void releaseMovementKeys() {
    java.util.Arrays.fill(heldKeys, false);
    resetMotion();
  }

  public synchronized void teleportVisitor(float newX, float newZ, float newYaw, String bannerText) {
    elevation = 0;
    resetMotion();
    this.camX = newX;
    this.camZ = newZ;
    this.yaw = newYaw;
    this.pitch = 0.0f;
    showToast(bannerText, 150);
  }

  // Preserves visitor's exact look angle (yaw & pitch) when walking continuously through an open doorway!
  public boolean inView(float visitorX, float visitorZ, float x, float y, float z) {
    float dx = x - visitorX, dy = y - camY, dz = z - visitorZ;
    float alongView = (dx * cos(yaw) + dz * sin(yaw)) * cos(pitch) + dy * sin(pitch);
    return alongView >= 0.866f * sqrt(dx * dx + dy * dy + dz * dz); // 30 degrees
  }

  // Conservative horizontal frustum test for the whole archway. Accounting for
  // its width/height and maximum camera pitch keeps the far room visible at the sill.
  public boolean canSeeDoor(float doorZ) {
    float dx = -camX, dz = doorZ-camZ;
    float ahead = dx*cos(yaw) + dz*sin(yaw);
    float sideways = abs(dz*cos(yaw) - dx*sin(yaw));
    float halfAngle = atan(tan(PI/6) * width/height / cos(0.45f)) + 0.12f;
    return ahead > -175 && sideways*cos(halfAngle) - ahead*sin(halfAngle) < 175;
  }

  public void showToast(String bannerText, int durationFrames) {
    toastLight = null;
    lightAction = null;
    this.toastMessage = bannerText;
    this.toastTimer = durationFrames;
  }

  public void showLightToast(GalleryLight light, String action, int durationFrames) {
    toastLight = light;
    lightAction = action;
    toastMessage = null;
    toastTimer = durationFrames;
  }

  public void begin3DScene() {
    background(24, 22, 20);
    perspective(modern ? radians(museum.fieldOfView) : PI/3, (float)width/height, 4, modern ? 15000 : 4500);

    float lookX = camX + cos(yaw) * cos(pitch) * 100.0f;
    float lookY = camY + sin(pitch) * 100.0f;
    float lookZ = camZ + sin(yaw) * cos(pitch) * 100.0f;
    camera(camX, camY, camZ, lookX, lookY, lookZ, 0, 1, 0);

  }

  public void applyRoomLight(GalleryLight light) {
    if (light == null) return;
    getMatrix(roomView);
    light.updateFade();
    this.activeRoomLight = light;
    enableActiveRoomOpenGLLights();
    if(!modern) light.tracks.drawFixtures(light);
  }

  private void enableActiveRoomOpenGLLights() {
    noLights();
    GalleryLight light = (this.activeRoomLight != null) ? this.activeRoomLight : new GalleryLight();
    float mult = light.getIntensity();

    pushMatrix();
    setMatrix(roomView);
    if(modern) {
      museum.tracks.models(light,null);
      popMatrix();
      return;
    }
    ambientLight(light.getAmbientRed() * mult * 0.84f, light.getAmbientGreen() * mult * 0.84f,
                 light.getAmbientBlue() * mult * 0.84f);
    directionalLight(56 * mult, 53 * mult, 48 * mult, 0.25f, 0.8f, -0.35f);
    light.tracks.enableSpots(light);
    popMatrix();
  }

  // --------------------------------------------------------------------------
  // 2. ARCHITECTURE & DOORWAY RENDERING
  // --------------------------------------------------------------------------
  public void drawStandardRoomWalls(boolean northDoorOpen, boolean southDoorOpen) {
    drawStandardRoomWalls(northDoorOpen, southDoorOpen, color(146, 94, 72),
      color(92, 68, 48), color(234, 227, 212), color(230, 223, 208));
  }

  public void drawStandardRoomWalls(boolean northDoorOpen, boolean southDoorOpen,
      int floorColor, int ceilingColor, int sideWallColor, int endWallColor) {
    float floorY = 130.0f;

    noStroke();

    activeRoomLight.tracks.drawSurfaces(activeRoomLight, floorColor, ceilingColor, sideWallColor, endWallColor, roomView);
    enableActiveRoomOpenGLLights();

    fill(106, 110, 114);
    pushMatrix(); translate(-498, floorY - 12, 0); box(6, 24, 1200); popMatrix();
    pushMatrix(); translate(498, floorY - 12, 0);  box(6, 24, 1200); popMatrix();
    drawCornerPilaster(-494, -594);
    drawCornerPilaster(494, -594);
    drawCornerPilaster(-494, 594);
    drawCornerPilaster(494, 594);
  }

  private void drawCornerPilaster(float px, float pz) {
    fill(102, 106, 110);
    pushMatrix();
    translate(px, -60, pz);
    box(18, 380, 18);
    popMatrix();
  }

  // A shallow parabolic rib with a narrow flange and a bracket at either end.
  public void drawIronRib(int z) {
    drawIronRib(z, color(64,73,72), color(119,101,73), color(65,72,69));
  }

  public void drawIronRib(int z, int web, int flange, int bracket) {
    drawIronRib(z,web,flange,bracket,null);
  }

  private void drawIronRib(int z, int web, int flange, int bracket, PShape bevelledFlange) {
    pushMatrix();
    translate(0, 0, z);
    noStroke();
    for (int x = -492; x < 492; x += 82) {
      int nextX = x + 82;
      float y = -240 + 80 * sq(x / 492.0f);
      float nextY = -240 + 80 * sq(nextX / 492.0f);
      float span = dist(x, y, nextX, nextY);
      pushMatrix();
      translate((x + nextX) / 2.0f, (y + nextY) / 2.0f, 0);
      rotateZ(atan2(nextY - y, nextX - x));
      fill(web);
      box(span + 1, 12, 10);
      translate(0, 6, 0);
      fill(flange);
      if (bevelledFlange == null) {
        box(span + 1, 3, 19);
      } else {
        scale((span+1)/83,1,1);
        shape(bevelledFlange);
      }
      popMatrix();
    }
    for (int side = -1; side <= 1; side += 2) {
      pushMatrix();
      translate(side * 493, -150, 0);
      fill(bracket);
      box(14, 40, 28);
      popMatrix();
    }
    popMatrix();
  }

  public void drawRivetStrip(int x) {
    pushMatrix();
    translate(x, 128.8f, 0);
    fill(77, 77, 69);
    box(8, 1.4f, 1180);
    fill(170, 141, 95);
    for (int z = -560; z <= 560; z += 40) {
      pushMatrix();
      translate(0, -0.9f, z);
      rotateY(QUARTER_PI);
      box(3.1f, 0.9f, 3.1f);
      popMatrix();
    }
    popMatrix();
  }

  public void drawStudyCeiling() {
    pushStyle();
    activeRoomLight.tracks.enableSteelLight(activeRoomLight);
    specular(82,85,90);
    shininess(35);
    for (int z=-560; z<=560; z+=140) drawCeilingBeam(z);
    for (int z=-360; z<=360; z+=360) drawIronRib(z,#535A61,#535A61,#535A61,studyFittings.ribFlange);
    popStyle();
    enableActiveRoomOpenGLLights();
  }

  public void drawCeilingBeam(float zPos) {
    noStroke();
    fill(#BABEC2);
    pushMatrix();
    translate(0, -242, zPos);
    shape(studyFittings.ceilingBeam);
    popMatrix();

    fill(#BABEC2);
    pushMatrix();
    translate(0, -233, zPos);
    box(996, 3, 6);
    popMatrix();
  }

  public void drawFloorMedallion(float xPos, float zPos) {
    noStroke();
    fill(112, 114, 116);
    pushMatrix();
    translate(xPos, 129.2f, zPos);
    box(130, 1.5f, 130);
    popMatrix();

    fill(222, 216, 204);
    pushMatrix();
    translate(xPos, 128.6f, zPos);
    box(86, 1.5f, 86);
    popMatrix();

    fill(134, 62, 54);
    pushMatrix();
    translate(xPos, 128.0f, zPos);
    rotateY(QUARTER_PI);
    box(42, 1.5f, 42);
    popMatrix();
  }

  public void drawUnderConstructionSign(String headline, String subtitle) {
    if (this.underConstructionSignTex == null) {
      PGraphics pg = app.createGraphics(640, 280);
      pg.beginDraw();
      pg.background(32, 30, 28);
      pg.stroke(214, 174, 72);
      pg.strokeWeight(8);
      pg.noFill();
      pg.rect(10, 10, 620, 260, 8);
      pg.noStroke();
      pg.fill(214, 168, 52);
      for (int x = 22; x < 610; x += 42) {
        pg.rect(x, 22, 22, 10);
        pg.rect(x, 248, 22, 10);
      }
      pg.textFont(this.uiFont);
      pg.textAlign(CENTER, CENTER);
      pg.fill(250, 224, 138);
      pg.textSize(34);
      pg.text(headline, 320, 118);
      pg.fill(214, 208, 196);
      pg.textSize(18);
      pg.text(subtitle, 320, 184);
      pg.endDraw();
      this.underConstructionSignTex = pg.get();
    }

    float floorY = 130.0f;
    noStroke();

    fill(92, 96, 102);
    pushMatrix();
    translate(0, floorY - 7, 0);
    box(210, 14, 64);
    popMatrix();

    fill(74, 58, 34);
    pushMatrix();
    translate(-84, floorY - 75, 0);
    box(10, 136, 10);
    popMatrix();

    pushMatrix();
    translate(84, floorY - 75, 0);
    box(10, 136, 10);
    popMatrix();

    fill(64, 48, 26);
    pushMatrix();
    translate(0, floorY - 128, 0);
    box(248, 116, 10);
    popMatrix();

    fill(204, 168, 76);
    pushMatrix();
    translate(0, floorY - 128, 0);
    box(240, 108, 12);
    popMatrix();

    drawTexturedQuad(this.underConstructionSignTex, 0, floorY - 128, 6.8f, 232, 100, 0);
    drawTexturedQuad(this.underConstructionSignTex, 0, floorY - 128, -6.8f, 232, 100, PI);
  }

  public void drawDoorwayArchOnWall(String wallSide, PImage lintelSign) {
    float zWall = wallSide.equals("NORTH") ? -598.0f : 598.0f;

    noStroke();
    // Pietra Serena Left & Right Doorway Jambs (Opening in center is completely see-through!)
    fill(98, 102, 108);
    pushMatrix();
    translate(-102, 5, zWall);
    box(24, 250, 26);
    popMatrix();

    pushMatrix();
    translate(102, 5, zWall);
    box(24, 250, 26);
    popMatrix();

    // Carved Stone Entablature Lintel above Doorway
    fill(88, 92, 98);
    pushMatrix();
    translate(0, -128, zWall);
    box(236, 26, 30);
    popMatrix();

    // Marble threshold sill on the floor between the two rooms
    fill(196, 190, 178);
    pushMatrix();
    translate(0, 129.0f, zWall);
    box(190, 3, 28);
    popMatrix();

    if (lintelSign != null) {
      float signZ = wallSide.equals("NORTH") ? -582.0f : 582.0f;
      float rotY = wallSide.equals("NORTH") ? 0.0f : PI;
      drawTexturedQuad(lintelSign, 0, -162, signZ, 230, 34, rotY);
    }
  }

  public void drawClosedDoorwayPanel(String wallSide, String label) {
    float zWall = wallSide.equals("NORTH") ? -598.0f : 598.0f;
    noStroke();
    fill(102, 106, 112);
    pushMatrix();
    translate(-102, 5, zWall);
    box(24, 250, 18);
    popMatrix();

    pushMatrix();
    translate(102, 5, zWall);
    box(24, 250, 18);
    popMatrix();

    pushMatrix();
    translate(0, -128, zWall);
    box(236, 24, 22);
    popMatrix();

    fill(198, 190, 176);
    pushMatrix();
    translate(0, 5, zWall);
    box(184, 246, 8);
    popMatrix();
  }

  // --------------------------------------------------------------------------
  // 3. 3D STATUE & PEDESTAL RENDERING (Supports .obj models & marble styles)
  // --------------------------------------------------------------------------
  public void loadNormalizedObjStatue(Statue statue, String objFileName) {
    loadNormalizedObjStatue(statue, objFileName, false);
  }

  public void loadNormalizedObjStatue(Statue statue, String objFileName, boolean batchTriangles) {
    File f = new File(app.dataPath(objFileName));
    if (!f.exists()) return;
    if (f.length() > MAX_OBJ_FILE_BYTES) {
      long sizeMb = f.length() / (1024L * 1024L);
      String msg = "OBJ " + objFileName + " is " + sizeMb + " MB (>20 MB limit). Using built-in marble style.";
      println("[GalleryEngine] " + msg);
      showToast(msg, 260);
      return;
    }
    try {
      File textureFile = findObjTextureFile(f);
      PImage atlas = textureFile == null ? null : loadSafeArtworkImage(textureFile, textureFile.getAbsolutePath());
      PShape shape = null;
      if (batchTriangles && atlas != null) {
        shape = loadAtlasTriangles(f, atlas);
      }
      if (shape == null) {
        shape = app.loadShape(f.getAbsolutePath());
        if (shape != null && atlas != null) {
          shape.setStroke(false);
          shape.setTexture(atlas);
          shape.setTint(color(255));
        } else if (shape != null) {
          shape.disableStyle();
        }
      }
      if (shape == null) return;
      float[] bounds = {
        Float.POSITIVE_INFINITY, Float.POSITIVE_INFINITY, Float.POSITIVE_INFINITY,
        Float.NEGATIVE_INFINITY, Float.NEGATIVE_INFINITY, Float.NEGATIVE_INFINITY
      };
      measureShapeBounds(shape, bounds);
      float largestAxis = max(bounds[3] - bounds[0], max(bounds[4] - bounds[1], bounds[5] - bounds[2]));
      float horizDiam = sqrt(sq(bounds[3] - bounds[0]) + sq(bounds[5] - bounds[2]));
      float normSize = max(largestAxis, horizDiam);
      if (normSize <= 0 || Float.isInfinite(normSize)) return;

      float targetSize = "CAST_IRON".equals(statue.getPedestalType()) ? 100.0f : STUDY_MODEL_SIZE;
      float scale = targetSize / normSize;
      float halfH = (bounds[4] - bounds[1]) * scale * 0.5f;
      statue.setNormalizedModel(
        shape,
        (bounds[0] + bounds[3]) * 0.5f,
        (bounds[1] + bounds[4]) * 0.5f,
        (bounds[2] + bounds[5]) * 0.5f,
        scale,
        halfH
      );
    } catch (Exception e) {
      println("[GalleryEngine] Could not load OBJ " + objFileName + ": " + e.getMessage());
    }
  }

  // Processing normally builds one OpenGL shape per OBJ face. Both harbour
  // sculptures have over 66,000 triangles sharing a single diffuse atlas.
  private HarbourMotion harbourMotion;

  // M05 groups that travel together with the paper and the wire perimeter.
  private int dragonflyGroup(String group) {
    String name = group.split("\\.")[0];
    switch (name) {
      case "Amber_wing-tip_inlay":
      case "Bracing_wire_in_open_cell":
      case "Continuous_bent_perimeter":
      case "Dark_longitudinal_spar":
      case "Fork_of_trailing_vein":
      case "Hand_cut_membrane":
      case "Splayed_trailing_vein":
      case "Thread_lashing_at_spar_socket":
      case "Threaded_paper_repair":
        return 1;
      default:
        return 0;
    }
  }

  private int[] readParts(File file, PShape source, HarbourMotion beam) {
    int count = source.getChildCount();
    int[] parts = new int[count];
    int part=0, face=0;
    try (BufferedReader input = createReader(file)) {
      String line;
      while ((line=input.readLine()) != null) {
        if (line.startsWith("g ")) {
          String group = line.substring(2).trim();
          part = beam == null ? dragonflyGroup(group) : beam.partFor(group);
        }
        else if (line.startsWith("f ")) {
          if (face == count) return null;
          if (part == 0 || beam != null) {
            parts[face] = part;
          } else {
            // The two pairs of wings lie on opposite sides of the thorax.
            PShape triangle = source.getChild(face);
            int pair = triangle.getVertexX(0) > 0.15f ? 2 : 0;
            parts[face] = 1 + pair + (triangle.getVertexZ(0) < 0 ? 1 : 0);
          }
          face++;
        }
      }
    } catch (java.io.IOException ex) { return null; }
    return face == count ? parts : null;
  }

  private PShape loadAtlasTriangles(File file, PImage atlas) {
    PShape source = new PShapeOBJ(app, file.getAbsolutePath());
    if (source.getChildCount() == 0) return null;
    for (int i = 0; i < source.getChildCount(); i++) {
      if (source.getChild(i).getVertexCount() != 3) return null;
    }
    HarbourMotion motion = file.getName().equals("S05_harbour_engine.obj") ? new HarbourMotion() : null;
    boolean dragonfly = file.getName().equals("M05_wing_shaft.obj");
    int[] parts = dragonfly || motion != null ? readParts(file, source, motion) : null;
    int count = dragonfly ? 5 : HarbourMotion.PARTS;
    PShape[] batches = new PShape[parts == null ? 1 : count];
    for (int i=0; i<batches.length; i++) batches[i] = newAtlasMesh(atlas);
    for (int i = 0; i < source.getChildCount(); i++) {
      PShape face = source.getChild(i);
      PShape mesh = batches[parts == null ? 0 : parts[i]];
      for (int v = 0; v < 3; v++) {
        mesh.normal(face.getNormalX(v), face.getNormalY(v), face.getNormalZ(v));
        mesh.vertex(face.getVertexX(v), face.getVertexY(v), face.getVertexZ(v),
                    face.getTextureU(v), face.getTextureV(v));
      }
    }
    for (PShape batch : batches) batch.endShape();
    if (parts == null) return batches[0];
    PShape model = createShape(GROUP);
    for (PShape batch : batches) model.addChild(batch);
    if (motion != null) {
      motion.model = model;
      harbourMotion = motion;
    }
    return model;
  }

  private PShape newAtlasMesh(PImage atlas) {
    PShape mesh = app.createShape();
    mesh.beginShape(TRIANGLES);
    mesh.noStroke();
    mesh.fill(255);
    mesh.specular(125, 111, 88);
    mesh.shininess(24);
    mesh.textureMode(NORMAL);
    mesh.texture(atlas);
    return mesh;
  }

  private void measureShapeBounds(PShape shape, float[] bounds) {
    int childCount = shape.getChildCount();
    if (childCount > 0) {
      for (int c = 0; c < childCount; c++) {
        measureShapeBounds(shape.getChild(c), bounds);
      }
      return;
    }
    for (int i = 0; i < shape.getVertexCount(); i++) {
      PVector v = shape.getVertex(i);
      bounds[0] = min(bounds[0], v.x);
      bounds[1] = min(bounds[1], v.y);
      bounds[2] = min(bounds[2], v.z);
      bounds[3] = max(bounds[3], v.x);
      bounds[4] = max(bounds[4], v.y);
      bounds[5] = max(bounds[5], v.z);
    }
  }

  private File findObjTextureFile(File objFile) {
    File dir = objFile.getParentFile();
    if (dir == null) return null;
    String name = objFile.getName();
    String baseName = name.toLowerCase().endsWith(".obj") ? name.substring(0, name.length() - 4) : name;

    File mtlFile = null;
    try {
      String[] lines = loadStrings(objFile.getAbsolutePath());
      if (lines != null) {
        int scanLimit = min(lines.length, 40);
        for (int i = 0; i < scanLimit; i++) {
          String line = lines[i].trim();
          if (line.startsWith("mtllib ")) {
            File candidate = new File(dir, line.substring(7).trim());
            if (candidate.exists()) {
              mtlFile = candidate;
              break;
            }
          }
        }
      }
    } catch (Exception ignored) {
    }
    if (mtlFile == null) {
      File fallbackMtl = new File(dir, baseName + ".mtl");
      if (fallbackMtl.exists()) mtlFile = fallbackMtl;
    }

    if (mtlFile != null) {
      try {
        String[] mtlLines = loadStrings(mtlFile.getAbsolutePath());
        if (mtlLines != null) {
          for (String rawLine : mtlLines) {
            String line = rawLine.trim();
            if (line.startsWith("map_Kd ")) {
              File texCandidate = new File(dir, line.substring(7).trim());
              if (texCandidate.exists()) return texCandidate;
            }
          }
        }
      } catch (Exception ignored) {
      }
    }

    File pngFallback = new File(dir, baseName + ".png");
    if (pngFallback.exists()) return pngFallback;
    File jpgFallback = new File(dir, baseName + ".jpg");
    if (jpgFallback.exists()) return jpgFallback;
    return null;
  }

  public void drawStatueOnPedestal(Statue statue) {
    float floorY = 130.0f;
    float pedHeight = 82.0f;
    float pedTopY = floorY - pedHeight; // y = 48.0f

    pushMatrix();
    translate(statue.getX(), 0, statue.getZ());
    noStroke();

    // 1. Draw Pedestal ("BLOCK", "ROTATING", or "COLUMN")
    String pType = statue.getPedestalType();
    boolean iron = "CAST_IRON".equals(pType);
    if (modern) {
      // V2 plinths are part of the bevelled architectural pass.
      if(!iron) {
        fill(144,137,118);
        pushMatrix();
        translate(0,pedTopY-2.5f,0);
        shape(studyFittings.cap);
        popMatrix();
      }
    } else {
      if (iron) {
        fill(55, 65, 63);
        pushMatrix(); translate(0, floorY - 5, 0); box(98, 10, 68); popMatrix();
        fill(73, 82, 78);
        pushMatrix(); translate(0, floorY - 45, 0); box(88, 74, 58); popMatrix();
      } else if ("ROTATING".equals(pType)) {
        // Twisted layered Pietra Serena pedestal (just like virtual_exhibition!)
        fill(82, 88, 96);
        int layers = 16;
        float layerH = pedHeight / layers;
        for (int i = 0; i < layers; i++) {
          pushMatrix();
          translate(0, floorY - layerH * 0.5f - i * layerH, 0);
          rotateY(i * PI / 48.0f);
          box(66, layerH + 0.5f, 66);
          popMatrix();
        }
      } else if ("COLUMN".equals(pType)) {
        // Classical Renaissance Column Pedestal
        fill(96, 100, 106);
        pushMatrix(); translate(0, floorY - 8, 0); box(76, 16, 76); popMatrix();
        fill(218, 212, 200);
        for (int a = 0; a < 8; a++) {
          pushMatrix();
          translate(0, floorY - pedHeight * 0.5f, 0);
          rotateY(a * PI / 8.0f);
          box(46, pedHeight - 20, 46);
          popMatrix();
        }
      } else {
        // Classic BLOCK Pedestal
        fill(86, 90, 96);
        pushMatrix(); translate(0, floorY - 7, 0); box(80, 14, 80); popMatrix();
        fill(108, 112, 118);
        pushMatrix(); translate(0, floorY - pedHeight * 0.5f, 0); box(68, pedHeight - 14, 68); popMatrix();
      }

      // Gilded bronze top plate on pedestal
      if (iron) fill(86, 90, 81);
      else fill(144, 137, 118);
      pushMatrix();
      translate(0, pedTopY - 2.5f, 0);
      if (iron) box(98,5,68);
      else shape(studyFittings.cap);
      popMatrix();

    }

    // Fixed labels on both approaches to the plinth.
    if (statue.getPlaqueImage() != null) {
      if (iron) {
        drawTexturedQuad(statue.getPlaqueImage(), 0, floorY - 46, 29.8f, 60, 16, 0);
        drawTexturedQuad(statue.getPlaqueImage(), 0, floorY - 46, -29.8f, 60, 16, PI);
      } else {
        boolean twisted="ROTATING".equals(pType);
        float plaqueZ=twisted ? 39.5f : 35.5f;
        pushMatrix();
        // Fix the backplate parallel to the stone course at the height of the screws.
        if (twisted) rotateY(floor(46/(pedHeight/16))*PI/48);
        studyFittings.mountedPlaque(this,statue.getPlaqueImage(),floorY-46,plaqueZ,0);
        studyFittings.mountedPlaque(this,statue.getPlaqueImage(),floorY-46,-plaqueZ,PI);
        popMatrix();
      }
    }

    // 2. Draw 3D Sculpture on top of the gilded pedestal plate
    float animSeconds = millis() / 1000.0f;
    float rotAngle = radians((animSeconds * statue.getRotatingSpeed()) % 360.0f);

    if (statue.getObjModel() != null) {
      // Render normalized .obj mesh (e.g., statue.obj or vase.obj)
      if (!iron) activeRoomLight.tracks.drawStudyShadow(statue, pedTopY - 5, floorY);
      pushMatrix();
      setMatrix(roomView);
      if(modern) museum.tracks.models(activeRoomLight,statue);
      else activeRoomLight.tracks.lightSculpture(statue, activeRoomLight);
      popMatrix();
      pushMatrix();
      translate(0, pedTopY - 5.0f - statue.getModelHalfHeight(), 0);
      rotateY(rotAngle);
      float sc = statue.getModelScale();
      scale(sc, -sc, sc);
      translate(-statue.getModelCenterX(), -statue.getModelCenterY(), -statue.getModelCenterZ());
      fill(238, 232, 220); // Carrara marble sheen
      if (harbourMotion != null && statue.getObjModel() == harbourMotion.model) {
        harbourMotion.draw(animSeconds);
      } else {
        statue.drawModel(app.g, animSeconds);
      }
      popMatrix();
      if(modern) resetShader();
      enableActiveRoomOpenGLLights();
    } else {
      // Render built-in multi-part 3D Renaissance sculpture
      pushMatrix();
      translate(0, pedTopY - 5.0f, 0);
      rotateY(rotAngle);
      drawProceduralStatueStyle(statue.getModelOrStyle());
      popMatrix();
    }

    popMatrix();
  }

  private void drawProceduralStatueStyle(String style) {
    noStroke();
    if ("PORPHYRY_URN".equalsIgnoreCase(style) || "URN".equalsIgnoreCase(style)) {
      // Imperial Red Porphyry & Gold Medici Urn
      fill(204, 168, 78);
      pushMatrix(); translate(0, -6, 0); box(34, 12, 34); popMatrix();
      fill(128, 42, 48);
      pushMatrix(); translate(0, -38, 0); sphereDetail(18); sphere(28); popMatrix();
      fill(204, 168, 78);
      pushMatrix(); translate(0, -68, 0); box(22, 10, 22); popMatrix();
      pushMatrix(); translate(0, -80, 0); sphereDetail(12); sphere(10); popMatrix();
    } else if ("MEDICI_BUST".equalsIgnoreCase(style)) {
      // Carrara Marble Portrait Bust of Lorenzo il Magnifico
      fill(204, 168, 78);
      pushMatrix(); translate(0, -6, 0); box(28, 12, 28); popMatrix();
      fill(242, 238, 228);
      pushMatrix(); translate(0, -24, 0); box(52, 26, 28); popMatrix(); // Draped shoulders
      pushMatrix(); translate(0, -44, 0); box(16, 16, 16); popMatrix(); // Neck
      pushMatrix(); translate(0, -64, 0); sphereDetail(16); sphere(18); popMatrix(); // Sculpted head
      fill(198, 162, 76);
      pushMatrix(); translate(0, -76, 0); box(32, 7, 30); popMatrix(); // Florentine laurel/cap
    } else {
      // Classical Contrapposto Marble Figure (Venus / Apollo)
      fill(242, 238, 230);
      pushMatrix(); translate(0, -5, 0); box(38, 10, 38); popMatrix();
      pushMatrix(); translate(-8, -28, 0); box(11, 38, 11); popMatrix();
      pushMatrix(); translate(8, -28, 3); box(11, 38, 11); popMatrix();
      pushMatrix(); translate(0, -58, 0); box(26, 30, 16); popMatrix();
      pushMatrix(); translate(0, -82, 0); box(32, 24, 18); popMatrix();
      pushMatrix(); translate(-19, -76, 4); rotateZ(0.25f); box(9, 28, 9); popMatrix();
      pushMatrix(); translate(18, -78, 6); rotateZ(-0.35f); box(9, 28, 9); popMatrix();
      pushMatrix(); translate(0, -108, 0); sphereDetail(16); sphere(13); popMatrix();
    }
  }

  public PImage renderModelThumbnail(Statue statue) {
    PGraphics pg = app.createGraphics(256, 192, P3D);
    pg.beginDraw();
    pg.background(63,64,59);
    pg.ambientLight(145,141,132);
    pg.directionalLight(185,175,161,-0.4f,0.6f,-1);
    pg.ortho();
    pg.translate(128,96);
    pg.rotateX(-0.26f);
    pg.rotateY(0.4f);
    float s = statue.getModelScale()*1.48f;
    pg.scale(s,-s,s);
    pg.translate(-statue.getModelCenterX(),-statue.getModelCenterY(),-statue.getModelCenterZ());
    pg.shape(statue.getObjModel());
    pg.endDraw();
    PImage thumbnail = pg.get();
    pg.dispose();
    return thumbnail;
  }

  public PImage createStatuePreviewThumbnail(String title, String sculptor, String style) {
    int w = 320;
    int h = 240;
    PGraphics pg = app.createGraphics(w, h);
    pg.beginDraw();
    pg.background(34, 32, 30);
    pg.stroke(204, 168, 76);
    pg.strokeWeight(3);
    pg.noFill();
    pg.rect(8, 8, w - 16, h - 16);

    // Draw pedestal & statue silhouette icon
    pg.noStroke();
    pg.fill(102, 106, 112);
    pg.rect(w * 0.5f - 36, h - 74, 72, 54);
    pg.fill(204, 168, 76);
    pg.rect(w * 0.5f - 42, h - 78, 84, 5);

    if (style != null && (style.contains("vase") || style.contains("URN"))) {
      pg.fill(164, 64, 68);
      pg.ellipse(w * 0.5f, h - 118, 64, 72);
      pg.rect(w * 0.5f - 18, h - 162, 36, 16);
    } else {
      pg.fill(240, 234, 222);
      pg.ellipse(w * 0.5f, h - 162, 28, 32);
      pg.rect(w * 0.5f - 22, h - 142, 44, 62, 8);
    }

    pg.fill(242, 222, 168);
    pg.textFont(this.uiFont);
    pg.textAlign(CENTER, TOP);
    pg.textSize(13);
    pg.text("3D FLOOR SCULPTURE (" + style + ")", w * 0.5f, 16);
    pg.endDraw();
    return pg.get();
  }

  // --------------------------------------------------------------------------
  // 4. PAINTING & GOLD FRAME RENDERING
  // --------------------------------------------------------------------------
  public void drawFramedPaintingOnWall(
      PImage canvas,
      PImage plaque,
      String wallSide,
      float x,
      float y,
      float z,
      float w,
      float h,
      boolean isCircularTondo) {

    float rotY = 0.0f;
    float normalX = 0.0f;
    float normalZ = 0.0f;

    if (wallSide.equals("NORTH")) {
      rotY = 0.0f;
      normalZ = 1.0f;
    } else if (wallSide.equals("SOUTH")) {
      rotY = PI;
      normalZ = -1.0f;
    } else if (wallSide.equals("WEST")) {
      rotY = HALF_PI;
      normalX = 1.0f;
    } else if (wallSide.equals("EAST")) {
      rotY = -HALF_PI;
      normalX = -1.0f;
    }

    noStroke();

    pushMatrix();
    translate(x, y, z);
    rotateY(rotY);

    fill(68, 50, 24);
    pushMatrix();
    translate(0, 0, -2.5f);
    box(w + 22, h + 22, 6);
    popMatrix();

    fill(204, 168, 76);
    pushMatrix();
    translate(0, 0, 0.5f);
    box(w + 14, h + 14, 5);
    popMatrix();

    popMatrix();

    float canvasX = x + normalX * 4.2f;
    float canvasZ = z + normalZ * 4.2f;
    activeRoomLight.tracks.beginCanvas(canvasX, y, canvasZ, rotY, w, h);
    drawTexturedQuad(canvas, canvasX, y, canvasZ, w, h, rotY);
    resetShader();

    if (plaque != null) {
      float plaqueY = y + h * 0.5f + 26.0f;
      drawTexturedQuad(plaque, canvasX, plaqueY, canvasZ, 128, 30, rotY);
    }
  }

  public void drawTexturedQuad(PImage tex, float x, float y, float z, float w, float h, float rotY) {
    if (tex == null) return;
    GalleryLight light = (this.activeRoomLight != null) ? this.activeRoomLight : new GalleryLight();

    float mixR = light.getAmbientRed() + light.getSpotRed();
    float mixG = light.getAmbientGreen() + light.getSpotGreen();
    float mixB = light.getAmbientBlue() + light.getSpotBlue();
    float maxChannel = max(1.0f, max(mixR, max(mixG, mixB)));

    float exposure = constrain(light.getIntensity() * light.getCanvasExposure() * 1.12f, 0.22f, 1.0f);
    int tintR = int(constrain((mixR / maxChannel) * 255.0f * exposure, 45, 255));
    int tintG = int(constrain((mixG / maxChannel) * 255.0f * exposure, 45, 255));
    int tintB = int(constrain((mixB / maxChannel) * 255.0f * exposure, 45, 255));

    pushMatrix();
    translate(x, y, z);
    rotateY(rotY);
    noLights();
    noStroke();
    fill(tintR, tintG, tintB);
    tint(tintR, tintG, tintB);
    beginShape(QUADS);
    texture(tex);
    normal(0, 0, 1);
    float hw = w * 0.5f;
    float hh = h * 0.5f;
    vertex(-hw, -hh, 0, 0, 0);
    vertex( hw, -hh, 0, 1, 0);
    vertex( hw,  hh, 0, 1, 1);
    vertex(-hw,  hh, 0, 0, 1);
    endShape();
    noTint();
    popMatrix();

    enableActiveRoomOpenGLLights();
  }

  // --------------------------------------------------------------------------
  // 5. SAFE IMAGE LOADING & PROCEDURAL SAMPLE GENERATOR
  // --------------------------------------------------------------------------
  public PImage loadOrCreateArtwork(String imageFileName, String title) {
    File f = new File(app.dataPath(imageFileName));
    if (f.exists()) {
      PImage loaded = loadSafeArtworkImage(f, imageFileName);
      if (loaded != null && loaded.width > 0) {
        return loaded;
      }
    }

    PImage generated = generateSampleArtwork(imageFileName, title);
    try {
      generated.save(app.dataPath(imageFileName));
    } catch (Exception e) {
    }
    return generated;
  }

  private PImage loadSafeArtworkImage(File f, String imageFileName) {
    try (ImageInputStream iis = ImageIO.createImageInputStream(f)) {
      if (iis != null) {
        Iterator<ImageReader> readers = ImageIO.getImageReaders(iis);
        if (readers.hasNext()) {
          ImageReader reader = readers.next();
          try {
            reader.setInput(iis, true, true);
            int rawW = reader.getWidth(0);
            int rawH = reader.getHeight(0);
            int maxDim = Math.max(rawW, rawH);

            if (maxDim > MAX_TEXTURE_DIMENSION) {
              int subsample = Math.max(1, (maxDim + MAX_TEXTURE_DIMENSION - 1) / MAX_TEXTURE_DIMENSION);
              ImageReadParam param = reader.getDefaultReadParam();
              param.setSourceSubsampling(subsample, subsample, 0, 0);
              BufferedImage bimg = reader.read(0, param);
              if (bimg != null) {
                int w = bimg.getWidth();
                int h = bimg.getHeight();
                PImage pimg = app.createImage(w, h, ARGB);
                pimg.loadPixels();
                bimg.getRGB(0, 0, w, h, pimg.pixels, 0, w);
                pimg.updatePixels();
                println("[GalleryEngine] Auto-subsampled oversized artwork " + f.getName() + " from " + rawW + "x" + rawH + " to " + w + "x" + h);
                return pimg;
              }
            }
          } finally {
            reader.dispose();
          }
        }
      }
    } catch (Exception e) {
      println("[GalleryEngine] Subsampling check fallback for " + f.getName() + ": " + e.getMessage());
    }
    return app.loadImage(imageFileName);
  }

  private PImage generateSampleArtwork(String fileName, String title) {
    int w = 520;
    int h = 360;
    PGraphics pg = app.createGraphics(w, h);
    pg.beginDraw();
    pg.smooth(4);
    pg.textFont(this.uiFont);

    if (fileName.equals("primavera.png")) {
      pg.background(28, 46, 32);
      pg.noStroke();
      pg.fill(38, 62, 40);
      pg.rect(0, h * 0.62f, w, h * 0.38f);
      pg.fill(232, 152, 48);
      for (int i = 0; i < 24; i++) {
        pg.ellipse(25 + (i * 21) % (w - 40), 28 + (i * 17) % 75, 9, 9);
      }
      pg.fill(238, 216, 150);
      for (int i = 0; i < 45; i++) {
        pg.ellipse(15 + (i * 37) % (w - 30), h * 0.68f + (i * 19) % 95, 5, 5);
      }
      drawStylizedFigure(pg, w * 0.22f, h * 0.56f, color(242, 232, 212), color(245, 225, 195));
      drawStylizedFigure(pg, w * 0.30f, h * 0.58f, color(242, 232, 212), color(245, 225, 195));
      drawStylizedFigure(pg, w * 0.38f, h * 0.56f, color(242, 232, 212), color(245, 225, 195));
      drawStylizedFigure(pg, w * 0.52f, h * 0.53f, color(182, 54, 48), color(248, 226, 202));
      drawStylizedFigure(pg, w * 0.72f, h * 0.56f, color(236, 224, 192), color(248, 226, 202));
      drawStylizedFigure(pg, w * 0.84f, h * 0.48f, color(112, 154, 178), color(175, 205, 218));

    } else if (fileName.equals("birth_of_venus.png")) {
      pg.background(138, 178, 184);
      pg.noStroke();
      pg.fill(78, 128, 134);
      pg.rect(0, h * 0.54f, w, h * 0.46f);
      pg.fill(232, 198, 124);
      pg.arc(w * 0.50f, h * 0.72f, 150, 75, 0, PI);
      drawStylizedFigure(pg, w * 0.22f, h * 0.42f, color(118, 162, 188), color(225, 205, 188));
      drawStylizedFigure(pg, w * 0.50f, h * 0.52f, color(246, 226, 204), color(230, 178, 92));
      drawStylizedFigure(pg, w * 0.78f, h * 0.54f, color(196, 74, 82), color(242, 220, 196));

    } else if (fileName.equals("pallas_centaur.png")) {
      pg.background(148, 178, 192);
      pg.noStroke();
      pg.fill(122, 108, 86);
      pg.rect(0, 0, w * 0.36f, h * 0.85f);
      pg.fill(164, 148, 118);
      pg.rect(0, h * 0.68f, w, h * 0.32f);
      pg.fill(138, 92, 64);
      pg.rect(w * 0.24f, h * 0.52f, 95, 58, 14);
      drawStylizedFigure(pg, w * 0.36f, h * 0.46f, color(158, 112, 84), color(224, 186, 154));
      drawStylizedFigure(pg, w * 0.64f, h * 0.50f, color(72, 116, 78), color(246, 224, 198));

    } else if (fileName.equals("venus_and_mars.png")) {
      pg.background(56, 74, 52);
      pg.noStroke();
      pg.fill(184, 162, 128);
      pg.rect(0, h * 0.62f, w, h * 0.38f);
      pg.fill(242, 236, 224);
      pg.ellipse(w * 0.28f, h * 0.64f, 170, 62);
      drawStylizedFigure(pg, w * 0.22f, h * 0.52f, color(242, 236, 224), color(232, 188, 98));
      pg.fill(164, 52, 48);
      pg.ellipse(w * 0.72f, h * 0.66f, 175, 58);
      drawStylizedFigure(pg, w * 0.78f, h * 0.54f, color(218, 174, 142), color(140, 95, 62));

    } else if (fileName.equals("adoration_magi.png")) {
      pg.background(136, 172, 202);
      pg.noStroke();
      pg.fill(158, 138, 108);
      pg.rect(w * 0.08f, h * 0.14f, 120, h * 0.58f);
      pg.fill(184, 162, 128);
      pg.rect(0, h * 0.64f, w, h * 0.36f);
      drawStylizedFigure(pg, w * 0.48f, h * 0.40f, color(44, 86, 148), color(246, 224, 198));
      drawStylizedFigure(pg, w * 0.26f, h * 0.58f, color(178, 48, 44), color(236, 206, 178));
      drawStylizedFigure(pg, w * 0.66f, h * 0.58f, color(62, 118, 86), color(236, 206, 178));
      drawStylizedFigure(pg, w * 0.88f, h * 0.56f, color(218, 166, 52), color(242, 212, 184));

    } else if (fileName.equals("madonna_magnificat.png") || fileName.equals("madonna_pomegranate.png")) {
      pg.background(38, 30, 22);
      pg.noStroke();
      pg.fill(204, 168, 76);
      pg.ellipse(w * 0.5f, h * 0.5f, h * 0.94f, h * 0.94f);
      pg.fill(144, 178, 198);
      pg.ellipse(w * 0.5f, h * 0.5f, h * 0.84f, h * 0.84f);
      pg.fill(244, 212, 104);
      pg.arc(w * 0.5f, h * 0.12f, 90, 40, 0, PI);
      drawStylizedFigure(pg, w * 0.34f, h * 0.52f, color(186, 82, 74), color(242, 218, 190));
      drawStylizedFigure(pg, w * 0.50f, h * 0.48f, color(36, 74, 138), color(248, 228, 204));
      drawStylizedFigure(pg, w * 0.66f, h * 0.52f, color(218, 168, 74), color(242, 218, 190));

    } else if (fileName.equals("portrait_medal.png")) {
      pg.background(142, 182, 198);
      pg.noStroke();
      pg.fill(118, 146, 104);
      pg.rect(0, h * 0.54f, w, h * 0.46f);
      drawStylizedFigure(pg, w * 0.50f, h * 0.52f, color(36, 36, 42), color(238, 206, 178));
      pg.fill(186, 44, 42);
      pg.rect(w * 0.42f, h * 0.18f, 84, 28, 6);
      pg.fill(228, 188, 74);
      pg.ellipse(w * 0.52f, h * 0.72f, 52, 52);

    } else {
      pg.background(48, 42, 36);
      pg.stroke(204, 168, 76);
      pg.strokeWeight(4);
      pg.noFill();
      pg.rect(16, 16, w - 32, h - 32);
      pg.fill(242, 224, 178);
      pg.textAlign(CENTER, CENTER);
      pg.textSize(20);
      pg.text(title, w * 0.5f, h * 0.38f);
      pg.fill(190, 182, 166);
      pg.textSize(14);
      pg.text("To display your custom artwork image,\nplace \"" + fileName + "\" inside the sketch's data/ folder.", w * 0.5f, h * 0.62f);
    }

    pg.noStroke();
    pg.fill(22, 18, 15, 165);
    pg.rect(0, h - 28, w, 28);
    pg.fill(236, 218, 174);
    pg.textAlign(CENTER, CENTER);
    pg.textSize(13);
    pg.text(title, w * 0.5f, h - 14);

    pg.endDraw();
    return pg.get();
  }

  private void drawStylizedFigure(PGraphics pg, float cx, float cy, int robeCol, int skinCol) {
    pg.noStroke();
    pg.fill(228, 192, 102, 180);
    pg.ellipse(cx, cy - 58, 38, 38);
    pg.fill(skinCol);
    pg.ellipse(cx, cy - 56, 26, 30);
    pg.fill(robeCol);
    pg.beginShape();
    pg.vertex(cx - 18, cy - 38);
    pg.vertex(cx + 18, cy - 38);
    pg.vertex(cx + 34, cy + 78);
    pg.vertex(cx - 34, cy + 78);
    pg.endShape(CLOSE);
  }

  public PImage createWallPlaqueTexture(String title, String artist, String yearAndMedium) {
    PGraphics pg = app.createGraphics(256, 64);
    pg.beginDraw();
    pg.background(36, 34, 32);
    pg.stroke(188, 158, 86);
    pg.strokeWeight(2);
    pg.noFill();
    pg.rect(2, 2, 252, 60);
    pg.textFont(this.uiFont);
    pg.textAlign(LEFT, TOP);
    pg.fill(242, 226, 184);
    pg.textSize(12);
    String shortTitle = title.length() > 30 ? title.substring(0, 28) + "..." : title;
    pg.text(shortTitle, 10, 8);
    pg.fill(204, 198, 186);
    pg.textSize(10);
    pg.text(artist, 10, 26);
    pg.fill(168, 162, 150);
    pg.text(yearAndMedium, 10, 42);
    pg.endDraw();
    return pg.get();
  }

  public PImage createDoorwaySignTexture(String signText) {
    PGraphics pg = app.createGraphics(460, 68);
    pg.beginDraw();
    pg.background(54, 56, 60);
    pg.stroke(204, 168, 76);
    pg.strokeWeight(3);
    pg.noFill();
    pg.rect(3, 3, 454, 62);
    pg.textFont(this.uiFont);
    pg.textAlign(CENTER, CENTER);
    pg.fill(244, 224, 172);
    pg.textSize(16);
    pg.text(signText, 230, 34);
    pg.endDraw();
    return pg.get();
  }

  // --------------------------------------------------------------------------
  // 6. 2D CURATOR HUD, MINIMAP & DOORWAY OVERLAY (Supports Paintings & Statues)
  // --------------------------------------------------------------------------
  private Painting lastPlaquePainting;
  private Statue lastPlaqueStatue;
  private int lastPlaqueSeen;
  private boolean plaqueOnRight(float x, float z) {
    return -(x-camX)*sin(yaw)+(z-camZ)*cos(yaw) < -12;
  }

  public void drawHUD(
      int currentRoomId,
      String roomTitle,
      String curatorNames,
      Painting activePainting,
      Statue activeStatue,
      Doorway activeDoorway,
      Statue s1,
      Statue s2,
      GalleryLight currentLight) {

    hint(DISABLE_DEPTH_TEST);
    camera();
    ortho();
    noLights();
    textFont(this.uiFont);

    boolean showStatue = activeStatue != null && (activePainting == null ||
        activeStatue.distanceToVisitor(camX, camZ) < activePainting.distanceToVisitor(camX, camZ));
    hud.display(currentRoomId, roomTitle, curatorNames, currentLight,
      toastTimer > 0 ? toastMessage : null,
      toastTimer > 0 && toastLight == currentLight ? lightAction : null,
      showStatue ? null : activePainting, showStatue ? activeStatue : null, s1, s2, this);

    // 4. Doorway Proximity Prompt
    if (activeDoorway != null) {
      String prompt = "Walk straight through the " + activeDoorway.getWallSide()
                    + " Archway -> " + activeDoorway.getDestinationTitle();
      textSize(14);
      float promptW = max(500, textWidth(prompt) + 36);
      float promptX = (width - promptW) / 2;
      noStroke();
      fill(32, 36, 42, 230);
      rect(promptX, height - 295, promptW, 44, 8);
      stroke(204, 168, 76);
      noFill();
      rect(promptX, height - 295, promptW, 44, 8);
      fill(244, 226, 176);
      textAlign(CENTER, CENTER);
      text(prompt, width * 0.5f, height - 273);
    }

    // 5. Active Statue OR Active Painting AP 2D Art FFCC Placard
    boolean useSteamFrame = placard.isReady();
    if (useSteamFrame) {
      int now = millis();
      Painting wantedPainting = showStatue ? null : activePainting;
      Statue wantedStatue = showStatue ? activeStatue : null;
      boolean hasTarget = wantedPainting != null || wantedStatue != null;
      boolean sameTarget = hasTarget && currentRoomId == plaqueRoomId
        && wantedPainting == lastPlaquePainting && wantedStatue == lastPlaqueStatue;
      if (sameTarget) lastPlaqueSeen = now;
      boolean linger = !hasTarget && currentRoomId == plaqueRoomId && now - lastPlaqueSeen < 220;
      placard.advance(showCuratorCard && (sameTarget || linger)
        && (lastPlaquePainting != null || lastPlaqueStatue != null), now);
      // Keep drawing the outgoing exhibit until its timeline reaches the closed pose.
      if (!sameTarget && !linger && placard.isClosed()) {
        lastPlaquePainting = wantedPainting;
        lastPlaqueStatue = wantedStatue;
        plaqueRoomId = currentRoomId;
        if (hasTarget) lastPlaqueSeen = now;
      }
      activeStatue = lastPlaqueStatue;
      activePainting = lastPlaquePainting;
      showStatue = activeStatue != null;
    }
    if (useSteamFrame && showStatue) {
      placard.display(activeStatue.getTitle(), activeStatue.getSculptor(), activeStatue.getYearAndMedium(),
        activeStatue.getFormAndContent(), activeStatue.getHistoricalContext(), activeStatue.getPreviewImage(),
        activeStatue.distanceToVisitor(camX, camZ), showCuratorCard, plaqueOnRight(activeStatue.getX(),activeStatue.getZ()), currentLight);
    } else if (useSteamFrame && activePainting != null) {
      placard.display(activePainting.getTitle(), activePainting.getArtist(), activePainting.getYearAndMedium(),
        activePainting.getFormAndContent(), activePainting.getHistoricalContext(), activePainting.getCanvasImage(),
        activePainting.distanceToVisitor(camX, camZ), showCuratorCard, plaqueOnRight(activePainting.getX(),activePainting.getZ()), currentLight);
    } else if (showStatue) {
      drawExhibitCard(
        activeStatue.getPreviewImage(),
        activeStatue.getFormattedHeader(),
        activeStatue.getFormAndContent(),
        activeStatue.getHistoricalContext(),
        activeStatue.distanceToVisitor(camX, camZ)
      );
    } else if (activePainting != null) {
      drawExhibitCard(
        activePainting.getCanvasImage(),
        activePainting.getFormattedHeader(),
        activePainting.getFormAndContent(),
        activePainting.getHistoricalContext(),
        activePainting.distanceToVisitor(camX, camZ)
      );
    }

    // 6. Bottom Controls Bar
    if (showControlsHelp) {
      noStroke();
      fill(16, 15, 14, 220);
      rect(0, height - 34, width, 34);
      fill(206, 198, 184);
      textAlign(CENTER, CENTER);
      textSize(12);
      text("WASD / Arrows: Move & Turn  |  Space: Jump  |  C: Crouch / Slide  |  Mouse: Look  |  Tab: Cursor  |  I/L: Light  |  [ / ]: Dim/Bright  |  P: Plaque  |  1/2: Rooms",
           width * 0.5f, height - 17);
    }

    hint(ENABLE_DEPTH_TEST);
  }

  private void drawExhibitCard(PImage thumb, String header, String formText, String contextText, float distVal) {
    if (showCuratorCard) {
      float cardW = 860;
      float cardH = 195;
      float cardX = (width - cardW) * 0.5f;
      float cardY = height - cardH - 48;

      noStroke();
      fill(18, 16, 14, 235);
      rect(cardX, cardY, cardW, cardH, 10);
      stroke(204, 168, 76);
      strokeWeight(2);
      noFill();
      rect(cardX, cardY, cardW, cardH, 10);

      if (thumb != null) {
        float fit = min(160.0f / thumb.width, 120.0f / thumb.height);
        float w = thumb.width * fit;
        float h = thumb.height * fit;
        image(thumb, cardX + 18 + (160 - w) / 2, cardY + 18 + (120 - h) / 2, w, h);
      }

      fill(242, 218, 156);
      textAlign(LEFT, TOP);
      textSize(14);
      text(hud.wrap(header,cardW-216), cardX + 196, cardY + 10);

      fill(226, 220, 210);
      textSize(13);
      text(hud.wrap(formText,cardW-216), cardX + 196, cardY + 46, cardW - 216, 64);

      fill(188, 208, 194);
      textSize(13);
      text(hud.wrap(contextText,cardW-216), cardX + 196, cardY + 114, cardW - 216, 64);

      fill(164, 156, 142);
      textSize(11);
      text("Distance: " + nf(distVal, 0, 0) + " units  |  Press [P] to hide/show plaque", cardX + 18, cardY + 152);
    } else {
      noStroke();
      fill(18, 16, 14, 215);
      textSize(13);
      String hintText = header + "   [P] 展开";
      float hintW = textWidth(hintText) + 36;
      rect((width-hintW)*0.5f, height - 88, hintW, 34, 6);
      fill(242, 218, 156);
      textAlign(CENTER, CENTER);
      textSize(13);
      text(hintText, width * 0.5f, height - 71);
    }
  }

  // 7. INPUT HANDLERS
  // --------------------------------------------------------------------------
  private synchronized void setMovementKey(char k, int code, boolean down) {
    char letter = Character.toUpperCase(k);
    if (k == ' ') {
      if (down && !heldKeys[' '] && !airborne) jumpRequested = true;
      heldKeys[' '] = down;
    } else if (letter >= 'A' && letter <= 'Z') {
      if (letter == 'C' && down && !heldKeys['C'] && !sliding && !airborne && !jumpRequested) {
        if (crouched) crouched = false;
        else if (hasSlideMomentum()) startSlide();
        else crouched = true;
      }
      heldKeys[letter] = down;
    }
    else if (code == UP || code == DOWN || code == LEFT || code == RIGHT) heldKeys[code] = down;
  }

  public void handleKeyPressed(char k, int code) {
    setMovementKey(k, code, true);
    if (k == 'p' || k == 'P')                  showCuratorCard = !showCuratorCard;
    if (k == 'h' || k == 'H')                  showControlsHelp = !showControlsHelp;
  }

  public void handleKeyReleased(char k, int code) {
    setMovementKey(k, code, false);
  }

  public synchronized void clearMouse() {
    pendingMouseYaw = pendingMousePitch = 0;
  }

  public synchronized void lookBy(float dx,float dy) {
    pendingMouseYaw += dx * 0.005f;
    pendingMousePitch = constrain(pitch + pendingMousePitch + dy * 0.004f, modern ? -1.28f : -0.45f, modern ? 1.28f : 0.45f) - pitch;
  }
}
