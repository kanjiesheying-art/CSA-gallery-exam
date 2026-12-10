// Rigid parts of the S05 beam engine in the OBJ's original XY plane.
class HarbourMotion {
  static final int FRAME=0, WHEEL=1, BEAM=2, ROD=3, PISTON=4, PARTS=5;
  PShape model;
  final PVector axle = new PVector(1.060f,0.994f), crank = new PVector(1.228f,1.205f);
  final PVector pivot = new PVector(0.455f,2.016f), stud = new PVector(1.115f,2.112f);
  final float beamRadius = PVector.dist(pivot,stud), rodLength = PVector.dist(crank,stud);

  int[] readParts(File file, int count) {
    int[] parts = new int[count];
    int part=FRAME, face=0;
    try (BufferedReader input = createReader(file)) {
      String line;
      while ((line=input.readLine()) != null) {
        if (line.startsWith("g ")) part = partFor(line.substring(2).trim());
        else if (line.startsWith("f ")) {
          if (face == count) return null;
          parts[face++] = part;
        }
      }
    } catch (java.io.IOException ex) { return null; }
    return face == count ? parts : null;
  }

  private int partFor(String group) {
    String name = group.split("\\.")[0];
    if (name.startsWith("Rod_end") || name.equals("Connecting_rod")) return ROD;
    if (name.startsWith("Piston_pin") || name.startsWith("Pitman_stud") ||
        name.equals("Bearing_cheek") || name.equals("Lattice_strap") ||
        name.equals("Flanged_girder_chord") || name.equals("Girder_rivet")) return BEAM;
    if (name.equals("Polished_piston_rod")) return PISTON;
    if (name.equals("Flywheel_rim") || name.equals("Flywheel_shaft") ||
        name.equals("Machined_track") || name.equals("Cast_balance_weight") ||
        name.equals("Cast_radial_web") || name.equals("Enamel_wheel_boss") ||
        name.equals("Offset_crank") || name.equals("Sculpted_red_flywheel_spoke") ||
        name.equals("Wheel_centre_cap") || group.equals("Slotted_set_screw") ||
        group.equals("Slotted_set_screw.001") || group.equals("Saw_kerf_in_screw_head") ||
        group.equals("Saw_kerf_in_screw_head.001")) return WHEEL;
    return FRAME;
  }

  private void movingPart(int part,float x,float y,float angle,float restX,float restY) {
    pushMatrix(); translate(x,y); rotateZ(angle); translate(-restX,-restY);
    shape(model.getChild(part)); popMatrix();
  }

  void draw(float seconds) {
    float phase = (seconds % 6)*TWO_PI/6;
    float dx=crank.x-axle.x, dy=crank.y-axle.y;
    float cx=axle.x+dx*cos(phase)-dy*sin(phase), cy=axle.y+dx*sin(phase)+dy*cos(phase);
    // Intersect the beam-tip and connecting-rod circles to keep both pins seated.
    dx=cx-pivot.x; dy=cy-pivot.y;
    float span=sqrt(dx*dx+dy*dy);
    float along=(sq(beamRadius)-sq(rodLength)+sq(span))/(2*span);
    float rise=sqrt(max(0,sq(beamRadius)-sq(along)));
    float sx=pivot.x+(along*dx-rise*dy)/span, sy=pivot.y+(along*dy+rise*dx)/span;
    float tilt=atan2(sy-pivot.y,sx-pivot.x)-atan2(stud.y-pivot.y,stud.x-pivot.x);
    shape(model.getChild(FRAME));
    movingPart(WHEEL,axle.x,axle.y,phase,axle.x,axle.y);
    movingPart(BEAM,pivot.x,pivot.y,tilt,pivot.x,pivot.y);
    movingPart(ROD,cx,cy,atan2(sy-cy,sx-cx)-atan2(stud.y-crank.y,stud.x-crank.x),crank.x,crank.y);
    float px=2*pivot.x-sx, py=2*pivot.y-sy;
    // The source only models the exposed rod. Extend its hidden end into the
    // bore once in model space so it stays inside even at the top of the stroke.
    pushMatrix();
    translate(px,py);
    rotateZ(atan2(-0.205f-px,py-1.348f));
    scale(1,1.7f,1);
    translate(0.205f,-1.920f);
    shape(model.getChild(PISTON));
    popMatrix();
  }
}
