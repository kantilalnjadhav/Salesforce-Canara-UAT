public class CR_CallCenterLogReportBatch implements Database.Batchable<SObject> {
    public String reportType = 'Daily';
    public Boolean isAgentReport = false;
    public String CallerType = '';
    public String whereCondition = '';
    public CR_CallCenterLogReportBatch(String reportType, Boolean isAgentReport, String whereCondition, String CallerType) {
        this.reportType = reportType;
        this.isAgentReport = isAgentReport;
        this.CallerType = CallerType;
        this.whereCondition = whereCondition;
    }
    public Database.QueryLocator start(Database.BatchableContext BC) {
        System.debug('CallerType::'+CallerType);
        if(isAgentReport){
            If(String.isNotBlank(whereCondition)){
                whereCondition = ' Where Agent__c != Null AND '+whereCondition;
            }else{
                whereCondition = ' Where Agent__c != Null ';
            } 
        }else If(String.isNotBlank(whereCondition)){
            If(String.isNotBlank(CallerType)){
                whereCondition = ' Where Call_Center_Line__c = \''+CallerType+'\' AND '+whereCondition;
            }else{
                whereCondition = ' Where '+whereCondition;
            } 
        }else{
            If(String.isNotBlank(CallerType)){
                whereCondition = ' Where Call_Center_Line__c = \''+CallerType+'\' ';
            }
        }
        System.debug('whereCondition::'+whereCondition);
        String baseQuery = 'SELECT Id, Name, Agent__c,Agent__r.Name, Contact__r.Name, Type__c, CreatedDate,CallStartTime__c, ' +
            'Call_Answered__c, Answered_within_20_Seconds__c, Call_Type__c, Call_Number__c,IVR_Enquiry__c, ' +
            'DNI__c, CLI__c, IVR_Language__c, Caller_Type__c, CSAT_Score__c, Ring_Time__c,Call_Center_Line__c, ' +
            'Talk_Time__c, Hold_Time__c, Wrap_Time__c,Menu_Traversal__c   ' +
            'FROM CR_Call_Log__c '+whereCondition+' ORDER BY CreatedDate DESC';
        System.debug('baseQuery::'+baseQuery);
        return Database.getQueryLocator(baseQuery);
    }
    
    public void execute(Database.BatchableContext BC, List<CR_Call_Log__c> scope) {
        System.debug('isAgentReport:::'+isAgentReport);
        try{
            Id bhId = [SELECT Id,name FROM BusinessHours Where Name ='Call Center Agent' LIMIT 1].Id;
            Set<Date> callDates = new Set<Date>();
            for (CR_Call_Log__c cl : scope) {
                if(reportType == 'Daily'){
                    callDates.add(cl.CallStartTime__c.date());
                }else if(reportType == 'Weekly'){
                    callDates.add(cl.CallStartTime__c.date().toStartofWeek());
                }else if(reportType == 'Monthly'){
                    callDates.add(cl.CallStartTime__c.date().toStartOfMonth());
                }    
            }
            System.debug('reportType:::'+reportType);
            System.debug('callDates:::'+callDates);
            // Get existing daily reports
            Map<String, CR_Call_Report__c> dateToReportMap = new Map<String, CR_Call_Report__c>();
            for (CR_Call_Report__c existing : [
                SELECT Id, Date__c, Type__c,Agent__c,Agent__r.Name,Unique_Key__c,
                Total_IVR_Calls__c, Total_Received_Calls__c,
                Total_Outbound_Calls__c, Total_Outbound_Calls_Answered__c,
                Total_Answered_Calls__c, Total_Calls_Answered_in_20_Seconds__c,
                Total_Positive_Feedback_Received__c, Total_Handle_Time__c,
                Total_Feedback_Received__c, Average_Handle_Time__c,CSAT__c,
                Total_Abandoned_Calls__c,Total_Ring_Time__c,English__c,Hindi__c, 
                Fund_Valuation__c, Investor__c, Distributor__c, NAV__c, NFO__c, 
                Non_Business_Hours__c,CGS__c, SOA__c, X5Trans__c, Busy__c, Hold__c,Total_Missed_Calls__c,
                IVR_Agent_Selected__c,Feedback__c,Recieved__c,Caller_Type__c,Total_Callback_Calls__c
                FROM CR_Call_Report__c
                WHERE Date__c IN :callDates
            ]) {
                if(isAgentReport){
                    if(existing.Agent__c != null){
                        dateToReportMap.put(existing.Unique_Key__c, existing);   
                    }
                    
                }else{
                    dateToReportMap.put(existing.Unique_Key__c, existing);   
                }
            }
            System.debug('dateToReportMap1:::'+dateToReportMap);
            // Process call logs
            for (CR_Call_Log__c cl : scope) {
                Date callDate = cl.CallStartTime__c.date();
                String dateRangeString = callDate.format();
                String mapDateString = callDate.format();
                if(reportType == 'Weekly'){
                    callDate = callDate.toStartofWeek();
                    dateRangeString = callDate.format() + ' to '+callDate.addDays(7).format() ;
                    mapDateString = dateRangeString.replace(' ','_');
                }else if(reportType == 'Monthly'){
                    callDate = callDate.toStartOfMonth();
                    dateRangeString = cl.CallStartTime__c.format('MMMM yyyy');
                    mapDateString = dateRangeString.replace(' ','_');
                }
                
                CR_Call_Report__c report;
                
                String mapKey = mapDateString+'_'+reportType;
                if(isAgentReport && cl.Agent__c != null){
                    mapKey += '_'+cl.Agent__r.Name;
                }else{
                    mapKey += '_'+cl.Call_Center_Line__c;
                }
                System.debug('mapKey:::'+mapKey);  
                // Use existing or create new
                if (dateToReportMap.containsKey(mapKey)) {
                    report = dateToReportMap.get(mapKey);
                } else {
                    report = new CR_Call_Report__c(Date__c = callDate, Type__c = reportType, Unique_Key__c = mapKey);
                    dateToReportMap.put(mapKey, report);
                }
                report.Date_Range__c = dateRangeString;
                if(isAgentReport && cl.Agent__c != null){
                    report.Agent__c = cl.Agent__c;
                }else{
                    report.Caller_Type__c = cl.Call_Center_Line__c;
                }
                
                // Initialize counters if null
                if (report.Total_IVR_Calls__c == null) report.Total_IVR_Calls__c = 0;
                if (report.Total_Received_Calls__c == null) report.Total_Received_Calls__c = 0;
                if (report.Total_Outbound_Calls__c == null) report.Total_Outbound_Calls__c = 0;
                if (report.Total_Outbound_Calls_Answered__c == null) report.Total_Outbound_Calls_Answered__c = 0;
                if (report.Total_Answered_Calls__c == null) report.Total_Answered_Calls__c = 0;
                if (report.Total_Abandoned_Calls__c == null) report.Total_Abandoned_Calls__c = 0;
                if (report.Total_Calls_Answered_in_20_Seconds__c == null) report.Total_Calls_Answered_in_20_Seconds__c = 0;
                if (report.Total_Feedback_Received__c == null) report.Total_Feedback_Received__c = 0;
                if (report.Total_Positive_Feedback_Received__c == null) report.Total_Positive_Feedback_Received__c = 0;
                if (report.Total_Handle_Time__c == null) report.Total_Handle_Time__c = 0;
                if (report.Total_Ring_Time__c == null) report.Total_Ring_Time__c = 0;
                if (report.English__c == null) report.English__c = 0;
                if (report.Hindi__c == null) report.Hindi__c = 0;
                if (report.Investor__c == null) report.Investor__c = 0;
                if (report.Distributor__c == null) report.Distributor__c = 0;
                if (report.Fund_Valuation__c == null) report.Fund_Valuation__c = 0;
                if (report.NAV__c == null) report.NAV__c = 0;
                if (report.NFO__c == null) report.NFO__c = 0;
                if (report.CGS__c == null) report.CGS__c = 0;
                if (report.SOA__c == null) report.SOA__c = 0;
                if (report.X5Trans__c == null) report.X5Trans__c = 0;
                if (report.Busy__c == null) report.Busy__c = 0;
                if (report.Hold__c == null) report.Hold__c = 0;
                if (report.Non_Business_Hours__c == null) report.Non_Business_Hours__c = 0;
                if (report.IVR_Agent_Selected__c == null) report.IVR_Agent_Selected__c = 0;
                if (report.Feedback__c == null) report.Feedback__c = 0;
                if (report.Recieved__c == null) report.Recieved__c = 0;
                if (report.Total_Callback_Calls__c == null) report.Total_Callback_Calls__c = 0;
                if (report.Total_Missed_Calls__c == null) report.Total_Missed_Calls__c = 0;
                
                if(cl.Type__c == 'Agent Call' && cl.Call_Type__c == 'Outgoing Call'){
                    report.Total_Outbound_Calls__c += 1;
                    if (cl.Call_Answered__c) {
                        report.Total_Outbound_Calls_Answered__c += 1;
                    }
                }else if (String.isNotBlank(cl.Menu_Traversal__c)) {
                    Boolean isWithinBusinessHours = BusinessHours.isWithin(bhId, cl.CallStartTime__c);
                    if(!isWithinBusinessHours){
                        report.Non_Business_Hours__c += 1;
                    }
                    
                    String menuTraversal = cl.Menu_Traversal__c.toLowerCase();
                    
                    Map<String, String> keywordToFieldMap = new Map<String, String>{
                        'recieved'        => 'Recieved__c',
                            'english'        => 'English__c',
                            'hindi'          => 'Hindi__c',
                            'investor'       => 'Investor__c',
                            'distributor'    => 'Distributor__c',
                            'fund_valuation' => 'Fund_Valuation__c',
                            'nav'            => 'NAV__c',
                            'cgs'            => 'CGS__c',
                            'soa'            => 'SOA__c',
                            '5tran'          => 'X5Trans__c',
                            'busy'           => 'Busy__c',
                            'hold'           => 'Hold__c',
                            'nfo'           => 'NFO__c',
                            'feedback'        => 'Feedback__c',
                            'agent'        => 'IVR_Agent_Selected__c'
                            };
                                
                                for (String keyword : keywordToFieldMap.keySet()) {
                                    if (menuTraversal.contains(keyword)) {
                                        String fieldName = keywordToFieldMap.get(keyword);
                                        report.put(fieldName, ((Decimal)report.get(fieldName)) + 1);
                                    }
                                }
                }
                
                // Count based on type and sub-type
                if (cl.Type__c == 'IVR') {
                    report.Total_IVR_Calls__c += 1;
                    report.Total_Received_Calls__c += 1;
                } else if (cl.Type__c == 'Agent Call') {
                    Decimal ringTime = cl.Ring_Time__c != null ? cl.Ring_Time__c : 0;
                    Decimal talkTime = cl.Talk_Time__c != null ? cl.Talk_Time__c : 0;
                    Decimal holdTime = cl.Hold_Time__c != null ? cl.Hold_Time__c : 0;
                    Decimal wrapTime = cl.Wrap_Time__c != null ? cl.Wrap_Time__c : 0;
                    Decimal handleTime = talkTime + holdTime + wrapTime;
                    
                    if (cl.Call_Type__c == 'Incoming Call' || cl.Call_Type__c == 'Missed Call') {
                        report.Total_Received_Calls__c += 1;
                        report.Total_Ring_Time__c += ringTime;
                        report.Total_Handle_Time__c += handleTime;
                        if ( cl.Call_Type__c ==  'Missed Call') {
                            report.Total_Missed_Calls__c += 1;
                        }
                        if (cl.Call_Answered__c) {
                            report.Total_Answered_Calls__c += 1;
                        }
                        if (cl.Answered_within_20_Seconds__c) {
                            report.Total_Calls_Answered_in_20_Seconds__c += 1;
                        }
                        if (cl.CSAT_Score__c != null) {
                            report.Total_Feedback_Received__c += 1;
                        }
                        if (cl.CSAT_Score__c == 3 || cl.CSAT_Score__c == 4 || cl.CSAT_Score__c == 5) {
                            report.Total_Positive_Feedback_Received__c += 1;
                        }
                    } else if (cl.Call_Type__c == 'Abandoned Call' ) {
                        report.Total_Received_Calls__c += 1;
                        report.Total_Abandoned_Calls__c += 1;
                    }else if ( cl.Call_Type__c ==  'Callback') {
                        report.Total_Received_Calls__c += 1;
                        report.Total_Callback_Calls__c += 1;
                    }
                }
            }
            
            // Split into insert/update lists
            List<CR_Call_Report__c> toInsert = new List<CR_Call_Report__c>();
            List<CR_Call_Report__c> toUpdate = new List<CR_Call_Report__c>();
            
            for (CR_Call_Report__c rpt : dateToReportMap.values()) {
                // Initialize fields to avoid null pointer issues
                Decimal totalIVR = rpt.Total_IVR_Calls__c != null ? rpt.Total_IVR_Calls__c : 0;
                Decimal totalCallback = rpt.Total_Callback_Calls__c != null ? rpt.Total_Callback_Calls__c : 0;
                Decimal totalMissedCall = rpt.Total_Missed_Calls__c != null ? rpt.Total_Missed_Calls__c : 0;
                Decimal totalReceived = rpt.Total_Received_Calls__c != null ? rpt.Total_Received_Calls__c : 0;
                Decimal totalAnswered = rpt.Total_Answered_Calls__c != null ? rpt.Total_Answered_Calls__c : 0;
                Decimal totalAbandoned = rpt.Total_Abandoned_Calls__c != null ? rpt.Total_Abandoned_Calls__c : 0;
                Decimal totalAnsweredIn20 = rpt.Total_Calls_Answered_in_20_Seconds__c != null ? rpt.Total_Calls_Answered_in_20_Seconds__c : 0;
                Decimal totalRingTime = rpt.Total_Ring_Time__c != null ? rpt.Total_Ring_Time__c : 0;
                Decimal totalHandleTime= rpt.Total_Handle_Time__c != null ? rpt.Total_Handle_Time__c : 0;
                Decimal totalFeedbacks = rpt.Total_Feedback_Received__c != null ? rpt.Total_Feedback_Received__c : 0;
                Decimal totalPositiveFeedbacks = rpt.Total_Positive_Feedback_Received__c != null ? rpt.Total_Positive_Feedback_Received__c : 0;
                
                Decimal offeredCalls = totalReceived - totalIVR - totalCallback ;
                rpt.Offered_Calls__c = offeredCalls;
                Decimal totalAnsweredAndMissed = totalAnswered + totalMissedCall;
                
                rpt.IVR_Percent__c = totalReceived > 0 ? (totalIVR / totalReceived) * 100 : 0;
                rpt.AL_Percent__c = offeredCalls > 0 ? (totalAnsweredAndMissed / offeredCalls) * 100 : 0;
                rpt.Abandoned_Percent__c = offeredCalls > 0 ? (totalAbandoned / offeredCalls) * 100 : 0;
                rpt.SL_Percent__c = offeredCalls > 0 ? (totalAnsweredIn20 / offeredCalls) * 100 : 0;
                rpt.Average_Handle_Time__c = totalAnswered > 0 ? (totalHandleTime / totalAnswered)  : 0;
                rpt.CSAT__c = totalFeedbacks > 0 ? (totalPositiveFeedbacks / totalFeedbacks) * 100 : 0;
                rpt.Average_Speed_of_Answering_Seconds__c = totalAnswered > 0 ? (totalRingTime / totalAnswered) : 0;
                // System.debug('rpt.Id::'+rpt.Id);
                if (rpt.Id == null) {
                    toInsert.add(rpt);
                } else {
                    toUpdate.add(rpt);
                }
            }
            System.debug('dateToReportMap2:::'+dateToReportMap);
            System.debug('toInsert.size()::'+toInsert.size());
            System.debug('toUpdate.size()::'+toUpdate.size());
            if (!toInsert.isEmpty()) Insert toInsert;
            if (!toUpdate.isEmpty()) Update toUpdate;
        }catch (Exception e) {
            System.debug('CR_CallCenterLogReportBatch Error::'+ e.getMessage()+' : '+e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    public void finish(Database.BatchableContext BC) {
        System.debug('CR_CallCenterLogReportBatch finished successfully.');
    }
}