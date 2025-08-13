public class CR_SendSurveyEmail {
     @InvocableMethod(label='Send Survey Email' description='Sends an email for CSAT when case is closed')
    public static void sendSurveyEmail(List<EmailRequest> emailRequests) {
        try{
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        for (EmailRequest request : emailRequests) {
            if (String.isBlank(request.contactEmail) || String.isBlank(request.emailTemplateName)) {
                System.debug('Skipping email send due to missing parameters.');
                continue;
            }

            EmailTemplate template = [SELECT HtmlValue, Subject, Body 
                                      FROM EmailTemplate 
                                      WHERE DeveloperName = :request.emailTemplateName 
                                      LIMIT 1];

            String encodedURLParams = CR_Utility.EncodingUtility(request.responseid) ;
           
             string Link = Configuration__mdt.getInstance('Survey_Link').Value__c+EncodingUtil.urlEncode(encodedURLParams, 'UTF-8');
            
            Map<String, Object> mergeFields = new Map<String, Object>{
                
                'Link' => Link
            };

            String emailTemplateBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
            String finalEmailBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, emailTemplateBody);
            String finalEmailSubject = 'CSAT Feedback';
            String sfThreadId = Cases.generateThreadingMessageId(request.CaseId);
            
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[] { request.contactEmail });
            email.setSubject(finalEmailSubject);
            email.setHtmlBody(finalEmailBody);
            email.setWhatId(request.CaseId);
			email.setReferences(sfThreadId); // Ensures header-level tracking
			//email.setSaveAsActivity(true);

            if (request.OrgWideId != null) {
                email.setOrgWideEmailAddressId(request.OrgWideId);
            }

            emailsToSend.add(email);
        }

        if (!emailsToSend.isEmpty()) {
            CR_TriggerControl.skipCR_EmailMessageTrigger = true;
            Messaging.sendEmail(emailsToSend);
        }CR_TriggerControl.skipCR_EmailMessageTrigger = false;
             } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        
        }
    }

    public class EmailRequest {
        
        @InvocableVariable(label='Contact Email' required=true)
        public String contactEmail;

        @InvocableVariable(label='Email Template Name' required=true)
        public String emailTemplateName;

        @InvocableVariable(label='Case survey Response' required=true)
        public String responseid;
        
        @InvocableVariable(label='Case ID' required=true)
        public Id CaseId;
        
        @InvocableVariable(label='Org Wide Address ID' required=true)
        public Id OrgWideId;
    }

}