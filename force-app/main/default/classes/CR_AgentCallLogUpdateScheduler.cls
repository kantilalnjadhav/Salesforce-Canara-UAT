public class CR_AgentCallLogUpdateScheduler implements Schedulable {
    
    public void execute(SchedulableContext sc) {
        // Execute the Queueable job
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
        System.enqueueJob(queueableJob);
    }
}