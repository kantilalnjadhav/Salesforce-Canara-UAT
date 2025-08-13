@isTest
public class DeleteAccountsWithoutContactsTest {

    @isTest
    static void testBatchDeletesOnlyAccountsWithoutContacts() {
        // Create Accounts
        Account accWithContact = new Account(Name = 'Account With Contact');
        Account accWithoutContact1 = new Account(Name = 'Account Without Contact 1');
        Account accWithoutContact2 = new Account(Name = 'Account Without Contact 2');
        insert new List<Account>{ accWithContact, accWithoutContact1, accWithoutContact2 };

        // Create a Contact linked to one of the accounts
        Contact contact = new Contact(LastName = 'Test Contact', AccountId = accWithContact.Id);
        insert contact;

        Test.startTest();
        DeleteAccountsWithoutContacts batch = new DeleteAccountsWithoutContacts();
        Database.executeBatch(batch, 200);
        Test.stopTest();

        // Query remaining accounts
        List<Account> remainingAccounts = [
            SELECT Id, Name FROM Account WHERE Id IN :new List<Id>{ accWithContact.Id, accWithoutContact1.Id, accWithoutContact2.Id }
        ];

        // Assertions
        System.assertEquals(1, remainingAccounts.size(), 'Only one account should remain.');
        System.assertEquals(accWithContact.Id, remainingAccounts[0].Id, 'The account with contact should not be deleted.');
    }
}