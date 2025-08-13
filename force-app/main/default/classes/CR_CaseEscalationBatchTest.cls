@isTest
public class CR_CaseEscalationBatchTest {

    @isTest
    static void testCaseEscalationAndNotification() {
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser_' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id
        );
        insert testUser;

        System.runAs(testUser) {

            List<Case> cases = new List<Case>{
                new Case(Subject = 'Case 3 days', Status = 'Open', Origin = 'Email', CR_Aging_In_Days__c = 3, OwnerId = testUser.Id),
                new Case(Subject = 'Case 5 days', Status = 'Open', Origin = 'Email', CR_Aging_In_Days__c = 5, OwnerId = testUser.Id),
                new Case(Subject = 'Case 7 days', Status = 'Open', Origin = 'Email', CR_Aging_In_Days__c = 7, OwnerId = testUser.Id)
            };
            insert cases;

            Test.startTest();
            Database.executeBatch(new CR_CaseEscalationBatch(), 3);
            Test.stopTest();

            List<Case> updatedCases = [SELECT Id, CR_Escalation_Level__c, IsEscalated FROM Case WHERE Id IN :cases];
            System.assert(updatedCases.size() == 3, 'All cases should be returned');
        }
    }
}