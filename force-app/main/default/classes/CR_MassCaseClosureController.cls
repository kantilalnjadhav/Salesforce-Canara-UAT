public class CR_MassCaseClosureController {
    @AuraEnabled
    public static List<case> getSelectedCases(List<string> caseRecordids){
        system.debug('caseRecordids: ' + caseRecordids);
        
        // Optional validation logic
        List<Case> queueCases = [
            SELECT Id, CaseNumber, OwnerId, Owner.Type
            FROM Case
            WHERE Id IN :caseRecordids AND Owner.Type = 'Queue' AND Status != 'Closed'
        ];
        
        if (!queueCases.isEmpty()) {
            // Throw error if any case is owned by a queue
            throw new AuraHandledException('Some selected cases are still owned by a queue. Please accept them before proceeding.');
        }
        
        // If all okay, return valid cases
        return [
            SELECT Id, CaseNumber, CR_Type_of_Callers__c, RecordType.Name, Type, CR_Issue_Type__c, RecordTypeId
            FROM Case
            WHERE Id IN :caseRecordids AND Status != 'Closed'
        ];
    }
    
    @AuraEnabled
    public static void updateCasesWithMap(string inputValues, List<Id> caseIds) {
        if (inputValues == null || inputValues=='' || caseIds == null || caseIds.isEmpty()) {
            system.debug('inputvalues'+inputValues);
            system.debug('caseIds'+caseIds);
            return;
        }
        system.debug('inputvalues2'+inputValues);
        system.debug('caseIds2'+caseIds);
        Map<String, Object> fieldValues = (Map<String, Object>) JSON.deserializeUntyped(inputValues);
        List<Case> casesToUpdate = [SELECT Id,CaseNumber,CR_Type_of_Callers__c,Status,Type,CR_Issue_Type__c ,CR_Error_Type__c,CR_Description__c,CR_Source_of_Complaint__c,CR_SEBI_Categorization__c,ContactId,CR_Folio_Number__c FROM case WHERE Id IN :caseIds AND Status!='Closed'];
        
        for (Case c : casesToUpdate) {
            for (String fieldName : fieldValues.keySet()) {
                c.put(fieldName, fieldValues.get(fieldName));
            }
            c.ContactId=System.Label.Dummy_Contact;
            c.CR_Folio_Number__c=System.Label.Dummy_Folio;
            c.Status='Closed';
            
        }
        if(casesToUpdate.size()>0){
            update casesToUpdate;
        }
    }
    
}