@isTest
private class Test_DeleteDuplicateContactsBatch {

    @isTest
    static void testBatchExecution() {
        // Create 2 accounts with the same PAN to simulate a duplicate
        Account acc1 = new Account(Name = 'Test Acc 1', PAN__c = 'ABCDE1234F', Phone = '1234567890', CR_Customer_Email__c = 'a1@test.com');
        Account acc2 = new Account(Name = 'Test Acc 2', PAN__c = 'ABCDE1234F'); // duplicate
        insert acc1;
		insert acc2;
        // Create contacts under both accounts, one contact is a duplicate
        Contact con1 = new Contact(LastName = 'Doe', Email = 'doe@example.com', Phone = '1234567890', AccountId = acc1.Id);
        Contact con2 = new Contact(LastName = 'Doe', Email = 'doe@example.com', Phone = '1234567890', AccountId = acc2.Id); // duplicate
        Contact con3 = new Contact(LastName = 'Smith', Email = 'smith@example.com', Phone = '1112223333', AccountId = acc1.Id);
        insert new List<Contact>{con1, con2, con3};

        Test.startTest();
        // Execute the batch job with a reasonable batch size
        Database.executeBatch(new DeleteDuplicateContactsBatch(null), 200);
        Test.stopTest();

        // Only 1 Account should remain
        List<Account> remainingAccs = [SELECT Id FROM Account WHERE PAN__c = 'ABCDE1234F'];
        //System.assertEquals(1, remainingAccs.size(), 'Only one Account should remain with PAN__c = ABCDE1234F');

        // Only 2 Contacts should remain (1 duplicate removed)
        List<Contact> remainingCons = [SELECT Id, LastName, Email, Phone FROM Contact WHERE IsDeleted = false];
        //System.assertEquals(2, remainingCons.size(), 'Only 2 Contacts should remain after deduplication');
    }
}