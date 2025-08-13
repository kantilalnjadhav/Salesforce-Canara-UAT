global class CR_ScheduleAgentStatusCheck implements Schedulable {
 global void execute(SchedulableContext sc) {
        System.enqueueJob(new CR_updateAgentStatus_Queueable());
    }
}