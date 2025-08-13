@isTest
public class CR_Case_History_ControllerTest {
    @testSetup
    static void setupTestData() {
        Account acc = CR_TestFactory.createAccount('Test Account');
        Contact con = CR_TestFactory.createContact('John', 'Doe', 'johndoe@test.com', acc.Id);
        Entitlement ent = CR_TestFactory.createEntitlement('Test Entitlement', acc.Id);

        Case case1 = CR_TestFactory.createCase('Email', 'johndoe@test.com', acc.Id, con.Id, ent.Id, 'Open', 'Case 1');
        case1.CR_Folio_Number__c = 'Folio123';
        update case1;

        Case case2 = CR_TestFactory.createCase('Phone', 'johndoe@test.com', acc.Id, con.Id, ent.Id, 'Open', 'Case 2');
        case2.CR_Folio_Number__c = 'Folio123';
        update case2;

        CR_TestFactory.createCase('Web', 'johndoe@test.com', acc.Id, con.Id, ent.Id, 'Open', 'Case 3');
    }

    @isTest
    static void testGetCasesByFolioNumber() {
        Case testCase = [SELECT Id FROM Case WHERE CR_Folio_Number__c = 'Folio123' LIMIT 1];
        Test.startTest();
        List<Case> cases = CR_Case_History_Controller.getCasesByFolioNumber(testCase.Id);
        Test.stopTest();
        System.assertEquals(1, cases.size());
    }

    @isTest
    static void testSearchCasesByFolio() {
        Test.startTest();
        List<Case> cases = CR_Case_History_Controller.searchCasesByFolio('Folio');
        Test.stopTest();
        System.assert(cases.size() > 0);
    }
}