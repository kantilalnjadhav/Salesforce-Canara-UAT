public class CR_FeedItemHandler {
    private static List<String> extractMentionedUsers(String body) {
        List<String> mentionedUsers = new List<String>();
        Pattern mentionPattern = Pattern.compile('@([A-Za-z ]+)'); 
        Matcher mentionMatcher = mentionPattern.matcher(body);

        while (mentionMatcher.find()) {
            String mentionedUser = mentionMatcher.group(1).trim();
            mentionedUsers.add(mentionedUser);
        }
        return mentionedUsers;
    }
    
    public static String stripHtmlTags(String html) {
        if (String.isBlank(html)) return '';
        return html.replaceAll('<[^>]+>', '').trim();
    }

    public static void createCRSpecialistOnMention(List<FeedItem> feedItems) {
        try {
            List<CR_Internal_Specialist__c> specialistsToInsert = new List<CR_Internal_Specialist__c>();
            List<CR_Internal_Specialist__c> specialistsToUpdate = new List<CR_Internal_Specialist__c>();
            Set<Id> parentIds = new Set<Id>();
            Set<String> allMentionedUsers = new Set<String>();
            List<Id> feedItemIds = new List<Id>();
            Set<Id> casesToUpdate = new Set<Id>();
            List<Id> updatedSpecialistIds = new List<Id>();
    
            // Extract parent IDs and mentioned users
            for (FeedItem fi : feedItems) {
                if (fi.ParentId != null && fi.Body != null) {
                    parentIds.add(fi.ParentId);
                    feedItemIds.add(fi.Id);
                    allMentionedUsers.addAll(extractMentionedUsers(fi.Body));
                }
            }
    
            // Fetch relevant Cases
            Map<Id, Case> caseMap = new Map<Id, Case>(
                [SELECT Id, OwnerId, Status FROM Case WHERE Id IN :parentIds]
            );
    
            // Fetch Internal Specialists
            Map<String, User> userMap = new Map<String, User>();
            if (!allMentionedUsers.isEmpty()) {
                for (User u : [
                    SELECT Id, Name, UserRole.Name
                    FROM User
                    WHERE Name IN :allMentionedUsers
                ]) {
                    if (u.UserRole != null) {
                        userMap.put(u.Name, u);
                    }
                }
            }
    
            // Gather all internal specialist IDs
            Set<Id> internalSpecialistIds = new Set<Id>();
            for (User u : userMap.values()) {
                internalSpecialistIds.add(u.Id);
            }
    
            // Fetch existing OPEN Internal Specialist records
            Map<String, CR_Internal_Specialist__c> existingSpecialistMap = new Map<String, CR_Internal_Specialist__c>();
            if (!parentIds.isEmpty() && !internalSpecialistIds.isEmpty()) {
                for (CR_Internal_Specialist__c existing : [
                    SELECT Id, Case__c, Internal_Specialist__c, Agents_Comment__c, Status__c
                    FROM CR_Internal_Specialist__c
                    WHERE Case__c IN :parentIds AND Internal_Specialist__c IN :internalSpecialistIds
                ]) {
                    if (existing.Status__c == 'Open') {
                        String key = existing.Case__c + '_' + existing.Internal_Specialist__c;
                        existingSpecialistMap.put(key, existing);
                    }
                }
            }
    
            // Process each FeedItem
            for (FeedItem fi : feedItems) {
                if (fi.ParentId != null && fi.Body != null && caseMap.containsKey(fi.ParentId)) {
                    Case relatedCase = caseMap.get(fi.ParentId);
    
                    if (relatedCase.Status == 'Closed') {
                        continue;
                    }
    
                    List<String> mentionedUsers = extractMentionedUsers(fi.Body);
                    Boolean specialistCreated = false;
    
                    for (String userName : mentionedUsers) {
                        if (userMap.containsKey(userName)) {
                            User mentionedUser = userMap.get(userName);
    
                            if (mentionedUser.Id == relatedCase.OwnerId) {
                                continue;
                            }
    
                            String specialistKey = relatedCase.Id + '_' + mentionedUser.Id;
    						String cleanBody = stripHtmlTags(fi.Body);
                            
                            if (existingSpecialistMap.containsKey(specialistKey)) {
                                // Update existing open record
                                CR_Internal_Specialist__c existing = existingSpecialistMap.get(specialistKey);
								existing.Agents_Comment__c = (existing.Agents_Comment__c != null ? existing.Agents_Comment__c + '\n' : '') + cleanBody;
                                specialistsToUpdate.add(existing);
                                updatedSpecialistIds.add(existing.Id);
                            } else {
                                // Create new record
                                CR_Internal_Specialist__c newSpecialist = new CR_Internal_Specialist__c(
                                    Agents_Comment__c = cleanBody,
                                    Case__c = fi.ParentId,
                                    Internal_Specialist__c = mentionedUser.Id,
                                    Status__c = 'Open'
                                );
                                specialistsToInsert.add(newSpecialist);
                            }
    
                            specialistCreated = true;
                        }
                    }
    
                    if (specialistCreated) {
                        casesToUpdate.add(relatedCase.Id);
                    }
                }
            }
    
            if (!specialistsToInsert.isEmpty()) {
                insert specialistsToInsert;
                List<Id> specialistIds = new List<Id>();
                for (CR_Internal_Specialist__c specialist : specialistsToInsert) {
                    specialistIds.add(specialist.Id);
                }
    
                handleAttachmentsAsync(specialistIds, feedItemIds);
            }
    
            if (!specialistsToUpdate.isEmpty()) {
                update specialistsToUpdate;
                handleAttachmentsAsync(updatedSpecialistIds, feedItemIds);
            }
    
            if (!casesToUpdate.isEmpty()) {
                List<Case> casesToUpdateList = new List<Case>();
                for (Id caseId : casesToUpdate) {
                    Case c = caseMap.get(caseId);
                    c.Status = 'Pending with Specialist';
                    casesToUpdateList.add(c);
                }
                update casesToUpdateList;
            }
    
        } catch (Exception e) {
            System.debug('Exception occurred: ' + e.getMessage());
            throw new AuraHandledException('An error occurred while processing: ' + e.getMessage());
        }
    }

    @future
    public static void handleAttachmentsAsync(List<Id> specialistIds, List<Id> feedItemIds) {
        System.debug('Processing FeedAttachments asynchronously.');

        List<FeedAttachment> feedAttachments = [
            SELECT Id, FeedEntityId, RecordId
            FROM FeedAttachment
            WHERE FeedEntityId IN :feedItemIds
        ];

        if (feedAttachments.isEmpty()) {
            System.debug('No attachments found.');
            return;
        }

        Set<Id> contentVersionIds = new Set<Id>();
        for (FeedAttachment attachment : feedAttachments) {
            contentVersionIds.add(attachment.RecordId);
        }

        List<ContentVersion> contentVersions = [
            SELECT ContentDocumentId FROM ContentVersion WHERE Id IN :contentVersionIds
        ];

        Map<Id, Id> versionToDocumentMap = new Map<Id, Id>();
        for (ContentVersion cv : contentVersions) {
            versionToDocumentMap.put(cv.Id, cv.ContentDocumentId);
        }

        List<ContentDocumentLink> contentDocumentLinksToInsert = new List<ContentDocumentLink>();
        for (Id specialistId : specialistIds) {
            for (FeedAttachment attachment : feedAttachments) {
                if (versionToDocumentMap.containsKey(attachment.RecordId)) {
                    ContentDocumentLink cdl = new ContentDocumentLink(
                        ContentDocumentId = versionToDocumentMap.get(attachment.RecordId),
                        LinkedEntityId = specialistId,
                        ShareType = 'I',
                        Visibility = 'AllUsers'
                    );
                    contentDocumentLinksToInsert.add(cdl);
                }
            }
        }

        if (!contentDocumentLinksToInsert.isEmpty()) {
            insert contentDocumentLinksToInsert;
        }
    }
}