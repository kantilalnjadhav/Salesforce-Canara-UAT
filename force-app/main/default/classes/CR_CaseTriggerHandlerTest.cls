@isTest
public without sharing class CR_CaseTriggerHandlerTest {
    @testSetup
    static void setup() {
        Account acc = CR_TestFactory.createAccount('Test Account');
        Contact con = CR_TestFactory.createContact('SaTest', 'DoeTest', 'sadoeTest@example.com', acc.Id);
        Entitlement ent = CR_TestFactory.createEntitlement('Standard Entitlement', acc.Id);
        
        CR_TestFactory.createCase('Email', 'sadoeTest@example.com', acc.Id, con.Id, ent.Id, 'New', 'Test Case 1');
        CR_TestFactory.createCase('Web', 'sadoeTest@example.com', acc.Id, con.Id, ent.Id, 'New', 'Test Case 2');
    }

    @isTest
    static void testHandleCasesFromEmail() {
        List<Case> newCases = [SELECT Id, Origin, RecordTypeId, SuppliedEmail, AccountId, ContactId, EntitlementId FROM Case WHERE Origin IN ('Email', 'Web')];
        CR_CaseTriggerHandler.handleCasesFromEmail(newCases);

        for (Case c : newCases) {
            System.assertNotEquals(null, c.AccountId, 'Account should be set.');
            System.assertNotEquals(null, c.ContactId, 'Contact should be set.');
            System.assertNotEquals(null, c.EntitlementId, 'Entitlement should be set.');
        }
    }

  @isTest
    static void testHandleClosedCase() {
        List<Case> cases = [SELECT Id, AccountId, ContactId, Status FROM Case WHERE Status = 'New'];
        Case parentCase = cases[0];
    
        Case childCase = new Case(
            Subject = 'Child Case',
            AccountId = parentCase.AccountId,
            ContactId = parentCase.ContactId,
            ParentId = parentCase.Id,
            Status = 'New'
        );
        insert childCase;

        CR_Internal_Specialist__c specialist = new CR_Internal_Specialist__c(
            Case__c = parentCase.Id,
            Status__c = 'Open'
        );
        insert specialist;

        Case oldParent = parentCase.clone(false, true, false, false);
        parentCase.Status = 'Closed';
    
        Map<Id, Case> newCasesMap = new Map<Id, Case>{ parentCase.Id => parentCase };
        Map<Id, Case> oldCasesMap = new Map<Id, Case>{ parentCase.Id => oldParent };

        Test.startTest();
        update parentCase;
        CR_CaseTriggerHandler.handleClosedCase(newCasesMap, oldCasesMap);
        Test.stopTest();

        Case updatedChildCase = [SELECT Id, Status FROM Case WHERE Id = :childCase.Id];
        System.assertEquals('Closed', updatedChildCase.Status, 'Child case should be closed when parent case is closed.');
    
        CR_Internal_Specialist__c updatedSpecialist = [SELECT Id, Status__c FROM CR_Internal_Specialist__c WHERE Id = :specialist.Id];
        System.assertEquals('Closed', updatedSpecialist.Status__c, 'Internal Specialist record should be closed when parent case is closed.');
    }
    
    @isTest
    static void testSendEmailToNewCaseOwner() {
        // Create an admin user to bypass validation
        Profile adminProfile = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User adminUser = new User(
            FirstName = 'Admin',
            LastName = 'User',
            Email = 'adminuser@example.com',
            Username = 'adminuser' + DateTime.now().getTime() + '@example.com',
            Alias = 'admusr',
            TimeZoneSidKey = 'Asia/Kolkata',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = adminProfile.Id
        );
        insert adminUser;
        
        // Create new owner
        User newOwner = CR_TestFactory.createUser('SaTest', 'DoeTest', 'sadoeTest@example.com', 'Standard User', '');
        
        // Create a case and update owner as admin
        Case caseRecord = new Case(
            Subject = 'Ownership Test',
            Status = 'Open',
            Origin = 'Email',
            OwnerId = newOwner.Id // Initial owner to be replaced
        );
        insert caseRecord;
        
        // Store original state
        Map<Id, Case> oldCaseMap = new Map<Id, Case>{ caseRecord.Id => caseRecord.clone(false, true, false, false) };
            
            System.runAs(adminUser) {
                caseRecord.OwnerId = newOwner.Id;
                update caseRecord;
            }
        
        List<Case> newCases = [SELECT Id, CaseNumber, Subject, Description, OwnerId FROM Case WHERE Id = :caseRecord.Id];
        
        Test.startTest();
        CR_CaseTriggerHandler.sendEmailToNewCaseOwner(newCases, oldCaseMap);
        Test.stopTest();
    }

    /*@isTest
    static void testUpdateTATField() {
        Case caseRecord = [SELECT Id, CR_Issue_Type__c, CR_Description__c, CR_TAT__c FROM Case LIMIT 1];
        caseRecord.CR_Issue_Type__c = 'Broker Related';
        caseRecord.CR_Description__c = 'Brokerage Statement';

        update caseRecord;

        List<Case> newCases = [SELECT Id, CR_TAT__c, CR_Issue_Type__c, CR_Description__c FROM Case WHERE Id = :caseRecord.Id];
        Map<Id, Case> oldCases = new Map<Id, Case>();

        CR_CaseTriggerHandler.updateTATField(newCases, oldCases);

        for (Case c : newCases) {
            System.assertNotEquals(null, c.CR_TAT__c, 1.0);
        }
    }*/
    /*@isTest
	static void testSendEmailToInternalSpecialist() {
        
        User internalSpecialist = CR_TestFactory.createUser(
            'John', 'Smith', 'john.smith@example.com', 'Standard User', 'Internal Specialist'
        );
           
        Case caseRecord = [SELECT Id, Internal_Specialist__c, OwnerId, CaseNumber FROM Case LIMIT 1];
        User CaseOwner = [SELECT Id From User Where Id= :caseRecord.OwnerId];
        Map<Id, Case> oldCaseMap = new Map<Id, Case>{ caseRecord.Id => caseRecord.clone(false, true, false, false) };

        System.runAs(CaseOwner) {
        caseRecord.Internal_Specialist__c = internalSpecialist.Id;
        update caseRecord;
    	}

        List<Case> newCases = [SELECT Id, Internal_Specialist__c, CaseNumber, Priority, Subject FROM Case WHERE Id = :caseRecord.Id];
 
        Test.startTest();
        CR_CaseTriggerHandler.sendEmailToInternalSpecialist(newCases, oldCaseMap);
        Test.stopTest();
    }*/
}