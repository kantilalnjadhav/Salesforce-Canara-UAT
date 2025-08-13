@istest
public class CR_SurveyQuestionControllerTest {
     @isTest
   public static void testSaveSurveyResponses() {
        // Step 1: Create necessary records
        CR_Survey_Case_Response__c caseResponse = new CR_Survey_Case_Response__c(
          
            CR_Status__c = 'NotStarted',
            CR_Survey_Type__c = 'Branch'
        );
        insert caseResponse;
            // Step 2: Create a survey response record
      CR_Survey_Questions__c q = new CR_Survey_Questions__c(
          
          CR_Question__c='test',
          CR_Answer_Type__c='Rating in star',
          CR_Total__c=5
          
        );
       insert q;
        // Step 2: Create a survey response record
        CR_Survey_Response__c response = new CR_Survey_Response__c(
            	CR_Survey_Question__c=q.id,
            CR_Survey_Case_Response__c = caseResponse.Id,
            CR_Answer_Type__c='Rating in star',
            CR_Answer__c = '5'
        );

        List<CR_Survey_Response__c> responses = new List<CR_Survey_Response__c> { response };

        // Step 3: Call the method
        Test.startTest();
        String result = CR_SurveyQuestionController.saveSurveyResponses(responses);
        Test.stopTest();

        
    }
    @isTest
    public static void testGetSurveyStatusAndQuestions() {
        // Step 1: Create test data

        // Create a test Survey Case Response
        CR_Survey_Case_Response__c caseResponse = new CR_Survey_Case_Response__c(
          
            CR_Status__c = 'NotStarted',
            CR_Survey_Type__c = 'Branch'
        );
        insert caseResponse;

        // Create a few survey questions related to the same survey type
        List<CR_Survey_Questions__c> questions = new List<CR_Survey_Questions__c>();
        for (Integer i = 0; i < 2; i++) {
            questions.add(new CR_Survey_Questions__c(
                CR_Question__c = 'Question ' + i,
                CR_Option__c = 'Option A;Option B',
                CR_Answer_Type__c = 'Text',
                CR_Total__c = 10,
                CR_Survey_Type__c = 'Branch',
                CR_Active__c = true,
                CR_order__c = i + 1
            ));
        }
        insert questions;
 String encodedURLParams = CR_Utility.EncodingUtility(caseResponse.Id) ;
        // Step 2: Encode the caseResponse Id (simulate the decoding utility)
        String encodedId = encodedURLParams; // In real test, you might simulate the encoded value

        Test.startTest();
        Map<String, List<Object>> result = CR_SurveyQuestionController.getSurveyStatusAndQuestions(encodedId);
        Test.stopTest();

  
    }

}