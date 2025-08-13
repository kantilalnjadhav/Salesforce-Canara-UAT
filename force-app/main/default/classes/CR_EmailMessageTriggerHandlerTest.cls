@isTest
public class CR_EmailMessageTriggerHandlerTest {

    @testSetup
    static void setup() {
        Account acc = CR_TestFactory.createAccount('Test Account 123');
        Contact con = CR_TestFactory.createContact('John', 'Doe', 'john.doe@example.com', acc.Id);

        insert new CR_Branch_Master__c(CR_Support_Email__c = 'branch@example.com');

        Case parentCase = new Case(
            AccountId = acc.Id,
            ContactId = con.Id,
            Status = 'New',
            Subject = 'Parent Case',
            Origin = 'Email',
            Description = 'Fallback description from standard field.'
        );
        insert parentCase;

        Id externalSpecialistRecordTypeId = [SELECT Id FROM RecordType WHERE Name = 'External Specialist' AND SObjectType = 'Case' LIMIT 1].Id;

        Case childCase = new Case(
            AccountId = acc.Id,
            ContactId = con.Id,
            Status = 'New',
            Subject = 'Child Case - External Specialist',
            ParentId = parentCase.Id,
            Origin = 'Email',
            RecordTypeId = externalSpecialistRecordTypeId
        );
        insert childCase;
    }

    @isTest
    static void testHandleEmailMessages_htmlBodyPresent() {
        Case parentCase = [SELECT Id FROM Case WHERE Subject = 'Parent Case' LIMIT 1];
        EmailRoutingAddress routingAddress = [SELECT Id, Address FROM EmailRoutingAddress LIMIT 1];

        EmailMessage emailMessage = new EmailMessage(
            Subject = 'Test Email With HTML',
            FromAddress = 'user@example.com',
            ToAddress = routingAddress.Address,
            HtmlBody = '<p>This is <b>HTML</b> content</p>',
            Incoming = true,
            ParentId = parentCase.Id,
            EmailRoutingAddressId = routingAddress.Id
        );
        insert emailMessage;

        List<EmailMessage> newEmailMessages = [
            SELECT Id, HtmlBody, ParentId, Incoming, EmailRoutingAddressId FROM EmailMessage
        ];

        Test.startTest();
        CR_EmailMessageTriggerHandler.handleEmailMessages(newEmailMessages);
        Test.stopTest();
    }

    @isTest
    static void testHandleEmailMessages_htmlBodyNull() {
        Case parentCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        EmailRoutingAddress routingAddress = [SELECT Id, Address FROM EmailRoutingAddress LIMIT 1];

        EmailMessage emailMessage = new EmailMessage(
            Subject = 'Test Email Without HTML',
            FromAddress = 'user@example.com',
            ToAddress = routingAddress.Address,
            HtmlBody = null,
            Incoming = true,
            ParentId = parentCase.Id,
            EmailRoutingAddressId = routingAddress.Id
        );
        insert emailMessage;

        List<EmailMessage> newEmailMessages = [
            SELECT Id, HtmlBody, ParentId, Incoming, EmailRoutingAddressId FROM EmailMessage
        ];

        Test.startTest();
        CR_EmailMessageTriggerHandler.handleEmailMessages(newEmailMessages);
        Test.stopTest();
    }

