@isTest
public class CR_scheduleEmail_Test {

     @isTest
    static void testScheduleEmailJob() {
        
        Test.startTest();
        String cronExp = CR_scheduleEmail.buildCronExpression(Date.today());
        CronTrigger[] existingJobs = [SELECT Id, CronExpression, State 
                                      FROM CronTrigger 
                                      WHERE CronExpression = :cronExp];
        if (existingJobs.isEmpty()) {
            
            CR_scheduleEmail.startInitialSchedule();
        }
        
        // Verify if the job has been scheduled correctly
        CronTrigger[] cronTriggers = [SELECT Id, CronExpression, State FROM CronTrigger WHERE CronExpression = :cronExp];
        System.assertEquals(1, cronTriggers.size(), 'The scheduled job should be registered.');
        System.assertEquals('WAITING', cronTriggers[0].State, 'The job should be in WAITING state.');
        
        Test.stopTest();
    }

    @isTest
    static void testExecuteMethod() {
        // Step 1: Test the actual execution of the scheduled job

        // Create a mock batch class
        Test.startTest();
        
        CR_scheduleEmail scheduledJob = new CR_scheduleEmail();
        
        // Simulate the execution of the job
        scheduledJob.execute(null);

        // Step 2: Verify that the batch job was executed
        // (You can check logs or check if the batch job ran successfully)
        // Add an assertion for any observable change or log generation if necessary
        
        Test.stopTest();
        
        // Optionally verify if the next job was scheduled
        CronTrigger[] cronTriggers = [SELECT Id, CronExpression FROM CronTrigger WHERE CronExpression LIKE '%Daily Email Notification Job%'];
        //System.assertEquals(1, cronTriggers.size(), 'The next job should be scheduled.');
    }

    @isTest
    static void testScheduleNextJob() {
        // Step 1: Test if the next job is scheduled properly
        
        Test.startTest();
        
        // Call the scheduleNextJob directly (it will schedule a job for the next day)
        CR_scheduleEmail.scheduleNextJob();
        
        // Get the next job's cron expression
        Date nextExecutionDate = Date.today().addDays(1);
        String cronExp = CR_scheduleEmail.buildCronExpression(nextExecutionDate);
        
        // Verify the job was scheduled
        CronTrigger[] cronTriggers = [SELECT Id, CronExpression FROM CronTrigger WHERE CronExpression = :cronExp];
        System.assertEquals(1, cronTriggers.size(), 'The next scheduled job should be registered.');
        
        Test.stopTest();
    }
}