import processing.core.*;
public class Timing extends APCSA_GalleryStarter {
  // Rotate at each 0-4 shortcut, allow 60 warmup frames and sample the next 180.
  long began;
  float[] ms=new float[180];
  int[] places={0,1,2,3,4};
  public void draw(){
    try{
      int at=(frameCount-1)/240,frame=(frameCount-1)%240;
      if(frame==0) museum.visit(places[at]);
      engine.yaw+=0.0016f;
      super.draw();
      if(frame>=60){
        ms[frame-60]=(System.nanoTime()-began)/1e6f;
        if(frame==239){
          java.util.Arrays.sort(ms);
          float sum=0;for(float v:ms)sum+=v;
          println("loc "+places[at]+" mean fps "+(180000f/sum)+" median ms "+ms[90]+" p95 ms "+ms[171]);
          if(at==4)exit();
        }
      }
      began=System.nanoTime();
    }catch(Throwable t){t.printStackTrace();Runtime.getRuntime().halt(2);}
  }
  public static void main(String[]args){PApplet.runSketch(new String[]{"--sketch-path="+args[0],"Timing"},new Timing());}
}
