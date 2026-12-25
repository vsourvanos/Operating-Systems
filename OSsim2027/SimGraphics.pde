public class Graphics{
    //Graphics related
  final color lightgreen = #28F741;
  final color green = #28AD1F;
  final color darkgreen = #075D32;
  final color pink = #FFC4F5;
  final color red = #F22735;
  final color maroon =#A00606;
  final color aqua = #62C1FA;
  final color blue = #4C55EA;
  final color darkblue = #0A05A7;
  final color yellow = #FAF026;
  final color orange = #FC8F00;
  final color white = #FFFFFF;
  final color black = #000000;
  final color lightgray =#CCCCCC;
  final color gray = #777777;
  final color darkgray = #333333;

  final int maxFrameRate = 40;

  private PFont courierBold;
  private PFont courier;

  private color CPUoutColor;
  private color CPUinColor;
  private color busColor;
  private color fetchExecute;  
  
  //ArrayList<Drawable> visuals;
  //ArrayList<Drawable> animations;
  
  private ProcessorRenderer cpuVisual;
  private RAMRenderer ramVisual;
  private PartitionListRenderer partitionListVisual;
  private OSInfoRenderer osInfoVisual;
  private RequestsRenderer requestsVisual;
  private KeyboardBufferRenderer keyBufferVisual;
  private ProcessTableRenderer processTableVisual;
  private ProcessQueueRenderer newQueueVisual;
  private ProcessQueueRenderer readyQueueVisual;
  private ProcessQueueRenderer blockQueueVisual;
  private ScreenRenderer screenVisual;
  private ClockRenderer clockVisual;
  
  private float firstcolX, firstrowY, secondrowY;

  Graphics(){
    courierBold = createFont("courbd.ttf", 18);
    courier = createFont("cour.ttf", 18);
    frameRate(maxFrameRate);
    firstcolX = 10;
    firstrowY = 10;
    secondrowY = 230;  
    
    cpuVisual = new ProcessorRenderer();
    cpuVisual.initialise(firstcolX, firstrowY, 100, 0);
    
    ramVisual = new RAMRenderer(os.partitionTable);
    ramVisual.placeNextTo(cpuVisual,30).resize(width-20-ramVisual.getX(), 0);
    
    partitionListVisual = new PartitionListRenderer(os.partitionTable);
    partitionListVisual.initialise(ramVisual.getX(), 190, ramVisual.getW(), 0);
    
    osInfoVisual = new OSInfoRenderer(18);
    osInfoVisual.initialise(firstcolX, secondrowY, 150f, 0f);
    
    requestsVisual = new RequestsRenderer(18);
    requestsVisual.placeNextTo(osInfoVisual, 10).resize(110, 0);
    
    keyBufferVisual = new KeyboardBufferRenderer(18);
    keyBufferVisual.placeNextTo(requestsVisual, 10).resize(50, 0);
    
    newQueueVisual = new ProcessQueueRenderer(os.newQueue, "NEW PROCESSES", 18);
    newQueueVisual.placeNextTo(keyBufferVisual, 10).resize(220, 0);
    
    processTableVisual = new ProcessTableRenderer(os.processTable, 18);
    processTableVisual.placeNextTo(newQueueVisual, 10).resize(430, 0);
    
    readyQueueVisual = new ProcessQueueRenderer(os.readyQueue, "READY PROCESSES", 18);
    readyQueueVisual.placeNextTo(processTableVisual, 10).resize(220, 0);
    
    blockQueueVisual = new ProcessQueueRenderer(os.blockQueue, "BLOCKED PROCESSES", 18);
    blockQueueVisual.placeNextTo(readyQueueVisual, 10).resize(220, 0);
    
    clockVisual = new ClockRenderer();
    clockVisual.initialise(firstcolX+75, secondrowY+225, 150, 150);
    
    screenVisual = new ScreenRenderer();
    screenVisual.initialise(firstcolX, 550, 300, 0);
     
    
  }
  
  public void renderVisuals(){
    background(aqua);
    if (!pc.cpu.inFetchCycle) {
      fetchExecute = lightgreen;
      CPUoutColor = white;
      CPUinColor = fetchExecute;
      busColor = lightgreen;
    } else {
      fetchExecute = blue;
      CPUoutColor = white;
      CPUinColor = fetchExecute;
      busColor = gray;
    }
    
    ramVisual.render();
    cpuVisual.render();    
    partitionListVisual.render();   
    osInfoVisual.render();
    requestsVisual.render();
    keyBufferVisual.render();
    newQueueVisual.render();
    blockQueueVisual.render();
    processTableVisual.render();
    readyQueueVisual.render();    
    clockVisual.render();
    screenVisual.render(); 
  }
  
  public void renderAnimations(){
    clockVisual.render();
  }
}
