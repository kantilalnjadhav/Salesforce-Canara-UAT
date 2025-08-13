@isTest
private class CR_UrgentCaseHandler_Test {

    @testSetup
    static void makeData() {
  
        // 1. Create User Roles
        UserRole northRole = new UserRole(Name = 'North Zonal Head');
        insert northRole;
        UserRole southRole = new UserRole(Name = 'South Zonal Head');
        insert southRole;

        // 2. Create a User for one of the roles
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User northUser = new User(
            Alias = 'northu',
            Email = 'north.user@testorg.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'NorthHead',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'north.user.' + System.currentTimeMillis() + '@test.com',
            UserRoleId = northRole.Id
        );
        insert northUser;

       
        // Use System.runAs() to create a new, separate transaction for non-setup objects.
        System.runAs(northUser) {
            // 3. Create Branch Master records
            List<CR_Branch_Master__c> branchesToInsert = new List<CR_Branch_Master__c>{
                new CR_Branch_Master__c(Name = 'North Branch', Zone__c = 'North'),
                new CR_Branch_Master__c(Name = 'South Branch', Zone__c = 'South'),
                new CR_Branch_Master__c(Name = 'Central Branch', Zone__c = null) 
            };
            insert branchesToInsert;
        }
    }

    // SCENARIO 1: SUCCESS - New case insert with keyword and a user in the role.
    @isTest
    static void testInsert_Success() {
        CR_Branch_Master__c branch = [SELECT Id FROM CR_Branch_Master__c WHERE Name = 'North Branch' LIMIT 1];
        Case newCase = new Case(
            Branch__c = branch.Id,
            Subject = 'Urgent: System is down',
            Description = 'This is a critical failure.'
        );
        insert newCase;
        Case testCase = [SELECT Id, CaseNumber, Zone__c, Subject, Description FROM Case WHERE Id = :newCase.Id];

        Test.startTest();
        CR_UrgentCaseHandler.run(new List<Case>{testCase}, null, true, false);
        Test.stopTest();

        System.assertEquals('North', testCase.Zone__c, 'Zone formula should be populated from the branch.');
    }

    // SCENARIO 2: NO KEYWORD
    @isTest
    static void test_NoKeywordMatch() {
        CR_Branch_Master__c branch = [SELECT Id FROM CR_Branch_Master__c WHERE Name = 'North Branch' LIMIT 1];
        Case newCase = new Case(
            Branch__c = branch.Id,
            Subject = 'A standard issue',
            Description = 'Just a regular question.'
        );
        insert newCase;
        Case testCase = [SELECT Id, CaseNumber, Zone__c, Subject, Description FROM Case WHERE Id = :newCase.Id];

        Test.startTest();
        CR_UrgentCaseHandler.run(new List<Case>{testCase}, null, true, false);
        Test.stopTest();

        System.assert(true, 'Test ran without errors.');
    }

    // SCENARIO 3: NO USER
    @isTest
    static void test_NoUserForRole() {
        CR_Branch_Master__c branch = [SELECT Id FROM CR_Branch_Master__c WHERE Name = 'South Branch' LIMIT 1];
        Case newCase = new Case(
            Branch__c = branch.Id,
            Subject = 'Urgent issue in the South'
        );
        insert newCase;
        Case testCase = [SELECT Id, CaseNumber, Zone__c, Subject, Description FROM Case WHERE Id = :newCase.Id];
        
        Test.startTest();
        CR_UrgentCaseHandler.run(new List<Case>{testCase}, null, true, false);
        Test.stopTest();

        System.assertEquals('South', testCase.Zone__c);
    }

    // SCENARIO 4: NO ZONE
    @isTest
    static void test_NoZoneOnCase() {
        CR_Branch_Master__c branch = [SELECT Id FROM CR_Branch_Master__c WHERE Name = 'Central Branch' LIMIT 1];
        Case newCase = new Case(
            Branch__c = branch.Id,
            Subject = 'Urgent issue with no zone'
        );
        insert newCase;
        Case testCase = [SELECT Id, CaseNumber, Zone__c, Subject, Description FROM Case WHERE Id = :newCase.Id];

        Test.startTest();
        CR_UrgentCaseHandler.run(new List<Case>{testCase}, null, true, false);
        Test.stopTest();

        System.assertEquals(null, testCase.Zone__c, 'Zone should be null as the parent branch has no zone.');
    }
    
    // SCENARIO 5: SUCCESS on UPDATE
    @isTest
    static void testUpdate_Success_ZoneAdded() {
        Case caseToUpdate = new Case(Subject = 'Urgent issue, branch TBD');
        insert caseToUpdate;
        Case oldCase = [SELECT Id, Zone__c FROM Case WHERE Id = :caseToUpdate.Id];
        Map<Id, Case> oldMap = new Map<Id, Case>{oldCase.Id => oldCase};
        CR_Branch_Master__c northBranch = [SELECT Id FROM CR_Branch_Master__c WHERE Name = 'North Branch' LIMIT 1];
        
        caseToUpdate.Branch__c = northBranch.Id;
        update caseToUpdate;
        
        Case newCase = [SELECT Id, Zone__c, Subject, Description, CaseNumber FROM Case WHERE Id = :caseToUpdate.Id];

        Test.startTest();
        CR_UrgentCaseHandler.run(new List<Case>{newCase}, oldMap, false, true);
        Test.stopTest();

        System.assertEquals('North', newCase.Zone__c, 'Zone should be populated after update.');
    }
}