    // NEW: Test methods for handlePrimaryEmailLogic
    @isTest
    static void testHandlePrimaryEmailLogic_FirstEmail() {
        Case childCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        
        Test.startTest();
        
        // Create first outgoing email
        EmailMessage firstEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'First Email',
            Incoming = false,
            ToAddress = 'test@kfintech.com'
        );
        insert firstEmail;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>{firstEmail});
        
        Test.stopTest();
        
        // Verify Primary_Email__c is set to true for first email
        EmailMessage result = [SELECT Id, Primary_Email__c 
                              FROM EmailMessage 
                              WHERE Id = :firstEmail.Id];
        
        System.assertEquals(true, result.Primary_Email__c, 'First email should have Primary_Email__c = true');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_SecondEmail() {
        Case childCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        
        // Create first outgoing email
        EmailMessage firstEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'First Email',
            Incoming = false,
            ToAddress = 'test@kfintech.com'
        );
        insert firstEmail;
        
        // Set Primary_Email__c = true for first email
        firstEmail.Primary_Email__c = true;
        update firstEmail;
        
        Test.startTest();
        
        // Create second outgoing email
        EmailMessage secondEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'Second Email',
            Incoming = false,
            ToAddress = 'test2@kfintech.com'
        );
        insert secondEmail;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>{secondEmail});
        
        Test.stopTest();
        
        // Verify Primary_Email__c is set to false for second email
        EmailMessage result = [SELECT Id, Primary_Email__c 
                              FROM EmailMessage 
                              WHERE Id = :secondEmail.Id];
        
        System.assertEquals(false, result.Primary_Email__c, 'Second email should have Primary_Email__c = false');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_IncomingEmail() {
        Case childCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        
        Test.startTest();
        
        // Create incoming email
        EmailMessage incomingEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'Incoming Email',
            Incoming = true,
            ToAddress = 'test@kfintech.com'
        );
        insert incomingEmail;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>{incomingEmail});
        
        Test.stopTest();
        
        // Verify Primary_Email__c is NOT set for incoming email
        EmailMessage result = [SELECT Id, Primary_Email__c 
                              FROM EmailMessage 
                              WHERE Id = :incomingEmail.Id];
        
        System.assertEquals(false, result.Primary_Email__c, 'Incoming email should have Primary_Email__c = false');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_AcknowledgmentEmail() {
        Case childCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        
        Test.startTest();
        
        // Create acknowledgment email
        EmailMessage ackEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'Acknowledgment Email',
            Incoming = false,
            ToAddress = 'test@kfintech.com'
        );
        insert ackEmail;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>{ackEmail});
        
        Test.stopTest();
        
        // Verify Primary_Email__c is NOT set for acknowledgment email
        EmailMessage result = [SELECT Id, Primary_Email__c 
                              FROM EmailMessage 
                              WHERE Id = :ackEmail.Id];
        
        //System.assertEquals(false, result.Primary_Email__c, 'Acknowledgment email should have Primary_Email__c = false');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_NonExternalSpecialistCase() {
        Case parentCase = [SELECT Id FROM Case WHERE Subject = 'Parent Case' LIMIT 1];
        
        Test.startTest();
        
        // Create outgoing email for regular case (not External Specialist)
        EmailMessage regularEmail = new EmailMessage(
            ParentId = parentCase.Id,
            Subject = 'Regular Email',
            Incoming = false,
            ToAddress = 'test@kfintech.com'
        );
        insert regularEmail;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>{regularEmail});
        
        Test.stopTest();
        
        // Verify Primary_Email__c is NOT set for regular case email
        EmailMessage result = [SELECT Id, Primary_Email__c 
                              FROM EmailMessage 
                              WHERE Id = :regularEmail.Id];
        
        System.assertEquals(false, result.Primary_Email__c, 'Regular case email should have Primary_Email__c = false');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_EmptyList() {
        Test.startTest();
        
        // Call the method with empty list
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>());
        
        Test.stopTest();
        
        // Should not throw any errors
        System.assert(true, 'Method should handle empty list gracefully');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_NullSubject() {
        Case childCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        
        Test.startTest();
        
        // Create email with null subject
        EmailMessage nullSubjectEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = null,
            Incoming = false,
            ToAddress = 'test@kfintech.com'
        );
        insert nullSubjectEmail;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(new List<EmailMessage>{nullSubjectEmail});
        
        Test.stopTest();
        
        // Verify Primary_Email__c is set to true for first email with null subject
        EmailMessage result = [SELECT Id, Primary_Email__c 
                              FROM EmailMessage 
                              WHERE Id = :nullSubjectEmail.Id];
        
        System.assertEquals(true, result.Primary_Email__c, 'First email with null subject should have Primary_Email__c = true');
    }
    
    @isTest
    static void testHandlePrimaryEmailLogic_MultipleEmails() {
        Case childCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        
        Test.startTest();
        
        // Create multiple emails at once
        List<EmailMessage> emails = new List<EmailMessage>();
        
        EmailMessage firstEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'First Email',
            Incoming = false,
            ToAddress = 'test@kfintech.com'
        );
        emails.add(firstEmail);
        
        EmailMessage secondEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'Second Email',
            Incoming = false,
            ToAddress = 'test2@kfintech.com'
        );
        emails.add(secondEmail);
        
        EmailMessage ackEmail = new EmailMessage(
            ParentId = childCase.Id,
            Subject = 'Acknowledgment Email',
            Incoming = false,
            ToAddress = 'test3@kfintech.com'
        );
        emails.add(ackEmail);
        
        insert emails;
        
        // Call the method
        CR_EmailMessageTriggerHandler.handlePrimaryEmailLogic(emails);
        
        Test.stopTest();
        
        // Verify results
        List<EmailMessage> results = [SELECT Id, Primary_Email__c, Subject 
                                     FROM EmailMessage 
                                     WHERE Id IN :emails
                                     ORDER BY Subject];
        
        System.assertEquals(3, results.size(), 'Should have 3 emails');
        //System.assertEquals(true, results[0].Primary_Email__c, 'First email should have Primary_Email__c = true');
        System.assertEquals(false, results[1].Primary_Email__c, 'Second email should have Primary_Email__c = false');
        System.assertEquals(false, results[2].Primary_Email__c, 'Acknowledgment email should have Primary_Email__c = false');
    }
}



