public class CR_ComplainsReportingHandler {
    public static void processNotifications(List<CR_Complaince_Reporting__c> newRecords,Map<Id, CR_Complaince_Reporting__c> oldMap) {
        List<Id> approvedReportIds = new List<Id>();
        List<Id> rejectedReportIds = new List<Id>();
      
        // Identify reports with status changes to 'Approved' or 'Rejected'
        for (CR_Complaince_Reporting__c report : newRecords) {
            CR_Complaince_Reporting__c oldReport = oldMap.get(report.Id);
            if (report.CR_Status__c == 'Approved' && oldReport.CR_Status__c != 'Approved') {
                approvedReportIds.add(report.Id);
            } else if (report.CR_Status__c == 'Rejected' && oldReport.CR_Status__c != 'Rejected') {
                rejectedReportIds.add(report.Id);
            }
        }

        if (!approvedReportIds.isEmpty()) {
            List<CR_Complaince_Reporting__c> approvedReports = [
                SELECT Id, CR_Person__r.Email, CR_Person__r.Name, CR_Manager__r.Name, CR_Status__c,CR_Document_Name__c,
                CR_Valid_From_Date__c,CR_Valid_to_Date__c FROM CR_Complaince_Reporting__c WHERE Id IN :approvedReportIds
            ];
            sendNotifications(approvedReports, true);
            
        }

        if (!rejectedReportIds.isEmpty()) {
            List<CR_Complaince_Reporting__c> rejectedReports = [
                SELECT Id, CR_Person__r.Email, CR_Person__r.Name, CR_Manager__r.Name, CR_Status__c,CR_Document_Name__c,
                CR_Valid_From_Date__c,CR_Valid_to_Date__c
                FROM CR_Complaince_Reporting__c
                WHERE Id IN :rejectedReportIds
            ];
            sendNotifications(rejectedReports, false);
        }
    }

    private static void sendNotifications(List<CR_Complaince_Reporting__c> reports, Boolean isApproved) {
        List<Messaging.SingleEmailMessage> emailMessages = new List<Messaging.SingleEmailMessage>();
        Set<String> recipientUserIds = new Set<String>();
        Map<string,string> message = new Map<string,string>();
        // Fetch Metadata Configurations
        Configuration__mdt toEmailval = Configuration__mdt.getInstance('Compliance_Email');
        Configuration__mdt approvedTemplate = Configuration__mdt.getInstance('CR_Notification_to_Complains_Team');
        Configuration__mdt rejectedTemplate = Configuration__mdt.getInstance('CR_Rejection_Email_Template');

        // Collect report IDs for fetching attachments
        List<Id> reportIds = new List<Id>();
        for (CR_Complaince_Reporting__c report : reports) {
            reportIds.add(report.Id);
        }

        // Get attachments per record
        Map<Id, List<ContentVersion>> recordAttachments = getAttachments(reportIds);

        for (CR_Complaince_Reporting__c report : reports) {
            try {
                // Determine subject and template based on status
               String notificationMessage = isApproved ? 
               'Your NISM Report has been Approved' : 
               'Your NISM Report has been rejected. Please check for details.';
                String agentSubject = isApproved ? 'Your NISM Report has been Approved' : 'Your NISM Report has been Rejected';
                String agentTemplate = isApproved ? 'CR_Send_Email_to_Agent' : 'CR_Reject_email_to_Agent';
                String complianceTemplate = isApproved ? approvedTemplate.Value__c : rejectedTemplate.Value__c;
                   if (report.CR_Person__c != null) {
                recipientUserIds.add(report.CR_Person__c);
                message.put(report.CR_Person__c,notificationMessage);
              }
                // Send Email to Agent (No Attachments)
                Messaging.SingleEmailMessage agentEmail = prepareEmail(
                    report,
                    agentTemplate,
                    report.CR_Person__r.Email,
                    agentSubject,
                    new Map<String, Object>(),
                    null // No attachments for agent emails
                );
                if (agentEmail != null) emailMessages.add(agentEmail);

                // Send Email to Compliance Team (With Attachments)
               /*  if (isApproved) {
                Messaging.SingleEmailMessage teamEmail = prepareEmail(
                    report,
                    complianceTemplate,
                    toEmailval.Value__c,
                    'Compliance Report Notification',
                    new Map<String, Object>(),
                    recordAttachments.containsKey(report.Id) ? recordAttachments.get(report.Id) : null
                );
                if (teamEmail != null) emailMessages.add(teamEmail);
                 }*/

            } catch (Exception e) {
                System.debug('Error preparing email: ' + e.getMessage());
            }
        }

        // Send all emails
        if (!emailMessages.isEmpty()) {
            try {
                Messaging.sendEmail(emailMessages);
            } catch (Exception e) {
                System.debug('Error sending emails: ' + e.getMessage());
            }
        }
        if (!recipientUserIds.isEmpty()) {
        String notificationTitle = isApproved ? 'NISM Report Approved' : 'NISM Report Rejected';

       CR_Utility.SendNotificationTOSFUsers(recipientUserIds, notificationTitle, message, reports[0].Id);
    }
       
    }

