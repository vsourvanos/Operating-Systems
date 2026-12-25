public abstract class Drawable{
  protected float x, y, w, h;
  
  public void initialise(float x, float y, float w, float h){
    this.x = x;
    this.y = y;
    this.w = w;
    this.h = h;
  }
  
  public Drawable resize(float w, float h){
    this.w = w;
    this.h = h;
    return this;
  }
  
  public Drawable placeNextTo(Drawable other, float d){
    this.x = other.getX() + other.getW() + d;
    this.y = other.getY();
    return this;
  }
    
  public float getX(){return x;}
  public float getY(){return y;}
  public float getW(){return w;}
  public float getH(){return h;}
 
  public abstract void render();
}
//////////////////////////////////////////
public class ProcessorRenderer extends Drawable{

  @Override
  public void render() {
    pushMatrix();
    translate(x, y);
    rectMode(CORNER);
    textFont(sim.graphics.courierBold);
    stroke(0);
    strokeWeight(5);
    //outer rect of top CPU
    fill(sim.graphics.CPUoutColor);
    rect(0, 0, w, w);
    strokeWeight(1);
    fill(sim.graphics.CPUinColor);
    //inner rect of top CPU
    rect(w*0.16, w*0.16, w*0.68, w*0.68, 7);
    fill(sim.graphics.black);
    pushStyle();
    textSize(50);
    textAlign(CENTER, CENTER);
    text(pc.cpu.IR, w*0.5, w*0.5);
    popStyle();
    triangle(w*0.05, w*0.85, w*0.05, w*0.95, w*0.15, w*0.95);
    pushStyle();
    textAlign(CENTER, CENTER);
    textSize(10);
    strokeWeight(1);
    //interrupts
    if (pc.cpu.interruptsEnabled) {
      fill(sim.graphics.green);
      rect(0, w, w, w*0.20);
      fill(sim.graphics.black);
      text("Int/pts Enabled", w*0.5, w*1.1);
    } else {
      fill(sim.graphics.red);
      rect(0, w, w, w*0.20);
      fill(sim.graphics.black);
      text("Int/pts Disabled", w*0.5, w*1.1);
    }
    if(pc.cpu.privilegeBit) fill(sim.graphics.red);
    else fill(sim.graphics.green);
    rect(0, 1.2*w, w, 0.2*w);
    fill(sim.graphics.black);
    text("Priviliged Mode", (0.5)*(w/(pc.pic.ivt.size())), w*1.3);
    //for(int i=0; i<pc.pic.ivt.size(); i++){
    //  if(pc.pic.ivt.get(i).flag) fill(sim.graphics.red);
    //  else fill(sim.graphics.green);  
    //  rect((i)*(w/(pc.pic.ivt.size())), 1.4*w, (w/(pc.pic.ivt.size())), 0.2*w);
    //  fill(sim.graphics.black);
    //  text(pc.pic.ivt.get(i).identifier, (i+0.5)*(w/(pc.pic.ivt.size())), w*1.5);
    //}
    drawRegister("BAR", pc.cpu.BAR, 0, 1.4*w);
    //counter register
    drawRegister("PCR", pc.cpu.PCR, 0, 1.6*w);
    //MAR
    drawRegister("MAR", pc.cpu.MAR, 0, 1.8*w);
    popStyle();
    popMatrix();
  }  
    
  void drawRegister(String name, int value, float x, float y){
    pushStyle();
    textSize(16);
    fill(sim.graphics.white);
    rectMode(CORNER);
    rect(x, y, w, w*0.20);
    fill(sim.graphics.black);
    textAlign(LEFT, CENTER);
    text(name+": "+value, x+10, y+0.1*w);
    popStyle();
  }
  
}
/////////////////////////////////////////
public class ClockRenderer extends Drawable{ 
  
  public void render() {
    fill(sim.graphics.aqua);
    circle(x,y,w);
    fill(sim.graphics.fetchExecute);
    float inc = (frameCount % sim.speed)*TWO_PI/sim.speed;
    noStroke();
    arc(x, y, w, w, -HALF_PI, -HALF_PI+inc, PIE);
    pushStyle();
    textFont(sim.graphics.courierBold);
    textSize(w*0.4);
    fill(sim.graphics.black);
    textAlign(CENTER, CENTER);
    text(pc.clk, x, y);
    popStyle();
  }
  
}
//////////////////////////////////////////
public class OSInfoRenderer extends Drawable{
  private float ts;
  
