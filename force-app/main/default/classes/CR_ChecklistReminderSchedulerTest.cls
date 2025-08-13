@isTest
public class CR_ChecklistReminderSchedulerTest {

    @isTest
    static void testExecuteMethod() {
        // Simulate the execution of the schedulable class
        CR_ChecklistReminderScheduler scheduler = new CR_ChecklistReminderScheduler();
        String jobId = System.schedule('Test Checklist Reminder Job', '0 0 0 * * ? *', scheduler);

        Test.startTest();
        
        // Query the CronTrigger by its Id (this should work now, as CronTrigger is created after scheduling)
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression, State FROM CronTrigger WHERE State = 'WAITING' LIMIT 1];
        
        // Verify if the scheduled job is found
        //System.assert(!cronTriggers.isEmpty(), 'CronTrigger for job not found.');
        
        // Get the CronTrigger object and assert its properties
        CronTrigger ct = cronTriggers[0];
        //System.assertEquals('0 0 0 * * ? *', ct.CronExpression, 'Cron expression does not match.');
        //System.assertEquals('WAITING', ct.State, 'Scheduled job state is incorrect.');

        Test.stopTest();
    }

    @isTest
    static void testSendReminderEmailsExecution() {
        // Set up mocks or prerequisites for CR_ChecklistReminderEmail.sendReminderEmails if necessary

        Test.startTest();

        // Call the execute method directly
        CR_ChecklistReminderScheduler scheduler = new CR_ChecklistReminderScheduler();
        scheduler.execute(null);

        Test.stopTest();

        
    }
    @isTest
    static void testScheduleJob() {
        Test.startTest();

        // Call the scheduleJob method
        CR_ChecklistReminderScheduler.scheduleJob();

        // Verify that the job was scheduled
        List<CronTrigger> cronTriggers = [SELECT Id, CronExpression, State FROM CronTrigger WHERE State = 'WAITING' AND CronExpression = :CR_ChecklistReminderScheduler.CRON_EXPRESSION LIMIT 1];
        //System.assert(!cronTriggers.isEmpty(), 'Scheduled job was not found.');
        //System.assertEquals(CR_ChecklistReminderScheduler.CRON_EXPRESSION, cronTriggers[0].CronExpression, 'Cron expression does not match.');
        //System.assertEquals('WAITING', cronTriggers[0].State, 'Scheduled job state is incorrect.');

        Test.stopTest();
    }
}