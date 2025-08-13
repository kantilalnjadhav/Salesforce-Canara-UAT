public class CR_BranchChecklist {
@AuraEnabled
public static List<QuestionWrapper> generateCheckList(string recId){
List<QuestionWrapper> wrappers = new List<QuestionWrapper>();
Map<string,object> selectedOptions =  new Map<string,object>();
map<string,object> addedRemarks = new map<string,object>();
List<CR_Branch_Checklist_Question__mdt> metaList = new List<CR_Branch_Checklist_Question__mdt>();  
metaList= [SELECT Id,Active__c,Options__c,Question__c,DeveloperName FROM CR_Branch_Checklist_Question__mdt
                                           Where Active__c = true ORDER BY DeveloperName ASC];
//Get Data from Branch checklist object
List<CR_Branch_Checklist__c> checklistData = new  List<CR_Branch_Checklist__c>();
//string userId = UserInfo.getUserId();
checklistData = [SELECT Id,CR_Answer__c,CR_Metadata_Serial_Number__c,CR_Question__c,CR_Branch_Report_Master__c,CR_Remarks__c FROM CR_Branch_Checklist__c where CR_Branch_Report_Master__c = :recId
                 ];
    for(CR_Branch_Checklist__c checkAnswers : checklistData){
        selectedOptions.put(checkAnswers.CR_Metadata_Serial_Number__c,checkAnswers.CR_Answer__c);
        addedRemarks.put(checkAnswers.CR_Metadata_Serial_Number__c,checkAnswers.CR_Remarks__c);
       
    }
    system.debug('selectedOptions'+Json.serialize(selectedOptions));
    
//Build wrapper
    
for(CR_Branch_Checklist_Question__mdt dataList : metaList){
    QuestionWrapper dataWrapper = new QuestionWrapper();  
    dataWrapper.questionId = dataList.DeveloperName;
    dataWrapper.question = dataList.Question__c;
    dataWrapper.options = dataList.Options__c.split(';'); 

    if (selectedOptions.containsKey(dataList.DeveloperName)) {
    dataWrapper.selectedOption = (string)selectedOptions.get(dataList.DeveloperName);
     datawrapper.remarks = (string)addedRemarks.get(dataList.DeveloperName);
      //datawrapper.showRemarks = (string)addedRemarks.get(dataList.DeveloperName);
      }

wrappers.add(dataWrapper);
}
    system.debug('responsewrapper'+json.serialize(wrappers));
 return wrappers;


}
    
    public class QuestionWrapper {
        @AuraEnabled 
        public String questionId;
        @AuraEnabled 
        public String question;
        @AuraEnabled 
        public List<String> options;
        @AuraEnabled 
        public String selectedOption;
        @AuraEnabled
        public string checklistId;
        @AuraEnabled
        public string remarks;
        
        
    }
    //Save response
 @AuraEnabled
    public static void saveResponse(String responseString,string recId){
      /*  system.debug('wrapperval'+json.serialize(responseWrapper));
        if (responseWrapper == null) {
        System.debug('Error: responseWrapper is null');
        return;
    }*/
        system.debug('line 60' +Json.serialize(responseString));
 
        List<QuestionWrapper> responseWrapper;
        responseWrapper = (List<QuestionWrapper>) JSON.deserialize(responseString, List<QuestionWrapper>.class);
        system.debug('responseWrapper'+Json.serialize(responseWrapper));
       Map<String, CR_Branch_Checklist__c> existingDataMap = new Map<String, CR_Branch_Checklist__c>();
       List<CR_Branch_Checklist__c> existingData = [SELECT Id, CR_Metadata_Serial_Number__c, CR_Answer__c,CR_Question__c,CR_Branch_Report_Master__c,CR_Remarks__c FROM CR_Branch_Checklist__c where CR_Branch_Report_Master__c = :recId];
        system.debug('line 65');
        for (CR_Branch_Checklist__c record : existingData) {
        existingDataMap.put(record.CR_Metadata_Serial_Number__c, record);
    	}
        system.debug('responseWrapper is having value');
        List<sobject> recordsToUpsert = new List<sobject>();
         for (QuestionWrapper wrapper : responseWrapper) {
             if(wrapper.questionId!= null){
                  System.debug('Processing question with ID: ' + wrapper.questionId);
        			if (existingDataMap.containsKey(wrapper.questionId)) {
            			// Update existing record
            			CR_Branch_Checklist__c existingRecord = existingDataMap.get(wrapper.questionId);
            			existingRecord.CR_Answer__c = wrapper.selectedOption;
                        existingRecord.CR_Remarks__c = wrapper.remarks;
            			recordsToUpsert.add(existingRecord);
                     	System.debug('Updating existing record: ' + JSON.serialize(existingRecord));
        			} else {
            			// Create new record
            			CR_Branch_Checklist__c newRecord = new CR_Branch_Checklist__c();
            			newRecord.CR_Question__c = wrapper.question;
            			newRecord.CR_Answer__c = wrapper.selectedOption;
                        newRecord.CR_Remarks__c = wrapper.remarks;
            			newRecord.CR_Metadata_Serial_Number__c = wrapper.questionId;
                        newRecord.CR_Branch_Report_Master__c = recId;
            			recordsToUpsert.add(newRecord);
                    	System.debug('Creating new record: ' + JSON.serialize(newRecord));
        				}
            		 }
             else {
            System.debug('Skipping wrapper with null questionId: ' + JSON.serialize(wrapper));
                   }
             }
         if (!recordsToUpsert.isEmpty()) {
        upsert recordsToUpsert;
         }
        List<string> checklistRecId = new List<string>();
        checklistRecId.add(recId);
       string resVal =  CR_RoleBasedSharing.handleNextRole(null,checklistRecId,'Approved','Agent');
        system.debug('resVal'+resVal);
       CR_Branch_Report_Master__c reportMaster = [SELECT id,CR_Checklist_Submission_Date__c FROM CR_Branch_Report_Master__c WHERE Id = :recId LIMIT 1];
        if(reportMaster != Null){
            reportMaster.CR_Checklist_Submission_Date__c = System.today();
        }
        upsert reportMaster;
}
    @AuraEnabled
    public static string getStage(Id recId) {
        system.debug('recordId '+recId);
        //CR_Branch_Report_Master__c record = [SELECT Id, CR_Stage__c FROM CR_Branch_Report_Master__c WHERE Id = :recordId ];
        CR_Branch_Report_Master__c ReportMasterData = [SELECT Id,CR_Zonal_Head_Id__c,CR_Agent_Id__c,CR_Status__c,CR_Branch_Master__r.Name,CR_Stage__c FROM CR_Branch_Report_Master__c Where Id = :recId Limit 1];
        system.debug(ReportMasterData.CR_Stage__c);
        return ReportMasterData.CR_Stage__c;
    }
    
    	 @AuraEnabled
    public static void unblockRecord(Id recordId) {
        system.debug('recordId '+recordId);
        CR_Branch_Report_Master__c record = [SELECT Id, CR_Stage__c FROM CR_Branch_Report_Master__c WHERE Id = :recordId ];
        
        record.CR_Stage__c = 'Agent'; 
        update record;
    }
   

}