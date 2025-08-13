public class CR_ForTestingChecklist {
    @InvocableMethod
    public static void testchecklist(){
        string searchval = 'February';
       List< CR_Branch_Report_Master__c> test = [Select id from CR_Branch_Report_Master__c where Name LIKE :('%' +searchval+ '%')];
        if(test!= null){
            delete test ;
        }
         CR_CreateBranchReportMaster reportJob = new CR_CreateBranchReportMaster();
        reportJob.execute(null);
                         
    }

}