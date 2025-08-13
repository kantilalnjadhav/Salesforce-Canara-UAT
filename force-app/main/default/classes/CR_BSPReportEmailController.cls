public with sharing class CR_BSPReportEmailController {
    
    @AuraEnabled
    public static void sendEmail(List<String> toAddress, String subject, String body, List<String> selectedIds) {
        //System.debug('toAddresses::'+ toAddress);
        //System.debug('subject::'+ subject);
        //System.debug('body::'+ body);
        //System.debug('selectedIds::'+ selectedIds);
        if (toAddress.isEmpty() || String.isEmpty(subject) || String.isEmpty(body) || selectedIds.isEmpty()) {
            throw new AuraHandledException('All fields are required.');
        }
        EmailTemplate tempID = [SELECT Id,Name,Body,HTMLValue FROM EmailTemplate WHERE DeveloperName='CR_Send_BSP_Report_Email' LIMIT 1];
       OrgWideEmailAddress orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress LIMIT 1 ];
        String templateBody = tempID.HTMLValue;
        String finalHtmlBody = templateBody.replace('{!Dynamic_Content}', body);
        // Create email message
        Messaging.SingleEmailMessage mail = new Messaging.SingleEmailMessage();
         if (orgWideEmail != null) {
               mail.setOrgWideEmailAddressId(orgWideEmail.Id);
                }
        mail.setToAddresses(toAddress);
        //mail.setTemplateId(tempID.Id);
        mail.setSubject(subject);
        mail.setHtmlBody(finalHtmlBody);
        
        if(selectedIds != null){
            
            List<CR_Branch_Report_Master__c> branchProcessList =  [SELECT Id, Name,CR_Branch_Master__r.Name,CR_Month__c, CR_Year__c FROM CR_Branch_Report_Master__c Where Id IN:selectedIds];
            List<Messaging.EmailFileAttachment> emailAttachmentList = new List<Messaging.EmailFileAttachment>();
            // Generate attachments for each selected record
            for (CR_Branch_Report_Master__c branchrecord : branchProcessList) {
                String filename = 'BSPReport ' + branchrecord.CR_Branch_Master__r.Name+' '+branchrecord.CR_Month__c+ ' '+ branchrecord.CR_Year__c+ '.pdf';
                Messaging.EmailFileAttachment attachment = generateEmailAttachment(branchrecord.Id, filename);
                if (attachment != null) {
                    emailAttachmentList.add(attachment);
                }
            }
            // Attach PDFs to email
            if (!emailAttachmentList.isEmpty()) {
                mail.setFileAttachments(emailAttachmentList);
            }
        }
        
        
        
        
        
        // Send email
        try {
            Messaging.sendEmail(new List<Messaging.SingleEmailMessage>{ mail });
        } catch (Exception e) {
            //CR_HandleCustomException.LogException(e, null);
            throw new AuraHandledException('Failed to send email: ' + e.getMessage());
        }
    }
    
    // Method to generate PDF attachment from a Visualforce page
    public static Messaging.EmailFileAttachment generateEmailAttachment(String recordId, String filename) {
        try {
            Blob pdfBlob;
            PageReference pdfPage = Page.CR_BSPReportPDF; // Ensure VF page name is correct
            pdfPage.getParameters().put('Id', recordId); // Pass record ID
            if(Test.isRunningTest()) { 

            pdfBlob = blob.valueOf('Unit.Test');
            } else {
              pdfBlob = pdfPage.getContent(); // Get PDF content
             }
           
            
            // Create email attachment
            Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
            attachment.setFilename(filename);
            attachment.setContentType('application/pdf');
            attachment.setBody(pdfBlob);
            return attachment;
        } catch (Exception e) {
            //CR_HandleCustomException.LogException(e,null);
            System.debug('Error generating PDF: ' + e.getMessage());
            return null; // If PDF generation fails, return null
        }
    }
}