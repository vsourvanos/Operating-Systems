public class Simulator{
  ArrayList<ProcessStats> processStatistics;
  int idleTime;
  int contextSwitchTime;
  int utilisationTime;
  int timesBlocked;
  int requestTotal;
  int requestFails;
  PrintWriter output;

  private int speed;
  private boolean isRunning;  
  private ArrayList<Request> userRequests;
  
  String explanation;  
  
  Graphics graphics;
  
  Simulator(){
    speed = 20;
    graphics = new Graphics();
    isRunning = false;  
    userRequests = new ArrayList<Request>();
    processStatistics = new ArrayList<ProcessStats>();
    output = createWriter("Simulation.log");
    addToLog("=============== New Simulation ===============");
    addToLog("==============================================\n");
  }
  
  //PUBLIC METHODS///////////////////////////////
  ///////////////////////////////////////////////
    
  public void increaseSpeed(){
    speed -=5;
    speed = constrain(speed, 1, graphics.maxFrameRate);
  }
  
  public void decreaseSpeed(){
    speed +=5;
    speed = constrain(speed, 1, graphics.maxFrameRate);
  }
  
  public void addToLog(String message){
    println(message);  
    output.println(message);
    explanation += message+"\n";
  }
  
  public void step(){
    //increment the pc.clk
    pc.clk++;
    addToLog("\n============== SIMULATION TIME "+(pc.clk)+" ==============");
    simulateUserInput();
    
    if(pc.cpu.inFetchCycle){
      pc.cpu.fetch();
      updateStats();
      addToLog("pc> fetched "+pc.cpu.IR);
      pc.cpu.inFetchCycle = false;
    }else{ 
      pc.cpu.execute();
      addToLog("pc> executed "+pc.cpu.IR);
      //call os.call(cpu.IR) if the hardware has executed an instruction
      os.call(pc.cpu.IR); 
      updateStats();
      pc.cpu.inFetchCycle = true;
    }    
    graphics.renderVisuals();
    graphics.renderAnimations();
  }
  
  public void update(){
    explanation = "";
    if(frameCount % speed == 0  && isRunning && frameCount>1){
      step();
    }if(isRunning){
      graphics.renderAnimations();
    }
  }
  
  public void startSimulation(){
    //power the hardware on
    addToLog("pc> Computer booting...");
    pc.powerOn(); 
    addToLog("pc> RAM checked. Total RAM available "+pc.ram.size);
    addToLog("pc> HDD found. Looking for OS");
    //load the OS
    addToLog("pc> Operating system found. Booting OS");
    os.boot();
    
  }
  
  public void endSimulation(){
    float avLT = 0;
    float avRT = 0;
    float avTT = 0;
    addToLog("=".repeat(30));
    addToLog("Simulation ended on Time "+pc.clk);
    addToLog("Simulation Statistics:");
    if (processStatistics.isEmpty()) {
      addToLog(" - No statistics");
    } else {
      addToLog("|     PID     | Load Time  | Start Time | Finish Time | Response | Turnarround | Program ");
      for (ProcessStats ps : processStatistics) {
        addToLog(ps.toString());
        avLT += ps.loadTime;
        avRT += ps.responseTime;
        avTT += ps.turnarroundTime;
      }
      avRT /= processStatistics.size();
      avTT /= processStatistics.size();
      avLT /= processStatistics.size();
      addToLog(" - Total requests            = "+ requestTotal);
      addToLog(" - Requests served           = "+ processStatistics.size());
      addToLog(" - Requests failed           = "+ requestFails);
      addToLog(" - Average Load Time         = "+ avLT);
      addToLog(" - Average Responce Time     = "+ avRT);
      addToLog(" - Average Turnarround Time  = "+ avTT);
      addToLog(" - Total simulation time     = "+ pc.clk);
      addToLog(" - Idle time (IT)            = "+ idleTime);
      addToLog(" - Context switch time (CWT) = "+ contextSwitchTime);
      addToLog(" - Utility time (UT)         = "+ utilisationTime);
      addToLog(" - Simulation time = idle + CWT + UT +(1?) ["+pc.clk+" = "+(idleTime+contextSwitchTime+utilisationTime)+" +(1?)]");
    }
    output.flush(); // Writes the remaining data to the file
    output.close(); // Finishes the file
    exit();  
  }
  
  //PRIVATE METHODS//////////////////////////////
  ///////////////////////////////////////////////
  private void simulateUserInput(){
    if(!userRequests.isEmpty() && pc.clk >= userRequests.get(0).time){
      pc.kbd.userInput(userRequests.get(0).request);  
      userRequests.remove(0);
    }
  }
  
  private void updateStats(){
    if(pc.cpu.IR =='I') idleTime++;
    if(os.inKernelRoutine) contextSwitchTime++;
    if(!os.inKernelRoutine && pc.cpu.IR !='I') utilisationTime++;
    if(pc.cpu.IR =='@' && !pc.cpu.inFetchCycle) timesBlocked++;
    if(pc.cpu.IR =='R' && !pc.cpu.inFetchCycle) processStatistics.add(new ProcessStats(os.active));
  }    
}
