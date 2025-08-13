public class CR_ExternalSpecialist_Handler {
    @AuraEnabled
    public static string getChildCaseId(string parentId) {
        // Validate input
        if (String.isEmpty(parentId)) {
            throw new AuraHandledException('Parent Case ID cannot be null or empty.');
        }

        try {
            string childId;
            Id recId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('External Specialist').getRecordTypeId();
            map<id,id>emilids = new map<id,id>();
            // Fetch Parent Case details
            Case parentCase = [SELECT Id, Subject, Origin, Branch__c, Priority, Description, Status 
                               FROM Case WHERE Id = :parentId LIMIT 1];

            // Check if a child case already exists
            List<Case> childCases = [SELECT Id FROM Case 
                                     WHERE ParentId = :parentId 
                                     AND RecordTypeId = :recId 
                                     AND Status != 'Closed' 
                                     ORDER BY CreatedDate DESC LIMIT 1];

            if (!childCases.isEmpty()) {
                childId = childCases[0].Id;
            } else {
                // Create new child case
                Case newCase = new Case(
                    ParentId = parentId,
                    Subject = parentCase.Subject,
                    Origin = parentCase.Origin,
                    Branch__c = parentCase.Branch__c,
                    Priority = parentCase.Priority,
                    Description = parentCase.Description,
                    RecordTypeId = recId
                );
                insert newCase;
                //parentCase.Status = 'Pending with Specialist';
                //update parentCase;
                childId = newCase.Id;
                
                //Add Child case number on the parent case
                Case insertedChild = [SELECT Id, CaseNumber,CreatedDate FROM Case WHERE Id = :newCase.Id LIMIT 1];
               parentCase.CR_Child_Case_Number__c = insertedChild.CaseNumber;
                parentCase.CR_Child_Case_Created_Date__c = insertedChild.CreatedDate;
              update parentCase;
            
               //get related Email Details
             List<EmailMessage> parentEmails = [SELECT Subject, TextBody, HtmlBody, FromAddress, ToAddress, CcAddress, BccAddress, Status, Incoming, MessageDate
                                               FROM EmailMessage 
                                               WHERE ParentId = :parentId];

            if (!parentEmails.isEmpty()) {
                List<EmailMessage> clonedEmails = new List<EmailMessage>();

                for (EmailMessage email : parentEmails) {

                    String truncatedHtml = email.HtmlBody != null && email.HtmlBody.length() > 131072 
                        ? email.HtmlBody.substring(0, 131072) 
                        : email.HtmlBody;
            
                    String truncatedText = email.TextBody != null && email.TextBody.length() > 131072 
                        ? email.TextBody.substring(0, 131072) 
                        : email.TextBody;
            
                    EmailMessage clonedEmail = new EmailMessage(
                        ParentId = childId, 
                        Subject = email.Subject != null ? email.Subject : 'Cloned Email',
                        TextBody = truncatedText,
                        HtmlBody = truncatedHtml,
                        // FromAddress = email.FromAddress,
                        // ToAddress = email.ToAddress,
                        // CcAddress = email.CcAddress,
                        // BccAddress = email.BccAddress,
                        Status = email.Status,
                        // Incoming = email.Incoming,
                        MessageDate = email.MessageDate
                    );

                    if ((email.HtmlBody != null && email.HtmlBody.length() > 131072) || 
                        (email.TextBody != null && email.TextBody.length() > 131072)) {
                        clonedEmail.Subject += ' (Truncated)';
                    }
            
                    clonedEmails.add(clonedEmail);
                }
                if (!clonedEmails.isEmpty()) {
                    CR_TriggerControl.skipCR_EmailMessageTrigger = true;
                    insert clonedEmails;
        
                  
                }
                CR_TriggerControl.skipCR_EmailMessageTrigger = false;
                for (Integer i = 0; i < parentEmails.size(); i++) {
                    emilids.put(parentEmails[i].Id, clonedEmails[i].Id);
                  }
                handleAttachmentForChildEmail(emilids);  
                system.debug('emilids'+emilids);
            }
            }

            return childId;

        } catch (Exception e) {
            System.debug('Error in getChildCaseId: ' + e.getMessage());
            CR_HandleCustomException.LogException(e, parentId);
            throw new AuraHandledException('An error occurred while processing the request. Please contact support.');
        }
    }
   @future
public static void handleAttachmentForChildEmail(Map<Id, Id> emailMap) {
    if (emailMap == null || emailMap.isEmpty()) return;
    

    try {
        List<ContentDocumentLink> contentDocumentLinksToInsert = new List<ContentDocumentLink>();

        List<ContentDocumentLink> parentAttachments = [
            SELECT ContentDocumentId,LinkedEntityId 
            FROM ContentDocumentLink 
           WHERE LinkedEntityId IN :emailMap.keySet()
        ];
        system.debug('parentAttachment'+parentAttachments);
        if(!parentAttachments.isEmpty()){
        for (ContentDocumentLink link : parentAttachments) {
            ContentDocumentLink newLink = new ContentDocumentLink();
            newLink.ContentDocumentId = link.ContentDocumentId;
            newLink.LinkedEntityId = emailMap.get(link.LinkedEntityId);
            newLink.ShareType = 'I';
            newLink.Visibility = 'AllUsers';
            contentDocumentLinksToInsert.add(newLink);
        }
         system.debug('contentDocumentLinksToInsert'+contentDocumentLinksToInsert);
        if (!contentDocumentLinksToInsert.isEmpty()) {
            insert contentDocumentLinksToInsert;
        }
        }
    } catch (Exception e) {
        System.debug('Error linking attachments to child case: ' + e.getMessage());
    }
}

}