import com.jogamp.opengl.GL;
import com.jogamp.opengl.GL2ES3;

// Resolve the opaque P3D framebuffer once. Both textures stay on the GPU.
// Transparent surfaces read colour, the contact pass reads linearized depth.
class MuseumScreen {
  final PShader ao=loadShader("contact.frag");
  PImage colour,depth;
  int framebuffer;
  boolean available=true, ready;
  final int[] saved=new int[4];

  // P3D updates the shaders' resolution uniform on every bind. The two
  // attachments must match that physical viewport, even on a HiDPI display.
  void prepare(PShader material) {
    int w=g.pixelWidth,h=g.pixelHeight;
    if(w<=0 || h<=0 || !available) return;
    if(colour!=null && colour.width==w && colour.height==h) return;
    ready=false;
    if(colour!=null) {
      g.removeCache(colour);
      g.removeCache(depth);
    }
    colour=createImage(w,h,ARGB);
    depth=createImage(w,h,ARGB);
    material.set("opaqueScene",colour);
    ao.set("depthMap",depth);
  }

  void resolve() {
    if(!available || colour==null || colour.width!=g.pixelWidth || colour.height!=g.pixelHeight) {
      ready=false;
      return;
    }
    int w=colour.width,h=colour.height;
    PGraphicsOpenGL pg=(PGraphicsOpenGL)g;
    pg.flush();
    Texture rgb=pg.getTexture(colour), z=pg.getTexture(depth);
    PJOGL context=(PJOGL)beginPGL();
    try {
      GL2ES3 gl=context.gl.getGL2ES3();
      gl.glGetIntegerv(GL.GL_DRAW_FRAMEBUFFER_BINDING,saved,0);
      gl.glGetIntegerv(GL.GL_READ_FRAMEBUFFER_BINDING,saved,1);
      gl.glGetIntegerv(GL.GL_TEXTURE_BINDING_2D,saved,2);
      try {
        // Processing's get()/Photo Mode can leave GL_FRONT as the read
        // buffer. Refraction must sample this frame even after a snapshot.
        if(saved[0]==0) {
          gl.glBindFramebuffer(GL.GL_READ_FRAMEBUFFER,0);
          gl.glGetIntegerv(GL2ES3.GL_READ_BUFFER,saved,3);
          gl.glReadBuffer(GL.GL_BACK);
        }
        if(!ready) allocate(gl,rgb,z);
        gl.glBindFramebuffer(GL.GL_READ_FRAMEBUFFER,saved[0]);
        gl.glBindFramebuffer(GL.GL_DRAW_FRAMEBUFFER,framebuffer);
        gl.glBlitFramebuffer(0,0,w,h,0,0,w,h,
                             GL.GL_COLOR_BUFFER_BIT | GL.GL_DEPTH_BUFFER_BIT,GL.GL_NEAREST);
        if(!ready) {
          int error=gl.glGetError();
          if(error!=GL.GL_NO_ERROR) throw new IllegalStateException("GL resolve error "+error);
          ready=true;
        }
      } finally {
        gl.glBindTexture(GL.GL_TEXTURE_2D,saved[2]);
        gl.glBindFramebuffer(GL.GL_DRAW_FRAMEBUFFER,saved[0]);
        if(saved[0]==0) {
          gl.glBindFramebuffer(GL.GL_READ_FRAMEBUFFER,0);
          gl.glReadBuffer(saved[3]);
        }
        gl.glBindFramebuffer(GL.GL_READ_FRAMEBUFFER,saved[1]);
      }
    } catch(RuntimeException unsupported) {
      ready=available=false;
      println("[Chord] Baked occlusion and reflective glass only: "+unsupported.getMessage());
    } finally {
      endPGL();
    }
  }

  void allocate(GL2ES3 gl,Texture rgb,Texture z) {
    if(framebuffer==0) {
      int[] id=new int[1];
      gl.glGenFramebuffers(1,id,0);
      framebuffer=id[0];
    }
    gl.glBindFramebuffer(GL.GL_FRAMEBUFFER,framebuffer);
    // Keep Processing from regenerating mipmaps on the depth/stencil target.
    rgb.colorBuffer(true);
    z.colorBuffer(true);
    gl.glBindTexture(GL.GL_TEXTURE_2D,rgb.glName);
    gl.glTexParameteri(GL.GL_TEXTURE_2D,GL.GL_TEXTURE_MIN_FILTER,GL.GL_LINEAR);
    gl.glFramebufferTexture2D(GL.GL_FRAMEBUFFER,GL.GL_COLOR_ATTACHMENT0,GL.GL_TEXTURE_2D,rgb.glName,0);
    gl.glBindTexture(GL.GL_TEXTURE_2D,z.glName);
    gl.glTexParameteri(GL.GL_TEXTURE_2D,GL.GL_TEXTURE_MIN_FILTER,GL.GL_NEAREST);
    gl.glTexParameteri(GL.GL_TEXTURE_2D,GL.GL_TEXTURE_MAG_FILTER,GL.GL_NEAREST);
    gl.glTexImage2D(GL.GL_TEXTURE_2D,0,GL.GL_DEPTH24_STENCIL8,depth.width,depth.height,0,
                    GL.GL_DEPTH_STENCIL,GL.GL_UNSIGNED_INT_24_8,(java.nio.Buffer)null);
    gl.glFramebufferTexture2D(GL.GL_FRAMEBUFFER,GL2ES3.GL_DEPTH_STENCIL_ATTACHMENT,GL.GL_TEXTURE_2D,z.glName,0);
    if(gl.glCheckFramebufferStatus(GL.GL_FRAMEBUFFER)!=GL.GL_FRAMEBUFFER_COMPLETE)
      throw new IllegalStateException("Unsupported depth format");
  }

  void shade() {
    if(!ready) return;
    ao.set("focal",depth.height/(2*tan(radians(museum.fieldOfView)*0.5f)));
    hint(DISABLE_DEPTH_TEST);
    camera();
    ortho();
    pushStyle();
    rectMode(CORNER);
    noStroke();
    fill(255);
    shader(ao);
    rect(0,0,width,height);
    resetShader();
    popStyle();
    hint(ENABLE_DEPTH_TEST);
  }
}
