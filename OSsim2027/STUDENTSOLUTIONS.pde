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
    if (p.isFree && p.size >= os.active.processSize) {
      return p;
    }
  }
  return null;
}