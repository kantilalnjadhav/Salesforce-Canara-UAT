public class CR_CaseEscalationBatch implements Database.Batchable<sObject>, Database.Stateful {

    public String query;
    private List<String> successfulCases = new List<String>();
    private List<String> failedCases = new List<String>();
    private List<String> errorMessages = new List<String>();

    public CR_CaseEscalationBatch() {
        query = 'SELECT Id, CaseNumber, CreatedDate, CR_Issue_Type__c, CR_TAT__c, CR_Description__c, ' +
                'CR_Escalation_Level__c, IsEscalated, OwnerId, CR_Aging_In_Days__c, RecordType.DeveloperName ' +
                'FROM Case ' +
                'WHERE CR_Aging_In_Days__c >= 2 ' +
                'AND Status != \'Closed\' ' +
                'AND RecordType.DeveloperName != \'External_Specialist\' ' +
                'AND RecordType.DeveloperName != \'Prospect\'';
    }

    public Database.QueryLocator start(Database.BatchableContext BC) {
        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext BC, List<Case> scope) {
        Map<Id, User> usersMap = getUsersMap(scope);
        Map<Id, Case> casesToUpdate = new Map<Id, Case>();
        Map<Id, List<Map<String, String>>> userToCaseMessages = new Map<Id, List<Map<String, String>>>();

        for (Case c : scope) {
            try {
                Integer age = c.CR_Aging_In_Days__c == null ? 0 : Integer.valueOf(c.CR_Aging_In_Days__c);
                String message;
                Boolean shouldNotify = false;

                if (age > 2 && age < 5) {
                    c.CR_Escalation_Level__c = 1;
                    c.IsEscalated = true;
                    message = '🟡 Level 2 Escalation\nCase ' + c.CaseNumber + ' is aged more than 2 days.\nIssue Type: ' + c.CR_Issue_Type__c;
                    shouldNotify = true;
                } else if (age >= 5) {
                    c.CR_Escalation_Level__c = 2;
                    c.IsEscalated = true;
                    message = '🔴 Level 3 Escalation\nCase ' + c.CaseNumber + ' is aged more than 5 days.\nIssue Type: ' + c.CR_Issue_Type__c;
                    shouldNotify = true;
                }

                if (shouldNotify) {
                    casesToUpdate.put(c.Id, c);
                    if (!userToCaseMessages.containsKey(c.OwnerId)) {
                        userToCaseMessages.put(c.OwnerId, new List<Map<String, String>>());
                    }
                    userToCaseMessages.get(c.OwnerId).add(new Map<String, String>{
                        'targetId' => c.Id,
                        'message' => message
                    });
                }

                successfulCases.add(c.CaseNumber);

            } catch (Exception e) {
                failedCases.add(c.CaseNumber);
                errorMessages.add('Error processing Case: ' + c.CaseNumber + ' - ' + e.getMessage());
                CR_HandleCustomException.LogException(e, null);
            }
        }

        if (!casesToUpdate.isEmpty()) {
            try {
                update casesToUpdate.values();
            } catch (DmlException e) {
                errorMessages.add('Error updating cases: ' + e.getMessage());
                CR_HandleCustomException.LogException(e, null);
            }
        }

        if (!userToCaseMessages.isEmpty()) {
            for (Id ownerId : userToCaseMessages.keySet()) {
                for (Map<String, String> caseInfo : userToCaseMessages.get(ownerId)) {
                    CR_Utility.SendNotificationTOSFUsers(
                        new Set<String>{String.valueOf(ownerId)},
                        'Case Escalation Notification',
                        new Map<String, String>{String.valueOf(ownerId) => caseInfo.get('message')},
                        caseInfo.get('targetId')
                    );
                }
        	}
        }
    }

    private Map<Id, User> getUsersMap(List<Case> scope) {
        Set<Id> ownerIds = new Set<Id>();
        for (Case c : scope) {
            if (c.OwnerId != null) ownerIds.add(c.OwnerId);
        }

        Map<Id, User> usersMap = new Map<Id, User>();
        for (User u : [SELECT Id, FirstName, Email, CR_Branch__c FROM User WHERE Id IN :ownerIds AND IsActive = true]) {
            usersMap.put(u.Id, u);
        }
        return usersMap;
    }

    private void createLogEntry() {
        CR_Escalation_Batch_Log__c logEntry = new CR_Escalation_Batch_Log__c();
        logEntry.CR_Successful_Cases__c = String.join(successfulCases, ';');
        logEntry.CR_Failed_Cases__c = String.join(failedCases, ';');
        logEntry.CR_Error_Messages__c = errorMessages.toString();
        logEntry.CR_Execution_Date__c = System.now();

        try {
            insert logEntry;
        } catch (DmlException e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }

    public void finish(Database.BatchableContext BC) {
        createLogEntry();
    }
}