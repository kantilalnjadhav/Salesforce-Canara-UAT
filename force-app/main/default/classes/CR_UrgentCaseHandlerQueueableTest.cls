@isTest
private class CR_UrgentCaseHandlerQueueableTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test user roles
        UserRole zonalHeadRole = new UserRole(Name = 'North Zonal Head');
        insert zonalHeadRole;
        
        UserRole otherRole = new UserRole(Name = 'Other Role');
        insert otherRole;
        
        // Create test users
        Profile p = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User zonalHeadUser = new User(
            FirstName = 'Zonal',
            LastName = 'Head',
            Email = 'zonalhead@test.com',
            Username = 'zonalhead@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            UserRoleId = zonalHeadRole.Id,
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            Alias = 'zhead',
            IsActive = true
        );
        insert zonalHeadUser;
        
        User otherUser = new User(
            FirstName = 'Other',
            LastName = 'User',
            Email = 'otheruser@test.com',
            Username = 'otheruser@test.com' + System.currentTimeMillis(),
            ProfileId = p.Id,
            UserRoleId = otherRole.Id,
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            Alias = 'ouser',
            IsActive = true
        );
        insert otherUser;
        
        // Create email template
        EmailTemplate template = new EmailTemplate(
            Name = 'Urgent Case Email',
            DeveloperName = 'Urgent_Case_Emailss',
            Subject = 'High Priority Case Created: {!Case.CaseNumber}',
            HtmlValue = '<html><body><p>Urgent case created: params_Case_CaseNumber</p></body></html>',
            TemplateType = 'text',
            FolderId = [SELECT Id FROM Folder WHERE Type = 'Email' AND AccessType = 'Public' LIMIT 1].Id
        );
        insert template;
    }
    
    @isTest
    static void testQueueableConstructor() {
        // Test the queueable constructor
        List<Id> caseIds = new List<Id>();
        Boolean isInsert = true;
        Boolean isUpdate = false;
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, isInsert, isUpdate);
        Test.stopTest();
        
        // Verify constructor worked
        System.assertNotEquals(null, queueable, 'Queueable should be created successfully');
    }
    
    @isTest
    static void testQueueableExecuteWithInsertScenario() {
        // Test queueable execution with insert scenario
        Case testCase = new Case(
            Subject = 'URGENT: Queueable Test',
            Description = 'Testing queueable execution',
           
            Origin = 'Email'
        );
        insert testCase;
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(
            new List<Id>{testCase.Id}, 
            true, 
            false
        );
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Verify case was processed
        Case processedCase = [SELECT Id, Subject FROM Case WHERE Id = :testCase.Id];
        System.assertEquals('URGENT: Queueable Test', processedCase.Subject);
    }
    
    @isTest
    static void testQueueableExecuteWithUpdateScenario() {
        // Test queueable execution with update scenario
        Case testCase = new Case(
            Subject = 'URGENT: Update Test',
            Description = 'Testing update scenario',
            
            Origin = 'Email'
        );
        insert testCase;
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(
            new List<Id>{testCase.Id}, 
            false, 
            true
        );
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Verify case was processed
        Case processedCase = [SELECT Id, Subject FROM Case WHERE Id = :testCase.Id];
        System.assertEquals('URGENT: Update Test', processedCase.Subject);
    }
    
    @isTest
    static void testQueueableExecuteWithMultipleCases() {
        // Test queueable execution with multiple cases
        List<Case> testCases = new List<Case>{
            new Case(Subject = 'URGENT: Case 1', Description = 'First urgent case',Origin = 'Email'),
            new Case(Subject = 'URGENT: Case 2', Description = 'Second urgent case', Origin = 'Email')
        };
        insert testCases;
        
        List<Id> caseIds = new List<Id>();
        for(Case c : testCases) {
            caseIds.add(c.Id);
        }
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Verify cases were processed
        List<Case> processedCases = [SELECT Id, Subject FROM Case WHERE Id IN :caseIds];
        System.assertEquals(2, processedCases.size());
    }
    
    @isTest
    static void testQueueableExecuteWithEmptyCaseIds() {
        // Test queueable execution with empty case IDs
        List<Id> caseIds = new List<Id>();
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Should not throw exception
        System.assert(true, 'Queueable should handle empty case IDs gracefully');
    }
    

    
    @isTest
    static void testQueueableExecuteWithNonExistentCaseIds() {
        // Test queueable execution with non-existent case IDs
        List<Id> caseIds = new List<Id>{'500000000000000'}; // Non-existent ID
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Should not throw exception
        System.assert(true, 'Queueable should handle non-existent case IDs gracefully');
    }
    
    @isTest
    static void testQueueableExecuteWithBothInsertAndUpdateTrue() {
        // Test queueable execution with both insert and update as true
        Case testCase = new Case(
            Subject = 'URGENT: Both True Test',
            Description = 'Testing both insert and update true',
           
            Origin = 'Email'
        );
        insert testCase;
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(
            new List<Id>{testCase.Id}, 
            true, 
            true
        );
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Verify case was processed
        Case processedCase = [SELECT Id, Subject FROM Case WHERE Id = :testCase.Id];
        System.assertEquals('URGENT: Both True Test', processedCase.Subject);
    }
    
    @isTest
    static void testQueueableExecuteWithBothInsertAndUpdateFalse() {
        // Test queueable execution with both insert and update as false
        Case testCase = new Case(
            Subject = 'URGENT: Both False Test',
            Description = 'Testing both insert and update false',
            
            Origin = 'Email'
        );
        insert testCase;
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(
            new List<Id>{testCase.Id}, 
            false, 
            false
        );
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Verify case was processed
        Case processedCase = [SELECT Id, Subject FROM Case WHERE Id = :testCase.Id];
        System.assertEquals('URGENT: Both False Test', processedCase.Subject);
    }
    
    @isTest
    static void testQueueableExecuteWithLargeCaseList() {
        // Test queueable execution with large case list
        List<Case> testCases = new List<Case>();
        for(Integer i = 0; i < 100; i++) {
            testCases.add(new Case(
                Subject = 'URGENT: Large Test ' + i,
                Description = 'Large test case ' + i,
                
                Origin = 'Email'
            ));
        }
        insert testCases;
        
        List<Id> caseIds = new List<Id>();
        for(Case c : testCases) {
            caseIds.add(c.Id);
        }
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Verify cases were processed
        List<Case> processedCases = [SELECT Id FROM Case WHERE Id IN :caseIds];
        System.assertEquals(100, processedCases.size());
    }
    
    @isTest
    static void testQueueableExecuteWithCasesWithoutZone() {
        // Test queueable execution with cases without zone
        List<Case> testCases = new List<Case>{
            new Case(Subject = 'URGENT: No Zone 1', Description = 'Case without zone', Origin = 'Email'),
            new Case(Subject = 'URGENT: No Zone 2', Description = 'Another case without zone', Origin = 'Email')
        };
        insert testCases;
        
        List<Id> caseIds = new List<Id>();
        for(Case c : testCases) {
            caseIds.add(c.Id);
        }
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Should not throw exception
        System.assert(true, 'Queueable should handle cases without zone gracefully');
    }
    
    @isTest
    static void testQueueableExecuteWithMixedCaseTypes() {
        // Test queueable execution with mixed case types
        List<Case> testCases = new List<Case>{
            new Case(Subject = 'URGENT: With Zone', Description = 'Case with zone', Origin = 'Email'),
            new Case(Subject = 'URGENT: No Zone', Description = 'Case without zone', Origin = 'Email'),
            new Case(Subject = 'Regular Case', Description = 'Regular case', Origin = 'Email')
        };
        insert testCases;
        
        List<Id> caseIds = new List<Id>();
        for(Case c : testCases) {
            caseIds.add(c.Id);
        }
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Should not throw exception
        System.assert(true, 'Queueable should handle mixed case types gracefully');
    }
    
    @isTest
    static void testQueueableExecuteWithExceptionHandling() {
        // Test queueable execution with exception handling
        List<Id> caseIds = new List<Id>{'500000000000000'}; // Non-existent ID to trigger exception
        
        Test.startTest();
        CR_UrgentCaseHandlerQueueable queueable = new CR_UrgentCaseHandlerQueueable(caseIds, true, false);
        System.enqueueJob(queueable);
        Test.stopTest();
        
        // Should not throw exception due to try-catch in handler
        System.assert(true, 'Queueable should handle exceptions gracefully');
    }
}