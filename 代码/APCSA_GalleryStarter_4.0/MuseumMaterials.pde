class MuseumMaterials {
  final PShader surface=loadShader("chord.frag","chord.vert");
  final MuseumLighting light;
  final MuseumScreen screen=new MuseumScreen();

  MuseumMaterials(MuseumLighting lighting,ExhibitLights tracks) {
    light=lighting;
    surface.set("glassOptics",0.92f,1.52f,0.05f);
    surface.set("lightField",light.field);
    surface.set("grain",makeGrain());
    // Adjacent vertical slices occupy distant UV tiles. Mip selection at
    // the boundary would produce false horizontal bands on lit surfaces.
    Texture volume=((PGraphicsOpenGL)g).getTexture(tracks.irradiance);
    volume.colorBuffer(true);
    volume.usingMipmaps(false,4); // Processing Texture.BILINEAR
    // Neighbouring slices are not spatial neighbours. Anisotropic filter
    // footprints would cross unrelated tiles at the floor() boundaries.
    PJOGL context=(PJOGL)beginPGL();
    try {
      GL gl=context.gl;
      if(gl.isExtensionAvailable("GL_EXT_texture_filter_anisotropic")) {
        int[] old=new int[1];
        gl.glGetIntegerv(GL.GL_TEXTURE_BINDING_2D,old,0);
        gl.glBindTexture(GL.GL_TEXTURE_2D,volume.glName);
        gl.glTexParameterf(GL.GL_TEXTURE_2D,GL.GL_TEXTURE_MAX_ANISOTROPY_EXT,1);
        gl.glBindTexture(GL.GL_TEXTURE_2D,old[0]);
      }
    } finally {
      endPGL();
    }
    surface.set("spotAtlas",tracks.irradiance);
  }

  // Tileable value noise. Store cloudy mineral variation and a fine pore channel.
  PImage makeGrain() {
    int size=512;
    java.util.Random seed=new java.util.Random(1582);
    float[] data=new float[size*size];
    for(int resolution=4;resolution<=256;resolution*=2) {
      float[] lattice=new float[resolution*resolution];
      for(int i=0;i<lattice.length;i++) lattice[i]=seed.nextFloat()-0.5f;
      int cell=size/resolution;
      for(int j=0;j<size;j++) {
        int a=(j/cell)*resolution, b=(a+resolution)%lattice.length;
        float v=(j%cell)/(float)cell;
        v=v*v*(3-2*v);
        for(int i=0;i<size;i++) {
          int x=i/cell, nx=(x+1)%resolution;
          float u=(i%cell)/(float)cell;
          u=u*u*(3-2*u);
          float sample=lerp(lerp(lattice[a+x],lattice[a+nx],u),lerp(lattice[b+x],lattice[b+nx],u),v);
          data[j*size+i]+=sample*0.85f/sqrt(resolution);
        }
      }
    }
    PImage result=createImage(size,size,RGB);
    result.loadPixels();
    for(int i=0;i<data.length;i++) {
      int mineral=round(constrain(0.5f+data[i],0,1)*255);
      result.pixels[i]=0xff000000 | mineral<<16 | seed.nextInt(65536);
    }
    result.updatePixels();
    return result;
  }

  void draw(MuseumMesh building, MuseumMesh details) {
    noLights();
    noStroke();
    screen.prepare(surface); // Register the scene sampler before the first bind.
    surface.set("eye",engine.camX,engine.camY,engine.camZ);
    light.apply(surface);
    shader(surface);
    shape(building.solid);
    shape(museum.collection.fittings.solid);
    shape(museum.tracks.solid);
    shape(details.solid);
    details.drawPlantings();
    resetShader();
  }

  void glass(MuseumMesh building,MuseumMesh details) {
    noLights();
    screen.resolve();
    surface.set("resolved",screen.ready);
    float yaw=engine.yaw,pitch=engine.pitch;
    surface.set("rightAxis",-sin(yaw),0f,cos(yaw));
    surface.set("upAxis",cos(yaw)*sin(pitch),-cos(pitch),sin(yaw)*sin(pitch));
    hint(DISABLE_DEPTH_MASK);
    shader(surface);
    if (building.paneCount>0) shape(building.panes);
    if (details.paneCount>0) shape(details.panes);
    resetShader();
    hint(ENABLE_DEPTH_MASK);
    screen.shade();
  }
}
