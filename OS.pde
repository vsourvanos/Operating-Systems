public class OperatingSystem {
  private int pidCounter;
  // Shared OS data (OS memory)
  public int partitionCount;
  public ArrayList<Partition> partitionTable;
  public ArrayList<PCB> processTable;
  public ArrayList<PCB> readyQueue;
  public ArrayList<PCB> newQueue;
  public ArrayList<PCB> blockQueue;
  public String request; // Transit variable for filename
  public PCB active;    // Transit variable for the process being handled
  public PCB suspended; // To store a preempted process
  public PCB idlePCB;   // default IDLE process
  public String processTail;

  // Kernel Information
  public boolean inKernelRoutine;
  public String kernelCode;
  public HashMap<Character, KernelRoutine> kernel;
  
  //Interrupt information
  public HashMap<Character, IRQ> ivtLookup; // The OS uses this for Fast Access

  public OperatingSystem(int partitionCount, String kCode) {
    this.pidCounter = 0;
    this.kernelCode = kCode;
    this.partitionTable = new ArrayList<Partition>();
    this.processTable = new ArrayList<PCB>();
    this.readyQueue = new ArrayList<PCB>();
    this.blockQueue = new ArrayList<PCB>();
    this.newQueue = new ArrayList<PCB>();
    this.kernel = new HashMap<Character, KernelRoutine>();
    this.ivtLookup = new HashMap<Character, IRQ>();
    this.processTail = "hhhhssss";
    this.partitionCount = partitionCount;

    // Install the kernel to the HDD
    pc.hdd.write("kernel.sys", kernelCode);
  }
  
  public int getNewPID(){
    return pidCounter++;
  }
  
  private void setupFixedPartitions() {
    // 1. Determine Kernel Partition size
    // The kernel needs exactly enough space for its string
    int kernelSize = kernelCode.length();
    
    // Create and add the Kernel Partition at the very beginning of RAM (Base 0)
    partitionTable.add(new Partition(0, kernelSize));
    
    // 2. Determine User Partition sizes
    // Calculate remaining RAM after reserving space for the kernel
    int remainingRAM = pc.ram.size - kernelSize;
    int userPartSize = remainingRAM / partitionCount;
    
    // 3. Populate the Table with User Partitions
    int currentAddress = kernelSize;
    for (int i = 0; i < partitionCount; i++) {
      // Add a new partition starting where the previous one ended
      partitionTable.add(new Partition(currentAddress, userPartSize));
      currentAddress += userPartSize;
    }
    
    sim.addToLog("os> Partition Table created with " + (partitionCount + 1) + " slots.");
  }
  
  private void analyzeKernelString() {
    int currentEntry = 0;
    for (int i = 0; i < kernelCode.length(); i++) {
      char c = kernelCode.charAt(i);
  
      // If we find an Uppercase letter, it marks the end of a routine
      if (Character.isUpperCase(c)) {
        KernelRoutine r = createRoutineFor(c);
  
        if (r != null) {
          // Map the physical string indices to the routine boundaries
          r.entryAddress = currentEntry;
          r.exitAddress = i;
          
          // Add to the OS's HashMap for quick lookup during call() or jumpTo()
          kernel.put(c, r);
          
          // IF it's an interrupt routine, create the IRQ object
          if (c == 'K') { // Add other interrupt IDs here later, e.g., || c == 'T'
            IRQ irq = new IRQ(r.entryAddress, c); // Using Char as the ID
            irq.flag = false;             // Initialise the flag
            pc.pic.ivt.add(irq);        // Priority for Hardware
            ivtLookup.put(c, irq);        // Fast access for OS           
            pc.pic.keyboardIRQ = irq;   // connect with the hardware
          }
        }
        
        // The next routine starts immediately after this ID character
        currentEntry = i + 1;
      }
    } 
  }
  
  // Helper to keep analyzeKernelString clean
  private KernelRoutine createRoutineFor(char c) {
    KernelRoutine routine = null;
    if (c == 'I') routine = new IdleProcess(c);
    if (c == 'K') routine = new KeyboardRoutine(c);
    if (c == 'C') routine = new CreatorRoutine(c);
    if (c == 'M') routine = new MemoryManagerRoutine(c);
    if (c == 'W') routine = new WriterRoutine(c);
    if (c == 'A') routine = new AdmitterRoutine(c);
    if (c == 'S') routine = new SchedulerRoutine(c);
    if (c == 'D') routine = new DispatcherRoutine(c);
    if (c == 'X') routine = new DeleterRoutine(c); 
    if (c == 'O') routine = new CoalesceRoutine(c);
    sim.addToLog("os> Kernel Routine created for "+c);
    return routine;
  }
  
  public void jumpTo(char routineID) {
    if (kernel.containsKey(routineID)) {
      KernelRoutine target = kernel.get(routineID);
      // Move the hardware PCR to the entryAddress of the next routine
      pc.cpu.PCR = target.entryAddress;
      pc.cpu.BAR = 0;
      // Note: We don't call execute() here. 
      // We let the Hardware fetch the '*' instructions until it hits the ID.
      sim.addToLog("os> Jumping to kernel space, address "+target.entryAddress);
    }
    if(routineID != 'I') pc.cpu.interruptsEnabled = false;
  }
  
  public void call(char instruction) {
    // 1. Check for Software Traps (Special Instructions)
    if (instruction == '$') {
      // Redirect to the entry address of the Deleter ('X')
      // This lets the hardware "walk" the kernel code to the 'X'
      active.finish();
      inKernelRoutine = true;
      this.jumpTo('X'); 
    } 
    // 2. Check for standard Kernel Routine Jumps
    else if (kernel.containsKey(instruction)) {
        if(instruction =='I') inKernelRoutine = false;
        else inKernelRoutine = true;
        kernel.get(instruction).execute();
    }
  }
  
  public void boot() {
    // 1. Initialize partitions (One reserved for Kernel, others for Users)
    // Phase 3: Marina Chatziefraimidou
    if (partitionCount == -1) {
      setupVariablePartitions();
    } else {
      setupFixedPartitions();
    }
    
    // 2. Load the kernel to memory
    for(int i=0; i<kernelCode.length(); i++){
      pc.ram.write(kernelCode.charAt(i),i);  
    }
    
    // 3. Set the partition to occupied
    partitionTable.get(0).isFree = false;
    
    // 4. Analyze the string to prepare routines (Entry/Exit mapping)
    analyzeKernelString();
    
    // 5. Create the Idle PCB
    // We use the Kernel partition (Base 0) and the filename "kernel.sys"
    idlePCB = new PCB(0, "kernel.sys"); 
    idlePCB.state = STATE.RUNNING; // It starts active immediately
    idlePCB.codeSize = 1;
    idlePCB.processSize = 1;
    idlePCB.priority = 5;
    idlePCB.isSystemProcess = true;
    idlePCB.programCounter = kernel.get('I').entryAddress;
    
    // 6. Register it in the process table
    processTable.add(idlePCB);
    
    // 7. Set the system state
    active = idlePCB;
    pc.cpu.privilegeBit = true; 
    inKernelRoutine = false;
       
    sim.addToLog("os> Boot completed. Idle Process (PID 0) initialized.");
  }
}

/////////////////////////////////////////
