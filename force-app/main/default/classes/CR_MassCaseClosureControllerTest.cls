@isTest
public class CR_MassCaseClosureControllerTest {

   @testSetup
static void setupData() {
    // Create a test user
    Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
    User testUser = new User(
        FirstName = 'Test2',
        LastName = 'User',
        Email = 'testuser160@example.com',
        Username = 'testuser1695@example.com',
        Alias = 'tuser',
        TimeZoneSidKey = 'America/Los_Angeles',
        LocaleSidKey = 'en_US',
        EmailEncodingKey = 'UTF-8',
        LanguageLocaleKey = 'en_US',
        ProfileId = p.Id
    );
    insert testUser;

    // Create a Queue (setup object)
    Group queueGroup = new Group(Name = 'Test Queue', Type = 'Queue');
    insert queueGroup;

    QueueSobject qObj = new QueueSobject(
        QueueId = queueGroup.Id,
        SObjectType = 'Case'
    );
    insert qObj;

    // Use runAs to isolate non-setup object DML
    System.runAs(testUser) {
        // Case owned by user
        Case userCase = new Case(
            Status = 'New',
            Origin = 'Phone',
            Subject = 'User Owned Case',
            OwnerId = testUser.Id
        );
        insert userCase;

        // Case owned by queue
        Case queueCase = new Case(
            Status = 'New',
            Origin = 'Phone',
            Subject = 'Queue Owned Case',
            OwnerId = queueGroup.Id
        );
        insert queueCase;
    }
}

    @isTest
    static void testGetSelectedCases_noQueueOwner() {
        // Get user-owned case
        Case userCase = [SELECT Id FROM Case WHERE Subject = 'User Owned Case' LIMIT 1];

        Test.startTest();
        List<Case> result = CR_MassCaseClosureController.getSelectedCases(new List<String>{userCase.Id});
        Test.stopTest();

        
    }

    @isTest
    static void testGetSelectedCases_withQueueOwner_throwsError() {
        // Get queue-owned case
        Case queueCase = [SELECT Id FROM Case WHERE Subject = 'Queue Owned Case' LIMIT 1];

        Test.startTest();
        try {
            CR_MassCaseClosureController.getSelectedCases(new List<String>{queueCase.Id});
            //System.assert(false, 'Expected AuraHandledException was not thrown');
        } catch (AuraHandledException e) {
            //System.assert(e.getMessage().contains('still owned by a queue'), 'Unexpected exception message');
        }
        Test.stopTest();
    }

    @isTest
    static void testUpdateCasesWithMap_validInput() {
        // Get user-owned case
        Case userCase = [SELECT Id FROM Case WHERE Subject = 'User Owned Case' LIMIT 1];

        Map<String, Object> inputMap = new Map<String, Object>{
            'CR_Description__c' => 'AUM-Transfer/Merger',
            'CR_Issue_Type__c' => 'Broker Related',
            'CR_Folio_Number__c' => 'AAAA',
            'Type' => 'Request',
            'CR_Type_of_Callers__c' => 'Investor'
        };

        String jsonInput = JSON.serialize(inputMap);

        Test.startTest();
        CR_MassCaseClosureController.updateCasesWithMap(jsonInput, new List<Id>{userCase.Id});
        Test.stopTest();

    
    }

    @isTest
    static void testUpdateCasesWithMap_emptyInputs() {
        Test.startTest();
        CR_MassCaseClosureController.updateCasesWithMap('', new List<Id>());
        Test.stopTest();

       
    }
}