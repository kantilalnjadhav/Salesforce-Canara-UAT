global class CR_CallCenterLogReportMinuteScheduler implements Schedulable {
    
    // This variable will be set only during test
    public static Integer testHour = null;
    
    global void execute(SchedulableContext sc) {
        Integer hourToUse = (testHour != null) ? testHour : Datetime.now().hour();
        
        if (hourToUse != 1) { // 1 AM
            deleteDailyRecord();
            runBatch('Daily', false);
        } 

    }
    
    private void runBatch(String frequency, Boolean isAgentSpecific) {
        Database.executeBatch(new CR_CallCenterLogReportBatch(frequency, isAgentSpecific, ' CallStartTime__c = Today ','Investor'), 200);
        Database.executeBatch(new CR_CallCenterLogReportBatch(frequency, isAgentSpecific, ' CallStartTime__c = Today ','Distributor'), 200);
    }
    private void deleteDailyRecord() {
        List<CR_Call_Report__c> reportsToDelete = [
            SELECT Id 
            FROM CR_Call_Report__c 
            WHERE Date__c =:System.today() 
            AND Type__c = 'Daily'
        ];
        
        if (!reportsToDelete.isEmpty()) {
            delete reportsToDelete;
        }
    }
}

/*
 * System.schedule('Schedule Call Center Log 1',  '0 00 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 2',  '0 05 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 3',  '0 10 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 4',  '0 15 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 5',  '0 20 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 6',  '0 25 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 7',  '0 30 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 8',  '0 35 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 9',  '0 40 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 10', '0 45 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 11', '0 50 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
 * System.schedule('Schedule Call Center Log 12', '0 55 * * * ?', new CR_CallCenterLogReportMinuteScheduler());
*/