public class DeleteAccountsWithoutContacts implements Database.Batchable<SObject> {
    
    // Start Method: Query Accounts that don't have any Contacts
    public Database.QueryLocator start(Database.BatchableContext bc) {
        return Database.getQueryLocator([
            SELECT Id FROM Account 
            WHERE Id NOT IN (SELECT AccountId FROM Contact WHERE AccountId != null) order by Name 
        ]);
    }

    // Execute Method: Delete the Accounts
    public void execute(Database.BatchableContext bc, List<Account> scope) {
        try {
            Database.deleteResult[] srList = Database.delete(scope, false);
                 System.debug('srList: ' + srList.size());
        } catch (DmlException e) {
            System.debug('Error deleting accounts: ' + e.getMessage());
        }
    }

    // Finish Method: Optional logging or notification
    public void finish(Database.BatchableContext bc) {
        System.debug('Batch job finished deleting accounts without contacts.');
    }
}