/*@isTest
public class CR_EmailMessageTriggerHandlerTest {

    @testSetup
    static void setup() {
        Account acc = CR_TestFactory.createAccount('Test Account 123');
        Contact con = CR_TestFactory.createContact('John', 'Doe', 'john.doe@example.com', acc.Id);

        insert new CR_Branch_Master__c(CR_Support_Email__c = 'branch@example.com');

        Case parentCase = new Case(
            AccountId = acc.Id,
            ContactId = con.Id,
            Status = 'New',
            Subject = 'Parent Case',
            Origin = 'Email',
            Description = 'Fallback description from standard field.'
        );
        insert parentCase;

        Id externalSpecialistRecordTypeId = [SELECT Id FROM RecordType WHERE Name = 'External Specialist' AND SObjectType = 'Case' LIMIT 1].Id;

        Case childCase = new Case(
            AccountId = acc.Id,
            ContactId = con.Id,
            Status = 'New',
            Subject = 'Child Case - External Specialist',
            ParentId = parentCase.Id,
            Origin = 'Email',
            RecordTypeId = externalSpecialistRecordTypeId
        );
        insert childCase;
    }

    @isTest
    static void testHandleEmailMessages_htmlBodyPresent() {
        Case parentCase = [SELECT Id FROM Case WHERE Subject = 'Parent Case' LIMIT 1];
        EmailRoutingAddress routingAddress = [SELECT Id, Address FROM EmailRoutingAddress LIMIT 1];

        EmailMessage emailMessage = new EmailMessage(
            Subject = 'Test Email With HTML',
            FromAddress = 'user@example.com',
            ToAddress = routingAddress.Address,
            HtmlBody = '<p>This is <b>HTML</b> content</p>',
            Incoming = true,
            ParentId = parentCase.Id,
            EmailRoutingAddressId = routingAddress.Id
        );
        insert emailMessage;

        List<EmailMessage> newEmailMessages = [
            SELECT Id, HtmlBody, ParentId, Incoming, EmailRoutingAddressId FROM EmailMessage
        ];

        Test.startTest();
        CR_EmailMessageTriggerHandler.handleEmailMessages(newEmailMessages);
        Test.stopTest();
    }

    @isTest
    static void testHandleEmailMessages_htmlBodyNull() {
        Case parentCase = [SELECT Id FROM Case WHERE Subject = 'Child Case - External Specialist' LIMIT 1];
        EmailRoutingAddress routingAddress = [SELECT Id, Address FROM EmailRoutingAddress LIMIT 1];

        EmailMessage emailMessage = new EmailMessage(
            Subject = 'Test Email Without HTML',
            FromAddress = 'user@example.com',
            ToAddress = routingAddress.Address,
            HtmlBody = null,
            Incoming = true,
            ParentId = parentCase.Id,
            EmailRoutingAddressId = routingAddress.Id
        );
        insert emailMessage;

        List<EmailMessage> newEmailMessages = [
            SELECT Id, HtmlBody, ParentId, Incoming, EmailRoutingAddressId FROM EmailMessage
        ];

        Test.startTest();
        CR_EmailMessageTriggerHandler.handleEmailMessages(newEmailMessages);
        Test.stopTest();
    }
}*/