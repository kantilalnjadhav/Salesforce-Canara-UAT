@isTest
public class CR_Branch_Report_MasterHandlerTest {
   
    // Use @testSetup to create test data
    @testSetup
    static void setupTestData() {
        // Create a User Role
       // String uniqueSuffix = String.valueOf(System.currentTimeMillis());  // Ensures uniqueness
        UserRole zonalHeadRole = new UserRole(
            Name = 'South Zonal Head',
            DeveloperName = 'South_Zonal_Head_Test1'
        );
        Insert zonalHeadRole;
        UserRole AgentRole = new UserRole(
            Name = 'Agent',
            DeveloperName = 'Agent_Test1'
        );
        Insert AgentRole;
        UserRole NationalHeadRole = new UserRole(
            Name = 'National Head',
            DeveloperName = 'National_Head_Test1'
        );
        insert NationalHeadRole;
         User Agent = new User(
            Username = 'testuserAgent@cramc.com',
            Alias = 'tuser1',
            Email = 'testuser1@cramc.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            FirstName = 'abc',
            LastName = 'xyz',
            UserRoleId = AgentRole.Id,
            CR_Branch__c = 'Kochi'
            
        );
        insert Agent;

        // Create User with the role
        User zonalHead = new User(
            Username = 'testuser1@cramc.com',
            Alias = 'tuser1',
            Email = 'testuser1@cramc.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            FirstName = 'abc',
            LastName = 'xyz',
            UserRoleId = zonalHeadRole.Id,
            CR_Branch__c = 'Kochi'
           
        );
        insert zonalHead;

        // Create another User for the National Head
        User nationalHeadUser = new User(
            Username = 'testuser2@cramc.com',
            Alias = 'tuser2',
            Email = 'testuser2@cramc.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            FirstName = 'def',
            LastName = 'ghi',
            UserRoleId = NationalHeadRole.Id,
            CR_Branch__c = 'Kochi'
            
        );
        insert nationalHeadUser;
    }

    // Test method
    @isTest
    static void testCreateBranchReportMaster() {
        Test.startTest();

        // Retrieve the users created in setup
        User zonalHead = [SELECT Id FROM User WHERE Username = 'testuser1@cramc.com' LIMIT 1];
        User nationalHeadUser = [SELECT Id FROM User WHERE Username = 'testuser2@cramc.com' LIMIT 1];
        user Agent = [SELECT Id FROM User Where  Username = 'testuserAgent@cramc.com' LIMIT 1];
        // Create a CR_Branch_Report_Master__c record for testing
        CR_Branch_Master__c branchMaster = new CR_Branch_Master__c(
            Name = 'Kochi'
        );
        Insert branchMaster;
        CR_Branch_Report_Master__c report = new CR_Branch_Report_Master__c(
            Name = 'Test Report',
            CR_Status__c = 'Pending',
            CR_Stage__c = 'Agent',
            CR_Zonal_Head_Id__c = zonalHead.Id,
            CR_National_Head_Id__c = nationalHeadUser.Id,
            CR_Agent_Id__c = Agent.Id,
            CR_Branch_Master__c = branchMaster.Id,
            CR_Zonal_Head_Remarks__c = 'Test',
            CR_National_Head_Remarks__c = 'Test',
            CR_Approved_Date__c = system.today()
            
        );
        insert report;
      report.CR_Status__c = 'Zonal Head Review';
        upsert report;
       report.CR_Status__c = 'Zonal Head Rejected';
        upsert report;
        
        report.CR_Status__c = 'National Head Rejected';
        upsert report;
      
        report.CR_Status__c = 'Approved';
        upsert report;
       
        
        report.CR_Stage__c = 'Blocked';
        
        upsert report;
        report.CR_Stage__c = 'Agent';
         upsert report;
        
        Test.stopTest();
    }

}