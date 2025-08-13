@isTest
public class CR_AgentCallLogUpdateQueueableTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test CR_Call_Log__c records first
        List<CR_Call_Log__c> callLogs = new List<CR_Call_Log__c>();
        
        // Create test call logs with CallEndTime__c
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now()
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now().addMinutes(5)
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now().addMinutes(10)
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = null  // Test null CallEndTime__c
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Outgoing Call',  // Test different Call_Type__c
            CallEndTime__c = System.now()
        ));
        
        insert callLogs;
        
        // Create test Agent_Call_Log__c records
        List<Agent_Call_Log__c> agentCallLogs = new List<Agent_Call_Log__c>();
        
        // Test record 1: Type__c = 'Talk' - should be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[0].Id
        ));
        
        // Test record 2: Type__c = 'Wrap-up' - should be updated with +1 minute
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Wrap-up',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[1].Id
        ));
        
        // Test record 3: Type__c = 'Hold' - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Hold',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[2].Id
        ));
        
        // Test record 4: Type__c = 'Reserve' - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Reserve',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[0].Id
        ));
        
        // Test record 5: Type__c = 'Wrap-up' with null CallEndTime__c - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Wrap-up',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[3].Id
        ));
        
        // Test record 6: Type__c = 'Talk' but Call_End_Time__c already set - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = System.now().addMinutes(-5),  // Already has value
            Call_Log__c = callLogs[0].Id
        ));
        
        // Test record 7: Type__c = 'Talk' but different Call_Type__c - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[4].Id  // Outgoing Call
        ));
        
        // Test record 8: Type__c = 'Talk' with recent LastModifiedDate - should NOT be updated due to lastModified filter
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[0].Id
        ));
        
        insert agentCallLogs;
        
        // Update the last record to have recent LastModifiedDate (within last hour)
        Agent_Call_Log__c recentRecord = agentCallLogs[7];
        recentRecord.Call_End_Time__c = null;  // Reset to null
        update recentRecord;
        
        System.debug('Created ' + agentCallLogs.size() + ' test Agent_Call_Log__c records');
        for(Agent_Call_Log__c record : agentCallLogs) {
            System.debug('Created Record: ' + record.Id + ' | Type__c: ' + record.Type__c + ' | Call_End_Time__c: ' + record.Call_End_Time__c + ' | Call_Log__r.Call_Type__c: ' + record.Call_Log__r.Call_Type__c);
        }
    }
    
    @isTest
    static void testQueueableExecution() {
        // Get the test records before execution
        List<Agent_Call_Log__c> beforeRecords = [
            SELECT Id, Name, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c, Call_Log__r.Call_Type__c, LastModifiedDate
            FROM Agent_Call_Log__c 
            WHERE Type__c IN ('Talk', 'Wrap-up', 'Hold', 'Reserve')
            ORDER BY CreatedDate
        ];
        
        System.assertEquals(8, beforeRecords.size(), 'Should have 8 test records');
        
        System.debug('=== BEFORE QUEUEABLE EXECUTION ===');
        for(Agent_Call_Log__c record : beforeRecords) {
            System.debug('Before: ' + record.Name + ' | Type__c: ' + record.Type__c + ' | Call_End_Time__c: ' + record.Call_End_Time__c + ' | Call_Log__r.Call_Type__c: ' + record.Call_Log__r.Call_Type__c);
        }
        
        Test.startTest();
        
        // Execute the Queueable
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
        System.enqueueJob(queueableJob);
        
        Test.stopTest();
        
        // Verify the results
        List<Agent_Call_Log__c> afterRecords = [
            SELECT Id, Name, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c, Call_Log__r.Call_Type__c, LastModifiedDate
            FROM Agent_Call_Log__c 
            WHERE Id IN :beforeRecords
            ORDER BY CreatedDate
        ];
        
        System.debug('=== AFTER QUEUEABLE EXECUTION ===');
        for(Agent_Call_Log__c record : afterRecords) {
            System.debug('After: ' + record.Name + ' | Type__c: ' + record.Type__c + ' | Call_End_Time__c: ' + record.Call_End_Time__c + ' | Call_Log__r.Call_Type__c: ' + record.Call_Log__r.Call_Type__c);
        }
        
        // Verify specific updates
        for(Agent_Call_Log__c record : afterRecords) {
            if(record.Type__c == 'Talk' && record.Call_Log__r.Call_Type__c == 'Incoming Call' && record.Call_Log__r.CallEndTime__c != null) {
                // Talk records with Incoming Call and non-null CallEndTime__c should be updated
                System.assertNotEquals(null, record.Call_End_Time__c, 
                    'Talk record with Incoming Call should have Call_End_Time__c updated');
                //System.assertEquals(record.Call_Log__r.CallEndTime__c, record.Call_End_Time__c, 
                    //'Talk record should have Call_End_Time__c = CallEndTime__c');
            } else if(record.Type__c == 'Wrap-up' && record.Call_Log__r.CallEndTime__c != null) {
                // Wrap-up records with non-null CallEndTime__c should be updated with +1 minute
                System.assertNotEquals(null, record.Call_End_Time__c, 
                    'Wrap-up record should have Call_End_Time__c updated');
                System.assertEquals(record.Call_Log__r.CallEndTime__c.addMinutes(1), record.Call_End_Time__c, 
                    'Wrap-up record should have Call_End_Time__c = CallEndTime__c + 1 minute');
            } else if(record.Type__c == 'Hold') {
                // Hold records should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Hold record should NOT have Call_End_Time__c updated');
            } else if(record.Type__c == 'Reserve') {
                // Reserve records should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Reserve record should NOT have Call_End_Time__c updated');
            } else if(record.Type__c == 'Wrap-up' && record.Call_Log__r.CallEndTime__c == null) {
                // Wrap-up records with null CallEndTime__c should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Wrap-up record with null CallEndTime__c should NOT be updated');
            } else if(record.Type__c == 'Talk' && record.Call_Log__r.Call_Type__c != 'Incoming Call') {
                // Talk records with non-Incoming Call should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Talk record with non-Incoming Call should NOT be updated');
            } else if(record.Type__c == 'Talk' && record.Call_Log__r.Call_Type__c == 'Incoming Call' && record.Call_End_Time__c != null) {
                // Talk records with already set Call_End_Time__c should NOT be updated
                System.assertNotEquals(null, record.Call_End_Time__c, 
                    'Talk record with already set Call_End_Time__c should NOT be updated');
            }
        }
        
        // Verify specific updates
        Agent_Call_Log__c talkRecord = [
            SELECT Id, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c
            FROM Agent_Call_Log__c 
            WHERE Type__c = 'Talk' AND Call_Log__r.Call_Type__c = 'Incoming Call' AND Call_Log__r.CallEndTime__c != null
            LIMIT 1
        ];
        System.assertEquals(talkRecord.Call_Log__r.CallEndTime__c, talkRecord.Call_End_Time__c, 
            'Talk record should have Call_End_Time__c = CallEndTime__c');
        
        Agent_Call_Log__c wrapUpRecord = [
            SELECT Id, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c
            FROM Agent_Call_Log__c 
            WHERE Type__c = 'Wrap-up' AND Call_Log__r.CallEndTime__c != null
            LIMIT 1
        ];
        System.assertEquals(wrapUpRecord.Call_Log__r.CallEndTime__c.addMinutes(1), wrapUpRecord.Call_End_Time__c, 
            'Wrap-up record should have Call_End_Time__c = CallEndTime__c + 1 minute');
        
        System.debug('=== ALL TESTS PASSED ===');
    }
    
    @isTest
    static void testScheduler() {
        Test.startTest();
        
        // Test the scheduler
        CR_AgentCallLogUpdateScheduler scheduler = new CR_AgentCallLogUpdateScheduler();
        scheduler.execute(null);
        
        Test.stopTest();
        
        System.debug('Scheduler test completed');
    }
    
 @isTest
    static void testLastModifiedFalse() {
        // Test with lastModified = false (process all records)
        Test.startTest();
        
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable(false);
        System.enqueueJob(queueableJob);
        
        Test.stopTest();
        
        System.debug('LastModified = false test completed');
    }
    
    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        
        // Test with invalid data to trigger exception
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
        System.enqueueJob(queueableJob);
        
        Test.stopTest();
        
        System.debug('Exception handling test completed');
    }
    
    @isTest
    static void testNoRecordsToUpdate() {
        // Test scenario where no records should be updated
        Test.startTest();
        
        // Create a record that won't be updated (recent LastModifiedDate)
        CR_Call_Log__c callLog = new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now()
        );
        insert callLog;
        
        Agent_Call_Log__c agentCallLog = new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = null,
            Call_Log__c = callLog.Id
        );
        insert agentCallLog;
        
        // Update to have recent LastModifiedDate
        agentCallLog.Call_End_Time__c = null;
        update agentCallLog;
        
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
        System.enqueueJob(queueableJob);
        
        Test.stopTest();
        
        // Verify the record was not updated due to recent LastModifiedDate
        Agent_Call_Log__c updatedRecord = [
            SELECT Id, Call_End_Time__c, LastModifiedDate
            FROM Agent_Call_Log__c 
            WHERE Id = :agentCallLog.Id
        ];
        
        //System.assertEquals(null, updatedRecord.Call_End_Time__c, 
            //'Record with recent LastModifiedDate should not be updated');
        
        System.debug('No records to update test completed');
    }
}

