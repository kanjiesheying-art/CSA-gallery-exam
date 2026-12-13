// Orthographic mask of a rotating study, viewed along its track light.
// The same mask lands on the plinth and the floor at different offsets.
class StudyShadow {
  private final float span = 400;
  private final int resolution = 320;
  private final float slopeX, slopeZ;
  private final float left, right, nearZ, farZ;
  private final PGraphics mask;
  private final PShader silhouette, penumbra;
  private int sampledAt = -1000;
  // Half-width and orientation of the sixteen pedestal courses and its cap.
  private final float[] halfWidth = new float[17], cosine = new float[17], sine = new float[17];

  StudyShadow(Statue study,PVector axis) {
    slopeX = axis.x / axis.y;
    slopeZ = axis.z / axis.y;
    // Any rotation fits the normalised horizontal diameter. Add the top's
    // projection and the largest filter radius; the rest of the mask is empty.
    float margin=GalleryEngine.STUDY_MODEL_SIZE/2+11;
    float height=2*study.getModelHalfHeight();
    left=max(-span/2,-margin+min(0,height*slopeX));
    right=min(span/2,margin+max(0,height*slopeX));
    nearZ=max(-span/2,-margin+min(0,height*slopeZ));
    farZ=min(span/2,margin+max(0,height*slopeZ));
    mask = createGraphics(resolution, resolution, P3D);
    silhouette = loadShader("study_silhouette.glsl");
    silhouette.set("wingStudy","M05_wing_shaft.obj".equals(study.getModelOrStyle()));
    penumbra = loadShader("study_shadow.glsl");
    penumbra.set("mapSpan",span);
    boolean twisted="ROTATING".equals(study.getPedestalType());
    for (int i=0; i<halfWidth.length; i++) {
      boolean cap=i==16;
      halfWidth[i]=cap ? StudyFittings.CAP_HALF : twisted ? 33 : i<3 ? 40 : 34;
      float angle=twisted && !cap ? i*PI/48 : 0;
      cosine[i]=cos(angle);
      sine[i]=sin(angle);
    }
  }

  // Baked once. A section higher above the receiver subtends more of the
  // extended light, giving the far cast edge a wider penumbra than the foot.
  float plinthVisibility(float x,float z,float rayX,float rayZ,float lampHeight) {
    float endX=x+87*rayX, endZ=z+87*rayZ;
    if (min(x,endX)>61 || max(x,endX)<-61 || min(z,endZ)>61 || max(z,endZ)<-61) return 1;
    float visibility=1;
    for (int i=0; i<halfWidth.length; i++) {
      float h=i==16 ? 87 : i*82.0f/16;
      float px=x+h*rayX, pz=z+h*rayZ;
      float sx=abs(cosine[i]*px-sine[i]*pz)-halfWidth[i];
      float sz=abs(sine[i]*px+cosine[i]*pz)-halfWidth[i];
      float edge=max(sx,sz);
      float penumbraWidth=1.25f+38*h/lampHeight;
      float lit=constrain(0.5f+0.5f*edge/penumbraWidth,0,1);
      visibility=min(visibility,lit*lit*(3-2*lit));
      if (visibility==0) break;
    }
    float outside=dist(0,0,max(abs(x)-halfWidth[0],0),max(abs(z)-halfWidth[0],0));
    return lerp(visibility,1,0.18f*(1-exp(-outside/36)));
  }

  void update(Statue statue) {
    int now = millis();
    if (now-sampledAt >= 50) {
      mask.beginDraw();
      mask.background(0);
      mask.ortho();
      mask.translate(resolution/2,resolution/2);
      mask.scale(resolution/span);
      mask.applyMatrix(1,-slopeX,0,0, 0,-slopeZ,1,0, 0,-1,0,0, 0,0,0,1);
      mask.translate(0,-statue.getModelHalfHeight(),0);
      mask.rotateY(radians((now/1000f*statue.getRotatingSpeed()) % 360));
      float sc = statue.getModelScale();
      mask.scale(sc,-sc,sc);
      mask.translate(-statue.getModelCenterX(),-statue.getModelCenterY(),-statue.getModelCenterZ());
      // A wire behind a partly transmitting sheet must still occlude the light.
      mask.hint(DISABLE_DEPTH_TEST);
      mask.blendMode(LIGHTEST);
      mask.shader(silhouette);
      statue.drawModel(mask, now / 1000.0f);
      mask.resetShader();
      mask.blendMode(BLEND);
      mask.hint(ENABLE_DEPTH_TEST);
      mask.endDraw();
      if (sampledAt<0) {
        Texture tex=((PGraphicsOpenGL)mask).getTexture();
        penumbra.set("slope",tex.invertedX() ? -slopeX : slopeX,tex.invertedY() ? -slopeZ : slopeZ);
      }
      sampledAt = now;
    }

  }

  void display(float top, float floorY) {
    pushStyle();
    noLights();
    noStroke();
    noTint();
    fill(255);
    textureMode(NORMAL);
    hint(DISABLE_DEPTH_MASK);
    shader(penumbra);
    float half=StudyFittings.CAP_HALF-StudyFittings.CAP_BEVEL;
    drawReceiver(top,0,-half,-half,half,half);
    float drop = floorY-top;
    drawReceiver(floorY,drop,left,nearZ,right,farZ);
    resetShader();
    hint(ENABLE_DEPTH_MASK);
    popStyle();
  }

  private void drawReceiver(float y,float gap,float x0,float z0,float x1,float z1) {
    penumbra.set("receiverGap",gap);
    float x=gap*slopeX, z=gap*slopeZ;
    beginShape(QUADS);
    texture(mask);
    vertex(x+x0,y-0.2f,z+z0,0.5f+x0/span,0.5f+z0/span);
    vertex(x+x1,y-0.2f,z+z0,0.5f+x1/span,0.5f+z0/span);
    vertex(x+x1,y-0.2f,z+z1,0.5f+x1/span,0.5f+z1/span);
    vertex(x+x0,y-0.2f,z+z1,0.5f+x0/span,0.5f+z1/span);
    endShape();
    // Flush this plane before changing the blur uniforms for the next receiver.
    ((PGraphics3D)g).flush();
  }
}
