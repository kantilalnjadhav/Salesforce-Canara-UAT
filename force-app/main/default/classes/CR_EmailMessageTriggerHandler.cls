public class CR_EmailMessageTriggerHandler {
    public static void handleEmailMessages(List<EmailMessage> newEmailMessages) {
        try {
            if (newEmailMessages.isEmpty()) return;

            List<Case> casesToUpdateRouting = new List<Case>();
            List<Case> casesToUpdateDescription = new List<Case>();
            List<Case> parentCasesToUpdate = new List<Case>();
            List<Case> childCasesToUpdateStatus = new List<Case>();
             // NEW: List to update EmailMessage Primary Email checkbox
            List<EmailMessage> emailMessagesToUpdate = new List<EmailMessage>();

            Map<Id, String> emailRoutingIdToAddress = new Map<Id, String>();
            for (EmailRoutingAddress ra : [SELECT Address, Id FROM EmailRoutingAddress]) {
                emailRoutingIdToAddress.put(ra.Id, ra.Address.toLowerCase());
            }

            Map<String, Id> branchEmailToIdMap = new Map<String, Id>();
            for (CR_Branch_Master__c branch : [
                SELECT Id, CR_Support_Email__c 
                FROM CR_Branch_Master__c 
                WHERE CR_Support_Email__c != null
            ]) {
                branchEmailToIdMap.put(branch.CR_Support_Email__c.toLowerCase(), branch.Id);
            }

            Set<Id> parentIds = new Set<Id>();
            for (EmailMessage email : newEmailMessages) {
                if (email.ParentId != null) {
                    parentIds.add(email.ParentId);
                }
            }
            if (parentIds.isEmpty()) return;

            Map<Id, Case> caseMap = new Map<Id, Case>();
            for (Case c : [
                SELECT Id, CR_Routing_Email__c, Origin, Description, CR_Detailed_Description__c, Branch__c,
                       RecordType.Name, ParentId, Status,
                       (SELECT Id, Incoming FROM EmailMessages)
                FROM Case
                WHERE Id IN :parentIds
            ]) {
                caseMap.put(c.Id, c);
            }

            Map<Id, Id> childToParentCaseMap = new Map<Id, Id>();
            for (Case c : caseMap.values()) {
                if (c.RecordType != null && c.RecordType.Name == 'External Specialist' && c.ParentId != null) {
                    childToParentCaseMap.put(c.Id, c.ParentId);
                }
            }

            for (EmailMessage email : newEmailMessages) {
                if (email.ParentId == null || !caseMap.containsKey(email.ParentId)) continue;

                Case caseData = caseMap.get(email.ParentId);

                if (caseMap.containsKey(email.ParentId)) {
                    Case childCase = caseMap.get(email.ParentId);
                    if (childCase.RecordType != null && childCase.RecordType.Name == 'External Specialist' &&
                        childCase.ParentId != null && childCase.Status != 'Closed') {
                    
                        if (!email.Incoming) {
                            Case parentCase = new Case(Id = childCase.ParentId, Status = 'Pending with specialist');
                            parentCasesToUpdate.add(parentCase);
                            if (childCase.Status != 'Pending with specialist') {
                                Case updatedChild = new Case(Id = childCase.Id, Status = 'Pending with specialist');
                                childCasesToUpdateStatus.add(updatedChild);
                            }
                            // NEW: Check if this is the first outgoing email from child case
                            if (childCase.EmailMessages != null && childCase.EmailMessages.size() == 1) {
                               
                                // This is the first email, mark it as Primary Email
                                EmailMessage primaryEmail = new EmailMessage(
                                    Id = email.Id,
                                    Primary_Email__c = true 
                                );
                                emailMessagesToUpdate.add(primaryEmail);
                                System.debug('Marking first outgoing email as Primary Email for child case: ' + childCase.Id);
                            }
                    
                        } else {
                            Case parentCase = new Case(Id = childCase.ParentId, Status = 'Pending for closure');
                            parentCasesToUpdate.add(parentCase);
                            if (childCase.Status != 'Pending for closure') {
                                Case updatedChild = new Case(Id = childCase.Id, Status = 'Pending for closure');
                                childCasesToUpdateStatus.add(updatedChild);
                            }
                        }
                    }
                }
                if (!email.Incoming) continue;

                if (caseData.Branch__c == null && email.EmailRoutingAddressId != null) {
                    String routingAddress = emailRoutingIdToAddress.get(email.EmailRoutingAddressId);
                    if (routingAddress != null) {
                        Case routingCase = new Case(
                            Id = caseData.Id,
                            CR_Routing_Email__c = routingAddress,
                            CR_Detailed_Description__c = caseData.Description
                        );

                        if (branchEmailToIdMap.containsKey(routingAddress)) {
                            routingCase.Branch__c = branchEmailToIdMap.get(routingAddress);
                        }

                        casesToUpdateRouting.add(routingCase);
                    }
                }

                if (String.isBlank(caseData.CR_Detailed_Description__c) &&
                    caseData.Origin == 'Email' &&
                    caseData.EmailMessages != null &&
                    caseData.EmailMessages.size() == 1) {
                    
                    String safeHtml;
                    try {
                        safeHtml = getSafeHtmlBody(email);
                    } catch (Exception htmlEx) {
                        CR_HandleCustomException.LogException(htmlEx, null);
                        safeHtml = null;
                    }

                    Case descCase = new Case(
                        Id = caseData.Id,
                        CR_Detailed_Description__c = (safeHtml != null) ? safeHtml : caseData.Description
                    );
                    casesToUpdateDescription.add(descCase);
                }
            }
             // NEW: Update EmailMessage Primary Email checkbox
            if (!emailMessagesToUpdate.isEmpty()) {
                try {
                    update emailMessagesToUpdate;
                    System.debug('Updated ' + emailMessagesToUpdate.size() + ' EmailMessage records with Primary Email checkbox');
                } catch (Exception e) {
                    CR_HandleCustomException.LogException(e, null);
                    System.debug('Error updating EmailMessage Primary Email checkbox: ' + e.getMessage());
                }
            }

            if (!casesToUpdateRouting.isEmpty()) {
                try {
                    update casesToUpdateRouting;
                } catch (Exception e) {
                    CR_HandleCustomException.LogException(e, null);
                }
            }

            if (!casesToUpdateDescription.isEmpty()) {
                Database.SaveResult[] results = Database.update(casesToUpdateDescription, false);
                for (Integer i = 0; i < results.size(); i++) {
                    if (!results[i].isSuccess()) {
                        System.debug('Failed to update CR_Detailed_Description__c for Case ' +
                                     casesToUpdateDescription[i].Id + ': ' +
                                     results[i].getErrors()[0].getMessage());
                    }
                }
            }

            if (!parentCasesToUpdate.isEmpty()) {
                update parentCasesToUpdate;
            }
            if (!childCasesToUpdateStatus.isEmpty()) {
                update childCasesToUpdateStatus;
            }

        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        }
    }

    private static String getSafeHtmlBody(EmailMessage email) {
        try {
            if (email.HtmlBody != null) {
                return email.HtmlBody.length() > 131072
                    ? email.HtmlBody.substring(0, 131072)
                    : email.HtmlBody;
            }
        } catch (Exception ex) {
            CR_HandleCustomException.LogException(ex, null);
        }
        return null;
    }
    // NEW: Separate method for Primary Email logic - can be called independently
public static void handlePrimaryEmailLogic(List<EmailMessage> newEmailMessages) {
    System.debug('====in handlePrimaryEmailLogic===');
    try {
        if (newEmailMessages.isEmpty()) return;
        
        List<EmailMessage> emailMessagesToUpdate = new List<EmailMessage>();
        
        // Get all cases with their email messages
        Set<Id> parentIds = new Set<Id>();
        for (EmailMessage email : newEmailMessages) {
            if (email.ParentId != null) {
                parentIds.add(email.ParentId);
            }
        }
        if (parentIds.isEmpty()) return;
        
        Map<Id, Case> caseMap = new Map<Id, Case>();
        for (Case c : [
            SELECT Id, RecordType.Name, ParentId, Status,
                   (SELECT Id, Incoming, Subject, ToAddress FROM EmailMessages ORDER BY CreatedDate)
            FROM Case
            WHERE Id IN :parentIds
        ]) {
            caseMap.put(c.Id, c);
        }
        
        for (EmailMessage email : newEmailMessages) {
            if (email.ParentId == null || !caseMap.containsKey(email.ParentId)) continue;
            
            Case childCase = caseMap.get(email.ParentId);
            
            // Check if this is External Specialist child case
            if (childCase.RecordType != null && childCase.RecordType.Name == 'External Specialist' &&
                childCase.ParentId != null && childCase.Status != 'Closed' && !email.Incoming) {
                
                System.debug('Processing External Specialist email - ID: ' + email.Id + ', Subject: ' + email.Subject);
                
                // Skip acknowledgment emails
                Boolean isAcknowledgmentEmail = email.Subject != null && 
                    (email.Subject.toLowerCase().contains('acknowledgment') ||
                     email.Subject.toLowerCase().contains('auto-reply') ||
                     email.Subject.toLowerCase().contains('out of office'));
                
                if (isAcknowledgmentEmail) {
                    System.debug('Skipping acknowledgment email: ' + email.Subject);
                    continue; // Skip this email entirely
                }
                
                System.debug('Processing actual email: ' + email.Subject);
                
                // Check if any Primary_Email__c = true already exists for this case
                List<EmailMessage> existingPrimaryEmails = [
                    SELECT Id 
                    FROM EmailMessage 
                    WHERE ParentId = :childCase.Id 
                    AND Incoming = false 
                    AND Primary_Email__c = true
                ];
                
                System.debug('Existing Primary Emails count: ' + existingPrimaryEmails.size());
                
                if (existingPrimaryEmails.isEmpty()) {
                    System.debug('First outgoing email detected - setting Primary_Email__c = true');
                    
                    EmailMessage primaryEmail = new EmailMessage(
                        Id = email.Id,
                        Primary_Email__c = true 
                    );
                    emailMessagesToUpdate.add(primaryEmail);
                    System.debug('Marking first actual outgoing email as Primary Email for child case: ' + childCase.Id);
                    
                    // Store email address in External_Specialist_Email__c if @kfintech.com domain
                   /* if (email.ToAddress != null && email.ToAddress.toLowerCase().contains('@kfintech.com')) {
                        EmailMessage externalSpecialistEmail = new EmailMessage(
                            Id = email.Id,
                            External_Specialist_Email__c = email.ToAddress
                        );
                        emailMessagesToUpdate.add(externalSpecialistEmail);
                        System.debug('Storing External Specialist Email: ' + email.ToAddress + ' for EmailMessage: ' + email.Id);
                    }*/
                } else {
                    System.debug('Primary email already exists - setting Primary_Email__c = false');
                    
                    // Set Primary_Email__c = false for subsequent emails
                    EmailMessage nonPrimaryEmail = new EmailMessage(
                        Id = email.Id,
                        Primary_Email__c = false 
                    );
                    emailMessagesToUpdate.add(nonPrimaryEmail);
                    System.debug('Marking subsequent email as NOT Primary Email for child case: ' + childCase.Id);
                }
            }
        }
        
        // Update EmailMessage records
        if (!emailMessagesToUpdate.isEmpty()) {
            try {
                update emailMessagesToUpdate;
                System.debug('Updated ' + emailMessagesToUpdate.size() + ' EmailMessage records with Primary Email logic');
            } catch (Exception e) {
                CR_HandleCustomException.LogException(e, null);
                System.debug('Error updating EmailMessage records: ' + e.getMessage());
            }
        }
        
    } catch (Exception e) {
        CR_HandleCustomException.LogException(e, null);
    }
}
}