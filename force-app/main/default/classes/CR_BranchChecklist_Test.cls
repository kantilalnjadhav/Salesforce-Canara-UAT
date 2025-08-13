@isTest
public class CR_BranchChecklist_Test {

    // Test setup method to create reusable test data
    @TestSetup
    static void setupTestData() {
        // Create a Profile for the users
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
          UserRole zonalHeadRole = new UserRole(
            Name = 'South Zonal Head',
            DeveloperName = 'South_Zonal_Head_Test'
        );
         UserRole Agent = new UserRole(
            Name = 'Agent',
            DeveloperName = 'Agent_Test'
        );
        //Insert Agent;
         UserRole NationalHeadRole = new UserRole(
            Name = 'National Head',
            DeveloperName = 'National_Head_Test1'
        );
       // insert NationalHeadRole;
       insert new List<UserRole>{zonalHeadRole, Agent,  NationalHeadRole};
        // Create first user
        User testUser = new User(
            Alias = 'test',
            Email = 'virat.ahi13@centelon.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            FirstName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            UserRoleId = zonalHeadRole.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'systemadminuser1@testorg.com',
            CR_Branch__c = 'Kochi'
        );
        

        // Create second user
        User testUser2= new User(
            Alias = 'test',
            Email = 'vi.ahi@centelon.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'Testing',
            FirstName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            UserName = 'systemadminuser2@testorg.com',
            UserRoleId = Agent .Id,
            CR_Branch__c = 'Kochi'
        );
        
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
       insert new List<User>{testUser, testUser2, nationalHeadUser};
           
      
       
    }
    
  
    @isTest
    static void testGenerateCheckList() {
        
        CR_Branch_Master__c testBranch = new CR_Branch_Master__c(
        Name = 'Kochi');
        insert testBranch;
        
        
         CR_Branch_Report_Master__c testReport = new CR_Branch_Report_Master__c(
            Name = 'Test',
            CR_Branch_Master__c = testBranch.Id,
            CR_Month__c = 'January',
            CR_Year__c = '2025',
            CR_Stage__c = 'Agent',
            CR_Status__c = 'Pending'
          
        );
        insert testReport;
        
         CR_Branch_Checklist__c checklist = new CR_Branch_Checklist__c(
            CR_Answer__c = 'Option1',
            CR_Metadata_Serial_Number__c = 'Q1',
            CR_Question__c = 'Test Question',
            CR_Branch_Report_Master__c = testReport.Id,
            CR_Remarks__c = 'Test Remark'
        );
        insert checklist;
        // Retrieve the test data
        //CR_Branch_Report_Master__c testReport = [SELECT Id FROM CR_Branch_Report_Master__c LIMIT 1];
        Test.startTest();
        // Call methods to test functionality
        List<CR_BranchChecklist.QuestionWrapper> questionWrappers = CR_BranchChecklist.generateCheckList(testReport.Id);
        String responseJson = JSON.serialize(questionWrappers);
        List<String> recId = new List<String>();
        recId.add(testReport.Id);

        // Test various functionalities
        string stringIdVal = testReport.Id; 
        CR_BranchChecklist.saveResponse(responseJson, testReport.Id);
        CR_BranchChecklist.getStage(testReport.Id);
        CR_BranchChecklist.unblockRecord(testReport.Id);
        CR_BranchChecklistReport.getReport('2025', 'January', 'Agent','All Branches');
        CR_RoleBasedSharing.checkUserRole(testReport.Id);
        CR_RoleBasedSharing.handleNextRole('test', recId, 'Approved', 'Agent');
        CR_RoleBasedSharing.handleNextRole('test', recId, 'Approved', 'Zonal Head');
        CR_RoleBasedSharing.handleNextRole('test', recId, 'Rejected', 'Zonal Head');
        CR_RoleBasedSharing.checklistReportVisibility(recId);
        CR_RoleBasedSharing.sendBackToBranchMethod(stringIdVal);
        Test.stopTest();
    }

    // Test method for utility methods
    @isTest
    static void testUtility() {
        CR_Branch_Master__c testBranch2 = new CR_Branch_Master__c(
        Name = 'Kochi');
        insert testBranch2;
         CR_Branch_Report_Master__c testReport2 = new CR_Branch_Report_Master__c(
            Name = 'Test',
            CR_Branch_Master__c = testBranch2.Id,
            CR_Month__c = 'January',
            CR_Year__c = '2025',
            CR_Stage__c = 'Agent',
            CR_Status__c = 'Pending'
          
        );
        insert testReport2;
       
         Id IdVaal = testReport2.Id;
        date todayVal = system.today();
        Test.startTest();
        // Call utility methods
        String encoded = CR_Utility.EncodingUtility('test Data');
        CR_Utility.DecodingUtility(encoded);
       // CR_Utility.InsertSystemLog(IdVaal, 'TEST Data', 'Test Data');
        CR_Utility.getBlockDate();
         CR_Utility.isWeekend(todayVal);
        Test.stopTest();
    }
    @istest
    static void testfileupload(){
         CR_System_Log__c testLog = new CR_System_Log__c();
        testLog.Object_Name__c =  'Branch Checklist Report';
        insert testLog;
      // CR_System_Log__c testLog = [SELECT Id FROM CR_System_Log__c WHERE Object_Name__c = 'Branch Checklist Report' LIMIT 1];

        String fileName = 'TestFile.xlsx';
        String base64Data = EncodingUtil.base64Encode(Blob.valueOf('Dummy file content'));

        Test.startTest();
        CR_BranchChecklistReport.sendEmailToComplaintsTeam(fileName, base64Data);
        FileUploadController.uploadFile(fileName, base64Data);
        CR_BranchChecklistReport.getBranchesOfUser('National Head');
        Test.stopTest();   
    }
}