  OSInfoRenderer(float textSize){
    ts = textSize;
  }
  
  public void render(){
    pushMatrix();
    translate(x, y);
    noStroke();
    rectMode(CORNER);
    textSize(ts);
    fill(sim.graphics.darkgreen);
    rect(0, 0, w, ts*1.2);
    rect(0, 2*ts*1.2+5, w, ts*1.2);
    fill(sim.graphics.white);
    rect(0, ts*1.2, w, ts*1.2);
    rect(0, 3*ts*1.2+5, w, ts*1.2);
    
    textAlign(CENTER, CENTER);
    textFont(sim.graphics.courierBold);
    fill(sim.graphics.white);
    text("Active", w/2, ts/2);    
    text("Sus/ded", w/2, 2*ts*1.2+ts/2+5);
  
    fill(sim.graphics.black);
    textFont(sim.graphics.courier);
    text(os.active==null?"NULL":os.active.pid+"", w/2, ts*1.2+ts/2);
    String sus = os.suspended==null?"NULL":os.suspended.pid+"";
    text(sus, w/2, 3*ts*1.2+ts/2+5);
    popMatrix();
  }
}
//////////////////////////////////////////
public class RAMRenderer extends Drawable{
  
  ArrayList<Partition> partitionTable;
  float sqSize;
  
  RAMRenderer(ArrayList<Partition> partitionTable){
    this.partitionTable = partitionTable;
  }
  
  public void render() {
    sqSize = w / pc.ram.maxSizeInBank;
    pushMatrix();
    translate(x, y);
    textFont(sim.graphics.courier);
    
    for (int i=0; i<pc.ram.banks; i++) {
      drawRAMBank(i, false);
    }
    for (int i=pc.ram.banks; i<pc.ram.maxBanks; i++) {
      drawRAMBank(i, true);
    }
    popMatrix();
  }
  
  private void drawRAMBank(int bank, boolean empty) {
    int squares = pc.ram.sizeInBank;
    stroke(0);
    pushMatrix();
    translate(0, 45*bank);
    textAlign(CENTER, CENTER);
    int partitionIndex;
    if (!empty) {
      //draw the BUS lines
      for (int i=0; i<pc.ram.maxSizeInBank; i++) {
        drawBus(i, sqSize, sim.graphics.darkgray);
      }
      for (int i=0; i<pc.ram.maxSizeInBank; i++) {
        if(i<squares){
        //Draw the partitions
          partitionIndex = findPI(bank*pc.ram.sizeInBank+i);
          //println("Bank = "+bank+" Address = "+(bank*pc.RAMSizeInBank+i)+" PI = "+partitionIndex);
          if (partitionIndex%2==1) {
            fill(sim.graphics.white);
          } else {
            fill(sim.graphics.black);
          }
          noStroke();
          if(partitionIndex>-1){
            rect(i*sqSize, -0.15*sqSize, sqSize, sqSize*1.3);
          }
          if(partitionIndex>-1){
            if((bank*pc.ram.sizeInBank+i) == partitionTable.get(partitionIndex).baseAddress){
              pushStyle();
              textSize(8);
              fill(sim.graphics.black);
              textAlign(CENTER, BOTTOM);
              text(bank*pc.ram.sizeInBank+i, i*sqSize, -0.15*sqSize);
              popStyle();
            }
          }
          
          //draw the ram
          if (pc.cpu.MAR == i+bank*pc.ram.sizeInBank) {
            fill(sim.graphics.fetchExecute);
            drawBus(i, sqSize, sim.graphics.busColor);
          } else if (pc.ram.memory[bank][i]== ' '){
            fill(sim.graphics.white);
          }else if (bank == 0 && i<partitionTable.get(0).size){
            fill(sim.graphics.lightgray);
          }else{
            fill(sim.graphics.pink);
          }
          stroke(sim.graphics.black);
          
          square(i*sqSize, 0, sqSize);
          fill(0);
          text(pc.ram.memory[bank][i], i*sqSize+sqSize/2, sqSize/2);
        }else{
          fill(sim.graphics.gray);
          stroke(sim.graphics.black);
          rect(i*sqSize, -0.15*sqSize, sqSize, sqSize*1.3);
        }
      }
    } else {
      for (int i=0; i<pc.ram.maxSizeInBank; i++) {
        fill(sim.graphics.gray);
        stroke(sim.graphics.black);
        rect(i*sqSize, -0.15*sqSize, sqSize, sqSize*1.3);
        drawBus(i, sqSize, sim.graphics.gray);
      }
    }
    popMatrix();
  }
  
