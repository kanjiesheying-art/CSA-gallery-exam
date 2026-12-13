// Static architectural meshes are submitted as world-space batches. The colour
// alpha byte selects a finish in the shader and is separate from glass opacity.
class MuseumMesh {
  static final int PLASTER=1, STONE=2, TIMBER=3, METAL=4, LAMP=5, GLASS=6,
    WATER=7, LEAF=8, SKY=9, PAVING=10, PARQUET=11, BRONZE=12, CONCRETE=13, SLAT=14, VITRINE=15;
  final PShape solid = createShape(), panes = createShape();
  // Distant crowns and branches dominate vertex count. Bin them in coarse
  // patches so that turning away skips entire GPU submissions, not just pixels.
  final HashMap<Integer,MuseumPatch> patches=new HashMap<Integer,MuseumPatch>();
  MuseumPatch patch;
  void beginPlanting(float x,float z) {
    int id=64*floor(x/1100)+floor(z/1100);
    patch=patches.get(id);
    if(patch==null) {
      patch=new MuseumPatch();
      patches.put(id,patch);
    }
  }
  void endPlanting() {patch=null;}

  void drawPlantings() {
    for(MuseumPatch batch:patches.values()) {
      if(museum.view.includes(batch.cx,batch.cz,batch.radius)) shape(batch.mesh);
    }
  }
  final int ivory=#E7E3DB, chalk=#D1CBBF, ash=#777A7C, steel=#292D33, bronze=#AA8557;
  final int oak=#AF987F, walnut=#937D69, led=#FFEACB, clear=#A9D4E0;
  int paneCount;

  MuseumMesh() {
    solid.beginShape(QUADS);
    solid.noStroke();
    panes.beginShape(QUADS);
    panes.noStroke();
  }

  void finish() {
    solid.endShape();
    panes.endShape();
    for(MuseumPatch batch:patches.values()) batch.finish();
  }

  PVector p(float x, float y, float z) {
    return new PVector(x,y,z);
  }

  void quad(PVector a, PVector b, PVector c, PVector d, int col, int mat) {
    PShape mesh = (mat == GLASS || mat == VITRINE) ? panes : solid;
    if ((mat == GLASS || mat == VITRINE)) paneCount++;
    if(patch!=null) {
      mesh=patch.mesh;
      patch.include(a);patch.include(b);patch.include(c);patch.include(d);
    }
    PVector n = PVector.sub(b,a).cross(PVector.sub(c,a)).normalize();
    mesh.normal(n.x,n.y,n.z);
    mesh.fill((col & 0xffffff) | ((200+mat) << 24));
    mesh.vertex(a.x,a.y,a.z);
    mesh.vertex(b.x,b.y,b.z);
    mesh.vertex(c.x,c.y,c.z);
    mesh.vertex(d.x,d.y,d.z);
  }

  void face(PVector a, PVector b, float h, int col, int mat) {
    quad(a,b,p(b.x,b.y-h,b.z),p(a.x,a.y-h,a.z),col,mat);
  }

  void floorPanel(float x1,float z1,float x2,float z2,float y,int col,int mat) {
    quad(p(x1,y,z1),p(x2,y,z1),p(x2,y,z2),p(x1,y,z2),col,mat);
  }

  // An octagonal section gives the long edges a highlight. Miter it into
  // four inset face corners at either end, including on the sloping handrails.
  PVector[] profile(PVector origin,float sideX,float sideZ,float w,float h,float cut) {
    float r=w/2;
    float[] lateral={-r+cut,r-cut,r,r,r-cut,-r+cut,-r,-r};
    float[] lift={0,0,cut,h-cut,h,h,h-cut,cut};
    PVector[] section=new PVector[8];
    for(int i=0;i<8;i++) {
      section[i]=p(origin.x+sideX*lateral[i],origin.y-lift[i],origin.z+sideZ*lateral[i]);
    }
    return section;
  }

