global class CR_ChecklistReminderScheduler implements Schedulable {
    public static final String CRON_EXPRESSION = '0 2 12 3 * ? *'; 

    global void execute(SchedulableContext sc) {
        CR_ChecklistReminderEmail.sendReminderEmails();
    }

    public static void scheduleJob() {
        String jobName = 'Checklist Reminder Job';
        // Schedule the job with the defined cron expression
        System.schedule(jobName, CRON_EXPRESSION, new CR_ChecklistReminderScheduler());
    }
}