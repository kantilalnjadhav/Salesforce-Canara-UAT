global without sharing class CR_SurveyQuestionController  {
    
    @AuraEnabled
    global static String saveSurveyResponses(List<CR_Survey_Response__c> responses) {
        try {
            
            //responses[0].CR_Survey_Case_Response__r.CR_Status__c='Completed';
            CR_Survey_Case_Response__c cr = new CR_Survey_Case_Response__c(Id= responses[0].CR_Survey_Case_Response__c,CR_Status__c='Completed');
            insert responses;
            update cr;
            
        // Call average score calculation after successful update
          calculateAndUpdateAverageScore(cr.Id);

            return 'Survey responses saved successfully.';
        } catch (Exception e) {
            throw new AuraHandledException('Error saving survey responses: ' + e.getMessage());
        }
    }

    @AuraEnabled
global static Map<String, list<Object>> getSurveyStatusAndQuestions(String responseId) {
    Map<String, list<Object>> resultMap = new Map<String, list<Object>>();
    
    try {
        String surveyCaseResponseId = CR_Utility.DecodingUtility(responseId);
         CR_Survey_Case_Response__c surveyLink= new  CR_Survey_Case_Response__c ();
        if (surveyCaseResponseId !='') {
            list <string> Resids= new list<string>();
            Resids.add(surveyCaseResponseId);
            resultMap.put('ID', Resids); 
        
     surveyLink = [
            SELECT Id, CR_Status__c, CR_Survey_Type__c 
            FROM CR_Survey_Case_Response__c 
            WHERE Id = :surveyCaseResponseId 
            LIMIT 1
        ];
            list <string> status= new list<string>();
            status.add(surveyLink.CR_Status__c);
           resultMap.put('status', status); 
        }

        if (surveyLink != null && surveyLink.CR_Survey_Type__c!='') {
            List<CR_Survey_Questions__c> questions = [
                SELECT Id, CR_Question__c, CR_Option__c, CR_Answer_Type__c, CR_Total__c, 
                       CR_Survey_Type__c, CR_Active__c, CR_order__c
                FROM CR_Survey_Questions__c
                WHERE CR_Survey_Type__c = :surveyLink.CR_Survey_Type__c
                  AND CR_Active__c = true
                ORDER BY CR_order__c ASC
            ];
            resultMap.put('questions', questions);
       
        }
        return resultMap;

    } catch (Exception e) {
        throw new AuraHandledException('Error fetching survey data: ' + e.getMessage());
    }
}
 public static void calculateAndUpdateAverageScore(Id surveyCaseResponseId) {
        // Get all related Survey_Response__c records excluding Text
        List<CR_Survey_Response__c> responses = [
            SELECT Id,CR_Answer__c,CR_Answer_Type__c,CR_Total_Score__c
            FROM CR_Survey_Response__c
            WHERE CR_Survey_Case_Response__c= :surveyCaseResponseId
            AND CR_Answer_Type__c != 'Text'
           
        ];

        Decimal totalScore = 0;
        Decimal count = 0;
        Decimal average=0;

        for (CR_Survey_Response__c response : responses) {
            totalScore += decimal.valueof(response.CR_Answer__c);
            count+=response.CR_Total_Score__c;
           
        }
      average =  (totalScore / count)*100 ;
         // Update the Survey_Case_Response__c record with the new average
        CR_Survey_Case_Response__c scrToUpdate = new CR_Survey_Case_Response__c(
            Id = surveyCaseResponseId,
           	CR_Average_Score__c= average
        );

        update scrToUpdate;
    }
    
}