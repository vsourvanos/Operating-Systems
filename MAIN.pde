Hardware pc;
OperatingSystem os;
public enum STATE { NEW, READY, BLOCKED, RUNNING, EXITING }

//Simulator
Simulator sim;

public void setup(){
  size(1500, 800);
  //setup the hardware. Arguments: Number of RAM Chips, Size of each chip (in chars) 
  pc = new Hardware(4, 60);
  pc.installComponents();
  //setup the OS. arguments: Number of user partitions in RAM when we boot. If -1 variable partitions
  //You can adapt the kernel image according to the complexity of each kernel routine 
  os = new OperatingSystem(-1, "I*K*C*M***WA*SD*X*O");
  //Creating and adding to the kernel process.
  sim = new Simulator();
  setupRequests(); 
  sim.startSimulation();
  
}

void setupRequests() {
  //FEEL FREE TO EXPERIMENT WITH THIS LIST
  //REMEMBER new Request(time, keyPressed)
  sim.userRequests.add(new Request(3, 1));
  sim.userRequests.add(new Request(38, 2));
  //sim.userRequests.add(new Request(58, 3));
  //sim.userRequests.add(new Request(70, 1));
  //sim.userRequests.add(new Request(78, 2));
  //sim.userRequests.add(new Request(90, 3));
  //sim.userRequests.add(new Request(98, 1));
  //sim.userRequests.add(new Request(140, 3));
  //sim.userRequests.add(new Request(161, 2));
  //sim.userRequests.add(new Request(171, 2));
  //sim.userRequests.add(new Request(192, 3));
}

void draw(){
  sim.update();
}

void keyPressed(){
  if(key == CODED){
    if(keyCode == LEFT){
      sim.decreaseSpeed();
    }else if(keyCode == RIGHT){
      sim.increaseSpeed();
    }
  }else{
    if(key == '1'){
      pc.kbd.userInput(1);  
    }else if(key == '2'){
      pc.kbd.userInput(2);  
    }else if(key == '3'){
      pc.kbd.userInput(3);  
    }else if(key == 'p' || key == 'P'){
      sim.isRunning = !sim.isRunning;  
    }else if(key == 'q' || key == 'Q'){
      sim.endSimulation();  
    }else if(key == 's' || key == 'S'){
      if(sim.isRunning) sim.isRunning = false;
      sim.step();
    }
  }
}

String int2String(int num, int stringSize) {
  String intAsString = String.valueOf(num);
  String space="";
  int intSize = intAsString.length();
  if(stringSize>intSize){
    int d = stringSize - intSize;
    for(int i=0; i<d; i++){
        space += " ";  
    }
    intAsString = space+intAsString;
  }
  return intAsString;
}
