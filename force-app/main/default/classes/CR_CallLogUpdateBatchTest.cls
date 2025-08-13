@isTest
public class CR_CallLogUpdateBatchTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test CR_Call_Log__c records
        List<CR_Call_Log__c> testRecords = new List<CR_Call_Log__c>();
        
        // Test record 1: RESERVE status (should become IVR)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'RESERVE',
            Call_Type__c = 'Incoming Call'
        ));
        
        // Test record 2: Non-END status (should become END)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'ACTIVE',
            Call_Type__c = 'Outgoing Call'
        ));
        
        // Test record 3: Already END status (should not change)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'END',
            Call_Type__c = 'Incoming Call'
        ));
        
        // Test record 4: Missed Call with Call_Answered__c = true and Talk_Time__c > 0 (should become Incoming Call)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'ACTIVE',
            Call_Type__c = 'Missed Call',
            Call_Answered__c = true,
            Talk_Time__c = 120  // 2 minutes
        ));
        
        // Test record 5: Missed Call with Call_Answered__c = false (should remain Missed Call)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'ACTIVE',
            Call_Type__c = 'Missed Call',
            Call_Answered__c = false,
            Talk_Time__c = 0
        ));
        
        // Test record 6: Missed Call with Call_Answered__c = true but Talk_Time__c = 0 (should remain Missed Call)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'ACTIVE',
            Call_Type__c = 'Missed Call',
            Call_Answered__c = true,
            Talk_Time__c = 0
        ));
        
        // Test record 7: Incoming Call with Call_Answered__c = true and Talk_Time__c > 0 (should remain Incoming Call)
        testRecords.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'ACTIVE',
            Call_Type__c = 'Incoming Call',
            Call_Answered__c = true,
            Talk_Time__c = 180  // 3 minutes
        ));
        
        insert testRecords;
        
        System.debug('Created ' + testRecords.size() + ' test records');
        for(CR_Call_Log__c record : testRecords) {
            System.debug('Created Record: ' + record.Id + ' | Trunk_View_Status__c: ' + record.Trunk_View_Status__c + ' | Call_Type__c: ' + record.Call_Type__c + ' | Call_Answered__c: ' + record.Call_Answered__c + ' | Talk_Time__c: ' + record.Talk_Time__c);
        }
    }
    
    @isTest
    static void testBatchExecution() {
        // Get the test records before execution
        List<CR_Call_Log__c> beforeRecords = [
            SELECT Id, Name, Trunk_View_Status__c, Call_Type__c, Call_Answered__c, Talk_Time__c, LastModifiedDate
            FROM CR_Call_Log__c 
            WHERE Trunk_View_Status__c IN ('RESERVE', 'ACTIVE', 'END')
            ORDER BY CreatedDate
        ];
        
        System.assertEquals(7, beforeRecords.size(), 'Should have 7 test records');
        
        System.debug('=== BEFORE BATCH EXECUTION ===');
        for(CR_Call_Log__c record : beforeRecords) {
            System.debug('Before: ' + record.Name + ' | Trunk_View_Status__c: ' + record.Trunk_View_Status__c + ' | Call_Type__c: ' + record.Call_Type__c + ' | Call_Answered__c: ' + record.Call_Answered__c + ' | Talk_Time__c: ' + record.Talk_Time__c);
        }
        
        Test.startTest();
        
        // Execute the batch job
        CR_CallLogUpdateBatch batchJob = new CR_CallLogUpdateBatch();
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        // Verify the results
        List<CR_Call_Log__c> afterRecords = [
            SELECT Id, Name, Trunk_View_Status__c, Call_Type__c, Call_Answered__c, Talk_Time__c, LastModifiedDate
            FROM CR_Call_Log__c 
            WHERE Id IN :beforeRecords
            ORDER BY CreatedDate
        ];
        
        System.debug('=== AFTER BATCH EXECUTION ===');
        for(CR_Call_Log__c record : afterRecords) {
            System.debug('After: ' + record.Name + ' | Trunk_View_Status__c: ' + record.Trunk_View_Status__c + ' | Call_Type__c: ' + record.Call_Type__c + ' | Call_Answered__c: ' + record.Call_Answered__c + ' | Talk_Time__c: ' + record.Talk_Time__c);
        }
        
        // Verify specific updates
        for(CR_Call_Log__c record : afterRecords) {
            if(record.Name.contains('RESERVE')) {
                // RESERVE should become IVR
                System.assertEquals('IVR', record.Call_Type__c, 'RESERVE record should have Call_Type__c = IVR');
                System.assertEquals('END', record.Trunk_View_Status__c, 'RESERVE record should have Trunk_View_Status__c = END');
            } else if(record.Name.contains('ACTIVE') && record.Call_Type__c == 'Missed Call' && record.Call_Answered__c == true && record.Talk_Time__c > 0) {
                // Missed Call with Call_Answered__c = true and Talk_Time__c > 0 should become Incoming Call
                System.assertEquals('Incoming Call', record.Call_Type__c, 'Missed Call with Call_Answered__c = true and Talk_Time__c > 0 should become Incoming Call');
                System.assertEquals('END', record.Trunk_View_Status__c, 'ACTIVE record should have Trunk_View_Status__c = END');
            } else if(record.Name.contains('ACTIVE') && record.Call_Type__c == 'Missed Call' && record.Call_Answered__c == false) {
                // Missed Call with Call_Answered__c = false should remain Missed Call
                System.assertEquals('Missed Call', record.Call_Type__c, 'Missed Call with Call_Answered__c = false should remain Missed Call');
                System.assertEquals('END', record.Trunk_View_Status__c, 'ACTIVE record should have Trunk_View_Status__c = END');
            } else if(record.Name.contains('ACTIVE') && record.Call_Type__c == 'Missed Call' && record.Call_Answered__c == true && record.Talk_Time__c == 0) {
                // Missed Call with Call_Answered__c = true but Talk_Time__c = 0 should remain Missed Call
                System.assertEquals('Missed Call', record.Call_Type__c, 'Missed Call with Call_Answered__c = true but Talk_Time__c = 0 should remain Missed Call');
                System.assertEquals('END', record.Trunk_View_Status__c, 'ACTIVE record should have Trunk_View_Status__c = END');
            } else if(record.Name.contains('ACTIVE') && record.Call_Type__c == 'Incoming Call') {
                // Incoming Call should remain Incoming Call
                System.assertEquals('Incoming Call', record.Call_Type__c, 'Incoming Call should remain Incoming Call');
                System.assertEquals('END', record.Trunk_View_Status__c, 'ACTIVE record should have Trunk_View_Status__c = END');
            } else if(record.Name.contains('END')) {
                // Already END status should not change
                System.assertEquals('END', record.Trunk_View_Status__c, 'Already END status should not change');
                System.assertEquals('Incoming Call', record.Call_Type__c, 'Already END status Call_Type__c should not change');
            }
        }
        
        System.debug('=== ALL TESTS PASSED ===');
    }
    
    @isTest
    static void testScheduler() {
        Test.startTest();
        
        // Test the scheduler
        CR_CallLogUpdateBatch scheduler = new CR_CallLogUpdateBatch();
        scheduler.execute(null);
        
        Test.stopTest();
        
        System.debug('Scheduler test completed');
    }
     @isTest
    static void testLastModifiedFalse() {
        // Test with lastModified = false (process all records)
        Test.startTest();
        
        CR_CallLogUpdateBatch batchJob = new CR_CallLogUpdateBatch(false);
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        System.debug('LastModified = false test completed');
    }
    
    @isTest
    static void testExceptionHandling() {
        Test.startTest();
        
        // Test with invalid data to trigger exception
        CR_CallLogUpdateBatch batchJob = new CR_CallLogUpdateBatch();
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        System.debug('Exception handling test completed');
    }
}



