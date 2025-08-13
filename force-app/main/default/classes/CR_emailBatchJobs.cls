global class CR_emailBatchJobs implements Database.Batchable<SObject> {
   
    
global Database.QueryLocator start(Database.BatchableContext bc) {
        Date today = Date.today();
        List<Integer> intervals = new List<Integer>{90, 60, 30, 15, 7,0}; // Days before expiration
        List<Date> targetDates = new List<Date>();

        for (Integer days : intervals) {
            targetDates.add(today.addDays(days));
        }

        return Database.getQueryLocator([
            SELECT Id, CR_Person__r.Name, CR_Person__r.Email, CR_Valid_To_Date__c 
            FROM CR_Complaince_Reporting__c
            WHERE CR_Valid_To_Date__c IN :targetDates
        ]);
    }

    global void execute(Database.BatchableContext bc, List<CR_Complaince_Reporting__c> scope) {
        Map<string,object> details = new Map<string,object>();
        Set<String> recipientUserIds = new Set<String>();
         OrgWideEmailAddress orgWideEmail = [ SELECT Id, Address, DisplayName FROM OrgWideEmailAddress LIMIT 1 ];
        map<string,string> message = new map<string,string>();
    	EmailTemplate tempID = [SELECT Id,Name,Body,HTMLValue FROM EmailTemplate WHERE DeveloperName='CR_expiry_Notificatio_to_Agents' LIMIT 1];
    	String templateHTML = tempID.HTMLValue;
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
         AppDefinition appId = [SELECT Id FROM AppDefinition WHERE DeveloperName = 'CRAMC_COMPLIANCE' LIMIT 1];
        for (CR_Complaince_Reporting__c record : scope) {
            system.debug('record.CR_Person__r.Email '+record.CR_Person__r.Email);
             if (record.CR_Person__c != null) {
                recipientUserIds.add(record.CR_Person__c);
                String notificationMessage = 'Your NISM certificate validity will expire on ' +  record.CR_Valid_To_Date__c.format() + ', Please check.';
                 message.put(record.CR_Person__c,notificationMessage);
              }
            if (record.CR_Person__r.Email != null) {
                details.put('validDate',string.valueof(record.CR_Valid_To_Date__c));
                details.put('name',record.CR_Person__r.Name);
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                if (orgWideEmail != null) {
               email.setOrgWideEmailAddressId(orgWideEmail.Id);
                   }
                email.setToAddresses(new String[] {record.CR_Person__r.Email});
                email.setSubject('Reminder: Upcoming Certificate Expiry');
                string result = CR_emailSendFromtemplate.generateEmailBody(details,templateHTML); //generateEmailBody(details,templateHTML);
            	system.debug('result '+result);
            	email.setHtmlBody(result);
                /*email.setPlainTextBody('Dear User, \n\nThis is to remind you that your certificate validity will expire on ' + 
                    record.CR_Valid_To_Date__c + '. \n\nBest Regards, \nCompliance Team');*/
                emails.add(email);
            }
        }

        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
         if (!recipientUserIds.isEmpty()) {
        String notificationTitle = 'Upcoming NISM Cerificate Expiry';
        
         CR_Utility.SendNotificationTOSFUsers(recipientUserIds,notificationTitle,message,appId.Id);
         }
    }

    global void finish(Database.BatchableContext bc) {
        System.debug('Batch execution completed.');
    }
    
    
}