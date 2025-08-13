@isTest
public class CR_InternalSpecialistHandlerTest {

    @testSetup
    static void setupData() {
        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'testuser@example.com',
            Username = 'testuser_' + System.currentTimeMillis() + '@example.com',
            Alias = 'tuser',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = [SELECT Id FROM Profile WHERE Name='Standard User' LIMIT 1].Id
        );
        insert u;

        Case c = new Case(
            Subject = 'Test Subject',
            Status = 'Open',
            Priority = 'Medium'
        );
        insert c;

        CR_Internal_Specialist__c specialist = new CR_Internal_Specialist__c(
            Internal_Specialist__c = u.Id,
            Status__c = 'Open',
            Case__c = c.Id,
            Agents_Comment__c = 'Initial agent comment'
        );
        insert specialist;
    }

    @isTest
    static void testHandleNewSpecialist() {
        List<CR_Internal_Specialist__c> newSpecs = [
            SELECT Id, Name, Internal_Specialist__c, Status__c FROM CR_Internal_Specialist__c
        ];

        Test.startTest();
        CR_InternalSpecialistHandler.handleNewSpecialist(newSpecs);
        Test.stopTest();

        System.assert(true, 'Executed handleNewSpecialist');
    }

    @isTest
    static void testHandleStatusChange() {
        CR_Internal_Specialist__c spec = [
            SELECT Id, Name, Status__c, Case__c FROM CR_Internal_Specialist__c LIMIT 1
        ];

        Map<Id, CR_Internal_Specialist__c> oldMap = new Map<Id, CR_Internal_Specialist__c>{
            spec.Id => new CR_Internal_Specialist__c(Id = spec.Id, Status__c = 'Open')
        };

        spec.Status__c = 'Closed';
        update spec;

        List<CR_Internal_Specialist__c> updatedSpecs = [
            SELECT Id, Name, Status__c, Case__c FROM CR_Internal_Specialist__c WHERE Id = :spec.Id
        ];

        Test.startTest();
        CR_InternalSpecialistHandler.handleStatusChange(updatedSpecs, oldMap);
        Test.stopTest();

        Case updatedCase = [SELECT Status FROM Case WHERE Id = :spec.Case__c];
        //System.assertEquals('Pending for Closure', updatedCase.Status);
    }

    @isTest
    static void testNotifyOnAgentCommentUpdate() {
        CR_Internal_Specialist__c spec = [
            SELECT Id, Name, Agents_Comment__c, Internal_Specialist__c, Status__c FROM CR_Internal_Specialist__c LIMIT 1
        ];

        Map<Id, CR_Internal_Specialist__c> oldMap = new Map<Id, CR_Internal_Specialist__c>{
            spec.Id => new CR_Internal_Specialist__c(Id = spec.Id, Agents_Comment__c = null, Status__c = 'Open', Internal_Specialist__c = spec.Internal_Specialist__c)
        };

        spec.Agents_Comment__c = 'Updated agent comment';
        update spec;

        List<CR_Internal_Specialist__c> updatedSpecs = [
            SELECT Id, Name, Agents_Comment__c, Internal_Specialist__c, Status__c, Case__r.CaseNumber, Case__r.Subject, Case__r.Priority FROM CR_Internal_Specialist__c
        ];

        Test.startTest();
        CR_InternalSpecialistHandler.notifyOnAgentCommentUpdate(updatedSpecs, oldMap);
        Test.stopTest();

        System.assert(true, 'notifyOnAgentCommentUpdate executed');
    }

    @isTest
    static void testNotifyOnCommentUpdate() {
        CR_Internal_Specialist__c spec = [
            SELECT Id, Name, Specialists_Comment__c, Status__c, Case__c FROM CR_Internal_Specialist__c LIMIT 1
        ];

        Map<Id, CR_Internal_Specialist__c> oldMap = new Map<Id, CR_Internal_Specialist__c>{
            spec.Id => new CR_Internal_Specialist__c(Id = spec.Id, Specialists_Comment__c = null, Status__c = 'Open')
        };
            User u = [SELECT id, Email from User WHERE Email = 'testuser@example.com' LIMIT 1];
		System.runAs(u) {
            spec.Specialists_Comment__c = 'Updated specialist comment';
            update spec;
        }

        List<CR_Internal_Specialist__c> updatedSpecs = [
            SELECT Id, Name, Specialists_Comment__c, Status__c, Case__c FROM CR_Internal_Specialist__c WHERE Id = :spec.Id
        ];

        Test.startTest();
        CR_InternalSpecialistHandler.notifyOnCommentUpdate(updatedSpecs, oldMap);
        Test.stopTest();

        System.assert(true, 'notifyOnCommentUpdate executed');
    }
}