// Plan in centimetres. A wall's centre line drives its mesh, collision and map.
class Boundary {
  final float x, z, endX, endZ, radius, dx, dz, length2;
  final int level;

  Boundary(int floorIndex, float ax, float az, float bx, float bz, float r) {
    level = floorIndex;
    x = ax; z = az; endX = bx; endZ = bz; radius = r;
    dx = bx - ax; dz = bz - az;
    length2 = dx*dx + dz*dz;
  }

  float distanceSq(float px, float pz) {
    float t = length2 == 0 ? 0 : constrain(((px-x)*dx + (pz-z)*dz)/length2, 0, 1);
    return sq(px-x-t*dx) + sq(pz-z-t*dz);
  }
}

class MuseumPlan {
  static final float F1 = 130, RISE = 410, F2 = F1 - RISE, ROOF = -700;
  static final float WING = 1250, RADIUS = 21;
  static final float STAIR_L = 72, STAIR_R = 308, TOP = -500, FOOT = 384;
  final ArrayList<Boundary> barriers = new ArrayList<Boundary>();

  void block(int level, float ax, float az, float bx, float bz, float radius) {
    barriers.add(new Boundary(level, ax, az, bx, bz, radius));
  }

  boolean onStairs(float x, float z) {
    return x >= STAIR_L && x <= STAIR_R && z >= TOP && z <= FOOT;
  }

  float heightAt(float x, float z, float oldHeight) {
    if (onStairs(x,z)) return (FOOT-z)*RISE/(FOOT-TOP);
    return oldHeight > RISE/2 ? RISE : 0;
  }

  boolean outdoors(float x, float z) {
    return abs(z)>850 || x>1750;
  }

  int zone(float x, float z, float h) {
    if (onStairs(x,z)) return 6;
    if (h > RISE/2) return x < -735 ? 3 : x > 735 ? 5 : 4;
    if (outdoors(x,z)) return 7;
    return x < -735 ? 1 : x > 735 ? 2 : 0;
  }

  boolean canStep(float x, float z, float h) {
    float next = heightAt(x,z,h);
    if (abs(next-h)>6) return false;
    if (onStairs(x,z)) return x>STAIR_L+RADIUS+5 && x<STAIR_R-RADIUS-5;
    int level = next > 0 ? 2 : 1;
    boolean inside = abs(x)<=1750 && abs(z)<=850;
    if (level==2) {
      boolean terrace=x>=890 && x<=1480 && z>=-1140 && z<=-850;
      if (!(inside || terrace)) return false;
      // Signed distance to the rounded opening. Leave a break at the upper landing.
      float dx=max(abs(x)-320,0), dz=max(abs(z)-290,0);
      boolean landing = z<TOP && x>STAIR_L+RADIUS+5 && x<STAIR_R-RADIUS-5;
      if (!landing && dx*dx+dz*dz < sq(210+RADIUS)) return false;
    } else {
      boolean garden = x>=-1750 && x<=2430 && z>=-2060 && z<=-850;
      boolean eastWalk = x>=1750 && x<=2430 && z>=-850 && z<=20;
      boolean porch = abs(x)<=720 && z>=850 && z<=1180;
      if (!(inside || garden || eastWalk || porch)) return false;
      if (abs(x)<790+RADIUS && abs(z+1510)<300+RADIUS) return false;
    }
    for (Boundary edge : barriers) {
      if (edge.level==level && edge.distanceSq(x,z)<sq(RADIUS+edge.radius)) return false;
    }
    return true;
  }
}
