public class CR_UrgentCaseHandler {

    public static void run(List<Case> newList, Map<Id, Case> oldMap, Boolean isInsert, Boolean isUpdate) {
        try {
            List<Case> eligibleCases = new List<Case>();
            for (Case c : newList) {
                if (c == null) continue;
                Case oldCase = (isUpdate && oldMap != null) ? oldMap.get(c.Id) : null;
                if (String.isNotBlank(c.Zone__c) && (isInsert || (oldCase != null && String.isBlank(oldCase.Zone__c)))) {
                    eligibleCases.add(c);
                }
            }
            if (!eligibleCases.isEmpty()) {
                handlePriorityCaseNotification(eligibleCases);
            }
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }
   private static void handlePriorityCaseNotification(List<Case> newCases) {
    try {
        System.debug('=== handlePriorityCaseNotification START ===');
        // Fetch keywords from custom metadata
        Set<String> keywordSet = new Set<String>();
        for (Urgent_Case_Keyword__mdt config : [SELECT Keyword__c FROM Urgent_Case_Keyword__mdt]) {
            if (String.isNotBlank(config.Keyword__c)) {
                keywordSet.add(config.Keyword__c.toLowerCase());
                System.debug('Loaded urgent keyword: ' + config.Keyword__c.toLowerCase());
            }
        }

        Map<String, String> userNotifications = new Map<String, String>();
        Set<String> userIds = new Set<String>();
        Map<Id, Case> caseMap = new Map<Id, Case>();

        for (Case newCase : newCases) {
            System.debug('Processing case: ' + newCase.CaseNumber + ' | Zone: ' + newCase.Zone__c);

            String zone = newCase.Zone__c;
            if (String.isBlank(zone)) {
                System.debug('Skipping case ' + newCase.CaseNumber + ' - Zone__c is blank');
                continue;
            }
            String roleName = zone + ' Zonal Head';
            List<User> users = [SELECT Id, Name FROM User WHERE UserRole.Name = :roleName AND IsActive = TRUE LIMIT 1];
            if (users.isEmpty()) {
                System.debug('No user found with role: ' + roleName + ' for case ' + newCase.CaseNumber);
                continue;
            }
            User recipient = users[0];
            System.debug('Found recipient: ' + recipient.Name + ' (Id: ' + recipient.Id + ') for role: ' + roleName);
	
            System.debug('Original Description: ' +newCase.Description);
            // Combine subject and description for keyword search
            String caseText = '';
if (String.isNotBlank(newCase.Subject)) {
    caseText += newCase.Subject + ' ';
}
if (String.isNotBlank(newCase.Description)) {
    String cleanDesc = cleanCaseDescription(newCase.Description);
    caseText += cleanDesc;
    System.debug('Clean Description: ' + cleanDesc);
}
caseText = caseText.toLowerCase();
System.debug('Case text for keyword search: ' + caseText);

          /*  String caseText = '';
            if (String.isNotBlank(newCase.Subject)) caseText += newCase.Subject + ' ';
            if (String.isNotBlank(newCase.Description)) caseText += newCase.Description;
            caseText = caseText.toLowerCase();
            System.debug('Case text for keyword search: ' + caseText);*/

            Boolean matched = false;
            for (String keyword : keywordSet) {
                if (caseText.contains(keyword)) {
                    matched = true;
                    System.debug('Keyword matched: ' + keyword + ' for case ' + newCase.CaseNumber);
                    break;
                }
            }
            if (!matched) {
                System.debug('No urgent keyword matched for case ' + newCase.CaseNumber);
                continue;
            }

            String notificationMessage = 'Urgent case ' + newCase.CaseNumber + ' has been logged for zone ' + zone + '. Please review immediately.';

            userIds.add(recipient.Id);
            caseMap.put(newCase.Id, newCase);
            userNotifications.put(recipient.Id, notificationMessage);
        }

        System.debug('User IDs to notify: ' + userIds);
        System.debug('User notifications map: ' + userNotifications);

        // Send notifications using the utility method
        if (!userNotifications.isEmpty()) {
            System.debug('About to send notifications. userIds: ' + userIds + ', userNotifications: ' + userNotifications);
            for (String userId : userIds) {
                if (userNotifications.containsKey(userId)) {
                    System.debug('Inside notification send loop for userId: ' + userId);
                    for (Case c : caseMap.values()) {
                        String expectedRole = c.Zone__c + ' Zonal Head';
                        List<User> users = [
                            SELECT Id FROM User
                            WHERE UserRole.Name = :expectedRole AND IsActive = TRUE AND Id = :userId
                            LIMIT 1
                        ];
                        if (!users.isEmpty()) {
                            try {
                                System.debug('Sending notification to user: ' + userId + ' for case: ' + c.CaseNumber);
                                CR_Utility.SendNotificationTOSFUsers(
                                    new Set<String>{ userId },
                                    'Urgent Case Alert',
                                    new Map<String, String>{ userId => userNotifications.get(userId) },
                                    c.Id
                                );
                                System.debug('Notification sent successfully to user ' + userId + ' for case ' + c.CaseNumber);
                            } catch (Exception notificationException) {
                                System.debug('Error sending notification to user ' + userId + ': ' + notificationException.getMessage());
                            }
                            break;
                        } else {
                            System.debug('User with expected role not found in notification send loop for userId: ' + userId);
                        }
                    }
                }
            }
            System.debug('Finished notification send loop.');
        } else {
            System.debug('No notifications to send - userNotifications map is empty');
        }
        System.debug('=== handlePriorityCaseNotification END ===');
    } catch (Exception e) {
        CR_HandleCustomException.LogException(e, null);
        System.debug('Error in handlePriorityCaseNotification: ' + e.getMessage() + ' at line: ' + e.getLineNumber());
        System.debug('Stack trace: ' + e.getStackTraceString());
    }
}
   private static String cleanCaseDescription(String description) {
    if (String.isBlank(description)) return '';
       List<Email_Disclaimer_Keyword__mdt> metaKeywords = [SELECT Keyword__c FROM Email_Disclaimer_Keyword__mdt];
       List<String> unwantedPatterns = new List<String>();
       
       for(Email_Disclaimer_Keyword__mdt mk : metaKeywords){
           if(String.isNotBlank(mk.Keyword__c)){
               unwantedPatterns.add(mk.Keyword__c.toLowerCase());
           }
       }
   /* List<String> unwantedPatterns = new List<String>{
        'caution:',
        'disclaimer',
        '[confidentiality and privacy notice]',
         'this is an automatically generated email',
		'this is a system generated mail',
            'auto-generated email'
    };*/
    // Apex regex: ^\s*=+ matches lines starting with optional whitespace then one or more equals signs
    Pattern separatorPattern = Pattern.compile('^\\s*=+');
    List<String> lines = description.split('\n');
    List<String> filteredLines = new List<String>();
    Boolean skippingBlock = false;

    for (String line : lines) {
        String trimmedLower = line == null ? '' : line.trim().toLowerCase();
        Boolean blockStart = false;

        // Separator line detection (with regex)
        Boolean isSeparator = false;
        if (line != null) {
            Matcher m = separatorPattern.matcher(line);
            isSeparator = m.matches();
        }

        // Block start logic
        if (!skippingBlock) {
            if (isSeparator) {
                skippingBlock = true;
                blockStart = true;
            } else {
                for (String patt : unwantedPatterns) {
                    if (trimmedLower.contains(patt)) {
                        skippingBlock = true;
                        blockStart = true;
                        break;
                    }
                }
            }
        }
        if (blockStart) {
            System.debug('REMOVED (block start): ' + line);
            continue;
        }
        if (skippingBlock) {
            System.debug('REMOVED (block body): ' + line);
            // End block on blank line or end of input
            if (String.isBlank(line)) {
                skippingBlock = false;
            }
            continue;
        }
        filteredLines.add(line);
    }
    return String.join(filteredLines, '\n').trim();
}





}