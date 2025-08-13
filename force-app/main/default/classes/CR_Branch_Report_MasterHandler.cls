public class CR_Branch_Report_MasterHandler {
    private static string recordId;
    public static string approvedreportLink;
    //CR_Branch_Report_Master__c approveReport;
    public static Set<Id> approvedComplainsReportIds = new Set<Id>();
    public static Map<Id, CR_Branch_Report_Master__c> reportDetails = new Map<Id, CR_Branch_Report_Master__c>();  
    
    
    private static OrgWideEmailAddress orgWideEmail;
    static{
        orgWideEmail = [SELECT Id, Address, DisplayName FROM OrgWideEmailAddress LIMIT 1 ];
    }
    public static void processNotifications(List<CR_Branch_Report_Master__c> newReports, Map<Id, CR_Branch_Report_Master__c> oldReportsMap) {
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        
        // Categorize Reports
        Set<Id> submittedReportIds = new Set<Id>();
        Set<Id> rejectedReportIds = new Set<Id>();
        Set<Id> approvedReportIds = new Set<Id>();
        Set<Id> blockedReportsIds = new Set<Id>();
        Set<Id> NationalReviewIds = new set<Id>();
        
        Boolean nationalRejected = false;
        
        User loggedInUser = [SELECT Id, UserRole.Name FROM User WHERE Id = :UserInfo.getUserId()];
        Boolean isNationalHead = loggedInUser.UserRole != null && loggedInUser.UserRole.Name == 'National Head';
        
        for (CR_Branch_Report_Master__c report : newReports) {
            CR_Branch_Report_Master__c oldReport = oldReportsMap.get(report.Id);
            
            if ((report.CR_Status__c == 'Pending') || 
                (report.CR_Status__c == 'Zonal Head Review' && oldReport.CR_Status__c != 'Zonal Head Review')) {
                    submittedReportIds.add(report.Id);
                } else if (report.CR_Status__c == 'Zonal Head Rejected' && oldReport.CR_Status__c != 'Zonal Head Rejected') {
                    rejectedReportIds.add(report.Id);
                } else if (report.CR_Status__c == 'National Head Rejected' && oldReport.CR_Status__c != 'National Head Rejected') {
                    rejectedReportIds.add(report.Id);
                    nationalRejected = true;
                } else if (report.CR_Status__c == 'Approved' && oldReport.CR_Status__c != 'Approved') {
                    approvedReportIds.add(report.Id);
                } else if (oldReport.CR_Stage__c == 'Blocked' && report.CR_Stage__c == 'Agent') {
                    blockedReportsIds.add(report.Id);
                }else if (report.CR_Status__c == 'National Head Review' && oldReport.CR_Status__c != 'National Head Review') {
                    NationalReviewIds.add(report.Id);
                   }
        }
        
        // Fetch Report Details
        Map<Id, CR_Branch_Report_Master__c> reportDetailsMap = new Map<Id, CR_Branch_Report_Master__c>(
            [SELECT Id, Name, CR_Zonal_Head_Id__r.Email, CR_Zonal_Head_Id__r.Name,CR_Month__c,CR_Year__c,CR_Stage__c,CR_Status__c, 
             CR_Agent_Id__r.Name, CR_Agent_Id__r.Email, CR_Branch_Master__r.Name,CR_Checklist_Submission_Date__c, 
             CR_Zonal_Head_Remarks__c, CR_National_Head_Id__r.Email, CR_National_Head_Id__r.Name,CR_Zonal_Head_Id__r.UserRole.Name,
             CR_National_Head_Remarks__c, CreatedDate, LastModifiedDate,CR_Approved_Date__c 
             FROM CR_Branch_Report_Master__c 
             WHERE Id IN :submittedReportIds OR Id IN :rejectedReportIds OR Id IN :approvedReportIds OR Id IN :blockedReportsIds OR Id IN :NationalReviewIds]
        );
        
        // Process Emails
        if(!submittedReportIds.isEmpty()){
            system.debug('submittedReportIds'+submittedReportIds);
            system.debug('reportDetailsMap'+reportDetailsMap);
            system.debug('emails'+emails);
            sendEmailsForSubmittedReports(submittedReportIds, reportDetailsMap);
        }
        if(!NationalReviewIds.isEmpty()){
            sendEmailsForNationalReviewReports(NationalReviewIds, reportDetailsMap,emails);
        }
        if(!rejectedReportIds.isEmpty()){
            sendEmailsForRejectedReports(rejectedReportIds, reportDetailsMap, nationalRejected, isNationalHead);
        }
        if(!approvedReportIds.isEmpty()){
            sendEmailsForApprovedReports(approvedReportIds, reportDetailsMap);
        }
        
        if(!blockedReportsIds.isEmpty()){
            sendEmailsForUnblockedReports(blockedReportsIds, reportDetailsMap, emails);
        }
        
        
    }
    
    public static void sendEmailsForSubmittedReports(Set<Id> reportIds, Map<Id, CR_Branch_Report_Master__c> reportDetailsMap) {
        string targetId;
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Set<String> recipientsIds = new Set<String>();
        Map<string,string> message = new map<string,string>();
         string createdDate = system.today().format();
         EmailTemplate template = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_ChecklistSubmitted_To_Zonalhead' LIMIT 1];
        for (Id reportId : reportIds) {
            CR_Branch_Report_Master__c report = reportDetailsMap.get(reportId);
            targetId = report.Id;
            if (report.CR_Zonal_Head_Id__r != null && report.CR_Zonal_Head_Id__r.Email != null) {
                String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + report.Id;
                Map<String, Object> details = new Map<String, Object>{
                    'name' => report.CR_Zonal_Head_Id__r.Name,
                        'branch' => report.CR_Branch_Master__r.Name,
                        'agentName' => report.CR_Agent_Id__r.Name,
                        'agentEmail' => report.CR_Agent_Id__r.Email,
                        'link' => reportLink,
                        'createTime' => createdDate
                        };
                            
                           
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                //  if (orgWideEmail != null) {
                //  email.setOrgWideEmailAddressId(orgWideEmail.Id);
                // }
                if (orgWideEmail != null) {
                    email.setOrgWideEmailAddressId(orgWideEmail.Id);
                }
                email.setToAddresses(new List<String>{report.CR_Zonal_Head_Id__r.Email});
                email.setSubject('BSP Report Submitted for Review');
                system.debug('details'+details);
                email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, template.HTMLValue));
                emails.add(email);
                recipientsIds.add(report.CR_Zonal_Head_Id__r.Id);
                message.put(report.CR_Zonal_Head_Id__r.Id,'BSP Report has been submitted for review. Please check.');
            }
            
        }
        if (!emails.isEmpty()) {
             CR_TriggerControl.skipCR_EmailMessageTrigger = true;
                Messaging.sendEmail(emails);
            }
         CR_TriggerControl.skipCR_EmailMessageTrigger = false;
        if (!recipientsIds.isEmpty()) {
            
            CR_Utility.SendNotificationTOSFUsers(recipientsIds, 'BSP Report Submitted',message,targetId);
        }
    }
    
    
    public static void sendEmailsForRejectedReports(Set<Id> reportIds, Map<Id, CR_Branch_Report_Master__c> reportDetailsMap, Boolean nationalRejected, Boolean isNationalHead) {
        string targetId;
        List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
        Set<String> recipientsIds = new Set<String>();
        Map<string,string> message = new map<string,string>();
         EmailTemplate template = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_Rejected_Email_To_Agent' LIMIT 1];
         EmailTemplate zonaltemplate = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_Send_Email_to_Zonal_Head' LIMIT 1];
        for (Id reportId : reportIds) {
            CR_Branch_Report_Master__c report = reportDetailsMap.get(reportId);
            
            // Email to Agent (if rejected by Zonal Head)
            targetId = report.Id;
            if (!nationalRejected && report.CR_Agent_Id__r != null && report.CR_Agent_Id__r.Email != null) {
                String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + report.Id;
                Map<String, Object> details = new Map<String, Object>{
                    'agentName' => report.CR_Agent_Id__r.Name,
                        'branch' => report.CR_Branch_Master__r.Name,
                        'zonalRemark' => report.CR_Zonal_Head_Remarks__c,
                        'rejectedDate' => report.LastModifiedDate.format(),
                        'link' => reportLink
                        };
                            
                           
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                if (orgWideEmail != null) {
                    email.setOrgWideEmailAddressId(orgWideEmail.Id);
                }
                email.setToAddresses(new List<String>{report.CR_Agent_Id__r.Email});
                email.setSubject('BSP Report Rejected');
                email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, template.HTMLValue));
                emails.add(email);
                recipientsIds.add(report.CR_Agent_Id__r.id);
                message.put(report.CR_Agent_Id__r.id,'BSP Report has been Rejected. Please check.');
            }
            
            // Email to Zonal Head (if rejected by National Head)
            if (nationalRejected && report.CR_Zonal_Head_Id__r != null && report.CR_Zonal_Head_Id__r.Email != null) {
                String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + report.Id;
                Map<String, Object> details = new Map<String, Object>{
                    'zonalHeadName' => report.CR_Zonal_Head_Id__r.Name,
                        'branch' => report.CR_Branch_Master__r.Name,
                        'nationalRemark' => report.CR_National_Head_Remarks__c,
                        'link' => reportLink
                        };
                            
                           
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                if (orgWideEmail != null) {
                    email.setOrgWideEmailAddressId(orgWideEmail.Id);
                }
                email.setToAddresses(new List<String>{report.CR_Zonal_Head_Id__r.Email});
                email.setSubject('BSP Report Rejected by National Head');
                email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, zonaltemplate.HTMLValue));
                emails.add(email);
                recipientsIds.add(report.CR_Zonal_Head_Id__r.Id);
                message.put(report.CR_Zonal_Head_Id__r.Id,'BSP Report has been Rejected. Please check.');
            }
            
        }
        if (!emails.isEmpty()) {
            CR_TriggerControl.skipCR_EmailMessageTrigger = true;
                Messaging.sendEmail(emails);
            }
         CR_TriggerControl.skipCR_EmailMessageTrigger = false;
        if (!recipientsIds.isEmpty()) {
            
            CR_Utility.SendNotificationTOSFUsers(recipientsIds, 'BSP Report Rejected',message,targetId);
        }
    }
    
    
   //sendEmailsForApprovedReports
    
