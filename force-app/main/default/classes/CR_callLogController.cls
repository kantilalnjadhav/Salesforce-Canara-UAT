public with sharing class CR_callLogController {
    
    public class CallLogWrapper {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String callType { get; set; }
        @AuraEnabled public String fromPhoneNumber { get; set; }
        @AuraEnabled public String userName { get; set; }
        @AuraEnabled public Datetime CallStartTime { get; set; }
        @AuraEnabled public String talkDuration { get; set; }
        @AuraEnabled public String ringDuration { get; set; }
        @AuraEnabled public String iconName { get; set; }
        @AuraEnabled public String iconColour { get; set; }
    }
    
    @AuraEnabled(cacheable=true)
    public static List<CallLogWrapper> getCallLogs() {
        Id loggedInUserId = UserInfo.getUserId();
        List<CallLogWrapper> results = new List<CallLogWrapper>();
        Map<String, String> phoneToNameMap = new Map<String, String>();
        
        List<CR_Call_Log__c> callLogs = [SELECT Id ,name,Agent__c,Agent__r.Name,Contact__c,Contact__r.Name,Type__c,CallStartTime__c, 
                                         Call_Type__c,Call_Number__c,DNI__c, CLI__c 
                                         FROM CR_Call_Log__c 
                                         where (Call_Type__c='Incoming Call' or Call_Type__c='Outgoing Call'  
                                                or Call_Type__c='Missed Call')  and Agent__c = :loggedInUserId
                                         ORDER BY CreatedDate DESC Limit 50 ];
        for (CR_Call_Log__c cl : callLogs) {
            CallLogWrapper wrap = new CallLogWrapper();
            String phoneNumber = cleanPhoneNumber(cl.CLI__c);
            String contactName = cl.Contact__c != null ? cl.Contact__r.Name:'' ;
            wrap.id = cl.Id;
            wrap.callType = cl.Call_Type__c;
            wrap.fromPhoneNumber = phoneNumber;
            wrap.userName = contactName;
            wrap.CallStartTime = cl.CallStartTime__c;
            
            // Set icon and color based on call type
            if (cl.Call_Type__c == 'Incoming Call') {
                wrap.iconName = 'utility:incoming_call';
                wrap.iconColour = 'green';
            } else if (cl.Call_Type__c == 'Outgoing Call') {
                wrap.iconName = 'utility:outbound_call';
                wrap.iconColour = 'blue';
            } else if (cl.Call_Type__c == 'Missed Call') {
                wrap.iconName = 'utility:missed_call';
                wrap.iconColour = 'red';
            }
            
            results.add(wrap); 
            
        }
        return results;
    }
    
    /* private static Map<String, String> searchPhoneNumbers(Set<String> phoneNumbers) {
Map<String, String> phoneToNameMap = new Map<String, String>();

if (phoneNumbers.isEmpty()) return phoneToNameMap;

Set<String> processedNumbers = new Set<String>();

// Extract last 10 digits of each phone number
for (String num : phoneNumbers) {
if (String.isNotBlank(num)) {
num = num.replaceAll('[^0-9]', ''); // Remove non-numeric characters
if (num.length() > 10) {
num = num.substring(num.length() - 10);
}
processedNumbers.add(num);
}
}

if (processedNumbers.isEmpty()) return phoneToNameMap;

try {
String searchQuery = String.join(new List<String>(processedNumbers), ' OR ');
System.debug('searchQuery'+searchQuery);
List<List<sObject>> searchResults = [
FIND :searchQuery IN PHONE FIELDS RETURNING 
Account(Name, Phone, Id), 
Contact(Name, Phone, MobilePhone, Id)
];

for (sObject record : searchResults[0]) { // Account records
Account acc = (Account) record;
if (String.isNotBlank(acc.Phone)) {
String cleanedPhone = cleanPhoneNumber(acc.Phone);
phoneToNameMap.put(cleanedPhone, acc.Name);
}
}
for (sObject record : searchResults[1]) { // Contact records
Contact con = (Contact) record;
if (String.isNotBlank(con.Phone)) {
String cleanedPhone = cleanPhoneNumber(con.Phone);
phoneToNameMap.put(cleanedPhone, con.Name);
}
if (String.isNotBlank(con.MobilePhone)) {
String cleanedMobile = cleanPhoneNumber(con.MobilePhone);
phoneToNameMap.put(cleanedMobile, con.Name);
}
}
} catch (Exception e) {
System.debug('Error in searchPhoneNumbers: ' + e.getMessage());
}

return phoneToNameMap;
}
*/
    // Helper method to clean phone numbers and extract last 10 digits
    private static String cleanPhoneNumber(String phone) {
        phone = phone.replaceAll('[^0-9]', ''); // Remove non-numeric characters
        return (phone.length() > 10) ? phone.substring(phone.length() - 10) : phone;
    }
    
}