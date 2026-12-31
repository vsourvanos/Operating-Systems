class ProcessStats {
  
  int pid;             //Who am I?
  int baseAddress;     //Where am I?
  int loadTime;        //When was I created?
  int startTime;
  int finishTime;
  String name;         //What is the program?
  int responseTime;    //how much time did it pass to run the first instruction?
  int turnarroundTime; //how much time did it pass to run the last instruction?

  ProcessStats(PCB process) {
    pid = process.pid;
    baseAddress = process.baseAddress;
    loadTime = process.loadTime;
    startTime = process.startTime;
    finishTime = process.finishTime;
    responseTime = startTime - loadTime;
    turnarroundTime = finishTime - loadTime;
    name = process.filename;
  }

  String toString() {
    String result="|";
    result += int2String(pid, 13);
    result +="|";
    result += int2String(loadTime, 12);
    result +="|";
    result += int2String(startTime, 12);
    result +="|";
    result += int2String(finishTime, 13);
    result +="|";
    result += int2String(responseTime, 10);
    result +="|";
    result += int2String(turnarroundTime, 13);
    result +="|";
    result += " "+name;
    return result;
  }
}