public static void sendEmailsForApprovedReports(Set<Id> reportIds, Map<Id, CR_Branch_Report_Master__c> reportDetailsMap) {
     Map<string,string> messagetoZonal = new map<string,string>();
    Set<String> recipientsIds = new Set<String>();
    AppDefinition appId = [SELECT Id FROM AppDefinition WHERE DeveloperName = 'CRAMC_COMPLIANCE' LIMIT 1];    
    Map<Id, Map<String, Object>> zonalHeadDetailsMap = new Map<Id, Map<String, Object>>();
    Map<Id, String> zonalHeadEmails = new Map<Id, String>();
    EmailTemplate zonaltemplate = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_ApprovedChecklist_notification_To_Zonalhead' LIMIT 1];
    List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
    map<string,string> zonalbranchMap = new map<string,string>();
    List<Configuration__mdt> zonalBranchList  = [SELECT MasterLabel, Value__c, DeveloperName  FROM Configuration__mdt WHERE Mapping_Type__c = 'UserRole'];
    for(Configuration__mdt brlist : zonalBranchList){
    if (!zonalbranchMap.containsKey(brlist.MasterLabel)) {
        zonalbranchMap.put(brlist.MasterLabel, brlist.Value__c);  
       }
        }

for (Id reportId : reportIds) {
    CR_Branch_Report_Master__c report = reportDetailsMap.get(reportId);
    
    Id zonalHeadId = report.CR_Zonal_Head_Id__r.Id;
    String zonalHeadEmail = report.CR_Zonal_Head_Id__r.Email;
    String approvedReportLink = URL.getOrgDomainUrl().toExternalForm() + '/lightning/n/Checklist_Report';

    if (!zonalHeadDetailsMap.containsKey(zonalHeadId)) {
        string createdDate = system.today().format();
        String branch = zonalbranchMap.get(report.CR_Zonal_Head_Id__r.UserRole.Name);
        zonalHeadDetailsMap.put(zonalHeadId, new Map<String, Object>{
            'name' => report.CR_Zonal_Head_Id__r.Name,
            'branch' => branch,
            'createTime' => createdDate,
            'link' => approvedReportLink
        });
        zonalHeadEmails.put(zonalHeadId, zonalHeadEmail);
    }
    
    
    
     }

    // Send consolidated emails
          for (Id zonalHeadId : zonalHeadDetailsMap.keySet()) {
         Map<String, Object> details = zonalHeadDetailsMap.get(zonalHeadId);

        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
        if (orgWideEmail != null) {
        email.setOrgWideEmailAddressId(orgWideEmail.Id);
        }
       email.setToAddresses(new List<String>{zonalHeadEmails.get(zonalHeadId)});
       email.setSubject('BSP checklist Approved');
       email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, zonaltemplate.HTMLValue));
       emails.add(email);
       messagetoZonal.put(zonalHeadId,'BSP Report Approved By NationalHead');
       recipientsIds.add(zonalHeadId);
              
         }
         if (!recipientsIds.isEmpty()) {
      CR_Utility.SendNotificationTOSFUsers( recipientsIds,'BSP Report Approved',messagetoZonal,appId.Id); 
         }                                                      


        //Agent Notification
        Map<string,string> message = new map<string,string>();
         EmailTemplate agenttemplate = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_ApprovedChecklist_notification_To_Agent' LIMIT 1];
         for (Id reportId : reportIds) {
            CR_Branch_Report_Master__c report = reportDetailsMap.get(reportId);
             string createdDateagent = system.today().format();
            String approvedreportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + report.Id;
            Map<String, Object> details = new Map<String, Object>{
                  'name' => report.CR_Agent_Id__r.Name,
                   'branch' => report.CR_Branch_Master__r.Name,
                    'createTime' => createdDateagent,
                   'link' => approvedreportLink
                     };
                       // 'createTime' => report.CR_Approved_Date__c,
             
             Messaging.SingleEmailMessage agentemail = new Messaging.SingleEmailMessage();
                if (orgWideEmail != null) {
                    agentemail.setOrgWideEmailAddressId(orgWideEmail.Id);
                }
                agentemail.setToAddresses(new List<String>{report.CR_Agent_Id__r.Email});
                agentemail.setSubject('BSP Report Approved');
                agentemail.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, agenttemplate.HTMLValue));
                emails.add(agentemail);
                message.put(report.CR_Agent_Id__r.Id,'BSP Report Approved By National Head');
                CR_Utility.SendNotificationTOSFUsers( new Set<string>{ report.CR_Agent_Id__r.Id },'BSP Report Approved',message,report.Id);               
                                                              
        }
        
        
        if (!emails.isEmpty()) {
             CR_TriggerControl.skipCR_EmailMessageTrigger = true;
            Messaging.sendEmail(emails);
        }
        CR_TriggerControl.skipCR_EmailMessageTrigger = false;
       
    }
    
    public static void sendEmailsForUnblockedReports(Set<Id> reportIds, Map<Id, CR_Branch_Report_Master__c> reportDetailsMap, List<Messaging.SingleEmailMessage> emails) {
        Set<String> recipientsIds = new Set<String>();
        Map<string,string> message = new map<string,string>();
        string targetId;
         EmailTemplate template = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_Send_Unblock_email_to_Agents' LIMIT 1];
        for (Id reportId : reportIds) {
            CR_Branch_Report_Master__c report = reportDetailsMap.get(reportId);
            targetId = report.Id;
            if (report.CR_Agent_Id__r != null && report.CR_Agent_Id__r.Email != null) {
                String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + report.Id;
                Map<String, Object> details = new Map<String, Object>{
                    'name' => report.CR_Agent_Id__r.Name,
                        'branch' => report.CR_Branch_Master__r.Name,
                        'link' => reportLink
                        };
                            
                           
                Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                if (orgWideEmail != null) {
                    email.setOrgWideEmailAddressId(orgWideEmail.Id);
                }
                email.setToAddresses(new List<String>{report.CR_Agent_Id__r.Email});
                email.setSubject('BSP Report Unblocked');
                email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, template.HTMLValue));
                emails.add(email);
                recipientsIds.add(report.CR_Agent_Id__r.Id);
                message.put(report.CR_Agent_Id__r.Id,'BSP Report has been Unblocked. Please check.');
            }
           
        }
         if (!emails.isEmpty()) {
             CR_TriggerControl.skipCR_EmailMessageTrigger = true;
                Messaging.sendEmail(emails);
            }
         CR_TriggerControl.skipCR_EmailMessageTrigger = false;
        if (!recipientsIds.isEmpty()) {
            
            CR_Utility.SendNotificationTOSFUsers(recipientsIds,'BSP Report Unblocked',message,targetId);
        }
    }
     public static void sendEmailsForNationalReviewReports(Set<Id> reportIds, Map<Id, CR_Branch_Report_Master__c> reportDetailsMap,List<Messaging.SingleEmailMessage> emails) {
         
       CR_Branch_Report_Master__c getValues = reportDetailsMap.values().isEmpty() ? null : reportDetailsMap.values().get(0);
         String reportMonth = getValues.CR_Month__c;
         String reportYear = getValues.CR_Year__c;
         string nationalHeadEmailId = getValues.CR_National_Head_Id__r.Email;
         string nationalheadId = getValues.CR_National_Head_Id__r.Id;
         string nationalHeadName = getValues.CR_National_Head_Id__r.Name;
         string SubmittedDate = String.Valueof(getValues.CR_Checklist_Submission_Date__c);
         List<string> notNationalStage = new List<string>();
         Set<String> recipientsIds = new Set<String>();
         Set<String> nationalHeadEmailIds = new Set<String>();
         Map<string,string> message = new map<string,string>();
         AppDefinition appId = [SELECT Id FROM AppDefinition WHERE DeveloperName = 'CRAMC_COMPLIANCE' LIMIT 1];
         message.put(nationalheadId,'The Branch Standard Process (BSP) report has been submitted by all your branches for your Approval.');
         List<CR_Branch_Report_Master__c> branchDetails = [SELECT Id,CR_Status__c FROM CR_Branch_Report_Master__c WHERE
                                                          CR_Year__c = :reportYear AND CR_Month__c = :reportMonth];
         
         for(CR_Branch_Report_Master__c checkstage : branchDetails){
             if(checkstage.CR_Status__c!= 'National Head Review'){
                 notNationalStage.add(checkstage.CR_Status__c);
             }
         }
         
         if(!notNationalStage.isEmpty()){
            system.debug('Branches pending to be Approved by Zonal Heads');
             return;
         }
         String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/lightning/n/Checklist_Report';
         Map<String, Object> details = new Map<String, Object>{
            'nationalHead' => nationalHeadName,
                'link' => reportLink,
                 'SubmittedDate' => SubmittedDate
                                
                };
                    
        EmailTemplate template = [SELECT HTMLValue FROM EmailTemplate WHERE DeveloperName = 'CR_ChecklistSubmitted_To_Nationalhead' LIMIT 1];
        Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
         
        if (orgWideEmail != null) {
            email.setOrgWideEmailAddressId(orgWideEmail.Id);
        }
         recipientsIds.add(nationalheadId);
        nationalHeadEmailIds.add(nationalHeadEmailId);
        email.setToAddresses(new List<String>(nationalHeadEmailIds));
        email.setSubject('BSP Report Submitted');
        email.setHtmlBody(CR_emailSendFromtemplate.generateEmailBody(details, template.HTMLValue));
        emails.add(email);
        if (!emails.isEmpty()) {
            CR_TriggerControl.skipCR_EmailMessageTrigger = true;
            Messaging.sendEmail(emails);
        }
         CR_TriggerControl.skipCR_EmailMessageTrigger = false;
        
        if (!recipientsIds.isEmpty()) {
            
            CR_Utility.SendNotificationTOSFUsers(recipientsIds, 'BSP Report Submitted',message,appId.Id);
        }
         
     
     }
      
}