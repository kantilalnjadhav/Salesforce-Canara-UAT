@isTest
private class DeleteAllContactsBatchTest {
    
    @testSetup
    static void setupTestData() {
        List<Contact> testContacts = new List<Contact>();
        for (Integer i = 0; i < 10; i++) {
            testContacts.add(new Contact(FirstName = 'Test', LastName = 'User' + i));
        }
        insert testContacts;
    }
    
    @isTest
    static void testBatchDeletion() {
        // Verify contacts are inserted
        Integer initialCount = [SELECT COUNT() FROM Contact];
        System.assertEquals(10, initialCount, 'Should have 10 contacts before batch execution');
        
        // Run the batch
        Test.startTest();
        DeleteAllContactsBatch batch = new DeleteAllContactsBatch();
        Database.executeBatch(batch, 200);
        Test.stopTest();
        
        // Verify all test contacts are deleted
        Integer finalCount = [SELECT COUNT() FROM Contact];
        System.assertEquals(0, finalCount, 'All contacts should be deleted');
    }
}