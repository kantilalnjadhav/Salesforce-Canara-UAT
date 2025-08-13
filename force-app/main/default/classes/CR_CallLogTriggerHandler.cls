public class CR_CallLogTriggerHandler {
    public static void handleInsert(List<CR_Call_Log__c> newList) {
        try {
            System.debug(':::::CR_CallLogTriggerHandler.handleInsert::::::');
            Id bhId = [SELECT Id,name FROM BusinessHours Where Name ='Call Center Agent' LIMIT 1].Id;
            for(CR_Call_Log__c cl : newList){
                if(cl.CallStartTime__c != null){
                    cl.Business_Hours__c = (BusinessHours.isWithin(bhId, cl.CallStartTime__c))? 'Within Business Hours':'Outside Business Hours';
                }  
            }

        }catch (Exception e) {
            System.debug('Error: ' + e.getMessage() + e.getStackTraceString());
            CR_HandleCustomException.LogException(e, null);
        }
    }
}