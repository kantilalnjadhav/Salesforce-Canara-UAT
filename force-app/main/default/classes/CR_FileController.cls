public with sharing class CR_FileController {
  
    @AuraEnabled(cacheable=true)
    public static List<FileWrapper> getUploadedFiles(Id recordId) {
        try {
            List<ContentDocumentLink> contentDocumentLinks = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :recordId ];
            system.debug('contentDocumentLinks '+contentDocumentLinks);
            
            Set<Id> contentDocumentIds = new Set<Id>();
            for (ContentDocumentLink link : contentDocumentLinks) {
                contentDocumentIds.add(link.ContentDocumentId);
            }

            // Query the ContentDocument records using the IDs
            List<ContentDocument> files = [
                SELECT Id, Title, FileType, ContentSize, CreatedDate FROM ContentDocument WHERE Id IN :contentDocumentIds];
            system.debug('files '+files);

            // Map the results to a wrapper class for better control
            List<FileWrapper> fileWrappers = new List<FileWrapper>();
            for (ContentDocument file : files) {
                String fileUrl = '/sfc/servlet.shepherd/document/download/' + file.Id;
                fileWrappers.add(new FileWrapper(file.Id, file.Title, file.FileType, file.ContentSize, file.CreatedDate, fileUrl));
                system.debug('fileWrappers '+fileWrappers);
            }

            return fileWrappers;
        } catch (Exception ex) {
            throw new AuraHandledException('Error fetching files: ' + ex.getMessage());
        }
    }

    // Wrapper class to structure the file data
    public class FileWrapper {
        @AuraEnabled public String Id { get; set; }
        @AuraEnabled public String Title { get; set; }
        @AuraEnabled public String FileType { get; set; }
        @AuraEnabled public Decimal ContentSize { get; set; } // In KB
        @AuraEnabled public DateTime CreatedDate { get; set; }
        @AuraEnabled public String FileUrl { get; set; } // URL for accessing the file

        public FileWrapper(String id, String title, String fileType, Decimal contentSize, DateTime createdDate, String fileUrl) {
            this.Id = id;
            this.Title = title;
            this.FileType = fileType;
            this.ContentSize = Math.round(contentSize / 1024); // Convert bytes to KB
            this.CreatedDate = createdDate;
            this.FileUrl = fileUrl;
        }
    }

      @AuraEnabled
    public static Map<String, String> getRelatedFilesByRecordId(String recordId) {
        // Get record file IDs        
        List<ContentDocumentLink> files = [SELECT ContentDocumentId FROM ContentDocumentLink WHERE LinkedEntityId = :recordId ORDER BY SystemModstamp DESC LIMIT 1 ];
        List<ID> fileIDs = new List<ID>();
        for (ContentDocumentLink docLink : files) {
            fileIDs.add(docLink.ContentDocumentId);
        }

        List<ContentVersion> docs = [SELECT ID, ContentDocumentId, FileExtension, Title 
                                     FROM ContentVersion WHERE ContentDocumentId IN :fileIDs ORDER BY LASTMODIFIEDDATE DESC LIMIT 1];
        
        // List<Map<String, String>> filesData = new List<Map<String, String>>();
        // for (ContentVersion doc : docs) {
            Map<String, String> fileData = new Map<String, String>();
            fileData.put('Id', docs[0].Id);
            fileData.put('ContentDocumentId',  docs[0].ContentDocumentId);
            fileData.put('FileExtension',  docs[0].FileExtension);
            fileData.put('Title',  docs[0].Title);
            //filesData.add(fileData);
        //}
        return fileData;
    }
}