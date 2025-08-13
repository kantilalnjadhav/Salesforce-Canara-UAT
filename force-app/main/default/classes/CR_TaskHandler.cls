public class CR_TaskHandler {
    public static void handleTaskCompletion(List<Task> updatedTasks, Map<Id, Task> oldTaskMap) {
        Set<Id> caseIdsToCheck = new Set<Id>();

        for (Task t : updatedTasks) {
            if (t.WhatId != null && isCaseRecord(t.WhatId) && t.Status == 'Completed') { 
                if (oldTaskMap.containsKey(t.Id) && oldTaskMap.get(t.Id).Status != 'Completed') {
                    caseIdsToCheck.add(t.WhatId);
                }
            }
        }

        if (caseIdsToCheck.isEmpty()) {
            return;
        }

        Map<Id, Integer> openTaskCountMap = new Map<Id, Integer>();
        for (AggregateResult ar : [
            SELECT WhatId Id, COUNT(Id) taskCount 
            FROM Task 
            WHERE WhatId IN :caseIdsToCheck AND Status != 'Completed'
            GROUP BY WhatId
        ]) {
            openTaskCountMap.put((Id) ar.get('Id'), (Integer) ar.get('taskCount'));
        }

        List<Case> casesToUpdate = new List<Case>();

        for (Id caseId : caseIdsToCheck) {
            if (!openTaskCountMap.containsKey(caseId)) { 
                casesToUpdate.add(new Case(Id = caseId, Status = 'Pending for Closure'));
            }
        }

        if (!casesToUpdate.isEmpty()) {
            update casesToUpdate;
        }
    }

    private static Boolean isCaseRecord(Id recordId) {
        return recordId.getSObjectType() == Case.SObjectType;
    }
    
    public static void sendTaskUpdateNotifications(List<Task> updatedTasks, Map<Id, Task> oldTaskMap) {
        Set<Id> caseIdsToNotify = new Set<Id>();
        Map<Id, Task> taskCaseMap = new Map<Id, Task>();
        Set<Id> taskOwnerIds = new Set<Id>();
        Set<Id> caseOwnerIds = new Set<Id>();

        for (Task t : updatedTasks) {
            if (t.WhatId != null && isCaseRecord(t.WhatId)) {
                Task oldTask = oldTaskMap.get(t.Id);
                
                Boolean statusChangedToCompleted = oldTask.Status != 'Completed' && t.Status == 'Completed';
                Boolean commentAdded = String.isNotBlank(t.Description) && 
                                       (String.isBlank(oldTask.Description) || oldTask.Description != t.Description);
    
                if (statusChangedToCompleted || commentAdded) {
                    caseIdsToNotify.add(t.WhatId);
                    taskCaseMap.put(t.WhatId, t);
                    taskOwnerIds.add(t.OwnerId);
                }
            }
        }
    
        if (caseIdsToNotify.isEmpty()) {
            return;
        }

        Map<Id, Case> caseMap = new Map<Id, Case>([
            SELECT Id, CaseNumber, Subject, Priority, OwnerId 
            FROM Case 
            WHERE Id IN :caseIdsToNotify
        ]);
    
        for (Case c : caseMap.values()) {
            if (c.OwnerId != null) {
                caseOwnerIds.add(c.OwnerId);
            }
        }

        Map<Id, User> taskOwners = new Map<Id, User>([
            SELECT Id, FirstName, Email
            FROM User
            WHERE Id IN :taskOwnerIds
        ]);
    
        Map<Id, User> caseOwners = new Map<Id, User>([
            SELECT Id, FirstName, Email
            FROM User
            WHERE Id IN :caseOwnerIds
        ]);

        EmailTemplate template = [
            SELECT HtmlValue, Body
            FROM EmailTemplate
            WHERE DeveloperName = 'CR_Task_Notification'
            LIMIT 1
        ];
    
        List<Messaging.SingleEmailMessage> emailsToSend = new List<Messaging.SingleEmailMessage>();
        Map<String, String> pushMessages = new Map<String, String>();
        Set<String> recipientIds = new Set<String>();
    
        for (Id caseId : caseMap.keySet()) {
            Case caseRecord = caseMap.get(caseId);
            Task updatedTask = taskCaseMap.get(caseId);
    
            if (caseRecord.OwnerId != null && caseOwners.containsKey(caseRecord.OwnerId)) {
                User caseOwner = caseOwners.get(caseRecord.OwnerId);
                recipientIds.add(caseOwner.Id);
    
                User taskOwner = taskOwners.get(updatedTask.OwnerId);
                String taskOwnerName = taskOwner != null ? taskOwner.FirstName : 'Unknown';
    
                Map<String, Object> mergeFields = new Map<String, Object>{
                    'CaseOwnerName' => caseOwner.FirstName,
                    'CaseNumber' => caseRecord.CaseNumber,
                    'CaseSubject' => String.isNotBlank(caseRecord.Subject) ? caseRecord.Subject : '',
                    'CasePriority' => String.isNotBlank(caseRecord.Priority) ? caseRecord.Priority : '',
                    'TaskSubject' => String.isNotBlank(updatedTask.Subject) ? updatedTask.Subject : '',
                    'TaskOwner' => taskOwnerName,
                    'TaskStatus' => updatedTask.Status,
                    'TaskComment' => String.isNotBlank(updatedTask.Description) ? updatedTask.Description : '',
                    'Link' => System.Url.getOrgDomainUrl().toExternalForm() + '/lightning/r/Task/' + updatedTask.Id + '/view'
                };
    
                String emailTemplateBody = String.isNotBlank(template.HtmlValue) ? template.HtmlValue : template.Body;
                String finalEmailBody = CR_emailSendFromtemplate.generateEmailBody(mergeFields, emailTemplateBody);

                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                email.setToAddresses(new String[]{ caseOwner.Email });
                email.setSubject('Task Update on Case #' + caseRecord.CaseNumber);
                email.setHtmlBody(finalEmailBody);
                emailsToSend.add(email);

                pushMessages.put(caseOwner.Id, 'Task update for Case #' + caseRecord.CaseNumber + '. Click to view.');
            }
        }

        if (!emailsToSend.isEmpty()) {
            Messaging.sendEmail(emailsToSend);
        }
        if (!pushMessages.isEmpty()) {
            CR_Utility.SendNotificationTOSFUsers(recipientIds, 'Task Updated', pushMessages, caseIdsToNotify.iterator().next());
        }
    }

}