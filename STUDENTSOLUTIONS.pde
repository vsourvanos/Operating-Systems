public class TemplateRoutine extends KernelRoutine{
  TemplateRoutine(char id){ //letter of your choice, should be unique
    super(id); 
  }
  
  @Override
  public void execute(){
  }
}



// Phase 3: Marina Chatziefraimidou
// Variable partitions: one partition for the kernel, one big free partition for everything else
void setupVariablePartitions() {
  int kernelSize = os.kernelCode.length();                 // how many cells the kernel string needs
  os.partitionTable.add(new Partition(0, kernelSize));

  int freeSize = pc.ram.size - kernelSize;                   // all the RAM that is left after the kernel
  os.partitionTable.add(new Partition(kernelSize, freeSize));   // where does the free block start?

  sim.addToLog("os> Variable partitions: kernel + one free block of " + freeSize + " cells.");
}


// Phase 3: Marina Chatziefraimidou
// First Fit: the first free partition that is big enough, searching from the start of RAM
Partition firstFit(int size) {
  for (int i = 1; i < os.partitionTable.size(); i++) {
    Partition p = os.partitionTable.get(i);
    if (p.isFree && p.size >= size) {
      return p;
    }
  }
  return null;
}


// Phase 3: Marina Chatziefraimidou
// Best Fit: the smallest free partition that is big enough (searches the whole table)
Partition bestFit(int size) {
  Partition best = null;                       // the best block found so far (none yet)
  for (int i = 1; i < os.partitionTable.size(); i++) {
    Partition p = os.partitionTable.get(i);
    if (p.isFree && p.size >= size) {          // p fits
      if (best == null || p.size < best.size) {              // p is better than the best so far
        best = p;
      }
    }
  }
  return best;                                 // null if nothing fits
}


// Phase 3: Marina Chatziefraimidou
// Split: cut a free block in two. The first piece gets exactly 'size' cells, the rest stays free.
void splitPartition(Partition p, int size) {
  if (p.size == size) {
    return;                                   // exact fit: nothing to cut
  }
  int restBase = p.baseAddress + size;        // the rest starts right after the piece we give away
  int restSize = p.size - size;               // what is left of the block
  Partition rest = new Partition(restBase, restSize);   // a new Partition is free by default
  int index = os.partitionTable.indexOf(p);   // where p sits in the table
  os.partitionTable.add(index + 1, rest);     // put rest right after p
  p.size = size;                              // p shrinks to what the program needs
  sim.addToLog("os> Split block at " + p.baseAddress + ": " + size + " used, " + restSize + " free at " + restBase);
}


// Phase 3: Marina Chatziefraimidou
// Which placement rule to use with variable partitions: "FIRST" or "BEST"
String fitRule = "FIRST";

// Phase 3: Marina Chatziefraimidou
// Finds a free block with the chosen rule. Returns null if nothing fits.
Partition findFreePartition(int size) {
  if (fitRule.equals("BEST")) {
    return bestFit(size);
  }
  return firstFit(size);
}
// Phase 4: Vasileios
// kernel routine that merges free blocks
// constructor: receives its letter ('O')
// pass it to KernelRoutine
public class CoalesceRoutine extends KernelRoutine {  
  CoalesceRoutine(char id) {                          
    super(id);                                        
  }
// only for variable partitions
// position of the freed block
// found it
  @Override
  public void execute() {
    if (os.partitionCount == -1) {                    
      int i = -1;                                     
      for (int k = 0; k < os.partitionTable.size(); k++) {
        if (os.partitionTable.get(k).baseAddress == os.active.baseAddress) {
          i = k;                                      
        }
      }
        // 1. RIGHT neighbor first
        // absorb its cells
        // delete the absorbed block
      if (i != -1) {
        // 
        if (i + 1 < os.partitionTable.size() && os.partitionTable.get(i + 1).isFree) {
          os.partitionTable.get(i).size += os.partitionTable.get(i + 1).size;
          os.partitionTable.remove(i + 1);           
          sim.addToLog("os> Coalesced with right neighbour");
        }
        // 2. LEFT neighbour second
        // left absorbs ours
        // delete our block
        if (i - 1 >= 0 && os.partitionTable.get(i - 1).isFree) {
          os.partitionTable.get(i - 1).size += os.partitionTable.get(i).size;
          os.partitionTable.remove(i);                
          sim.addToLog("os> Coalesced with left neighbour");
        }
      }
    }
     // continue to the Scheduler
    sim.addToLog("os> Starting scheduler");
    os.jumpTo('S');                                  
  }
}
