public abstract class KernelRoutine {
  char id;           // The capital letter (e.g., 'S', 'K')
  int entryAddress;  // The index of the FIRST '*' in the kernel string
  int exitAddress;   // The index of the capital letter itself

  KernelRoutine(char id) {
    this.id = id;
  }

  // This is the Java logic the student will write
  public abstract void execute(); 
}

/////////////////////////////////////

public class IdleProcess extends KernelRoutine {
  
  IdleProcess(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // Reset the PCR to its own address to loop forever
    pc.cpu.PCR = this.entryAddress; 
    
    // Ensure we stay in kernel mode
    pc.cpu.privilegeBit = true;
    sim.addToLog("os> System Idle");
  }
}

/////////////////////////////////////

public class KeyboardRoutine extends KernelRoutine {
  
  KeyboardRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    os.inKernelRoutine = true;
    // 1. Consume the key directly from the hardware's ArrayList
    int k = pc.kbd.buffer.remove(0);
    
    // 2. Information Flow: Update the 'request' transit variable
    os.request = "program" + k + ".exe";
    
    // 3. Check if there are more keys waiting. If yes, ring the alarm again.
    if (!pc.kbd.buffer.isEmpty()) {
      pc.pic.keyboardIRQ.flag = true;
    }

    sim.addToLog("os> Keyboard Routine executed. Request for: " + os.request);

    // 3. Information Flow: Chain to the next routine (Process Creator)
    sim.addToLog("os> Starting process creator");
    os.jumpTo('C'); 
  }
}

///////////////////////////////////////////

public class CreatorRoutine extends KernelRoutine {
  
  CreatorRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // 1. If there was a process running (except idle), "suspend" it so we don't lose it
    if (!os.active.isSystemProcess && os.suspended == null) {     
      os.suspended = os.active; // Moves it to the "waiting" slot
      sim.addToLog("os> Preempted PID " + os.suspended.pid + " to handle keyboard.");
    }

    // 2. Instantiate the new PCB
    // Base address -1 because 'M' hasn't allocated RAM yet
    PCB newProcess = new PCB(-1, os.request); 
    
    // 3. Register the new process
    os.processTable.add(newProcess);
    os.newQueue.add(newProcess);
    
    // 4. Set the 'active' pointer to the NEW process
    // This tells the upcoming Memory Manager ('M') which one to load
    os.active = newProcess;
    
    sim.addToLog("os> Created " + newProcess.filename + " (Size: " + newProcess.codeSize + ")");
    sim.addToLog("os> Starting the memory Manager");
    os.jumpTo('M');
  }
}

///////////////////////////////////////

public class MemoryManagerRoutine extends KernelRoutine {
  
  MemoryManagerRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    Partition selectedPart = null;

    // Phase 3: Marina Chatziefraimidou
    if (os.partitionCount == -1) {
      selectedPart = findFreePartition(os.active.processSize);
      if (selectedPart != null) {
        splitPartition(selectedPart, os.active.processSize);
      }
    } else {
      // 1. Search for a partition that is both FREE and LARGE ENOUGH 
      for (int i = 1; i < os.partitionTable.size(); i++) {
        Partition p = os.partitionTable.get(i);
        
        // Compare partition limit against the PCB's processSize 
        if (p.isFree && p.size >= os.active.processSize) {
          selectedPart = p;
          break; 
        }
      }
    }
    
    
    // --- SUCCESS PATH ---
    if (selectedPart != null) {
      
      selectedPart.isFree = false;
      os.active.baseAddress = selectedPart.baseAddress;
      
      sim.addToLog("os> Memory allocated. Using Partition at "+selectedPart.baseAddress);
      sim.addToLog("os> Starting Writer.");
      os.jumpTo('W'); 
      
    } 
    // --- FAILURE PATH ---
    else {     
      sim.addToLog("os> Out of Memory! Cancelling request.");
      sim.requestFails++;
      // Clean up the failed attempt
      os.processTable.remove(os.active);
      os.newQueue.remove(os.active);
      
      // Instead of deciding here, let the Scheduler pick the next 'active'
      sim.addToLog("os> Starting scheduler");
      os.jumpTo('S'); 
    }
  }
}

/////////////////////////////////////////

public class WriterRoutine extends KernelRoutine {
  
  WriterRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // 1. Get the code string from the HDD
    String code = pc.hdd.read(os.active.filename);
    