  private int findPI(int address) {
    int result = -1;
    for (Partition p : partitionTable) {
      if (address>=p.baseAddress && address<p.baseAddress+p.size) {
        result =  partitionTable.indexOf(p);
        break;
      }
    }
    return result;
  }
  
  private void drawBus(int i, float sqSize, color c){
    stroke(c);
    strokeWeight(2);
    strokeCap(ROUND);
    line(i*sqSize+0.5*sqSize, sqSize, i*sqSize+0.5*sqSize, 1.5*sqSize);
    line(i*sqSize+0.5*sqSize, 1.5*sqSize, -2*sqSize, 1.5*sqSize);
    strokeWeight(1);
    stroke(sim.graphics.black);
  }  
  
}
//////////////////////////////////
public class RequestsRenderer extends Drawable{
  private int ts;
  
  RequestsRenderer(int ts){
    this.ts =ts;
  }
  
  public void render() {
    pushMatrix();
    translate(x, y);

    noStroke();
    rectMode(CORNER);
    textSize(ts);
    textFont(sim.graphics.courierBold);

    fill(sim.graphics.darkgreen);
    rect(0, 0, w, ts*1.2);
    textAlign(CENTER, CENTER);
    fill(sim.graphics.white);
    text("USER REQs", w/2, ts/2-2);


    fill(sim.graphics.green);
    rect(0, ts*1.2, w, ts*1.2);
    textAlign(LEFT, CENTER);
    fill(sim.graphics.white);
    text("  t : Key", 0, ts*1.2+ts/2-2);

    textFont(sim.graphics.courier);
    int count =0;
    for (int i=0; i<sim.userRequests.size(); i++) {
      if (sim.userRequests.get(i).time <= pc.clk) {
        if (i == 0) {
          fill(sim.graphics.red);
        } else {
          fill(sim.graphics.pink);
        }
      } else {
        fill(sim.graphics.white);
      }
      rect(0, (count+2)*ts*1.2, w, ts*1.2+2);
      fill(sim.graphics.black);
      text(sim.userRequests.get(i).toString(), 0, (count+2)*ts*1.2+ts/2-2);
      count++;
    }
    popMatrix();
  }
  
}
///////////////////////////////////////
public class KeyboardBufferRenderer extends Drawable{
  int ts;
  
  KeyboardBufferRenderer(int ts){
    this.ts = ts;  
  }
 
  public void render(){
    pushMatrix();
    translate(x, y);

    noStroke();
    rectMode(CORNER);
    textSize(ts);
    textFont(sim.graphics.courierBold);

    fill(sim.graphics.darkgreen);
    rect(0, 0, w, ts*1.2);
    textAlign(CENTER, CENTER);
    fill(sim.graphics.white);
    text("BUFF", w/2, ts/2-2);


    fill(sim.graphics.green);
    rect(0, ts*1.2, w, ts*1.2);
    textAlign(CENTER, CENTER);
    fill(sim.graphics.white);
    text("Key", w/2, ts*1.2+ts/2-2);

    textFont(sim.graphics.courier);

    for (int i=0; i<pc.kbd.buffer.size(); i++) {
      fill(sim.graphics.white);
      rect(0, (i+2)*ts*1.2, w, ts*1.2+2);
      fill(sim.graphics.black);
      text(pc.kbd.buffer.get(i), w/2, (i+2)*ts*1.2+ts/2-2);
    }
    popMatrix();          
  }
  
}
////////////////////////////////
public class PartitionListRenderer extends Drawable{
  
  ArrayList<Partition> partitionTable;
  
  PartitionListRenderer(ArrayList<Partition> partitionTable){
    this.partitionTable = partitionTable;  
  }
  
