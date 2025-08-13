global class CR_CallCenterLogReportScheduler implements Schedulable {
    
    // This variable will be set only during test
    public static Integer testHour = null;
    
    global void execute(SchedulableContext sc) {
        Integer hourToUse = (testHour != null) ? testHour : Datetime.now().hour();
        
        if (hourToUse == 1) { // 1 AM
            //deleteYesterDayDailyRecord();
            //runBatch('Daily', false,'Investor');
            //runBatch('Daily', false,'Distributor');
        }
        if (hourToUse == 1) { // 1 AM
            //runBatch('Weekly', false,'Investor');
            //runBatch('Weekly', false,'Distributor');
            runBatch('Monthly', false,'Investor');
            runBatch('Monthly', false,'Distributor');

        }
        else if (hourToUse == 2) { // 2 AM
            //runBatch('Weekly', true,'');
            runBatch('Monthly', true,'');
        }
    }
    
    private void runBatch(String frequency, Boolean isAgentSpecific,String callerType) {
        Database.executeBatch(new CR_CallCenterLogReportBatch(frequency, isAgentSpecific, ' CallStartTime__c = Yesterday ',callerType), 200);
    }
    /*public void deleteYesterDayDailyRecord() {
        List<CR_Call_Report__c> reportsToDelete = [
            SELECT Id 
            FROM CR_Call_Report__c 
            WHERE Date__c =:System.today().addDays(-1) 
            AND Type__c = 'Daily'
        ];
        
        if (!reportsToDelete.isEmpty()) {
            delete reportsToDelete;
        }
    }*/
}

// Schedule for 8 PM
//String cron8pm = '0 0 1 * * ?'; 
//System.schedule('CallCenterReport_8PM', cron8pm, new CR_CallCenterLogReportScheduler());

// Schedule for 9 PM
//String cron9pm = '0 0 2 * * ?';
//System.schedule('CallCenterReport_9PM', cron9pm, new CR_CallCenterLogReportScheduler());