global class CR_CreateBranchReportMaster implements Schedulable {
    
    global void execute(SchedulableContext ctx) {
        try {
            List<Configuration__mdt> testDate = [SELECT Value__c,DeveloperName FROM Configuration__mdt WHERE DeveloperName = 'TestDate_for_branchReportMaster' limit 1];
            System.debug('testDate: ' + testDate);//2024-03-01
            Date today = Date.today();
            if (!testDate.isEmpty() && testDate[0].Value__c != null) {
            	today = Date.valueOf(testDate[0].Value__c);
            } 
            System.debug('today: ' + today);
            List<CR_Branch_Report_Master__c> existingReports = [SELECT Id FROM CR_Branch_Report_Master__c WHERE CreatedDate = TODAY];
            List<Configuration__mdt> branches = new List<Configuration__mdt>();
            branches = [SELECT Value__c,DeveloperName FROM Configuration__mdt WHERE DeveloperName = 'Branches_for_branchReportMaster' ];
            system.debug('branches '+branches);
            Map<string,string> branchMap = new Map<string,string>();
            for(Configuration__mdt branch:branches){
                branchMap.put(branch.DeveloperName,branch.value__c);
            }
            system.debug('branchMap '+branchMap);
			String branchValues = branchMap.get('Branches_for_branchReportMaster');
			System.debug('Branch Values: ' + branchValues);
			List<String> branchNames = branchValues != null ? branchValues.split(',') : new List<String>();
			System.debug('Branch Names: ' + branchNames);
            
            /*if (existingReports.isEmpty()) {*/
                String monthName = getMonthName(today.month());
                Integer year = today.year();
                //CR_Branch_Master__c branchMaster = [SELECT Id FROM CR_Branch_Master__c WHERE Name = 'Kochi'];
                List<CR_Branch_Master__c> branchMasters = [SELECT Id, Name FROM CR_Branch_Master__c WHERE Name IN :branchNames];
                System.debug('branchMasters ' + branchMasters);
               
                Map<String, Id> branchQueueIds = new Map<String, Id>();
				 List<Group> agentQueues = [SELECT Id, Name FROM Group WHERE Name LIKE '%Agent_Queue%'];
            /*system.debug('agentQueues'+agentQueues);
            for (Group queue : agentQueues) {
     branchQueueIds.put(queue.Name, queue.Id);
                system.debug('branchQueueIds '+branchQueueIds);
}*/
            // Populate the branchQueueIds map
for (Group queue : agentQueues) {
    System.debug('Queue Name: ' + queue.Name);
    
    // Check if the queue name ends with 'Agent Queue' and remove it
    if (queue.Name.endsWith('Agent Queue')) {
        // Extract branch name from the queue name (removes 'Agent Queue')
        String branchName = queue.Name.replace(' Agent Queue', '');
        branchQueueIds.put(branchName, queue.Id);
        System.debug('Added to branchQueueIds: ' + branchName + ' = ' + queue.Id);
    }
}
            System.debug('branchQueueIds: ' + branchQueueIds);
				
                
                User zonalHead = [SELECT Id FROM User WHERE UserRole.Name LIKE '%Zonal%'LIMIT 1];
                System.debug('zonalHead ' + zonalHead);
            List<CR_Branch_Report_Master__c> newReports = new List<CR_Branch_Report_Master__c>();
            //String monthName = getMonthName(today.month());
            //Integer year = today.year();
            for (CR_Branch_Master__c branchMaster : branchMasters) {
                system.debug('inside for');
                Id queueId = branchQueueIds.get(branchMaster.Name);
                if (queueId != null) {
                    system.debug('inside if');
                    CR_Branch_Report_Master__c newReport = new CR_Branch_Report_Master__c();
                    newReport.Name = 'Branch Report for ' + branchMaster.Name + ' -- ' + monthName + ' ' + year;
                    newReport.CR_Branch_Master__c = branchMaster.Id;
                    newReport.CR_Status__c = 'Pending';
                  // newReport.CR_Zonal_Head_Id__c = zonalHead.Id;
                    newReport.OwnerId = queueId;
                    newReport.CR_Month__c = monthName;
                    newReport.CR_Stage__c = 'Agent';
                    newReport.CR_Year__c = String.valueOf(year);
                    newReports.add(newReport);
                    system.debug('newReports'+newReports);
                } else {
                    System.debug('No queue found for branch: ' + branchMaster.Name);
                }
            }
            if (!newReports.isEmpty()) {
            insert newReports;
            // List<id> recId = new List<id>();
         /*  for (CR_Branch_Report_Master__c report : newReports) {
           System.debug('Inserted Report ID: ' + report.Id);
               recId.add(report.Id);
               
        }
                CR_BranchChecklist.saveResponse(null,recId[0]);*/
             CR_CreateBranchReportMaster.createBranchChecklists(newReports);
            System.debug('Records inserted: ' + newReports);
        } else {
            System.debug('No records to insert');
        }
                
                

                System.debug('CR_Branch_Report_Master__c record created and assigned to the branch queue successfully.');

                //CR_BranchChecklist.saveResponse(null,newReport.Id);
                //sendEmailToQueueAgents(branchQueueId, newReport);
            
        } catch (Exception e) {
            System.debug('Error creating CR_Branch_Report_Master__c record: ' + e.getMessage());
        }
    }
    
    public static String getMonthName(Integer month) {
        if (month == 1) return 'January';
        else if (month == 2) return 'February';
        else if (month == 3) return 'March';
        else if (month == 4) return 'April';
        else if (month == 5) return 'May';
        else if (month == 6) return 'June';
        else if (month == 7) return 'July';
        else if (month == 8) return 'August';
        else if (month == 9) return 'September';
        else if (month == 10) return 'October';
        else if (month == 11) return 'November';
        else if (month == 12) return 'December';
        else return 'Unknown';
    }
    
    public static void sendEmailToQueueAgents(Id queueId, CR_Branch_Report_Master__c newReport) {
        try {
            List<User> queueUsers = [SELECT Id, Email FROM User WHERE Id IN (SELECT UserOrGroupId FROM GroupMember WHERE GroupId = :queueId) AND IsActive = true];
            Map<string,object> details = new Map<string,object>();
    		EmailTemplate tempID = [SELECT Id,Name,Body,HTMLValue FROM EmailTemplate WHERE DeveloperName='CR_Branch_Report_Master_Created' LIMIT 1];
    		String templateHTML = tempID.HTMLValue;
            String reportLink = URL.getOrgDomainUrl().toExternalForm() + '/' + newReport.Id;
            List<Messaging.SingleEmailMessage> emails = new List<Messaging.SingleEmailMessage>();
            for (User user : queueUsers) {
                if (String.isNotBlank(user.Email)) {
                    details.put('name',newReport.Name);
                    details.put('reportid',newReport.Id);
                    details.put('link',reportLink);
                    
                    
                    Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
                    email.setToAddresses(new String[] { user.Email });
                    email.setSubject('New Branch Report Created');
                    string result = CR_emailSendFromtemplate.generateEmailBody(details,templateHTML);
                	

                    // Email body with the clickable link
                   /* String emailBody = 'Dear User, <br><br>';
                    emailBody += 'A new branch report has been created and assigned to your queue. <br><br>';
                    emailBody += 'Branch Report Name: ' + newReport.Name + '<br>';
                    emailBody += 'Report ID: ' + newReport.Id + '<br><br>';
                    emailBody += 'You can view the report here: <a href="' + reportLink + '">View Branch Report</a><br><br>';
                    emailBody += 'Best Regards, <br>Administrator';*/

                    
                    email.setHtmlBody(result);

                    emails.add(email);
                }
            }
            
            
            if (!emails.isEmpty()) {
                Messaging.sendEmail(emails);
                System.debug('Emails sent to all agents in the queue.');
            } else {
                System.debug('No active users with email addresses found in the queue.');
            }
        } catch (Exception e) {
            System.debug('Error sending emails to queue agents: ' + e.getMessage());
        }
    }
     public static void createBranchChecklists(List<CR_Branch_Report_Master__c> reports) {
        try {
            
            List<CR_Branch_Checklist_Question__mdt> metaQuestions = [
                SELECT Id, DeveloperName, Question__c, Options__c, Active__c
                FROM CR_Branch_Checklist_Question__mdt
                WHERE Active__c = true
                ORDER BY DeveloperName ASC
            ];
            
            List<CR_Branch_Checklist__c> checklistRecords = new List<CR_Branch_Checklist__c>();

            for (CR_Branch_Report_Master__c report : reports) {
                for (CR_Branch_Checklist_Question__mdt question : metaQuestions) {
                    CR_Branch_Checklist__c checklist = new CR_Branch_Checklist__c();
                    checklist.CR_Branch_Report_Master__c = report.Id;
                    checklist.CR_Question__c = question.Question__c;
                    checklist.CR_Metadata_Serial_Number__c = question.DeveloperName;
                    checklist.CR_Answer__c = null;
                    checklistRecords.add(checklist);
                }
            }
            
            if (!checklistRecords.isEmpty()) {
                insert checklistRecords;
                System.debug('Inserted Checklist Records: ' + checklistRecords);
            }
        } catch (Exception e) {
            System.debug('Error in createBranchChecklists method: ' + e.getMessage());
        }
    }
}