@isTest
public class CR_CaseEscalationBatchSchedulerTest {
    @isTest
    static void testExecute() {
        List<Case> cases = new List<Case>();
        for (Integer i = 0; i < 5; i++) {
            cases.add(new Case(
                Subject = 'Test Case ' + i,
                Status = 'New',
                Priority = 'Medium'
            ));
        }
        insert cases;

        Test.startTest();
        String jobId = System.schedule('Test Case Escalation Scheduler', 
                                       System.now().addSeconds(10).format('s m H d M \'?\' yyyy'), 
                                       new CR_CaseEscalationBatchScheduler());
        Test.stopTest();

        CronTrigger cronJob = [SELECT Id, State, NextFireTime FROM CronTrigger WHERE Id = :jobId];
        System.assertEquals('WAITING', cronJob.State);

        for (Case caseRecord : [SELECT Id, Status FROM Case WHERE Id IN :cases]) {
            System.assertEquals('New', caseRecord.Status);
        }
    }
}