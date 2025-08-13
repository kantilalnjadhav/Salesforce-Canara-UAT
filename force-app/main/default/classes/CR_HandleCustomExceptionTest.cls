@isTest
private class CR_HandleCustomExceptionTest {
    
    @testSetup
    static void setupTestData() {
        // Insert a dummy record to use as relatedToId
        Account acc = new Account(Name = 'Test Account');
        insert acc;
    }
    
    @isTest
    static void testExceptionLogging() {
        // Fetch a test record ID
        Account testAcc = [SELECT Id FROM Account LIMIT 1];

        // Wrap in try-catch to force an exception
        try {
            // Cause an exception: Attempt to divide by zero
            Integer x = 1 / 0;
        } catch (Exception e) {
            // Call LogException method
            CR_HandleCustomException.LogException(e, testAcc.Id);
        }

        // Fetch the logged exception record
        CR_System_Log__c logRecord = [SELECT Id, Exception_Message__c, ClassName__c, MethodName__c, RecordId__c
                                       FROM CR_System_Log__c
                                       WHERE RecordId__c = :testAcc.Id
                                       LIMIT 1];
		System.debug(logRecord);
        // Assertions to validate correct logging
        System.assertNotEquals(null, logRecord, 'Log record should be created.');
        System.assertEquals(testAcc.Id, logRecord.RecordId__c, 'Related Record ID should match.');
        System.assert(logRecord.Exception_Message__c.contains('Divide by 0'), 'Exception message should be logged.');
        System.assertNotEquals(null, logRecord.ClassName__c, 'Class name should be captured.');
        System.assertNotEquals(null, logRecord.MethodName__c, 'Method name should be captured.');
    }

    @isTest
    static void testExceptionLoggingWithNullRelatedId() {
        try {
            // Force an exception
            List<Account> accList = [SELECT Id FROM Account WHERE Name = 'NonExistent'];
            Account acc = accList[0]; // This will cause an IndexOutOfBoundsException
        } catch (Exception e) {
            // Log the exception without relatedToId
            CR_HandleCustomException.LogException(e, null);
        }

        // Fetch the logged exception record
        CR_System_Log__c logRecord = [SELECT Id, Exception_Message__c, RecordId__c
                                       FROM CR_System_Log__c
                                       WHERE RecordId__c = 'Unknown'
                                       LIMIT 1];

        // Assertions
        System.assertNotEquals(null, logRecord, 'Log record should be created.');
        System.assertEquals('Unknown', logRecord.RecordId__c, 'RecordId should be "Unknown" for null relatedToId.');
    }
}