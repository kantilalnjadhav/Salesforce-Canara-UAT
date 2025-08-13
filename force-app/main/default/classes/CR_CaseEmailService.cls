public with sharing class CR_CaseEmailService {

    @InvocableMethod(label='Send Case Email' description='Sends an email for case creation or closure')
    public static void sendEmail(List<EmailRequest> emailRequests) {
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        set<Id> caseIds = new set<Id>();
		
        Set<String> templateNames = new Set<String>();
        for (EmailRequest request : emailRequests) {
            if (!String.isBlank(request.emailTemplateName)) {
                templateNames.add(request.emailTemplateName);
            }
        }

        Map<String, EmailTemplate> templatesMap = new Map<String, EmailTemplate>();
        for (EmailTemplate template : [
            SELECT DeveloperName, HtmlValue, Subject, Body 
            FROM EmailTemplate 
            WHERE DeveloperName IN :templateNames
        ]) {
            templatesMap.put(template.DeveloperName, template);
        }

        for (EmailRequest request : emailRequests) {
            if (String.isBlank(request.suppliedEmail) || String.isBlank(request.emailTemplateName)) {
                System.debug('Skipping email send due to missing parameters.');
                continue;
            }

            EmailTemplate template = templatesMap.get(request.emailTemplateName);
            if (template == null) {
                System.debug('Template not found: ' + request.emailTemplateName);
                continue;
            }

            String emailName = request.suppliedEmail.contains('@') ? request.suppliedEmail.split('@')[0] : 'Customer';
            Map<String, Object> mergeFields = new Map<String, Object>{
                'Name' => emailName,
                'CaseNumber' => request.caseNumber
            };

            String emailTemplateBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
            String finalEmailBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, emailTemplateBody);
            String finalEmailSubject = String.isNotBlank(template.Subject) ? 
                                       template.Subject.replace('{!Case.CaseNumber}', request.caseNumber) : 
                                       'Case Update - ' + request.caseNumber;
            String sfThreadId = Cases.generateThreadingMessageId(request.CaseId);

            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[] { request.suppliedEmail });
            email.setSubject(finalEmailSubject);
            email.setHtmlBody(finalEmailBody);
            email.setWhatId(request.CaseId);
            email.setReferences(sfThreadId);

            if (request.OrgWideId != null) {
                email.setOrgWideEmailAddressId(request.OrgWideId);
            }

            emailsToSend.add(email);
        }

        if (!emailsToSend.isEmpty()) {
            CR_TriggerControl.skipCR_EmailMessageTrigger = true;
            Messaging.sendEmail(emailsToSend);
        }CR_TriggerControl.skipCR_EmailMessageTrigger = false;
    }
    
    public class EmailRequest {
        @InvocableVariable(label='Supplied Email' required=true)
        public String suppliedEmail;

        @InvocableVariable(label='Email Template Name' required=true)
        public String emailTemplateName;

        @InvocableVariable(label='Case Number' required=true)
        public String caseNumber;
        
        @InvocableVariable(label='Case ID' required=true)
        public Id CaseId;
        
        @InvocableVariable(label='Org Wide Address ID' required=true)
        public Id OrgWideId;
    }
}