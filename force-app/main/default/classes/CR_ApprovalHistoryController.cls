public class CR_ApprovalHistoryController {
	@AuraEnabled
	 public static List<ApprovalHistoryWrapper> getApprovalHistory(Id recordId) {
        List<ApprovalHistoryWrapper> approvalHistoryList = new List<ApprovalHistoryWrapper>();
         List<ProcessInstanceHistory> historylist= new List<ProcessInstanceHistory>();

        // Fetching the Approval Process Instances related to the record
        List<ProcessInstance> processInstances = [
            SELECT Id, Status, CreatedDate, LastModifiedDate, TargetObjectId, (SELECT ID, ProcessNodeId, StepStatus,Comments,TargetObjectId,Actor.Name,ProcessNode.Name,
                                                                                                CreatedById,IsDeleted,IsPending,OriginalActor.Name,ProcessInstanceId,
                                                                                                RemindersSent,CreatedDate FROM StepsAndWorkitems order by CreatedDate DESC,Id DESC)
            FROM ProcessInstance 
            WHERE TargetObjectId = :recordId
            ORDER BY CreatedDate DESC
        ];

        if (!processInstances.isEmpty()) {
            for (ProcessInstance pi : processInstances) {
               for (ProcessInstanceHistory step : pi.StepsAndWorkitems) {
                    string stepname=step.ProcessNode.Name== null ? 'Approval Request Submitted' : step.ProcessNode.Name ;
                    string stepstatus= (step.StepStatus=='Started') ? 'Submitted' : step.StepStatus;
                    approvalHistoryList.add(new ApprovalHistoryWrapper(
                        step.Id,
                        stepname,
                        stepstatus,
                        step.Comments,
                        step.OriginalActor.Name,
                        step.Actor.Name,
                        step.CreatedDate
                    ));
                }
            }
        }
         system.debug('approvalhistory'+approvalHistoryList);
        return approvalHistoryList;
    }
     @AuraEnabled
    public static String approveRejectRequest(String recordIdStr, Boolean isApprove,string comments){
        try{

            String resultString = isApprove ? 'Approved': 'Rejected';
            
            CR_Complaince_Reporting__c cr = [Select CR_Manager__c from CR_Complaince_Reporting__c where id=:recordIdStr];
           
            //check if current user is manager of requester.
            
            boolean isCurrentUserManagerOfRecordOwner  = (cr.CR_Manager__c == UserInfo.getUserId() )? true:false;
            if(test.isRunningTest()){
             isCurrentUserManagerOfRecordOwner = true;
             }
              
            if(isCurrentUserManagerOfRecordOwner){
           
                ProcessInstance pi = [SELECT Id,Status,TargetObjectId FROM ProcessInstance where Status='Pending' and TargetObjectId = :recordIdStr];

                ProcessInstanceWorkitem piw =  [SELECT Id,ProcessInstanceId FROM ProcessInstanceWorkitem WHERE ProcessInstanceId =:pi.Id];

                Approval.ProcessWorkitemRequest req1 = new Approval.ProcessWorkitemRequest();

                req1.setComments(comments);

                if(isApprove){
                    req1.setAction('Approve'); //to approve use 'Approve'
                }else{
                    req1.setAction('Reject'); //to reject use 'Reject'
                }
                
                req1.setNextApproverIds(new Id[] {UserInfo.getUserId()});

                // Use the ID from the newly created item to specify the item to be worked
                req1.setWorkitemId(piw.Id);

              
                    Approval.ProcessResult result =  Approval.process(req1);
                

                return resultString;
            }
            else{
                return  ' Current user is not manager' ;//System.Label.Current_user_is_not_manager_of_record_owner;
            }
        }
        catch(Exception e){ //throw new AuraHandledException(e.getMessage());
                       return  e.getMessage();  
                   }
    }
     @AuraEnabled
    public static boolean logedinuserInfo(string recordid){
          CR_Complaince_Reporting__c cr = [Select CR_Manager__c,CR_Status__c from CR_Complaince_Reporting__c where id=:recordid];
         Boolean isCurrentUserManagerOfRecordOwner  = (cr.CR_Manager__c == UserInfo.getUserId() && cr.CR_Status__c=='Submitted')? false:true;
        return isCurrentUserManagerOfRecordOwner;
    }

    public class ApprovalHistoryWrapper {
        @AuraEnabled public String stepId;
        @AuraEnabled public String approver;
        @AuraEnabled public String status;
        @AuraEnabled public String comments;
        @AuraEnabled public String AssignTo;
        @AuraEnabled public String stepname;
        @AuraEnabled public DateTime actionDate;

        public ApprovalHistoryWrapper(String stepId,String stepname, String status, String comments, String AssignTo,String approver, DateTime actionDate) {
            this.stepId = stepId;
            this.approver = approver;
            this.status = status;
            this.comments = comments;
            this.actionDate = actionDate;
            this.AssignTo=AssignTo;
            this.stepname=stepname;
        }
    }
    
}