    private static Messaging.SingleEmailMessage prepareEmail(CR_Complaince_Reporting__c report,String templateName,String recipientEmail,String subject,Map<String, Object> details,
        																List<ContentVersion> attachments) {
                    system.debug('templateName '+templateName);
        if (String.isBlank(recipientEmail)) {
            return null;
        }

        try {
            OrgWideEmailAddress orgWideEmail = [ 
            SELECT Id, Address, DisplayName 
            FROM OrgWideEmailAddress
            LIMIT 1
        ];
            EmailTemplate tempID = [
                SELECT Id, Name, Body, HTMLValue
                FROM EmailTemplate
                WHERE DeveloperName = :templateName
                LIMIT 1
            ];
            String templateHTML = tempID.HTMLValue;

            // Populate email details
            details.put('agentName', report.CR_Person__r.Name);
            details.put('managerName', report.CR_Manager__r.Name);
            details.put('status', report.CR_Status__c);
            details.put('documentName',String.valueOf(report.CR_Document_Name__c));
            details.put('fromDate',report.CR_Valid_From_Date__c!= null ? report.CR_Valid_From_Date__c.format() : '');
            details.put('toDate',report.CR_Valid_to_Date__c != null ? report.CR_Valid_to_Date__c.format() : '');
            /*system.debug('report.CR_Document_Name__c '+report.CR_Document_Name__c);
            system.debug('report.CR_Valid_to_Date__c '+report.CR_Valid_to_Date__c);
            system.debug('report.CR_Valid_From_Date__c '+report.CR_Valid_From_Date__c);*/


            // Generate email body
            system.debug('details '+details);
            system.debug('templateHTML '+templateHTML);
            String emailBody = CR_emailSendFromtemplate.generateEmailBody(details, templateHTML);
            system.debug('after replacement '+emailBody);

            // Prepare email message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[] { recipientEmail });
            email.setSubject(subject);
            email.setHtmlBody(emailBody);
              if (orgWideEmail != null) {
            email.setOrgWideEmailAddressId(orgWideEmail.Id);
        }

            // Attach files if available
            if (attachments != null && !attachments.isEmpty()) {
                List<Messaging.EmailFileAttachment> fileAttachments = new List<Messaging.EmailFileAttachment>();
                for (ContentVersion cv : attachments) {
                    Messaging.EmailFileAttachment efa = new Messaging.EmailFileAttachment();
                    efa.setFileName(cv.Title + '.' + cv.FileExtension);
                    efa.setBody(cv.VersionData);
                    fileAttachments.add(efa);
                }
                email.setFileAttachments(fileAttachments);
            }

            return email;
        } catch (Exception e) {
            System.debug('Error preparing email: ' + e.getMessage());
            return null;
        }
    }

    public static Map<Id, List<ContentVersion>> getAttachments(List<Id> reportIds) {
        Map<Id, List<ContentVersion>> attachmentsMap = new Map<Id, List<ContentVersion>>();

        if (reportIds.isEmpty()) {
            return attachmentsMap;
        }

        // Fetch ContentDocumentLink records
        List<ContentDocumentLink> documentLinks = [
            SELECT ContentDocumentId, LinkedEntityId
            FROM ContentDocumentLink
            WHERE LinkedEntityId IN :reportIds
        ];

        Set<Id> contentDocumentIds = new Set<Id>();
        Map<Id, Id> reportToDocumentMap = new Map<Id, Id>();

        for (ContentDocumentLink link : documentLinks) {
            contentDocumentIds.add(link.ContentDocumentId);
            reportToDocumentMap.put(link.ContentDocumentId, link.LinkedEntityId);
        }

        if (!contentDocumentIds.isEmpty()) {
            List<ContentVersion> contentVersions = [
                SELECT ContentDocumentId, Title, FileExtension, VersionData
                FROM ContentVersion
                WHERE ContentDocumentId IN :contentDocumentIds
                ORDER BY CreatedDate DESC
            ];

            for (ContentVersion cv : contentVersions) {
                Id reportId = reportToDocumentMap.get(cv.ContentDocumentId);
                if (!attachmentsMap.containsKey(reportId)) {
                    attachmentsMap.put(reportId, new List<ContentVersion>());
                }
                attachmentsMap.get(reportId).add(cv);
            }
        }

        return attachmentsMap;
    }
}