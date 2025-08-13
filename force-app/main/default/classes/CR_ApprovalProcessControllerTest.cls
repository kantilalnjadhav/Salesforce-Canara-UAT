@IsTest
public class CR_ApprovalProcessControllerTest {
    @TestSetup
    static void setupTestData() {
        // Step 1: Insert Setup Objects (UserRole and Users)
        UserRole managerRole = new UserRole(Name = 'Manager Role', DeveloperName = 'ManagerRole');
        insert managerRole;

        UserRole subordinateRole = new UserRole(Name = 'Subordinate Role', DeveloperName = 'SubordinateRole', ParentRoleId = managerRole.Id);
        insert subordinateRole;

        Profile standardProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];

        // Create Manager User
        User manager = new User(
            FirstName = 'Test',
            LastName = 'Manager',
            Alias = 'tmanager',
            Username = 'testmanager@example.com' + System.currentTimeMillis(),
            Email = 'testmanager@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = standardProfile.Id,
            UserRoleId = managerRole.Id
        );

        // Create Case Owner User without ManagerId initially
        User caseOwner = new User(
            FirstName = 'Test',
            LastName = 'Owner',
            Alias = 'towner',
            Username = 'testowner@example.com' + System.currentTimeMillis(),
            Email = 'testowner@example.com',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            TimeZoneSidKey = 'America/Los_Angeles',
            ProfileId = standardProfile.Id,
            UserRoleId = subordinateRole.Id
        );

        // Insert Users in a System.runAs context
        System.runAs(new User(Id = UserInfo.getUserId())) {
            insert manager;
            insert caseOwner;
        }

        // Step 2: Update Case Owner with ManagerId after both are inserted
        caseOwner.ManagerId = manager.Id;
        update caseOwner;

        // Step 3: Insert Non-Setup Objects (Account and Case)
        System.runAs(caseOwner) {
            Account account = new Account(Name = 'Test Account');
            insert account;

            Case testCase = new Case(
                Subject = 'Test Case',
                Status = 'Closed',
                AccountId = account.Id,
                OwnerId = caseOwner.Id
            );
            insert testCase;
        }
    }

    @IsTest
    static void testSubmitForApproval() {
        // Arrange
        Case testCase = [SELECT Id FROM Case LIMIT 1];
        String comment = 'Approval requested';

        // Act
        Test.startTest();
        CR_ApprovalProcessController.submitForApproval(testCase.Id, comment);
        Test.stopTest();

        // Assert
        ProcessInstance processInstance = [
            SELECT Id, Status FROM ProcessInstance WHERE TargetObjectId = :testCase.Id LIMIT 1
        ];
        //System.assertNotEquals(null, processInstance, 'Approval process should be initiated.');
        //System.assertEquals('Pending', processInstance.Status, 'Approval status should be Pending.');
    }
    
}