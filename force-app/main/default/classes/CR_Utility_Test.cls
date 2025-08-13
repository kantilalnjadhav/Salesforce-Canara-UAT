@isTest
public class CR_Utility_Test {
    @isTest
    static void testEncodingUtility() {
        String testString = 'TestString123';
        String encodedValue = CR_Utility.EncodingUtility(testString);
        System.assertNotEquals(null, encodedValue, 'Encoded value should not be null');
    }

    @isTest
    static void testDecodingUtility() {
        String testString = 'TestString123';
        String encodedValue = CR_Utility.EncodingUtility(testString);
        String decodedValue = CR_Utility.DecodingUtility(encodedValue);
        System.assertEquals(testString, decodedValue, 'Decoded value should match the original');
    }

    @isTest
    static void testInsertSystemLog() {
        String request = 'TestRequest';
        String response = 'TestResponse';
       Map<string,object>logData = new map<string,object>();
        logData.put('request',request);
        logData.put('response',response);
        logData.put('recordtypeName','API Logs');
        Test.startTest();
        CR_Utility.createApiLogsAsync(Json.serialize(logData));
        Test.stopTest();

        List<CR_System_Log__c> logs = [SELECT Id, Request__c, Response__c, RecordId__c, Object_Name__c FROM CR_System_Log__c];
        System.assertEquals(1, logs.size(), 'There should be one log entry');
        System.assertEquals(request, logs[0].Request__c, 'Request should match');
        System.assertEquals(response, logs[0].Response__c, 'Response should match');
    }

    @isTest
    static void testGetBlockDate() {
        Date blockDate = CR_Utility.getBlockDate();
        System.assertNotEquals(null, blockDate, 'Block date should not be null');
    }

    @isTest
    static void testIsWeekend() {
        Date saturday = Date.newInstance(2025, 1, 18);
        Date sunday = Date.newInstance(2025, 1, 19);
        Date monday = Date.newInstance(2025, 1, 20);

        System.assert(CR_Utility.isWeekend(saturday), 'Saturday should be a weekend');
        System.assert(CR_Utility.isWeekend(sunday), 'Sunday should be a weekend');
        System.assert(!CR_Utility.isWeekend(monday), 'Monday should not be a weekend');
    }
}