global class CR_ChecklistReminderEmail  implements Database.Batchable<SObject>, Database.Stateful{
     public static void sendReminderEmails() {
        CR_ChecklistReminderEmail batchJob = new CR_ChecklistReminderEmail();
        Database.executeBatch(batchJob);
    }
     global Database.QueryLocator start(Database.BatchableContext BC) {
        // Query branch reports where the submission date is not set
        String query = 'SELECT Id, Name, CR_Agent_Id__r.Email, CR_Agent_Id__r.Name ,CR_Stage__c ' +  
                       'FROM CR_Branch_Report_Master__c ' +
                       'WHERE CR_Checklist_Submission_Date__c = NULL';
         //System.debug('Records Retrieved: ' + Database.getQueryLocator(query).size());

        return Database.getQueryLocator(query);
    }

    global void execute(Database.BatchableContext BC, List<CR_Branch_Report_Master__c> scope) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
         List<CR_Branch_Report_Master__c> recordsToUpdate = new List<CR_Branch_Report_Master__c>();
        Map<string,object> details = new Map<string,object>();
    		EmailTemplate tempID = [SELECT Id,Name,Body,HTMLValue FROM EmailTemplate WHERE DeveloperName='CR_Reminder_email_to_Agent' LIMIT 1];
    		String templateHTML = tempID.HTMLValue;

        Date currentDate = Date.today();
        
        for (CR_Branch_Report_Master__c report : scope) {
             if (currentDate.day() == 3 || test.isrunningTest()) {
                // Send reminders on the 3rd day
            if (report.CR_Agent_Id__r != null && !String.isEmpty(report.CR_Agent_Id__r.Email)) {
                String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + report.Id;
                details.put('name',report.CR_Agent_Id__r.Name);
                 details.put('link',reportLink);
                String emailBody = CR_emailSendFromtemplate.generateEmailBody(details, templateHTML);
                //String checklistLink = URL.getOrgDomainUrl().toExternalForm() + '/apex/ChecklistUpdatePage'; 
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setToAddresses(new List<String>{report.CR_Agent_Id__r.Email});
                email.setSubject('Reminder: Checklist Update Pending');
                email.setHtmlBody(emailBody);
                //string result = CR_emailSendFromtemplate.generateEmailBody(details,templateHTML);
                /*email.setHtmlBody(
                    'Dear ' + report.CR_Agent_Id__r.Name + ',<br><br>' +
                    'This is a reminder to complete your checklist update for the branch report.<br><br>' +
                    'Please use the following link to update your checklist: <a href="' + reportLink + '">Update Checklist</a><br><br>' +
                    'The deadline for completion is 5th of the month. Kindly ensure to submit it before the deadline.<br><br>' +
                    'Regards,<br> Administrator'
                );*/
                emails.add(email);
            }
                  } else if (CR_Utility.getBlockDate() == currentDate ) {
                // Block updates after the 5th
                if (report.CR_Stage__c == 'Pending') {
                    report.CR_Stage__c = 'Blocked';
                    recordsToUpdate.add(report);
                }
            }
        }
        
        if (!emails.isEmpty()) {
            Messaging.sendEmail(emails);
        }
        if (!recordsToUpdate.isEmpty()) {
            update recordsToUpdate;
        }
    }

    global void finish(Database.BatchableContext BC) {
        
    }

}