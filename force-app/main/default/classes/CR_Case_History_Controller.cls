public class CR_Case_History_Controller {
    @AuraEnabled
    public static List<Case> getCasesByFolioNumber(String currentCaseId) {
        
        Case currentCase = [SELECT Id, CR_Folio_Number__c FROM Case WHERE Id = :currentCaseId LIMIT 1];
        if (currentCase.CR_Folio_Number__c == null) {
            return new List<Case>(); 
        }
        return [
            SELECT Id, CaseNumber, Status, CreatedDate, Origin, Subject, CR_Folio_Number__c, Owner.Name
            FROM Case
            WHERE CR_Folio_Number__c = :currentCase.CR_Folio_Number__c AND Id != :currentCaseId
             ORDER BY CaseNumber DESC
        ];
    }
    @AuraEnabled
    public static List<Case> searchCasesByFolio(String searchKeyword) {
        if (searchKeyword == null || searchKeyword.trim().length() < 3) {
            return new List<Case>();
        }

        String keywordPattern = '%' + searchKeyword.trim() + '%';

        return [
            SELECT Id, CaseNumber, Status, CreatedDate, Origin, Subject, Owner.Name, CR_Folio_Number__c
            FROM Case
            WHERE CR_Folio_Number__c LIKE :keywordPattern
            ORDER BY CaseNumber DESC
            LIMIT 50
        ];
    }
}