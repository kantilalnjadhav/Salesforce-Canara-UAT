@isTest
private class CR_BSPReportPDFControllerTest {
    
    @testSetup
    static void setupTestData() {
        // Create a Branch Master record
        CR_Branch_Master__c branchMaster = new CR_Branch_Master__c(
            Name = 'Test Branch'
        );
        insert branchMaster;

        // Create a Branch Report Master record and link it to Branch Master
        CR_Branch_Report_Master__c branchReport = new CR_Branch_Report_Master__c(
            Name = 'Test Branch Report',
            CR_Branch_Master__c = branchMaster.Id, // Linking to Branch Master
            CR_Month__c = 'February',
            CR_Year__c = '2025'
        );
        insert branchReport;

        // Create related Checklist records
        List<CR_Branch_Checklist__c> checklistItems = new List<CR_Branch_Checklist__c>{
            new CR_Branch_Checklist__c(
                
                CR_Branch_Report_Master__c = branchReport.Id,
                CR_Question__c = 'Is the branch compliant?',
                CR_Answer__c = 'Yes'
            ),
            new CR_Branch_Checklist__c(
              
                CR_Branch_Report_Master__c = branchReport.Id,
                CR_Question__c = 'Does the branch have all safety measures in place?',
                CR_Answer__c = 'No'
            )
        };
        insert checklistItems;
    }

    @isTest
    static void testControllerInitialization() {
        // Fetch the test Branch Report Master record
        CR_Branch_Report_Master__c branchReport = [SELECT Id FROM CR_Branch_Report_Master__c LIMIT 1];

        // Simulate page parameter
        Test.startTest();
        ApexPages.currentPage().getParameters().put('Id', branchReport.Id);
        
        // Instantiate the Controller
        CR_BSPReportPDFController controller = new CR_BSPReportPDFController();
        Test.stopTest();

        // Assertions
        System.assertNotEquals(controller.branchReportRecord, null, 'Branch Report Record should not be null');
        System.assertEquals(controller.branchReportRecord.Id, branchReport.Id, 'Branch Report ID should match');
        
        System.assertNotEquals(controller.branchName, null, 'Branch name should be assigned');
        System.assertEquals(controller.branchName, 'Test Branch', 'Branch name should match the expected test branch name');

        System.assertNotEquals(controller.checklistData, null, 'Checklist data should be initialized');
        System.assertEquals(controller.checklistData.size(), 2, 'Checklist data should contain 2 records');

        // Validate the first checklist item
        System.assertEquals(controller.checklistData[0].Question, 'Is the branch compliant?', 'First question should match');
        System.assertEquals(controller.checklistData[0].Answer, 'Yes', 'First answer should match');
    }
}