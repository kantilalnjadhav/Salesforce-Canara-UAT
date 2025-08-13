public with sharing class CR_SendEmailWithAttachment {
    
    @AuraEnabled
    public static void sendEmailWithAttachments(String contentDocumentId, String recordId) {
        // Debugging log to check method entry
        system.debug('Inside the Apex method');

        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        try {
           
            ContentVersion contentVersion = [SELECT Title, VersionData FROM ContentVersion WHERE ContentDocumentId = :contentDocumentId LIMIT 1];
            CR_Complaince_Reporting__c report = [SELECT CR_Manager__r.Email, CR_Manager__r.Name, CR_Person__r.Name,CR_Document_Name__c,CR_Valid_From_Date__c,CR_Valid_to_Date__c FROM CR_Complaince_Reporting__c WHERE Id = :recordId LIMIT 1];
            if (report == null || report.CR_Manager__r == null) {
                System.debug('Manager not found or not assigned.');
                return; 
            } 
            Map<string,object> details = new Map<string,object>();
    		EmailTemplate tempID = [SELECT Id,Name,Body,HTMLValue FROM EmailTemplate WHERE DeveloperName='CR_Send_Email_Manager' LIMIT 1];
			String templateHTML=tempID.HTMLValue;
            details.put('managerName',report.CR_Manager__r.Name);
        	details.put('agentName',report.CR_Person__r.Name);
            details.put('managerEmail',report.CR_Manager__r.Email);
            details.put('documentName',report.CR_Document_Name__c);
            //details.put('fromDate',report.CR_Valid_From_Date__c);
            //details.put('toDate',report.CR_Valid_to_Date__c);
            details.put('fromDate', report.CR_Valid_From_Date__c != null ? report.CR_Valid_From_Date__c.format() : null);
			details.put('toDate', report.CR_Valid_to_Date__c != null ? report.CR_Valid_to_Date__c.format() : null);
            
            String recipientEmail = report.CR_Manager__r.Email;
             if (report.CR_Manager__r.Email != null) {
        

            // Create the email attachment
            Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
            attachment.setFileName(contentVersion.Title);
            attachment.setBody(contentVersion.VersionData);

            // Retrieve manager and person details for email
            /*String recipientEmail = report.CR_Manager__r.Email;
            String recipientName = report.CR_Manager__r.Name;
            String senderName = report.CR_Person__r != null ? report.CR_Person__r.Name : 'Agent';*/

            // Construct email subject and body
            String emailSubject = 'New Certificate Uploaded';
            /*String emailBody = 
                'Hello ' + recipientName + ',\n\n' +
                senderName + ' has uploaded a new certificate for compliance reporting.\n\n' +
                'Please review the attached document.\n\n' +
                'Best regards,\n' +
                senderName;*/

            // Prepare the email message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[] { recipientEmail });
            email.setSubject(emailSubject);
             string result = CR_emailSendFromtemplate.generateEmailBody(details,templateHTML);
            system.debug('result '+result);
            //email.setPlainTextBody(emailBody);
            email.setHtmlBody(result);
            email.setFileAttachments(new List<Messaging.EmailFileAttachment> { attachment });
            emailsToSend.add(email);

            System.debug('Email prepared for: ' + recipientEmail);
             }

        } catch (Exception e) {
            // Log any exceptions encountered
            System.debug('Error preparing email: ' + e.getMessage());
        }

        // Send emails if there are any to send
        if (!emailsToSend.isEmpty()) {
            try {
                Messaging.sendEmail(emailsToSend);
                System.debug('Emails sent successfully.');
            } catch (Exception e) {
                // Log if sending fails
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }
    }
    
   @AuraEnabled
    public static string uploadFileToServer(Id recordId, String fileName, String base64Data) {
        system.debug('recordId '+recordId);
        system.debug('fileName '+fileName);
        system.debug('base64Data '+base64Data);
        Blob fileBlob = EncodingUtil.base64Decode(base64Data);
        ContentVersion file = new ContentVersion();
        file.Title = fileName;
        file.PathOnClient = fileName;
        file.VersionData = fileBlob;
        file.FirstPublishLocationId = recordId; 
        insert file;
        
        // Retrieve the ContentDocumentId using the ContentVersionId
    String contentDocumentId = [SELECT ContentDocumentId FROM ContentVersion WHERE Id = :file.Id].ContentDocumentId;

    system.debug('ContentDocumentId: ' + contentDocumentId);
        /*CR_Complaince_Reporting__c reportingRecord = [SELECT Id, CR_Status__c FROM CR_Complaince_Reporting__c WHERE Id = :recordId];
    if (reportingRecord != null) {
        reportingRecord.CR_Status__c = 'Submitted'; // Update the status to 'Submitted'
        update reportingRecord;
    }*/
    return contentDocumentId; // Return the ContentDocumentId
    }
     
 
   @AuraEnabled
public static Map<String, String> getUserAndManager() {
    // Get the logged-in user
    User currentUser = [SELECT Id, Name, ManagerId FROM User WHERE Id = :UserInfo.getUserId() LIMIT 1];
    
    // Initialize variables to store manager details
    String managerId = '';
    String managerName = '';
    
    // If the manager exists, fetch their details
    if (currentUser.ManagerId != null) {
        User manager = [SELECT Id, Name FROM User WHERE Id = :currentUser.ManagerId LIMIT 1];
        managerId = manager.Id;
        managerName = manager.Name;
    }
    
    // Create a Map to return both user and manager details
    Map<String, String> userInfo = new Map<String, String>();
    userInfo.put('userId', currentUser.Id);
    userInfo.put('userName', currentUser.Name);
    userInfo.put('managerId', managerId);
    userInfo.put('managerName', managerName);
    
    // Debugging for verification
    System.debug('User Info: ' + userInfo);
    
    return userInfo;
}

}