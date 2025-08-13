public class CR_CaseEscalationBatchScheduler implements Schedulable {
    public void execute(SchedulableContext SC) {
        CR_CaseEscalationBatch batchClass = new CR_CaseEscalationBatch();
        Database.executeBatch(batchClass, 200);
    }
}