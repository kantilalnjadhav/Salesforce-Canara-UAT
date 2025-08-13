@isTest
public class CR_EmailBatchJobs_Test {

    @isTest
    static void testBatchExecution() {
        // Step 1: Create test data
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test.user@example.com',
            Username = 'test.user@example.com.' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        // Step 2: Create CR_Complaince_Reporting__c records with target expiration dates
        Date today = Date.today();
        
        CR_Complaince_Reporting__c report1 = new CR_Complaince_Reporting__c(
            CR_Person__c = testUser.Id,
            CR_Valid_To_Date__c = today.addDays(90)
        );

        CR_Complaince_Reporting__c report2 = new CR_Complaince_Reporting__c(
            CR_Person__c = testUser.Id,
            CR_Valid_To_Date__c = today.addDays(60)
        );

        CR_Complaince_Reporting__c report3 = new CR_Complaince_Reporting__c(
            CR_Person__c = testUser.Id,
            CR_Valid_To_Date__c = today.addDays(30)
        );

        CR_Complaince_Reporting__c report4 = new CR_Complaince_Reporting__c(
            CR_Person__c = testUser.Id,
            CR_Valid_To_Date__c = today.addDays(15)
        );

        CR_Complaince_Reporting__c report5 = new CR_Complaince_Reporting__c(
            CR_Person__c = testUser.Id,
            CR_Valid_To_Date__c = today.addDays(7)
        );

        insert new List<CR_Complaince_Reporting__c>{report1, report2, report3, report4, report5};

        
System.runAs(new User(
    FirstName = 'Test',
    LastName = 'Admin',
    Email = 'admin@example.com',
    Username = 'admin@example.com.' + System.currentTimeMillis(),
    Alias = 'tadmin',
    TimeZoneSidKey = 'America/Los_Angeles',
    LocaleSidKey = 'en_US',
    EmailEncodingKey = 'UTF-8',
    ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
    LanguageLocaleKey = 'en_US'
)) {
    // Creating the EmailTemplate inside System.runAs() block
     Id folderId = [SELECT Id FROM Folder WHERE Name = 'Canara Robeco' AND Type = 'Email' LIMIT 1].Id;
    EmailTemplate emailTemplate = new EmailTemplate(
        
        DeveloperName = 'test123',
        Name = 'Expiry Notification to Agents',
        Subject = 'Reminder: Upcoming Certificate Expiry',
        HTMLValue = '<html><body>Dear {!name},<br>Your certificate will expire on {!validDate}.<br>Best Regards, Compliance Team.</body></html>',
        Body = 'Plain text fallback',
        FolderId = folderId,
        TemplateType = 'custom'
    );
    insert emailTemplate;
}

        // Step 4: Run the batch job
        Test.startTest();
        
        CR_emailBatchJobs batchJob = new CR_emailBatchJobs();
        Database.executeBatch(batchJob, 200);

        Test.stopTest();

        
    }

    @isTest
    static void testBatchEmptyScope() {
        // Step 1: Create a scenario where no CR_Complaince_Reporting__c records match the target dates
        Profile userProfile = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1];
        
        User testUser = new User(
            FirstName = 'Test',
            LastName = 'User',
            Email = 'test.user@example.com',
            Username = 'test.user@example.com.' + System.currentTimeMillis(),
            Alias = 'tuser',
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = userProfile.Id,
            LanguageLocaleKey = 'en_US'
        );
        insert testUser;

        // Step 2: Create CR_Complaince_Reporting__c records with non-matching expiration dates
        CR_Complaince_Reporting__c report1 = new CR_Complaince_Reporting__c(
            CR_Person__r = testUser,
            CR_Valid_To_Date__c = Date.today().addDays(100) // Non-matching date
        );

        CR_Complaince_Reporting__c report2 = new CR_Complaince_Reporting__c(
            CR_Person__r = testUser,
            CR_Valid_To_Date__c = Date.today().addDays(200) // Non-matching date
        );

        insert new List<CR_Complaince_Reporting__c>{report1, report2};

       
            System.runAs(new User(
    FirstName = 'Test',
    LastName = 'Admin',
    Email = 'admin@example.com',
    Username = 'admin@example.com.' + System.currentTimeMillis(),
    Alias = 'tadmin',
    TimeZoneSidKey = 'America/Los_Angeles',
    LocaleSidKey = 'en_US',
    EmailEncodingKey = 'UTF-8',
    ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
    LanguageLocaleKey = 'en_US'
)) {
    // Creating the EmailTemplate inside System.runAs() block
     Id folderId = [SELECT Id FROM Folder WHERE Name = 'Canara Robeco' AND Type = 'Email' LIMIT 1].Id;
    EmailTemplate emailTemplate = new EmailTemplate(
        
        DeveloperName = 'test123',
        Name = 'Expiry Notification to Agents',
        Subject = 'Reminder: Upcoming Certificate Expiry',
        HTMLValue = '<html><body>Dear {!name},<br>Your certificate will expire on {!validDate}.<br>Best Regards, Compliance Team.</body></html>',
        Body = 'Plain text fallback',
        FolderId = folderId,
        TemplateType = 'custom'
    );
    insert emailTemplate;
}


        // Step 4: Run the batch job
        Test.startTest();
        
        CR_emailBatchJobs batchJob = new CR_emailBatchJobs();
        Database.executeBatch(batchJob, 200);
        

        Test.stopTest();
        

        
    }
}