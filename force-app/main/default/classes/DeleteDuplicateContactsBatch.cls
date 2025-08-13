global class DeleteDuplicateContactsBatch implements Database.Batchable<SObject> {
    
    List<String> lastNameList;

    // Constructor
    global DeleteDuplicateContactsBatch(List<String> lastNameList) {
        this.lastNameList = lastNameList;
    }

    global Database.QueryLocator start(Database.BatchableContext BC) {
        String baseQuery = 'SELECT Id, LastName, Email, MobilePhone, CR_PAN__c FROM Contact';
        
        if (lastNameList != null && !lastNameList.isEmpty()) {
            String formattedNames = String.join(lastNameList, '\',\'');  // escape single quotes
            baseQuery += ' WHERE LastName IN (\'' + formattedNames + '\') ';
        } else {
            baseQuery += ' WHERE LastName != null ';
        }

        baseQuery += ' ORDER BY LastName DESC';

        return Database.getQueryLocator(baseQuery);
    }
    
    global void execute(Database.BatchableContext BC, List<SObject> scope) {
        Map<String, List<Contact>> duplicateKeyToContacts = new Map<String, List<Contact>>();
        List<String> contactNameList = new List<String>();
        for (Contact con : (List<Contact>)scope) {
            contactNameList.add(con.LastName);
        }
        List<Contact> allContacts = [
            SELECT Id, LastName, Email,MobilePhone ,CR_PAN__c 
            FROM Contact 
            WHERE LastName IN: contactNameList ];
        
        for (Contact con : allContacts) {
            String email = String.isBlank(con.Email) ? 'null' : con.Email.trim().toLowerCase();
            String phone = String.isBlank(con.MobilePhone) ? 'null' : con.MobilePhone.trim();
            if(phone != 'null' ){
                Integer length = phone.length();
                phone = length > 10 ? phone.substring(length - 10) : phone;
            }
            String lastName = String.isBlank(con.LastName) ? 'null' : con.LastName.trim().toLowerCase();
            String pan = String.isBlank(con.CR_PAN__c) ? 'null' : con.CR_PAN__c.trim().toLowerCase();
            String key = lastName + '|' + pan + '|' + email + '|' + phone;
            
            if (!duplicateKeyToContacts.containsKey(key)) {
                duplicateKeyToContacts.put(key, new List<Contact>());
            }
            duplicateKeyToContacts.get(key).add(con);
        }
        
        List<Contact> toDelete = new List<Contact>();
        
        for (List<Contact> contactGroup : duplicateKeyToContacts.values()) {
            if (contactGroup.size() > 1) {
                // Keep the first record, delete the rest
                for (Integer i = 1; i < contactGroup.size(); i++) {
                    toDelete.add(contactGroup[i]);
                }
            }
        }
        
        if (!toDelete.isEmpty()) {
            try {
                //delete toDelete;
                Database.deleteResult[] srList = Database.delete(toDelete, false);
                System.debug('srList:size() ' + srList.size());
                for (Database.DeleteResult result: srList)
                {
                    if (!result.isSuccess())
                    {
                       
                        System.debug('Database.Error errors ' +result.getErrors());
                    }
                }
            } catch (DmlException e) {
                System.debug('Error deleting contacts: ' + e.getMessage());
            }
        }
    }
    
    global void finish(Database.BatchableContext BC) {
        System.debug('Duplicate contact removal finished.');
    }
}