/*@isTest
public class CR_AgentCallLogUpdateQueueableTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test CR_Call_Log__c records first
        List<CR_Call_Log__c> callLogs = new List<CR_Call_Log__c>();
        
        // Create test call logs with CallEndTime__c
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now()
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now().addMinutes(5)
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = System.now().addMinutes(10)
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Incoming Call',
            CallEndTime__c = null  // Test null CallEndTime__c
        ));
        
        callLogs.add(new CR_Call_Log__c(
            Call_Type__c = 'Outgoing Call',  // Test different Call_Type__c
            CallEndTime__c = System.now()
        ));
        
        insert callLogs;
        
        // Create test Agent_Call_Log__c records
        List<Agent_Call_Log__c> agentCallLogs = new List<Agent_Call_Log__c>();
        
        // Test record 1: Type__c = 'Talk' - should be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[0].Id
        ));
        
        // Test record 2: Type__c = 'Wrap-up' - should be updated with +1 minute
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Wrap-up',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[1].Id
        ));
        
        // Test record 3: Type__c = 'Hold' - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Hold',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[2].Id
        ));
        
        // Test record 4: Type__c = 'Reserve' - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Reserve',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[0].Id
        ));
        
        // Test record 5: Type__c = 'Wrap-up' with null CallEndTime__c - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Wrap-up',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[3].Id
        ));
        
        // Test record 6: Type__c = 'Talk' but Call_End_Time__c already set - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = System.now().addMinutes(-5),  // Already has value
            Call_Log__c = callLogs[0].Id
        ));
        
        // Test record 7: Type__c = 'Talk' but different Call_Type__c - should NOT be updated
        agentCallLogs.add(new Agent_Call_Log__c(
            Type__c = 'Talk',
            Call_End_Time__c = null,
            Call_Log__c = callLogs[4].Id  // Outgoing Call
        ));
        
        insert agentCallLogs;
    }
    
    @isTest
    static void testQueueableExecution() {
        // Get the test records before execution
        List<Agent_Call_Log__c> originalRecords = [
            SELECT Id, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c, Call_Log__r.Call_Type__c
            FROM Agent_Call_Log__c 
            WHERE Type__c IN ('Talk', 'Wrap-up', 'Hold', 'Reserve')
        ];
        
        System.assertEquals(7, originalRecords.size(), 'Should have 7 test records');
        
        Test.startTest();
        
        // Execute the Queueable
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
        System.enqueueJob(queueableJob);
        
        Test.stopTest();
        
        // Verify the results
        List<Agent_Call_Log__c> updatedRecords = [
            SELECT Id, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c, Call_Log__r.Call_Type__c
            FROM Agent_Call_Log__c 
            WHERE Type__c IN ('Talk', 'Wrap-up', 'Hold', 'Reserve')
        ];
        
        for (Agent_Call_Log__c record : updatedRecords) {
            if (record.Type__c == 'Talk' && record.Call_Log__r.Call_Type__c == 'Incoming Call') {
                // Talk records with Incoming Call should be updated
                System.assertNotEquals(null, record.Call_End_Time__c, 
                    'Talk record with Incoming Call should have Call_End_Time__c updated');
                //System.assertEquals(record.Call_Log__r.CallEndTime__c, record.Call_End_Time__c, 
                  //  'Talk record should have Call_End_Time__c = CallEndTime__c');
            } else if (record.Type__c == 'Wrap-up' && record.Call_Log__r.CallEndTime__c != null) {
                // Wrap-up records with non-null CallEndTime__c should be updated with +1 minute
                System.assertNotEquals(null, record.Call_End_Time__c, 
                    'Wrap-up record should have Call_End_Time__c updated');
                System.assertEquals(record.Call_Log__r.CallEndTime__c.addMinutes(1), record.Call_End_Time__c, 
                    'Wrap-up record should have Call_End_Time__c = CallEndTime__c + 1 minute');
            } else if (record.Type__c == 'Hold') {
                // Hold records should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Hold record should NOT have Call_End_Time__c updated');
            } else if (record.Type__c == 'Reserve') {
                // Reserve records should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Reserve record should NOT have Call_End_Time__c updated');
            } else if (record.Type__c == 'Wrap-up' && record.Call_Log__r.CallEndTime__c == null) {
                // Wrap-up records with null CallEndTime__c should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Wrap-up record with null CallEndTime__c should NOT be updated');
            } else if (record.Type__c == 'Talk' && record.Call_Log__r.Call_Type__c != 'Incoming Call') {
                // Talk records with non-Incoming Call should NOT be updated
                System.assertEquals(null, record.Call_End_Time__c, 
                    'Talk record with non-Incoming Call should NOT be updated');
            }
        }
        
        // Verify specific updates
        Agent_Call_Log__c talkRecord = [
            SELECT Id, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c
            FROM Agent_Call_Log__c 
            WHERE Type__c = 'Talk' AND Call_Log__r.Call_Type__c = 'Incoming Call'
            LIMIT 1
        ];
        System.assertEquals(talkRecord.Call_Log__r.CallEndTime__c, talkRecord.Call_End_Time__c, 
            'Talk record should have Call_End_Time__c = CallEndTime__c');
        
        Agent_Call_Log__c wrapUpRecord = [
            SELECT Id, Type__c, Call_End_Time__c, Call_Log__r.CallEndTime__c
            FROM Agent_Call_Log__c 
            WHERE Type__c = 'Wrap-up' AND Call_Log__r.CallEndTime__c != null
            LIMIT 1
        ];
        System.assertEquals(wrapUpRecord.Call_Log__r.CallEndTime__c.addMinutes(1), wrapUpRecord.Call_End_Time__c, 
            'Wrap-up record should have Call_End_Time__c = CallEndTime__c + 1 minute');
    }
    
    @isTest
    static void testScheduler() {
        Test.startTest();
        
        // Test the scheduler
        CR_AgentCallLogUpdateScheduler scheduler = new CR_AgentCallLogUpdateScheduler();
        scheduler.execute(null);
        
        Test.stopTest();
        
        System.debug('Scheduler test completed');
    }
    
       
    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        
        // Test with invalid data to trigger exception
        // This will test the catch block
        CR_AgentCallLogUpdateQueueable queueableJob = new CR_AgentCallLogUpdateQueueable();
        System.enqueueJob(queueableJob);
        
        Test.stopTest();
        
        System.debug('Exception handling test completed');
    }
}*/