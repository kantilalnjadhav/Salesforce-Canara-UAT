public with sharing class FileUploadController {
    @AuraEnabled
    public static void uploadFile(String fileName, String base64Data) {
        try {
            CR_System_Log__c systemLog = [SELECT Id,Name,Object_Name__c  FROM CR_System_Log__c WHERE Object_Name__c = 'Branch Checklist Report'];
             Id recordId = systemLog.Id;
            // Create ContentVersion
            ContentVersion contentVersion = new ContentVersion();
            contentVersion.Title = fileName;
            contentVersion.PathOnClient = '/' + fileName;
            contentVersion.VersionData = EncodingUtil.base64Decode(base64Data);
            contentVersion.IsMajorVersion = true;
            insert contentVersion;

            // Get the ContentDocument ID
            ContentDocument contentDoc = [SELECT Id FROM ContentDocument WHERE LatestPublishedVersionId = :contentVersion.Id LIMIT 1];

            // Create ContentDocumentLink to relate the file to the Account
            ContentDocumentLink contentDocLink = new ContentDocumentLink();
            contentDocLink.ContentDocumentId = contentDoc.Id;
            contentDocLink.LinkedEntityId = recordId;
            contentDocLink.ShareType = 'V'; // Viewer access
            contentDocLink.Visibility = 'AllUsers';
            insert contentDocLink;
        } catch (Exception e) {
            throw new AuraHandledException('File upload failed: ' + e.getMessage());
        }
    }
}