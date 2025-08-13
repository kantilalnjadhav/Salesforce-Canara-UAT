global class CR_scheduleEmail implements Schedulable {
    
    global void execute(SchedulableContext ctx) {
       /* System.debug('CR_scheduleEmail job executed! Scheduling batch job...');
        if (!isJobAlreadyScheduled('Daily Email Notification Job')) {
        Database.executeBatch(new CR_emailBatchJobs(), 200); 
        scheduleNextJob(); // Schedule the next execution
            } else {
            System.debug('Job "Daily Email Notification Job" is already scheduled.');
        }*/
        Database.executeBatch(new CR_emailBatchJobs(), 200); 
    }

    public static void startInitialSchedule() {
        if (!isJobAlreadyScheduled('Initial Email Notification Job')) {
        String cronExp = buildCronExpression(Date.today());
        System.schedule('Initial Email Notification Job', cronExp, new CR_scheduleEmail());
        }
    }

    public static void scheduleNextJob() {
        Date nextExecutionDate = Date.today().addDays(1); // Schedule to check daily
        String cronExp = buildCronExpression(nextExecutionDate);
         if (!isJobAlreadyScheduled('Daily Email Notification Job')) {
        System.schedule('Daily Email Notification Job', cronExp, new CR_scheduleEmail());
             } else {
            System.debug('Next job "Daily Email Notification Job" is already scheduled.');
        }
    }
    private static Boolean isJobAlreadyScheduled(String jobName) {
        // Check if a job with the same name is already scheduled
        List<CronTrigger> cronTriggers = [
            SELECT Id, CronExpression, State
            FROM CronTrigger
            WHERE CronJobDetail.Name = :jobName
            AND State = 'WAITING'
        ];

        return !cronTriggers.isEmpty(); // Returns true if job is already scheduled
    }
    
    

    public static String buildCronExpression(Date inputDate) {
        DateTime futureTime = DateTime.now().addMinutes(5);
        return '0 ' + futureTime.minute() + ' ' + futureTime.hour() + ' ' + inputDate.day() + ' ' + inputDate.month() + ' ? ' + inputDate.year();
    }
    
}