  void connect(PVector[] from,PVector[] to,int col,int mat) {
    for(int i=0;i<from.length;i++) {
      int j=(i+1)%from.length;
      quad(from[i],from[j],to[j],to[i],col,mat);
    }
  }

  void cap(PVector[] rim,PVector end,float sx,float sz,float w,float h,float cut,int col,int mat) {
    float r=w/2-cut;
    PVector[] centre={
      p(end.x-sx*r,end.y-cut,end.z-sz*r),p(end.x+sx*r,end.y-cut,end.z+sz*r),
      p(end.x+sx*r,end.y-h+cut,end.z+sz*r),p(end.x-sx*r,end.y-h+cut,end.z-sz*r)
    };
    quad(centre[0],centre[1],centre[2],centre[3],col,mat);
    for(int i=0;i<4;i++) {
      int j=(i+1)%4;
      quad(rim[2*i],rim[2*i+1],centre[j],centre[i],col,mat);
      quad(rim[2*i+1],rim[2*j],centre[j],centre[j],col,mat);
    }
  }

  void beam(PVector a, PVector b, float w, float h, int col, int mat) {
    float dx=b.x-a.x, dz=b.z-a.z, length=sqrt(dx*dx+dz*dz);
    if(length<0.001f) return;
    float sx=-dz/length,sz=dx/length;
    float cut=min(0.72f,min(length,min(w,h))*0.12f);
    PVector[] first=profile(PVector.lerp(a,b,cut/length),sx,sz,w,h,cut);
    PVector[] last=profile(PVector.lerp(b,a,cut/length),sx,sz,w,h,cut);
    connect(first,last,col,mat);
    cap(first,a,sx,sz,w,h,cut,col,mat);
    cap(last,b,sx,sz,w,h,cut,col,mat);
  }

  void block(float x,float base,float z,float w,float h,float depth,int col,int mat) {
    beam(p(x-w/2,base,z),p(x+w/2,base,z),depth,h,col,mat);
  }

  void rail(float x1,float z1,float x2,float z2,float y,float w,float h,int col,int mat) {
    beam(p(x1,y,z1),p(x2,y,z2),w,h,col,mat);
  }

  void arc(float cx,float cz,float r,float start,float end,float base,float w,float h,int col,int mat,int segments) {
    float cut=min(0.72f,min(w,h)*0.12f);
    PVector[] previous=null;
    boolean closed=abs(end-start)>=TWO_PI-0.001f;
    for(int i=0;i<=segments;i++) {
      float a=lerp(start,end,i/(float)segments);
      boolean capEnd=!closed && (i==0 || i==segments);
      float angle=capEnd?a+(i==0?1:-1)*cut/r:a;
      PVector origin=p(cx+r*cos(angle),base,cz+r*sin(angle));
      PVector[] rim=profile(origin,cos(angle),sin(angle),w,h,cut);
      if(previous!=null) connect(previous,rim,col,mat);
      if(capEnd) cap(rim,p(cx+r*cos(a),base,cz+r*sin(a)),cos(a),sin(a),w,h,cut,col,mat);
      previous=rim;
    }
  }
}

// Bound each plot by its actual vertices, including outstretched branches.
class MuseumPatch {
  final PShape mesh=createShape();
  float x1=Float.MAX_VALUE,x2=-Float.MAX_VALUE,z1=Float.MAX_VALUE,z2=-Float.MAX_VALUE;
  float cx,cz,radius;
  MuseumPatch() {
    mesh.beginShape(QUADS);
    mesh.noStroke();
  }
  void include(PVector v) {
    x1=min(x1,v.x);x2=max(x2,v.x);
    z1=min(z1,v.z);z2=max(z2,v.z);
  }
  void finish(){
    mesh.endShape();
    cx=(x1+x2)/2;cz=(z1+z2)/2;radius=dist(cx,cz,x1,z1);
  }
}
