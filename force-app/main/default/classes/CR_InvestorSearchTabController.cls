public class CR_InvestorSearchTabController {
    public class AccountAndContactResult {
        @AuraEnabled public Id accountId;
        @AuraEnabled public Id contactId;
        @AuraEnabled public String message;
    }
    
    @AuraEnabled
    public static AccountAndContactResult searchAccountByPAN(String name, String pan, String mobile, String email) {
        AccountAndContactResult result = new AccountAndContactResult();
        string investorMail;
        try {
            if(!string.isBlank(email)){
               investorMail =  email.split(';')[0].trim();
            }
        if (String.isBlank(name)) {
            result.message = 'Name is required';
            return result;
        }else{  
            List<Contact> panContacts = [
                SELECT Id, AccountId, Name, Email, Phone, CreatedDate
                FROM Contact
                WHERE CR_PAN__c = :pan AND Name = :name AND Email = :investorMail AND Phone = :mobile ORDER BY CreatedDate DESC
                LIMIT 1];
            if (!panContacts.isEmpty()) {
                Contact c = panContacts[0];
                result.contactId = c.Id;
                result.accountId = c.AccountId;
                result.message = 'Exact match found (PAN + Email + Phone+Name). ';
                return result;
            }else{
                // Optional: decide if you want to associate the Contact with an existing Account
                // For now, let's create a new Contact without Account
                string investorAccount=[Select Id From Account where Name='CRAMC Investor'AND Type='Investor'ORDER BY CreatedDate DESC
                LIMIT 1].ID ;
                Id recordTypeId = [SELECT Id FROM RecordType WHERE SObjectType = 'Contact' AND DeveloperName ='Investor' LIMIT 1].Id;
                Contact newContact = new Contact(
                    
                    LastName = name, 
                    Email = investorMail,
                    Phone = mobile,
                    CR_PAN__c = pan,
                    accountId=investorAccount,
                    RecordTypeId = recordTypeId
                );
                insert newContact;
                result.accountId = newContact.AccountId;
                result.contactId = newContact.Id;
                result.message = 'No match found. New contact created.';
                return result;
            }
        }
     
       
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            result.message = 'Error occurred: ' + e.getMessage();
        }
        
        return result;
    }
    
    
    @AuraEnabled
    public static String addInvestorToCase(Id caseId, Id accountId) {
        try {
            Case caseRecord = [SELECT Id, AccountId FROM Case WHERE Id = :caseId LIMIT 1];
            
            caseRecord.AccountId = accountId;
            update caseRecord;
            return 'Success';
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            throw new AuraHandledException('Error occurred: ' + e.getMessage());
        }
    }
    @AuraEnabled(cacheable=true)
    public static List<RecordType> getRecordTypes(String objectName) {
        return [SELECT Id, Name, DeveloperName FROM RecordType WHERE SObjectType = :objectName];
    }
    @AuraEnabled
    public static Id getBranchByName(String branchName) {
        List<CR_Branch_Master__c> branches = [
            SELECT Id FROM CR_Branch_Master__c WHERE Name = :branchName LIMIT 1
        ];
        
        return branches.isEmpty() ? null : branches[0].Id;
    }
    
    
   @AuraEnabled
    public static Map<String, String> getcontactOfDistributor(String name,String arnNo,String email,String mobile){
    
    Map<String, String> returnMap = new Map<String, String>();
    Contact con;
    try {
        // Check for existing Contact
       List<Contact> contacts = [
            SELECT Id, LastName, AccountId, CR_ARN_Number__c 
            FROM Contact 
            WHERE CR_ARN_Number__c = :arnNo AND Name = :name 
            LIMIT 1
        ];

        
        if (!contacts.isEmpty()) {
            con = contacts[0];
        } else {
            // Fetch Account/RecordTypeId for Distributor
             string distributorAccountId=[Select Id From Account where Name='CRAMC Distributor'AND Type='Distributor'LIMIT 1].ID ;
            Id recordTypeId = [SELECT Id FROM RecordType  WHERE SObjectType = 'Contact' AND DeveloperName = 'Distributor'LIMIT 1 ].Id;
            
           // Create new contact
            con = new Contact(
                LastName = name, 
                Email = email,
                Phone = mobile,
                AccountId = distributorAccountId,
                CR_ARN_Number__c = arnNo,
                RecordTypeId = recordTypeId
            );

            insert con;
        }

        // Populate return map
        if (con != null) {
            returnMap.put('accountId', con.AccountId);
            returnMap.put('contactId', con.Id);
            returnMap.put('arnNo', arnNo);
        }
    } catch (Exception e) {
        System.debug('Error in getcontactOfDistributor: ' + e.getMessage());
        
    }

    return returnMap;
}

}