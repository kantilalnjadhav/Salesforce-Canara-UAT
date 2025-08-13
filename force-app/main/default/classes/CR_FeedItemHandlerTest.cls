@isTest
private class CR_FeedItemHandlerTest {
    
    @testSetup
    static void setupTestData() {
        // Create test users
        User testUser1 = new User(
            FirstName = 'John',
            LastName = 'Doe',
            Alias = 'jdoe',
            Email = 'jdoe@example.com',
            Username = 'jdoe@example.com.canaradevtest',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser1;

        User testUser2 = new User(
            FirstName = 'Jane',
            LastName = 'Smith',
            Alias = 'jsmith',
            Email = 'jsmith@example.com',
            Username = 'jsmith@example.com.canaradevtest',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            UserRoleId = [SELECT Id FROM UserRole WHERE Name = 'Internal Specialist' LIMIT 1].Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert testUser2;

       System.runAs(testUser1) {
        Case testCase = new Case(Subject = 'Test Case');
        insert testCase;
    
        // Create test feed item mentioning users
        FeedItem feedItem = new FeedItem(
            ParentId = testCase.Id,
            Body = 'Hello @John Doe and @Jane Smith, please look into this issue.'
        );
        insert feedItem;
    
        // Create a unique content version (attachment)
        ContentVersion contentVersion = new ContentVersion(
            Title = 'Test Attachment',
            VersionData = Blob.valueOf('Test data: ' + Datetime.now()), // Unique blob
            PathOnClient = 'TestAttachment.txt'
        );
        insert contentVersion;
    
        // Get the ContentVersion Id as FeedAttachment.RecordId
        contentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id];
        
        FeedAttachment feedAttachment = new FeedAttachment(
            FeedEntityId = feedItem.Id,
            RecordId = contentVersion.Id,
            Type = 'Content'
        );
        //insert feedAttachment;
    }
        
    }

    @isTest
    static void CRSpecialistCreateTaskOnMention() {

        List<FeedItem> feedItems = [SELECT Id, ParentId, Body FROM FeedItem];

        Test.startTest();
        CR_FeedItemHandler.createCRSpecialistOnMention(feedItems);
        Test.stopTest();

        List<CR_Internal_Specialist__c> Specialist = [SELECT Id, Status__c FROM CR_Internal_Specialist__c];

        System.assertEquals(1, Specialist.size(), 'One Specialist should be created');

        for (CR_Internal_Specialist__c S : Specialist) {
            System.assertEquals('Open', S.Status__c, 'Specialist status should be New');
        }
    }
}