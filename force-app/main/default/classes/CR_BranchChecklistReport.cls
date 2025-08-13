public class CR_BranchChecklistReport {
    @AuraEnabled
    public static Map<String,Map<String,CR_Branch_Checklist__c >>  getReport(string yearVal,string monthName,string roleType,string branch){
        Map<String,Map<String,CR_Branch_Checklist__c >> ChecklIst = new Map<String,Map<String,CR_Branch_Checklist__c >>();
        try{
        Id currentUserId = UserInfo.getUserId();
        string userRoleType;
        system.debug('monthName'+monthName);
        system.debug('year'+yearVal);
        //List<User> UserData = new List<User>();
        List<Configuration__mdt> configurations = new List<Configuration__mdt>(); 
        List<string>branchList = new List<string>();
        User UserData = [SELECT Id,UserRole.Name,CR_Branch__c from user
                         WHERE Id =:currentUserId LIMIT 1 ];
        system.debug('UserData.UserRole.Name'+UserData.UserRole.Name);
        system.debug('roleType'+roleType);
        if(roleType == 'National Head'){
            userRoleType = 'National Head';
            
            system.debug('in roletyepe');
        }else{
            userRoleType = UserData.UserRole.Name;
            
        }
        if(branch == 'All Branches'){  
            configurations = [
                SELECT MasterLabel, Value__c, DeveloperName 
                FROM Configuration__mdt where MasterLabel = :userRoleType ]; 
            for (Configuration__mdt config : configurations) {
                if (config.Value__c != null) {
                    branchList.addAll(config.Value__c.split(',')); 
                }
            }
        }else{
            branchList.add(branch);
        }
        
        
       
        for(CR_Branch_Checklist__c recBMS : [SELECT id,Name,CR_Branch_Report_Master__c,CR_Remarks__c,CR_Branch_Report_Master__r.CR_Branch_Master__r.Name,CR_Answer__c,CR_Question__c,
                                             CR_Branch_Report_Master__r.CR_Stage__c,CR_Branch_Report_Master__r.CR_Status__c,CR_Branch_Report_Master__r.CR_Year__c,CR_Branch_Report_Master__r.CR_Month__c
                                             FROM CR_Branch_Checklist__c WHERE CR_Branch_Report_Master__r.CR_Year__c = :yearVal AND CR_Branch_Report_Master__r.CR_Month__c = :monthName
                                             AND CR_Branch_Report_Master__r.CR_Branch_Master__r.Name IN :branchList]){
                                                 
                                              
                                                 // if(!ChecklIst.ContainsKey(recBMS.CR_Question__c)){
                                                 if (!ChecklIst.containsKey(recBMS.CR_Question__c)) {
                                                     ChecklIst.put(recBMS.CR_Question__c,new Map<String,CR_Branch_Checklist__c>{recBMS.CR_Branch_Report_Master__r.CR_Branch_Master__r.Name => recBMS});
                                                 } else{
                                                     
                                                     ChecklIst.get(recBMS.CR_Question__c).put(recBMS.CR_Branch_Report_Master__r.CR_Branch_Master__r.Name , recBMS);
                                                 }                                       
                                             }
        system.debug('checklist data '+JSON.serialize(ChecklIst));
         } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        
        }
        
        return ChecklIst;
        
       
    }
    @AuraEnabled
    public static List<string> getBranchesOfUser(string userRole){
        List<string>branchList = new List<string>();
        try{
        Id currentUserId = UserInfo.getUserId();
        string userRoleType;
        List<Configuration__mdt> configurations = new List<Configuration__mdt>(); 
        
        User UserData = [SELECT Id,UserRole.Name,CR_Branch__c from user
                         WHERE Id =:currentUserId LIMIT 1 ];
        if(userRole == 'National Head'){
            userRoleType = 'National Head';
            
            system.debug('in roletyepe');
        }else{
            userRoleType = UserData.UserRole.Name;
            
        }        
        configurations = [
            SELECT MasterLabel, Value__c, DeveloperName 
            FROM Configuration__mdt where MasterLabel = :userRoleType ]; 
        for (Configuration__mdt config : configurations) {
            if (config.Value__c != null) {
                branchList.addAll(config.Value__c.split(',')); 
            }
        }
        branchList.add('All Branches');
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
        
        }
        return branchList;
    }
    
   
    
    @AuraEnabled
    public static void sendEmailToComplaintsTeam(String fileName, String base64Data){
        try {
            OrgWideEmailAddress orgWideEmail =  [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress LIMIT 1 ];
            FileUploadController.uploadFile(fileName,base64Data);
            
            List<Messaging.SingleEmailMessage> complaintEmails = new List<Messaging.SingleEmailMessage>();
            
            Configuration__mdt toEmailval = Configuration__mdt.getInstance('Compliance_Email');
            EmailTemplate template = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_Send_Email_to_Complaints_Team' LIMIT 1];
            
            String currentUser = UserInfo.getFirstName() + ' ' + UserInfo.getLastName();
                
            Map<String, Object> details = new Map<String, Object>{
                'ApprovedBy' => currentUser
                
            };
                
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            if (orgWideEmail != null) {
                email.setOrgWideEmailAddressId(orgWideEmail.Id);
            }
            email.setToAddresses(new List<String>{toEmailval.Value__c});
            email.setSubject('Approved'+' '+fileName.replace('.csv',''));
            email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, template.HTMLValue));
            // Attach latest report if available
            Messaging.EmailFileAttachment attachment = sendLatestReportAsEmail();
            if (attachment != null) {
                email.setFileAttachments(new List<Messaging.EmailFileAttachment>{attachment});
            }
            complaintEmails.add(email);
            
            
            if (!complaintEmails.isEmpty()) {
                Messaging.sendEmail(complaintEmails);
            }
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            system.debug('Compliance email failed: ' + e.getMessage());
            system.debug('Compliance email failed: ' + e.getStackTraceString());
        }   
    }
    
    public static Messaging.EmailFileAttachment sendLatestReportAsEmail() {
        try {
            CR_System_Log__c systemLog = [SELECT Id,Name,Object_Name__c  FROM CR_System_Log__c WHERE Object_Name__c = 'Branch Checklist Report'];
            // Step 1: Get the latest uploaded file for the record
            ContentDocumentLink contentDocLink = [
                SELECT ContentDocumentId 
                FROM ContentDocumentLink 
                WHERE LinkedEntityId = :systemLog.Id 
                ORDER BY SystemModstamp  DESC 
                LIMIT 1
            ];
            
            // Step 2: Get the latest ContentVersion of the file
            ContentVersion contentVersion = [
                SELECT Title, VersionData, FileExtension 
                FROM ContentVersion 
                WHERE ContentDocumentId = :contentDocLink.ContentDocumentId 
                ORDER BY CreatedDate DESC 
                LIMIT 1
            ];
            
            
            // Step 4: Attach the file
            Messaging.EmailFileAttachment attachment = new Messaging.EmailFileAttachment();
            attachment.setFileName(contentVersion.Title + '.' + contentVersion.FileExtension);
            attachment.setBody(contentVersion.VersionData);
            //email.setFileAttachments(new List<Messaging.EmailFileAttachment>{ attachment });
            
            return attachment;
            
        } catch (Exception e) {
            CR_HandleCustomException.LogException(e, null);
            return null;
        }
    }
    
}