// Small bevels catch the light on the stone and steel in Room I.
class StudyFittings {
  static final float CAP_HALF = 39, CAP_BEVEL = 1.2f;
  final PShape cap, ceilingBeam, ribFlange;

  StudyFittings() {
    cap = chamferedSlab(2*CAP_HALF,5,2*CAP_HALF,CAP_BEVEL,#908976,22,14);
    ceilingBeam = chamferedSlab(1000,16,22,1.8f,#BABEC2,85,36);
    ribFlange = chamferedSlab(83,3,19,1.1f,#535A61,150,48);
  }

  private PShape chamferedSlab(float w,float h,float d,float bevel,int base,int gloss,float exponent) {
    PShape mesh = createShape();
    mesh.beginShape(QUADS);
    mesh.noStroke();
    mesh.fill(base);
    mesh.specular(gloss,gloss,gloss);
    mesh.shininess(exponent);
    float[] y = {-h/2, -h/2+bevel, h/2-bevel, h/2};
    float[] inset = {bevel,0,0,bevel};
    for (int side=0; side<4; side++) {
      int nx=side==1 ? 1 : side==3 ? -1 : 0;
      int nz=side==0 ? 1 : side==2 ? -1 : 0;
      // Processing lights retained meshes at their vertices. Sample the long spans, too.
      int steps=max(1,ceil((nx==0 ? w : d)/30));
      for (int band=0; band<3; band++) {
        float ny=band-1, length=sqrt(1+ny*ny);
        mesh.normal(nx/length,ny/length,nz/length);
        for (int i=0; i<steps; i++) {
          float t0=2.0f*i/steps-1, t1=2.0f*(i+1)/steps-1;
          edgeVertex(mesh,nx,nz,t0,w/2-inset[band],d/2-inset[band],y[band]);
          edgeVertex(mesh,nx,nz,t1,w/2-inset[band],d/2-inset[band],y[band]);
          edgeVertex(mesh,nx,nz,t1,w/2-inset[band+1],d/2-inset[band+1],y[band+1]);
          edgeVertex(mesh,nx,nz,t0,w/2-inset[band+1],d/2-inset[band+1],y[band+1]);
        }
      }
    }
    int steps=max(1,ceil(w/30));
    for (int sign=-1; sign<=1; sign+=2) {
      float z=sign*(d/2-bevel), faceY=sign*h/2, endX=w/2-bevel;
      mesh.normal(0,sign,0);
      for (int i=0; i<steps; i++) {
        float x0=lerp(-endX,endX,(float)i/steps), x1=lerp(-endX,endX,(i+1.0f)/steps);
        mesh.vertex(x0,faceY,z); mesh.vertex(x1,faceY,z);
        mesh.vertex(x1,faceY,-z); mesh.vertex(x0,faceY,-z);
      }
    }
    mesh.endShape();
    return mesh;
  }

  private void edgeVertex(PShape mesh,int nx,int nz,float t,float halfX,float halfZ,float y) {
    mesh.vertex((nx+nz*t)*halfX,y,(nz-nx*t)*halfZ);
  }

  void mountedPlaque(GalleryEngine engine,PImage label,float y,float faceZ,float rotation) {
    pushMatrix();
    pushStyle();
    translate(0,y,faceZ);
    rotateY(rotation);
    noStroke();
    fill(71,76,78);
    pushMatrix(); translate(0,0,-0.8f); box(67,19,1.6f); popMatrix();
    for (int side=-1; side<=1; side+=2) {
      pushMatrix();
      translate(side*31.3f,0,0);
      float depth=9;
      fill(70,74,75);
      pushMatrix(); translate(0,0,-depth/2); box(1.9f,1.9f,depth); popMatrix();
      translate(0,0,0.3f);
      fill(175,178,176); ellipseMode(CENTER); ellipse(0,0,2.8f,2.8f);
      translate(0,0,0.15f); rotateZ(side*0.36f);
      fill(58,61,62); rectMode(CENTER); rect(0,0,1.55f,0.30f);
      popMatrix();
    }
    engine.drawTexturedQuad(label,0,0,0.12f,60,16,0);
    popStyle();
    popMatrix();
  }
}