    if (code != null) {
      // 2. Write the Code/Data from HDD to RAM
      for (int i = 0; i < code.length(); i++) {
        char val = code.charAt(i);
        pc.ram.write(val, os.active.baseAddress + i);
      }
      
      // 3. Write the Process Tail (Heap/Stack) to RAM
      // We start writing immediately after the code length
      for (int i = 0; i < os.processTail.length(); i++) {
        char val = os.processTail.charAt(i);
        int address = os.active.baseAddress + code.length() + i;
        pc.ram.write(val, address);
      }
      
      sim.addToLog("os> Loaded to RAM " + os.active.filename);
      sim.addToLog("os> Starting Admitter");
      os.jumpTo('A');
    }
  }
}

///////////////////////////////////////////

public class AdmitterRoutine extends KernelRoutine {
  
  AdmitterRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // 1. Use the internal PCB method to change state [NEW -> READY]
    // This sets state = STATE.READY inside the PCB object 
    os.active.admit();
    
    // 2. Set the load time for accounting purposes
    os.active.loadTime = pc.clk;
    
    // 3. Move the process to the Ready Queue
    os.newQueue.remove(os.active);
    os.readyQueue.add(os.active);
    
    sim.addToLog("os> Process " + os.active.pid + " admitted to Ready Queue.");

    // 4. Hand over to the Scheduler
    // The Scheduler will now decide who gets the CPU next
    sim.addToLog("os> Starting scheduler");
    os.jumpTo('S');
  }
}

///////////////////////////////////

public class SchedulerRoutine extends KernelRoutine {
  SchedulerRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // Simple logic: 
    //if we suspended someone, bring them back;     
    if (os.suspended != null) {
      os.active = os.suspended;
      os.suspended = null;
      sim.addToLog("os> Scheduler selected suspended process (PID = "+os.active.pid+")");
    } 
    //otherwise, pick from readyQueue if not empty.
    else if (!os.readyQueue.isEmpty()) {
      os.idlePCB.state = STATE.READY;
      os.active = os.readyQueue.remove(0); //FCFS
      sim.addToLog("os> Scheduler selected process from ready queue (PID = "+os.active.pid+")");
    } 
    //finally, if readyQueue is empty go to idle
    else {
      os.active = os.idlePCB;
      sim.addToLog("os> Scheduler selected idle process (PID = "+os.active.pid+")");
    }
    
    sim.addToLog("os> Starting dispatcher");
    os.jumpTo('D'); // Always go to Dispatcher to set hardware state
  }
}

////////////////////////////////////////////

public class DispatcherRoutine extends KernelRoutine {
  DispatcherRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // 1. Software state update
    os.active.start(); 

    // 2. Hardware Context Switch
    pc.cpu.PCR = os.active.programCounter;
    pc.cpu.BAR = os.active.baseAddress;

    // 3. Permission Hand-off
    // If it's a user process, privilegeBit becomes false. 
    // If it's the IdleProcess, it remains true.
    pc.cpu.privilegeBit = os.active.isSystemProcess; 
    pc.cpu.interruptsEnabled = true;
    // 4. OS status update
    os.inKernelRoutine = false; 
    
    sim.addToLog("os> Dispatcher completed! Dispatched process with PID " + os.active.pid);
    //sim.addToLog("Process "+os.active.pid+" BA: "+os.active.baseAddress+", PC: "+os.active.programCounter);
    //sim.addToLog("CPU Register are BAR: "+cpu.BAR+", PCR: "+cpu.PCR);
  }
}

///////////////////////////////////////////

public class DeleterRoutine extends KernelRoutine {
  DeleterRoutine(char id) {
    super(id);
  }

  @Override
  public void execute() {
    // 1. Explicitly ensure we are in Kernel Mode (Safe Practice)
    os.inKernelRoutine = true; 
    pc.cpu.privilegeBit = true;
    
    PCB p = os.active; 
    p.finishTime = pc.clk; // Records finishTime

    // 2. Find and free the partition
    for (Partition part : os.partitionTable) {
      if (part.baseAddress == p.baseAddress) {
        part.isFree = true; 
        
        // Wipe RAM for this partition 
        for (int i = 0; i < part.size; i++) {
          pc.ram.write(' ',part.baseAddress + i);
        }
        break;
      }
    }

    // 3. Remove from the system
    os.processTable.remove(p); 
    
    sim.addToLog("os> Process " + p.pid + " deleted. Finish time = "+p.finishTime);
    // 4. THE HANDOVER: Jump to Scheduler to find a replacement for 'active'
    sim.addToLog("os> Starting coalesce routine");
    os.jumpTo('O');
  }
}
