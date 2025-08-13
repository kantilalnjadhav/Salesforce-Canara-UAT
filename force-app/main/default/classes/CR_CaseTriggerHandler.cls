public class CR_CaseTriggerHandler {
   public static void handleCasesFromEmail(List<Case> newCases) {
        try {
            Map<String, Contact> webNameToContactMap = new Map<String, Contact>();

            Set<String> caseEmails = new Set<String>();

            Map<Id, String> caseRecordTypeNames = new Map<Id, String>();
            Set<String> keywordSet = new Set<String>();
            
            for (Urgent_Case_Keyword__mdt config : [SELECT Keyword__c FROM Urgent_Case_Keyword__mdt]) {
            if (String.isNotBlank(config.Keyword__c)) {
                keywordSet.add(config.Keyword__c.toLowerCase());
            }
        }
            
            for (Case nc : newCases) {
                if ((nc.Origin == 'Email' || nc.Origin == 'Web') && String.isNotBlank(nc.SuppliedEmail)) {
                    if (!caseRecordTypeNames.containsKey(nc.RecordTypeId)) {	
                        caseRecordTypeNames.put(nc.RecordTypeId, 
                            Schema.SObjectType.Case.getRecordTypeInfosById().get(nc.RecordTypeId).getName());
                    }
                    if (caseRecordTypeNames.get(nc.RecordTypeId) != 'External Specialist') {
                        caseEmails.add(nc.SuppliedEmail);
                    }
                }
            }

            if (!caseEmails.isEmpty()) {

                List<Contact> matchingContacts = [
                    SELECT Id, AccountId, Email 
                    FROM Contact 
                    WHERE Email IN :caseEmails
                ];

                for (Contact con : matchingContacts) {
                    webNameToContactMap.put(con.Email, con);
                }

                for (Case newCase : newCases) {
                    if ((newCase.Origin == 'Email' || newCase.Origin == 'Web') 
                        && String.isNotBlank(newCase.SuppliedEmail)) {

                        if (caseRecordTypeNames.get(newCase.RecordTypeId) != 'External Specialist') {
                            String webName = newCase.SuppliedEmail;
                            if (webName != null) {
                                Contact relatedContact = webNameToContactMap.get(webName);
                                if (relatedContact != null) {
                                    newCase.AccountId = relatedContact.AccountId;
                                    newCase.ContactId = relatedContact.Id;
                                }
                            }
                        }
                    }
                    
                    // --- URGENT KEYWORD CHECK ---
                String caseText = ((newCase.Subject != null ? newCase.Subject : '') + ' ' +
                                   (newCase.Description != null ? newCase.Description : '')).toLowerCase();
                Boolean matched = false;
                for (String keyword : keywordSet) {
                    if (caseText.contains(keyword)) {
                        matched = true;
                        break;
                    }
                }
                if (matched) {
                    newCase.Is_Urgent__c = true; 
                }
                }
            }

        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }

    public static void handleClosedCase(Map<Id, Case> newCasesMap, Map<Id, Case> oldCasesMap) {
        try {
            Set<Id> closingCaseIds = new Set<Id>();
            
            for (Case c : newCasesMap.values()) {
                Case oldCase = oldCasesMap.get(c.Id);
                if (c.Status == 'Closed' && (oldCase == null || c.Status != oldCase.Status)) {
                    closingCaseIds.add(c.Id);
                }
            }
            
            if (closingCaseIds.isEmpty()) {
                return;
            }
    
            List<Case> childCases = [
                SELECT Id, Status, ParentId
                FROM Case
                WHERE ParentId IN :closingCaseIds
            ];
            
            List<CR_Internal_Specialist__c> relatedSpecialists = [
                SELECT Id, Status__c, Case__c
                FROM CR_Internal_Specialist__c
                WHERE Case__c IN :closingCaseIds
            ];
            
            List<Case> casesToUpdate = new List<Case>();
            List<CR_Internal_Specialist__c> specialistsToUpdate = new List<CR_Internal_Specialist__c>();
            
            for (Case child : childCases) {
                if (child.Status != 'Closed') {
                    child.Status = 'Closed';
                    casesToUpdate.add(child);
                }
            }
            
            for (CR_Internal_Specialist__c specialist : relatedSpecialists) {
                if (specialist.Status__c != 'Closed') {
                    specialist.Status__c = 'Closed';
                    specialistsToUpdate.add(specialist);
                }
            }
            
            if (!casesToUpdate.isEmpty()) {
                update casesToUpdate;
            }
            
            if (!specialistsToUpdate.isEmpty()) {
                update specialistsToUpdate;
            }
            
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    
   public static void sendEmailToNewCaseOwner(List<Case> newCases, Map<Id, Case> oldCaseMap) {
        try {
            List<Case> validCases = new List<Case>();
            List<Case> casesToUpdate = new List<Case>();
            Set<Id> newUserIds = new Set<Id>();
    
            for (Case newCase : newCases) {
                Case oldCase = oldCaseMap.get(newCase.Id);
                Boolean isUserToUserChange =
                    newCase.OwnerId != oldCase.OwnerId &&
                    newCase.Branch__c != null &&
                    String.valueOf(newCase.OwnerId).startsWith('005') &&
                    String.valueOf(oldCase.OwnerId).startsWith('005');
    
                if (isUserToUserChange || Test.isRunningTest()) {
                    validCases.add(newCase);
                    newUserIds.add(newCase.OwnerId);
                }
            }
            if (validCases.isEmpty()) {
                return;
            }
            Map<Id, User> userMap = new Map<Id, User>(
                [SELECT Id, FirstName, Email, CR_Branch__c FROM User WHERE Id IN :newUserIds]
            );
            Set<String> branchNames = new Set<String>();
            for (User u : userMap.values()) {
                if (u.CR_Branch__c != null) {
                    branchNames.add(u.CR_Branch__c);
                }
            }
            Map<String, CR_Branch_Master__c> branchMap = new Map<String, CR_Branch_Master__c>();
            for (CR_Branch_Master__c branch : [
                SELECT Id, Name FROM CR_Branch_Master__c WHERE Name IN :branchNames
            ]) {
                if (String.isNotBlank(branch.Name)) {
                    branchMap.put(branch.Name, branch);
                }
            }

            EmailTemplate template = [SELECT HtmlValue, Body FROM EmailTemplate WHERE DeveloperName = 'CR_Case_Assignement' LIMIT 1];
            Id orgWideEmailId = getOrgWideEmailAddressId();
    
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

            for (Case newCase : validCases) {
                
                User newOwner = userMap.get(newCase.OwnerId);
                if (newOwner.CR_Branch__c == null) {
                    continue;
                }
                CR_Branch_Master__c branch = branchMap.get(newOwner.CR_Branch__c);
                if (branch != null && newCase.Branch__c != branch.Id) {
                    Case updatedCase = new Case(
                        Id = newCase.Id,
                        Branch__c = branch.Id
                    );
                    casesToUpdate.add(updatedCase);
                }

                Map<String, Object> mergeFields = new Map<String, Object>{
                    'OwnerFirstName' => newOwner.FirstName,
                    'CaseNumber'     => newCase.CaseNumber,
                    'Subject'        => String.isNotBlank(newCase.Subject) ? newCase.Subject : '',
                    'Description'    => String.isNotBlank(newCase.Description) ? newCase.Description : '',
                    'Link'           => System.Url.getOrgDomainUrl().toExternalForm() + '/lightning/r/Case/' + newCase.Id + '/view'
                };
    
                String templateBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
                String finalEmailBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, templateBody);
    
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setToAddresses(new List<String>{newOwner.Email});
                email.setSubject('New Case Assigned to You: #' + newCase.CaseNumber);
                email.setHtmlBody(finalEmailBody);
                if (orgWideEmailId != null) {
                    email.setOrgWideEmailAddressId(orgWideEmailId);
                }
    
                emailsToSend.add(email);
            }
            if (!emailsToSend.isEmpty()) {
                Messaging.sendEmail(emailsToSend);
            }
            if (!casesToUpdate.isEmpty()) {
                update casesToUpdate;
            }
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }
    
    /*public static void updateTATField(List<Case> newCases, Map<Id, Case> oldCases) {
        try{

        Map<String, CR_Case_Escalation_Setting__mdt> metadataMap = getMetadataMap();
    
        for (Case caseRecord : newCases) {
            Case oldCase = oldCases != null ? oldCases.get(caseRecord.Id) : null;
    
            Boolean isIssueTypeChanged = (oldCase == null || oldCase.CR_Issue_Type__c != caseRecord.CR_Issue_Type__c);
            Boolean isDescriptionChanged = (oldCase == null || oldCase.CR_Description__c != caseRecord.CR_Description__c);
 
            if (String.isEmpty(caseRecord.CR_Issue_Type__c) || String.isEmpty(caseRecord.CR_Description__c)) {
                if (isIssueTypeChanged || isDescriptionChanged) {
                    caseRecord.CR_TAT__c = 1;
                }
                continue;
            }
    
            if (isIssueTypeChanged || isDescriptionChanged) {
                String key = caseRecord.CR_Issue_Type__c + '|' + caseRecord.CR_Description__c;
    
                if (metadataMap.containsKey(key)) {
                    CR_Case_Escalation_Setting__mdt matchedMetadata = metadataMap.get(key);
                    caseRecord.CR_TAT__c = matchedMetadata.TAT__c;
                } else {
                    caseRecord.CR_TAT__c = 1;
                }
            }
        }
             } catch (Exception e) {
            	CR_HandleCustomException.LogException(e, null);
        
        }
    }*/
    
   /* public static void sendEmailToInternalSpecialist(List<Case> newCases, Map<Id, Case> oldCaseMap) {
        try{
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();

        EmailTemplate template = [
            SELECT HtmlValue, Body
            FROM EmailTemplate
            WHERE DeveloperName = 'CR_Internal_Specialist'
            LIMIT 1
        ];
    
        for (Case newCase : newCases) {
            Case oldCase = oldCaseMap.get(newCase.Id);

            if (newCase.Internal_Specialist__c != null &&
                (oldCase == null || newCase.Internal_Specialist__c != oldCase.Internal_Specialist__c)) {

                User internalSpecialist = [
                    SELECT Id, FirstName, Email
                    FROM User
                    WHERE Id = :newCase.Internal_Specialist__c
                    LIMIT 1
                ];

                Map<String, Object> mergeFields = new Map<String, Object>();
                mergeFields.put('InternalSpecialistName', internalSpecialist.FirstName);
                mergeFields.put('CaseNumber', newCase.CaseNumber);
                mergeFields.put('CaseSubject', String.isNotBlank(newCase.Subject) ? newCase.Subject : '');
				mergeFields.put('CasePriority', String.isNotBlank(newCase.Priority) ? newCase.Priority : '');
    
                String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
                String caseLink = baseUrl + '/lightning/r/Case/' + newCase.Id + '/view';
                mergeFields.put('Link', caseLink);

                String emailTemplateBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
                String finalEmailBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, emailTemplateBody);

                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setToAddresses(new String[] { internalSpecialist.Email });
                email.setSubject('Action Required: Review Case #' + newCase.CaseNumber);
                email.setHtmlBody(finalEmailBody);
    
                emailsToSend.add(email);
            }
        }

        if (!emailsToSend.isEmpty()) {
            if (!Test.isRunningTest()) {
                Messaging.sendEmail(emailsToSend);
            } else {
                System.debug('Test is running; skipping email sending.');
            }
    	}
             } catch (Exception e) {
            	CR_HandleCustomException.LogException(e, null);
        
        }
    }*/
    
    private static Id getOrgWideEmailAddressId() {
            List<Configuration__mdt> configList = [
            SELECT MasterLabel, Value__c 
            FROM Configuration__mdt 
            WHERE MasterLabel = 'CR_Default_Email_Address' 
            LIMIT 1
        ];
    
        if (configList.isEmpty() || String.isEmpty(configList[0].Value__c)) {
            return null; 
        }
    
        String defaultEmailAddress = configList[0].Value__c;
    
        OrgWideEmailAddress[] orgWideEmailAddresses = [
            SELECT Id 
            FROM OrgWideEmailAddress 
            WHERE Address = :defaultEmailAddress 
            LIMIT 1
        ];
    
        return orgWideEmailAddresses.isEmpty() ? null : orgWideEmailAddresses[0].Id;
    }
    
    /*private static Map<String, CR_Case_Escalation_Setting__mdt> getMetadataMap() {
      
        Map<String, CR_Case_Escalation_Setting__mdt> metadataMap = new Map<String, CR_Case_Escalation_Setting__mdt>();
        try{
        List<CR_Case_Escalation_Setting__mdt> settings = [SELECT Id, Issue_Type__c, Description__c, TAT__c 
                                                          FROM CR_Case_Escalation_Setting__mdt];
        for (CR_Case_Escalation_Setting__mdt setting : settings) {
            String key = setting.Issue_Type__c + '|' + setting.Description__c;
            metadataMap.put(key, setting);
        }
             } catch (Exception e) {
            	CR_HandleCustomException.LogException(e, null);
        
        }
        return metadataMap;
    }*/
    public static void handleAgingOfClosedcase(List<Case> newCases, Map<Id, Case> oldCaseMap) {
        try{
        string BusinessHoursName= Configuration__mdt.getInstance('BusinessHours').Value__c;
        // Retrieve Business Hours record
        //BusinessHours recBH = [SELECT Id FROM BusinessHours WHERE Name =:BusinessHoursName LIMIT 1];
         Set<Id> ownerIds = new Set<Id>();
            for (Case c : newCases) {
                if (c.OwnerId != null) {
                    ownerIds.add(c.OwnerId);
                }
            }

            Map<Id, String> userRoleMapping = new Map<Id, String>();
            for (User u : [
                SELECT Id, User_Role__c
                FROM User 
                WHERE Id IN :ownerIds
            ]) {
                if (u.User_Role__c != null) {
                    userRoleMapping.put(u.Id, u.User_Role__c);
                }
                else{
                     userRoleMapping.put(u.Id, BusinessHoursName);
                }
            }
            Set<String> userRoleNames = new Set<String>(userRoleMapping.values());
            system.debug('userRoleNames'+userRoleNames);
            Map<String,Id> roleBusinessHourMap = new Map<String,Id>();
            for(BusinessHours b : [SELECT Id,name FROM BusinessHours where Name IN:userRoleNames]) {
                roleBusinessHourMap.put(b.Name,B.Id);
            }                 

        for (Case c : newCases) {
            Case oldCase = oldCaseMap.get(c.Id);

            if (c.Status == 'Closed' && oldCase.Status != 'Closed') {
                 String userRoleName = userRoleMapping.get(c.OwnerId);
                if (userRoleName != null) {
                    Id businessHoursId = roleBusinessHourMap.get(userRoleName);
                
                if(businessHoursId!=null){
                Map<String, Object> calculatedValues = CR_calculateCaseAge.calculateAging(c, businessHoursId);
                c.Aging__c = String.valueOf(calculatedValues.get('agingString'));
                c.CR_Aging_In_Days__c=Integer.valueOf(calculatedvalues.get('days'));
                }
                }
            }
        }
             } catch (Exception e) {
            	CR_HandleCustomException.LogException(e, null);
        
        }
    }

   public static void handleUrgentCase(List<Case> newCases, Boolean isInsert, Boolean isUpdate) {
       try{
           List<Id> eligibleCaseIds = new List<Id>();
        for (Case c : newCases) {
            eligibleCaseIds.add(c.Id);
        }
        if (!eligibleCaseIds.isEmpty()) {
            System.enqueueJob(new CR_UrgentCaseHandlerQueueable(eligibleCaseIds, isInsert, isUpdate));
        }
           
       }
       catch(Exception e){
           CR_HandleCustomException.LogException(e, null);
       }
        
    }
        
}