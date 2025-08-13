public class CR_RoleBasedSharing {  
    @AuraEnabled
    Public static string checkUserRole(string recId){
        string returnVal = null;
      Id currentUserId = UserInfo.getUserId();
        List<User> isUserValid = new List<User>();
      CR_Branch_Report_Master__c ReportMasterData = [SELECT Id,CR_Zonal_Head_Id__c,CR_Agent_Id__c,CR_Status__c,CR_Branch_Master__r.Name,CR_Stage__c FROM CR_Branch_Report_Master__c Where Id = :recId Limit 1];
        system.debug('ReportMasterData.CR_Stage__c'+ReportMasterData.CR_Stage__c);
         system.debug('currentUserId'+currentUserId);
        system.debug('ReportMasterData.CR_Branch_Master__r.Name'+ReportMasterData.CR_Branch_Master__r.Name);
        string branch = ReportMasterData.CR_Branch_Master__r.Name;
        String queueName = 'CR_' + branch + '_Agent_Queue';
        List<Group> agentQueues = [SELECT Id, Name FROM Group  WHERE DeveloperName = :queueName AND Type = 'Queue' LIMIT 1];
         if (!agentQueues.isEmpty()) {
              List<GroupMember> queueMembers = [ SELECT UserOrGroupId FROM GroupMember WHERE GroupId = :agentQueues[0].Id AND UserOrGroupId = :currentUserId LIMIT 1 ];
        if (!queueMembers.isEmpty() && ReportMasterData.CR_Stage__c =='Agent') {
            System.debug('User is part of the queue');
            returnVal = 'Agent';
        } else {
            System.debug('User is NOT part of the queue');
        }
    } else {
        System.debug('Queue NOT found: ' + queueName);
    }
       return returnVal;  
    }

    @AuraEnabled
  public static string handleNextRole(string remarkVal,List<string> recId,string actionVal,string currentActor){
        system.debug('actionVal'+actionVal);
        system.debug('actionVal'+currentActor);
      string nextStage = null;
      string currentStage = null;
      string branchName;
      Id currentUserId = UserInfo.getUserId();
      string nextRoleId ;
      string userRole;
        list<CR_Branch_Report_Master__c> recordsToUpdate = new list<CR_Branch_Report_Master__c>();
    List< CR_Branch_Report_Master__c> rec = [SELECT Id,CR_Zonal_Head_Id__c,CR_Agent_Id__c,CR_Status__c,CR_Branch_Master__r.Name,CR_Stage__c,
                                         CR_National_Head_Remarks__c,CR_Zonal_Head_Remarks__c,CR_National_Head_Id__c,CR_Approved_Date__c FROM CR_Branch_Report_Master__c 
                                         WHERE Id IN :recId ]; 
        system.debug('rec'+Json.serialize(rec));
      map<string,string> branchData =  new map<string,string>();
        map<string,string> zonalMapping = new map<string,string>();
        List<Configuration__mdt> configurations = new List<Configuration__mdt>(); 
        Map<String,string> roleMapping = new Map<String,string>();
       User_Role__mdt   umtd = [SELECT Current_User__c, Next_User__c, Previous_User__c 
             FROM User_Role__mdt 
            WHERE Current_User__c =  :currentActor];
        if(umtd!= null && actionVal == 'Approved'){
            roleMapping.put(umtd.Current_User__c,umtd.Next_User__c);
            system.debug('roleMapping'+Json.serialize(roleMapping));
        }else if(umtd!= null && actionVal == 'Rejected') {
            roleMapping.put(umtd.Current_User__c,umtd.Previous_User__c);
        }
        if(roleMapping.get(umtd.Current_User__c) == 'Zonal Head'){
           configurations = [
            SELECT MasterLabel, Value__c, DeveloperName 
            FROM Configuration__mdt WHERE Mapping_Type__c = 'UserRole']; 
             
        }
        
        for (CR_Branch_Report_Master__c record : rec) {
            //branchData.put(record.id,record.CR_Branch_Master__r.Name);
            branchName = record.CR_Branch_Master__r.Name;
            system.debug('branchName'+branchName);
            //branchData.put()
            currentStage = record.CR_Stage__c;
            system.debug('currentStage'+currentStage);
            
            nextStage = roleMapping.get(currentStage);
            branchData.put(record.id,nextStage);
            system.debug('nextStage'+nextStage);
            if(nextStage == 'Zonal Head'){
                for(Configuration__mdt zonalRole :configurations)  {
                    List<String> branchList = zonalRole.Value__c.split(',');
                    system.debug('test');
                   // if(zonalRole.Value__c.contains(branchName) && !zonalMapping.containsKey(branchName)){
                   if(branchList.contains(branchName.trim()) && !zonalMapping.containsKey(branchName)){
                        zonalMapping.put(branchName,zonalRole.MasterLabel);
                        zonalMapping.put('AgentId',currentUserId);
                    }
                } 
            }
            system.debug('zonalMapping'+Json.serialize(zonalMapping));
             userRole = zonalMapping.isEmpty() ? nextStage : zonalMapping.get(branchName);
            system.debug('userRole '+userRole );
        }
         List<User> UserData = new List<User>();
        
          UserData = [SELECT Id,UserRole.Name,CR_Branch__c from user
                      WHERE UserRole.Name =:userRole  LIMIT 1 ];
      if(!UserData.isEmpty()){
        nextRoleId = UserData[0].Id;
        system.debug('nextStage'+nextStage);
      }
        
        for (CR_Branch_Report_Master__c dataToUpdate : rec) {
            if(dataToUpdate.CR_Stage__c == 'Agent'){
                system.debug('nextStage'+nextStage);
             dataToUpdate.CR_Stage__c = nextStage ;  
            dataToUpdate.CR_Status__c = 'Zonal Head Review';
            dataToUpdate.CR_Agent_Id__c = currentUserId;
            dataToUpdate.CR_Zonal_Head_Id__c = nextRoleId;
            
            } else if(currentStage == 'Zonal Head'){
                dataToUpdate.CR_Stage__c = nextStage ;
                
                if(actionVal == 'Approved'){
                dataToUpdate.CR_Status__c = 'National Head Review';
                dataToUpdate.CR_National_Head_Id__c = nextRoleId;
                }else{
                  dataToUpdate.CR_Status__c =  'Zonal Head Rejected';
                  dataToUpdate.CR_Zonal_Head_Remarks__c =  remarkVal;
                }
                
               
                
                
            }else if(dataToUpdate.CR_Stage__c == 'National Head' && currentActor == 'National Head' ){
                 dataToUpdate.CR_Stage__c = nextStage!= NUll ? nextStage :currentStage ;
                system.debug('dataToUpdate.CR_Stage__c'+dataToUpdate.CR_Stage__c);
                if(actionVal == 'Approved'){
                 dataToUpdate.CR_Status__c = actionVal;
                 dataToUpdate.CR_Approved_Date__c = system.today();
                    system.debug(' dataToUpdate.CR_Status__c'+ dataToUpdate.CR_Status__c);
                }else{
                    dataToUpdate.CR_Status__c = 'National Head Rejected';
                    dataToUpdate.CR_National_Head_Remarks__c = remarkVal;
                }
                 
                
            }
            recordsToUpdate.add(dataToUpdate);
            system.debug('recordsToUpdate'+Json.serialize(recordsToUpdate));
            
        }
        upsert  recordsToUpdate;
       
        return 'success';
    }
    @AuraEnabled
    public static Map<string,object> checklistReportVisibility(List<string> recId){
       
    Id currentUserId = UserInfo.getUserId();
        string roleType ;
    Map<string,object> resultMap = new Map<string,object>();
    User UserData = [SELECT Id,UserRole.Name ,CR_Branch__c from user
                      WHERE Id =:currentUserId LIMIT 1 ];
        if(UserData!=Null && UserData.UserRole.Name .contains('Zonal')){
            roleType = 'Zonal Head';
        }else {
             roleType = UserData.UserRole.Name;
        }
      
     
        resultMap.put('ReportVisibility',roleType);
        return resultMap;
    }
    @AuraEnabled
    public static map<string,object> sendBackToBranchMethod(string recId){
       Map<string,object> dataMap = new Map<string,Object>();
       Map<string,object>roleType = new Map<string,Object>();
         system.debug('recId'+recId);
        List<string> recordId = new list<string>();
        recordId.add(recId);
       roleType = checklistReportVisibility(recordId);
        //system.debug('recId'+recId[0]);
        dataMap.put('userRole',roleType.get('ReportVisibility'));
        system.debug(JSON.serialize(dataMap));
        CR_Branch_Report_Master__c branchData = [SELECT Id,CR_Branch_Master__r.Name,CR_Status__c,CR_Stage__c FROM CR_Branch_Report_Master__c  WHERE Id = :recId];
        dataMap.put('branch',branchData.CR_Branch_Master__r.Name);
        dataMap.put('status',branchData.CR_Status__c);
        dataMap.put('stage',branchData.CR_Stage__c);
        
       return dataMap;
        
    }
 
}