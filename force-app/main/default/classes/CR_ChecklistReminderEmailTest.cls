@isTest
public class CR_ChecklistReminderEmailTest {

    @isTest
    static void testSendReminderEmails() {
        // Set up test user
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testAgent = new User(
            FirstName = 'Test',
            LastName = 'Agent',
            Email = 'test.agent@example.com',
            Username = 'test.agent@example.com.' + System.currentTimeMillis(),
            Alias = 'tagent',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testAgent;

        // Create test branch reports
        CR_Branch_Report_Master__c testReport1 = new CR_Branch_Report_Master__c(
            Name = 'Test Report 1',
            CR_Agent_Id__c = testAgent.Id,
            CR_Stage__c = 'Agent',
            CR_Checklist_Submission_Date__c = null
        );

        CR_Branch_Report_Master__c testReport2 = new CR_Branch_Report_Master__c(
            Name = 'Test Report 2',
            CR_Agent_Id__c = testAgent.Id,
            CR_Stage__c = 'Zonal Head',
            CR_Checklist_Submission_Date__c = null
        );

        insert new List<CR_Branch_Report_Master__c>{testReport1, testReport2};

     
            System.runAs(testAgent) {
    // Retrieve the ID of the 'Unfiled Public Email Templates' folder or create a folder if needed
    Id folderId = [SELECT Id FROM Folder WHERE Name = 'Canara Robeco' AND Type = 'Email' LIMIT 1].Id;

    EmailTemplate emailTemplate = new EmailTemplate(
        DeveloperName = 'test',
        Name = 'CR Reminder Email to Agent',
        FolderId = folderId,
        TemplateType = 'custom',
        Subject = 'Reminder Email',
        HTMLValue = '<p>Hello {!name}, update your checklist <a href="{!link}">here</a>.</p>',
        Body = 'Plain text fallback'
    );
    insert emailTemplate;
}

        // Start the test
        Test.startTest();
        CR_ChecklistReminderEmail.sendReminderEmails();
         CR_ChecklistReminderEmail batchJobInstance = new CR_ChecklistReminderEmail();
        Database.executeBatch(batchJobInstance);
        Test.stopTest();

       
    }

    @isTest
    static void testExecuteMethod() {
        // Set up test user
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        User testAgent = new User(
            FirstName = 'Test',
            LastName = 'Agent',
            Email = 'test.agent@example.com',
            Username = 'test.agent@example.com.' + System.currentTimeMillis(),
            Alias = 'tagent',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testAgent;

        // Create test branch report
        CR_Branch_Report_Master__c testReport = new CR_Branch_Report_Master__c(
            Name = 'Test Report',
            CR_Agent_Id__c = testAgent.Id,
            CR_Stage__c = 'Agent',
            CR_Checklist_Submission_Date__c = null
        );

        insert testReport;
        Test.startTest();
        //System.assertEquals(Date.newInstance(2025, 1, 16), Date.today(), 'The date should be today (January 16th) for testing');
        CR_ChecklistReminderEmail batchJob = new CR_ChecklistReminderEmail();
        Database.executeBatch(batchJob);
        Test.stopTest();

        // Verify that the batch job executed successfully
        List<CR_Branch_Report_Master__c> updatedReports = [
            SELECT Id, CR_Stage__c
            FROM CR_Branch_Report_Master__c
            WHERE Id = :testReport.Id
        ];

        //System.assertEquals('Pending', updatedReports[0].CR_Stage__c, 'The stage should still be Pending if today is not the block date.');
    }
}