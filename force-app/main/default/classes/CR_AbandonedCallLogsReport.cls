public class CR_AbandonedCallLogsReport {
    
    public static void  sendRecentCallLogRecords(){
        
        DateTime endTime = System.now();
        //DateTime startTime = endTime.addHours(-60);
        DateTime startTime = endTime.addHours(-1);
        system.debug('endTime'+endTime);
        system.debug('startTime'+startTime);
        List<CR_Call_Log__c> logs=[SELECT Id,Name,CreatedDate,Abandoned_Call__c,Contact__c,Contact__r.name,Caller_Type__c,Contact__r.CR_Type__c,CLI__c,DNI__c   
                                   FROM CR_Call_Log__c where CreatedDate >= :startTime AND CreatedDate <= :endTime AND Abandoned_Call__c=true 
                                   Order by  CreatedDate];
        //List<CR_Call_Log__c> logs=[SELECT Id,Name,CreatedDate,Abandoned_Call__c,Contact__r.name,Caller_Type__c,Contact__r.CR_Type__c,CLI__c,DNI__c   FROM CR_Call_Log__c];
        system.debug('callLogs'+logs);
        
        if(logs.size()>0){
            
            // Construct HTML table
            String htmlBody = '<html><body>';
            //htmlBody += '<h3>Recent Call Logs</h3>';
            htmlBody += '<table border="1" cellpadding="5" cellspacing="0">';
            htmlBody += '<tr><th>Name</th><th>CLI</th><th>DNI</th><th>Contact Name</th> <th>Call Time</th> <th>Caller Type</th></tr>';
            
            for (CR_Call_Log__c calllogs : logs) {
                string callerType=(calllogs.Contact__r.CR_Type__c !='') ? calllogs.Contact__r.CR_Type__c: calllogs.Caller_Type__c;
                htmlBody += '<tr>';
                htmlBody += '<td>' + calllogs.Name + '</td>';
                htmlBody += '<td>' + calllogs.CLI__c + '</td>';
                htmlBody += '<td>' + calllogs.DNI__c + '</td>';
                htmlBody += '<td>' + calllogs.Contact__r.name + '</td>';
                htmlBody += '<td>' + calllogs.CreatedDate.format() + '</td>';
                htmlBody += '<td>' + callerType + '</td>';
                htmlBody += '</tr>';
            }
            
            htmlBody += '</table>';
            htmlBody += '</body></html>';
            
            String startTimeString = startTime.format('hh:mm a','Asia/Kolkata');
            String endTimeString = endTime.format('hh:mm a','Asia/Kolkata');
            // Send Email
            Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
            mail.setToAddresses(new String[] { 'abhiraj.p@centelon.com' });
            mail.setSubject('Abandoned Call Logs from '+startTimeString+ ' to '+endTimeString );
            mail.setHtmlBody(htmlBody);
            
            Messaging.sendEmail(new Messaging.SingleEmailMessage[] { mail });
        }
        else{
            System.debug('No recent records to send.');
            
        }
        
    }
    
}