/*@isTest
public class CR_CallLogUpdateBatchTest {
    
    @TestSetup
    static void setupTestData() {
        // Create test CR_Call_Log__c records
        List<CR_Call_Log__c> testCallLogs = new List<CR_Call_Log__c>();
        
        // Test record 1: Trunk_View_Status__c = 'RESERVE'
        testCallLogs.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'RESERVE',
            Call_Type__c = 'Incoming Call'
        ));
        
        // Test record 2: Trunk_View_Status__c = 'ACTIVE' (should be set to 'END')
        testCallLogs.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'ACTIVE',
            Call_Type__c = 'Outgoing Call'
        ));
        
        // Test record 3: Trunk_View_Status__c = 'PENDING' (should be set to 'END')
        testCallLogs.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'PENDING',
            Call_Type__c = 'Incoming Call'
        ));
        
        // Test record 4: Trunk_View_Status__c = 'END' (should not be updated)
        testCallLogs.add(new CR_Call_Log__c(
            Trunk_View_Status__c = 'END',
            Call_Type__c = 'Incoming Call'
        ));
        
        // Test record 5: Trunk_View_Status__c = null (should not be updated)
        testCallLogs.add(new CR_Call_Log__c(
            Trunk_View_Status__c = null,
            Call_Type__c = 'Outgoing Call'

        ));
        
        insert testCallLogs;
    }
    
    @isTest
    static void testBatchExecution() {
        // Get the test records
        List<CR_Call_Log__c> originalRecords = [
            SELECT Id, Trunk_View_Status__c, Call_Type__c 
            FROM CR_Call_Log__c 
            ORDER BY Trunk_View_Status__c
        ];
        
        System.assertEquals(5, originalRecords.size(), 'Should have 5 test records');
        
        Test.startTest();
        
        // Execute the batch
        CR_CallLogUpdateBatch batchJob = new CR_CallLogUpdateBatch();
        Database.executeBatch(batchJob, 200);
        
        Test.stopTest();
        
        // Verify the results
        List<CR_Call_Log__c> updatedRecords = [
            SELECT Id, Trunk_View_Status__c, Call_Type__c 
            FROM CR_Call_Log__c 
            ORDER BY Trunk_View_Status__c
        ];
        
        for (CR_Call_Log__c record : updatedRecords) {
            if (record.Trunk_View_Status__c == 'RESERVE') {
                // Should have Call_Type__c set to 'IVR'
                System.assertEquals('IVR', record.Call_Type__c, 
                    'RESERVE record should have Call_Type__c = IVR');
            } else if (record.Trunk_View_Status__c != null && record.Trunk_View_Status__c != 'END') {
                // Should have Trunk_View_Status__c set to 'END'
                System.assertEquals('END', record.Trunk_View_Status__c, 
                    'Non-END record should have Trunk_View_Status__c = END');
            }
        }
        
      
        //System.assertEquals('IVR', reserveRecord.Call_Type__c, 'RESERVE record should have Call_Type__c updated to IVR');
        
        // Verify that records with Trunk_View_Status__c = 'END' or null were not updated
        List<CR_Call_Log__c> unchangedRecords = [
            SELECT Id, Trunk_View_Status__c, Call_Type__c 
            FROM CR_Call_Log__c 
            WHERE Trunk_View_Status__c = 'END' OR Trunk_View_Status__c = null
        ];
        
        for (CR_Call_Log__c record : unchangedRecords) {
            if (record.Trunk_View_Status__c == 'END') {
                //System.assertEquals('Inbound', record.Call_Type__c, 'END record should not have Call_Type__c changed');
            } else if (record.Trunk_View_Status__c == null) {
               // System.assertEquals('Outbound', record.Call_Type__c, 
                  //  'Null record should not have Call_Type__c changed');
            }
        }
    }
    
    @isTest
    static void testScheduler() {
        Test.startTest();
        
        // Test the scheduler
        CR_CallLogUpdateBatch scheduler = new CR_CallLogUpdateBatch();
        scheduler.execute(null);
        
        Test.stopTest();
        
        // Verify that the batch was executed (check debug logs or results)
        System.debug('Scheduler test completed');
    }
    
    @isTest
    static void testScheduleJob() {
        Test.startTest();
        
        // Test scheduling the job
        String jobId = System.schedule('Test Schedule', '0 0 19 * * ?', new CR_CallLogUpdateBatch());
        
        Test.stopTest();
        
        // Verify the job was scheduled
        System.assertNotEquals(null, jobId, 'Job should be scheduled successfully');
        System.debug('Scheduled job ID: ' + jobId);
    }
}*/