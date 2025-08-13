global class DeleteAllContactsBatch implements Database.Batchable<SObject> {
    
    global Database.QueryLocator start(Database.BatchableContext BC) {
        // Fetch all Contact records
        return Database.getQueryLocator('SELECT Id FROM contact WHERE Name!=\'Dummy Contact\' and Name!=\'J K CEMENT LIMITED\' and Name!=\'NIRMALA SINHA\' and Name!=\'Sai Sundeep\'');
    }
    
    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        // Cast the list to List<Contact>
        List<Contact> contactsToDelete = (List<Contact>)scope;
        //delete contactsToDelete;
        Database.deleteResult[] srList = Database.delete(contactsToDelete, false);
    }
    
    global void finish(Database.BatchableContext BC) {
        // Optional: You can add email or log logic here if needed
        System.debug('All contact records deleted successfully.');
    }
}