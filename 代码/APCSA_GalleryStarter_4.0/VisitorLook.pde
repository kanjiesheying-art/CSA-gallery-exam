// The native NEWT window owns the mouse only while the sketch has focus.
// Recenter near an edge and discard the generated center event.
class VisitorLook {
  com.jogamp.newt.Window window;
  boolean captured, paused, warping, havePosition;
  int previousX, previousY;
  long requestedAt;

  void capture() {
    if (captured || paused || !focused || Boolean.getBoolean("chord.test")) return;
    Object nativeWindow=surface.getNative();
    if (nativeWindow instanceof com.jogamp.newt.Window) {
      window=(com.jogamp.newt.Window)nativeWindow;
      if (!window.hasFocus()) return;
      window.setPointerVisible(false);
      window.confinePointer(true);
    }
    captured=true;
    havePosition=false;
    warping=false;
  }

  void release() {
    if (captured && window!=null) {
      window.confinePointer(false);
      window.setPointerVisible(true);
    }
    captured=havePosition=warping=false;
    if(engine!=null) engine.clearMouse();
  }

  void toggle() {
    paused=!paused;
    if (paused) release();
    else capture();
  }

  void motion(int x,int y) {
    if(!captured) return;
    if(warping) {
      boolean atCenter=abs(x-width/2)<=2 && abs(y-height/2)<=2;
      if (!atCenter && System.nanoTime()-requestedAt<50000000L) return;
      warping=false;
      havePosition=false;
    }
    if(havePosition) {
      int dx=x-previousX,dy=y-previousY;
      if(dx!=0 || dy!=0) {
        if(modern && museum.tour.running) museum.tour.cancel();
        engine.lookBy(dx,dy);
      }
    }
    previousX=x;
    previousY=y;
    havePosition=true;
    if(window!=null && (x<width/5 || x>width*4/5 || y<height/5 || y>height*4/5)) {
      warping=true;
      requestedAt=System.nanoTime();
      window.warpPointer(window.getWidth()/2,window.getHeight()/2);
    }
  }
}
