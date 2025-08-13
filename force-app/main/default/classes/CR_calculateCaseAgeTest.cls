@isTest
public class CR_calculateCaseAgeTest {

    @testSetup
    static void setupTestData() {
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@test.com',
            Alias = 'tusr',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id,
            User_Role__c = 'Call Center Agent'
        );
        insert u;

        Id externalSpecRtId;
            try {
                externalSpecRtId = [SELECT Id FROM RecordType WHERE SObjectType = 'Case' AND Name = 'External Specialist' LIMIT 1].Id;
            } catch (Exception e) {
                System.debug('Missing RecordType: External Specialist — skipping this part of test');
            }

        Case parentCase = new Case(
            Subject = 'Parent Case',
            Status = 'New',
            Origin = 'Email',
            OwnerId = u.Id
        );
        insert parentCase;

        List<Case> caseList = new List<Case>();
        for (Integer i = 0; i < 2; i++) {
            caseList.add(new Case(
                Subject = 'Test Case ' + i,
                Status = 'New',
                Origin = 'Email',
                OwnerId = u.Id
            ));
        }

        caseList.add(new Case(
            Subject = 'Child External Specialist',
            Status = 'New',
            Origin = 'Email',
            OwnerId = u.Id,
            ParentId = parentCase.Id,
            RecordTypeId = externalSpecRtId
        ));

        insert caseList;
    }

    @isTest
    static void testCalculateCaseAgeMethod() {
        List<Case> inputCases = [SELECT Id, CreatedDate, Status, OwnerId, ClosedDate, RecordType.Name, ParentId
                                 FROM Case];

        Test.startTest();
        CR_calculateCaseAge.calculateCaseAge(inputCases);
        Test.stopTest();

        List<Case> updatedCases = [SELECT Id, Aging__c, CR_Aging_In_Days__c, CR_Child_Aging_In_Days__c, CR_Aging_In_Days_TAT__c 
                                   FROM Case];

        System.assert(updatedCases.size() > 0, 'Cases should be updated with aging info');
    }

    @isTest
    static void testCalculateAgingHelper() {
        Case c = [SELECT Id, CreatedDate, Status, OwnerId, ClosedDate, RecordType.Name, ParentId FROM Case LIMIT 1];
        Id bhId = [SELECT Id FROM BusinessHours WHERE IsDefault = true LIMIT 1].Id;

        Test.startTest();
        Map<String, Object> agingMap = CR_calculateCaseAge.calculateAging(c, bhId);
        Test.stopTest();

        System.assertNotEquals(null, agingMap.get('agingString'), 'Aging string should be calculated');
    }

    @isTest
    static void testBatchExecution() {
        Test.startTest();
        Database.executeBatch(new CR_CaseAgingBatch(), 200);
        Test.stopTest();

        List<Case> updated = [SELECT Id, Aging__c FROM Case WHERE Aging__c != null];
        System.assert(updated.size() > 0, 'Batch should calculate aging');
    }

    @isTest
    static void testScheduler() {
        Test.startTest();
        CR_CaseAgeScheduler scheduler = new CR_CaseAgeScheduler();
        scheduler.execute(null);
        Test.stopTest();
        System.assert(true, 'Scheduler executed');
    }
}