  public void render(){
    float sqSize;
    float start=0;
    pushMatrix();
    pushStyle();
    translate(x, y);
    for(int i=0; i<partitionTable.size(); i++){
      sqSize = w * partitionTable.get(i).size / pc.ram.size ;
      if(partitionTable.get(i).isFree){
        fill(sim.graphics.white);  
      }else{
        fill(sim.graphics.lightgray);  
      }
      rect(start, 0, sqSize, 20);
      fill(sim.graphics.black);
      textAlign(CENTER, CENTER);
      textSize(18);
      text(partitionTable.get(i).size, start+sqSize/2, 10);
      textSize(12);
      textAlign(CENTER, BOTTOM);
      text(partitionTable.get(i).baseAddress, start, 0);
      start += sqSize;
    }
    popStyle();
    popMatrix();
  }
}
///////////////////////////////
public class ProcessTableRenderer extends Drawable{
  int ts;
  ArrayList<PCB> processTable;
  
  
  ProcessTableRenderer(ArrayList<PCB> table, int ts){
    this.ts = ts;  
    this.processTable = table;
  }

  public void render(){
    pushMatrix();
    translate(x, y);

    noStroke();
    rectMode(CORNER);
    textSize(ts);
    textFont(sim.graphics.courierBold);

    fill(sim.graphics.darkgreen);
    rect(0, 0, w, ts*1.2);
    textAlign(CENTER, CENTER);
    fill(sim.graphics.white);
    text("PROCESS TABLE", w/2, ts/2-2);

    fill(sim.graphics.green);
    rect(0, ts*1.2, w, ts*1.2);
    textAlign(LEFT, CENTER);
    fill(sim.graphics.white);
    text(" PID : BA : PC : STATE   : Name", 0, ts*1.2+ts/2-2);

    textFont(sim.graphics.courier);
    int count =0;
    for (PCB p : processTable) {
      if (p.isSystemProcess) fill(sim.graphics.lightgray);
      else fill(sim.graphics.white);
      rect(0, (count+2)*ts*1.2, w, ts*1.2+2);
      if (p.state==STATE.NEW) fill(sim.graphics.orange);
      else if (p.state==STATE.READY) fill(sim.graphics.darkgreen);
      else if (p.state==STATE.BLOCKED) fill(sim.graphics.red);
      else if (p.state==STATE.RUNNING) fill(sim.graphics.blue);
      else fill(sim.graphics.maroon);
      text(p.toString(), 0, (count+2)*ts*1.2+ts/2-2);
      count++;
    }
    popMatrix();
  }
  
}
////////////////////////////////////////
public class ProcessQueueRenderer extends Drawable{
  ArrayList<PCB> queue;
  String title;
  int ts;
  
  ProcessQueueRenderer(ArrayList<PCB> queue, String title, int ts){
    this.queue = queue;
    this.title = title;
    this.ts = ts;
  }

  public void render(){
    pushMatrix();
    translate(x, y); 

    noStroke();
    rectMode(CORNER);
    textSize(ts);
    textFont(sim.graphics.courierBold);

    fill(sim.graphics.darkgreen);
    rect(0, 0, w, ts*1.2);
    textAlign(CENTER, CENTER);
    fill(sim.graphics.white);
    text(title, w/2, ts/2-2);

    fill(sim.graphics.green);
    rect(0, ts*1.2, w, ts*1.2);
    textAlign(LEFT, CENTER);
    fill(sim.graphics.white);
    text("PID :Load:Prio:Size", 5, ts*1.2+ts/2-2);

    int count =0;
    textFont(sim.graphics.courier);
    for (PCB p : queue) {
      fill(sim.graphics.white);
      rect(0, (count+2)*ts*1.2, w, ts*1.2+2);
      fill(sim.graphics.black);
      text(int2String(p.pid, 3)+" :"+int2String(p.loadTime, 3)+" :"+int2String(p.priority,2)+"  : "+int2String(p.codeSize,2), 5, (count+2)*ts*1.2+ts/2-2);
      count++;
    }
    popMatrix();
  }
}
///////////////////////////////
public class ScreenRenderer extends Drawable{

  void render() {
    textFont(sim.graphics.courierBold);
    fill(sim.graphics.black);
    textAlign(LEFT, TOP);
    text(sim.explanation, x, y);
  }
}
