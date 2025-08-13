public class CR_CaseAgeScheduler implements Schedulable {
    
   public void execute(SchedulableContext sc) {
        
    Database.executeBatch(new CR_CaseAgingBatch(), 200);
    }
}