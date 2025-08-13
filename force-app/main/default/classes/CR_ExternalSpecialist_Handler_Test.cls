@IsTest
public class CR_ExternalSpecialist_Handler_Test {
  @testSetup
    static void setupTestData() {
        
        // Create a test Parent Case
        Case parentCase = new Case(
            Subject = 'Test Parent Case',
            Origin = 'Phone',
            Priority = 'High',
            Description = 'This is a test case.'
        );
        insert parentCase;
        
        // Create a test EmailMessage related to the parent Case
        EmailMessage testEmail = new EmailMessage(
            ParentId = parentCase.Id,
            Subject = 'Test Email',
            TextBody = 'This is a test email body.',
            HtmlBody = '<p>This is a test email.</p>',
            FromAddress = 'test@example.com',
            ToAddress = 'receiver@example.com',
            Incoming = true,
            MessageDate = System.now()
        );
        insert testEmail;

        System.debug('Parent Case and EmailMessage inserted.');
    ContentVersion contentVersion = new ContentVersion(
    Title = 'Test File',
    PathOnClient = 'TestFile.txt',
    VersionData = Blob.valueOf('This is test file content')
);
insert contentVersion;
 contentVersion = [SELECT Id, ContentDocumentId FROM ContentVersion WHERE Id = :contentVersion.Id]; 

ContentDocumentLink cdl = new ContentDocumentLink(
    ContentDocumentId = contentVersion.ContentDocumentId,
    LinkedEntityId = testEmail.Id, 
    ShareType = 'V',              
    Visibility = 'AllUsers'
);
insert cdl;
    }
    @istest
    static void testGetChildCaseId_Success() {
        case testCase = [SELECT Id FROM Case where Origin = 'Phone'];
         Test.startTest();
        String childCaseId = CR_ExternalSpecialist_Handler.getChildCaseId(testCase.Id);
        Test.stopTest();
         Case childCase = [SELECT Id, ParentId, Subject, Origin, Priority, Description, RecordTypeId 
                          FROM Case WHERE Id = :childCaseId LIMIT 1];

        System.assertEquals(testCase.Id, childCase.ParentId, 'Child Case should be linked to Parent Case');
        System.assertEquals('Test Parent Case', childCase.Subject, 'Subject should match Parent Case');
        System.assertEquals('Phone', childCase.Origin, 'Origin should match Parent Case');
        System.assertEquals('High', childCase.Priority, 'Priority should match Parent Case');
 
    }
    
}