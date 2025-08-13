public class CR_InternalSpecialistHandler {

    public static void handleNewSpecialist(List<CR_Internal_Specialist__c> newSpecialists) {
        try {
            Map<String, String> userNotifications = new Map<String, String>();
            Set<String> userIds = new Set<String>();
            List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
            Map<Id, CR_Internal_Specialist__c> specialistMap = new Map<Id, CR_Internal_Specialist__c>();

            List<CR_Internal_Specialist__c> specialistsWithCaseData = [
                SELECT Id, Name, Internal_Specialist__c, Status__c, Agents_Comment__c, 
                       Case__c, Case__r.CaseNumber, Case__r.Subject, Case__r.Priority 
                FROM CR_Internal_Specialist__c 
                WHERE Id IN :newSpecialists
            ];

            for (CR_Internal_Specialist__c specialist : specialistsWithCaseData) {
                if (specialist.Internal_Specialist__c != null && specialist.Status__c == 'Open') {
                    userIds.add(specialist.Internal_Specialist__c);
                    specialistMap.put(specialist.Internal_Specialist__c, specialist);
                    userNotifications.put(specialist.Internal_Specialist__c, 
                        'Action Required: ' + specialist.Name + '. Click to view.');
                }
            }
    
            if (!userIds.isEmpty()) {

                Map<Id, User> userMap = new Map<Id, User>([SELECT Id, FirstName, Email FROM User WHERE Id IN :userIds]);

                EmailTemplate template = [SELECT HtmlValue, Body FROM EmailTemplate WHERE DeveloperName = 'CR_Internal_Specialist' LIMIT 1];
    
                for (Id userId : userMap.keySet()) {
                    User specialistUser = userMap.get(userId);
                    CR_Internal_Specialist__c specialist = specialistMap.get(userId);
    
                    if (specialistUser.Email != null && specialist.Case__c != null) {

                        Map<String, Object> mergeFields = new Map<String, Object>();
                        mergeFields.put('InternalSpecialistName', specialistUser.FirstName);
                        mergeFields.put('CaseNumber', specialist.Case__r.CaseNumber);
                        mergeFields.put('CaseSubject', specialist.Case__r.Subject);
                        mergeFields.put('CasePriority', specialist.Case__r.Priority);
                        mergeFields.put('comments', specialist.Agents_Comment__c);
    
                        String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
                        String caseLink = baseUrl + '/lightning/r/CR_Internal_Specialist__c/' + specialist.Id + '/view';
                        mergeFields.put('Link', caseLink);
    
                        String emailTemplateBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
                        String finalEmailBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, emailTemplateBody);
    
                        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                        email.setToAddresses(new String[] { specialistUser.Email });
                        email.setSubject('New Specialist Assignment: ' + specialist.Name);
                        email.setHtmlBody(finalEmailBody);
    
                        emailsToSend.add(email);
                    }
                }
                if (!userNotifications.isEmpty()) {
                    for (String userId : userIds) {
                        if (userNotifications.containsKey(userId)) {
                            CR_Utility.SendNotificationTOSFUsers(
                                new Set<String>{ userId }, 
                                'New Specialist Assigned',
                                new Map<String, String>{ userId => userNotifications.get(userId) }, 
                                specialistMap.get(userId).Id
                            );
                        }
                    }
                }
                if (!emailsToSend.isEmpty()) {
                    Messaging.sendEmail(emailsToSend);
                }
            }
    
        } catch (Exception e) {
            System.debug('Exception occurred: ' + e.getMessage());
        }
    }

    public static void handleStatusChange(List<CR_Internal_Specialist__c> updatedSpecialists, Map<Id, CR_Internal_Specialist__c> oldSpecialistMap) {
        try {
            Map<String, String> caseNotifications = new Map<String, String>();
            Set<String> caseOwnerIds = new Set<String>();
            Set<Id> caseIds = new Set<Id>();
    
            List<Case> casesToUpdate = new List<Case>();
    
            for (CR_Internal_Specialist__c specialist : updatedSpecialists) {
                if (specialist.Case__c != null) {
                    caseIds.add(specialist.Case__c);
                }
            }
    
            Map<Id, Case> caseMap = new Map<Id, Case>(
                [SELECT Id, OwnerId, Status FROM Case WHERE Id IN :caseIds]
            );
    
            for (CR_Internal_Specialist__c specialist : updatedSpecialists) {
                CR_Internal_Specialist__c oldSpecialist = oldSpecialistMap.get(specialist.Id);
    
                if (specialist.Status__c == 'Open' && specialist.Case__c != null) {
                    Case relatedCase = caseMap.get(specialist.Case__c);
                    if (relatedCase != null && relatedCase.Status != 'Closed') { 
                        casesToUpdate.add(new Case(
                            Id = relatedCase.Id,
                            Status = 'Pending With Specialist'
                        ));
                    }
                }
            }
    
            if (!casesToUpdate.isEmpty()) {
                update casesToUpdate;
            }
    
            for (CR_Internal_Specialist__c specialist : updatedSpecialists) {
                if (specialist.Status__c == 'Closed' && specialist.Case__c != null) {
                    Case relatedCase = caseMap.get(specialist.Case__c);
                    if (relatedCase != null && relatedCase.OwnerId != null) {
                        caseOwnerIds.add(relatedCase.OwnerId);
                        caseNotifications.put(
                            relatedCase.OwnerId,
                            'Specialist ' + specialist.Name + ' has marked the Specialist Record as Completed.'
                        );
                    }
                }
            }
    
            if (!caseNotifications.isEmpty()) {
                for (CR_Internal_Specialist__c specialist : updatedSpecialists) {
                    CR_Utility.SendNotificationTOSFUsers(caseOwnerIds, 'Specialist Record Completed', caseNotifications, specialist.Id);
                }
            }
    
           //updateCaseStatusIfNeeded(caseIds);
    
        } catch (Exception e) {
            System.debug('Exception occurred: ' + e.getMessage());
        }
    }

    public static void notifyOnAgentCommentUpdate(
        List<CR_Internal_Specialist__c> updatedSpecialists,
        Map<Id, CR_Internal_Specialist__c> oldSpecialistMap
    ) {
        try {
            Set<Id> specialistIdsToNotify = new Set<Id>();
            Set<Id> internalspeId = new Set<Id>();
            Map<Id, CR_Internal_Specialist__c> specialistsToNotifyMap = new Map<Id, CR_Internal_Specialist__c>();
    
            for (CR_Internal_Specialist__c updated : updatedSpecialists) {
                CR_Internal_Specialist__c old = oldSpecialistMap.get(updated.Id);
                if (old != null &&
                    updated.Agents_Comment__c != old.Agents_Comment__c &&
                    String.isNotBlank(updated.Agents_Comment__c) &&
                    updated.Status__c == 'Open' &&
                    updated.Internal_Specialist__c != null) {
                    
                    specialistIdsToNotify.add(updated.Id);
                    internalspeId.add(updated.Internal_Specialist__c);
                    specialistsToNotifyMap.put(updated.Id, updated);
                }
            }
    
            if (!specialistIdsToNotify.isEmpty()) {
                List<CR_Internal_Specialist__c> fullSpecialistData = [
                    SELECT Id, Name, Agents_Comment__c, Internal_Specialist__c,
                           Case__r.CaseNumber, Case__r.Subject, Case__r.Priority
                    FROM CR_Internal_Specialist__c
                    WHERE Id IN :specialistIdsToNotify
                ];
    
                Map<Id, User> userMap = new Map<Id, User>(
                    [SELECT Id, FirstName, Email FROM User WHERE Id IN :internalspeId]
                );
    
                EmailTemplate template = [SELECT HtmlValue, Body FROM EmailTemplate WHERE DeveloperName = 'CR_Internal_Specialist' LIMIT 1];
                List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
    
                for (CR_Internal_Specialist__c spec : fullSpecialistData) {
                    User recipient = userMap.get(spec.Internal_Specialist__c);
                    if (recipient == null || recipient.Email == null) continue;
    
                    String baseUrl = System.Url.getOrgDomainUrl().toExternalForm();
                    String recordLink = baseUrl + '/lightning/r/CR_Internal_Specialist__c/' + spec.Id + '/view';
    
                    Map<String, Object> mergeFields = new Map<String, Object>{
                        'InternalSpecialistName' => recipient.FirstName,
                        'CaseNumber'             => spec.Case__r.CaseNumber,
                        'CaseSubject'            => spec.Case__r.Subject,
                        'CasePriority'           => spec.Case__r.Priority,
                        'comments'               => spec.Agents_Comment__c,
                        'Link'                   => recordLink
                    };
    
                    String emailBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
                    String finalBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, emailBody);
    
                    Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                    email.setToAddresses(new List<String>{ recipient.Email });
                    email.setSubject('Agent Comment Updated for: ' + spec.Name);
                    email.setHtmlBody(finalBody);
    
                    emailsToSend.add(email);
    
                    // Bell notification
                    CR_Utility.SendNotificationTOSFUsers(
                        new Set<String>{ recipient.Id },
                        'Agent Comment Updated',
                        new Map<String, String>{ recipient.Id => 'Agent updated comment on: ' + spec.Name },
                        spec.Id
                    );
                }
    
                if (!emailsToSend.isEmpty()) {
                    Messaging.sendEmail(emailsToSend);
                }
            }
    
        } catch (Exception e) {
            System.debug('Error in notifyOnAgentCommentUpdate: ' + e.getMessage());
        }
    }


	public static void notifyOnCommentUpdate(
        List<CR_Internal_Specialist__c> updatedSpecialists,
        Map<Id, CR_Internal_Specialist__c> oldSpecialistMap
    ) {
        try {
            Map<String, String> caseNotifications = new Map<String, String>();
            Set<String> caseOwnerIds = new Set<String>();
            Set<Id> caseIds = new Set<Id>();
    
            for (CR_Internal_Specialist__c specialist : updatedSpecialists) {
                CR_Internal_Specialist__c oldSpecialist = oldSpecialistMap.get(specialist.Id);
    
                if (oldSpecialist != null 
                    && oldSpecialist.Specialists_Comment__c != specialist.Specialists_Comment__c 
                    && String.isNotBlank(specialist.Specialists_Comment__c)
                    && specialist.Case__c != null) {
    
                    caseIds.add(specialist.Case__c);
                }
            }
    
            if (!caseIds.isEmpty()) {
                Map<Id, Case> caseMap = new Map<Id, Case>(
                    [SELECT Id, OwnerId FROM Case WHERE Id IN :caseIds]
                );
    
                for (CR_Internal_Specialist__c specialist : updatedSpecialists) {
                    CR_Internal_Specialist__c oldSpecialist = oldSpecialistMap.get(specialist.Id);
    
                    if (oldSpecialist != null 
                        && oldSpecialist.Specialists_Comment__c != specialist.Specialists_Comment__c 
                        && String.isNotBlank(specialist.Specialists_Comment__c)
                        && specialist.Case__c != null) {
    
                        Case relatedCase = caseMap.get(specialist.Case__c);
                        if (relatedCase != null && relatedCase.OwnerId != null) {
                            String ownerIdStr = String.valueOf(relatedCase.OwnerId);
                            caseOwnerIds.add(ownerIdStr);
                            caseNotifications.put(
                                ownerIdStr, 
                                'Specialist ' + specialist.Name + ' has updated their comment.'
                            );
    
                            // Send one notification per specialist record
                            CR_Utility.SendNotificationTOSFUsers(
                                new Set<String>{ ownerIdStr },
                                'Specialist Comment Updated',
                                new Map<String, String>{ ownerIdStr => 'Specialist ' + specialist.Name + ' has updated their comment.' },
                                String.valueOf(specialist.Id)
                            );
                        }
                    }
                }
    
                updateCaseStatusIfNeeded(caseIds);
            }
    
        } catch (Exception e) {
            System.debug('Error in notifyOnCommentUpdate: ' + e.getMessage());
        }
    }

    private static void updateCaseStatusIfNeeded(Set<Id> caseIds) {
        if (caseIds.isEmpty()) return;
        
        // Fetch open child cases
        Map<Id, Boolean> hasOpenChildCaseMap = new Map<Id, Boolean>();
        for (Case c : [SELECT Id, ParentId FROM Case WHERE Status != 'Closed' AND ParentId IN :caseIds]) {
            hasOpenChildCaseMap.put(c.ParentId, true);
        }
        
        // Fetch count of open specialists
        Map<Id, Integer> openSpecialistsCount = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT Case__c Id, COUNT(Id) specialistCount
            FROM CR_Internal_Specialist__c
            WHERE Case__c IN :caseIds AND Status__c != 'Closed'
            GROUP BY Case__c
        ]) {
            openSpecialistsCount.put((Id) ar.get('Id'), (Integer) ar.get('specialistCount'));
        }
        
        // Identify cases that need status update
        List<Case> casesToUpdate = new List<Case>();
        
        for (Id caseId : caseIds) {
            Boolean hasOpenChildCases = hasOpenChildCaseMap.containsKey(caseId);
            
            /*if (!openSpecialistsCount.containsKey(caseId) && !hasOpenChildCases) {*/
                casesToUpdate.add(new Case(Id = caseId, Status = 'Pending for Closure'));
           // }
        }
        
        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
    }
}