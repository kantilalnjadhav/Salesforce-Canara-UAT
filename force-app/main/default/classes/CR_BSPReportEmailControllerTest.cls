@istest
public class CR_BSPReportEmailControllerTest {
   @istest
    public static void sendEmailTest(){
         CR_Branch_Master__c branchMaster = new CR_Branch_Master__c(
            Name = 'Kochi'
        );
        Insert branchMaster;
        CR_Branch_Report_Master__c report = new CR_Branch_Report_Master__c(
            Name = 'Test Report',
            CR_Status__c = 'Pending',
            CR_Stage__c = 'Agent',
           CR_Branch_Master__c = branchMaster.Id,
            CR_Zonal_Head_Remarks__c = 'Test',
            CR_National_Head_Remarks__c = 'Test',
            CR_Approved_Date__c = system.today(),
            CR_Month__c='test',
            CR_Year__c='2025'
            
        );
        insert report;
        CR_Branch_Checklist__c checklist= new CR_Branch_Checklist__c(
             CR_Question__c='test question',
            CR_Answer__c='sample data',
            CR_Branch_Report_Master__c=report.id
        );
        insert checklist;
        list<string> toAddress= new  list<string>();
        toAddress.add('acd@fgh.com');
        list<string> selectedIds= new  list<string>();
        selectedIds.add(report.id);
        list<string> selectedIds1= new  list<string>();
        list<string> toAddress2= new  list<string>();
        //toAddress.add('acd@fghcom');
        Test.startTest();
        CR_BSPReportEmailController.sendEmail(toAddress, 'testbody', 'test body', selectedIds);
        //CR_BSPReportEmailController.sendEmail(toAddress2, 'testbody', 'test body', selectedIds1);
        try{
         CR_BSPReportEmailController.sendEmail(toAddress, '', '', selectedIds1);
             
        } catch (AuraHandledException e) {
             }
        Test.stopTest();
    }
    @istest
    public static void sendEmailTestErrorHandling(){
             CR_Branch_Master__c branchMaster = new CR_Branch_Master__c(
            Name = 'Kochi'
        );
        Insert branchMaster;
        CR_Branch_Report_Master__c report = new CR_Branch_Report_Master__c(
            Name = 'Test Report',
            CR_Status__c = 'Pending',
            CR_Stage__c = 'Agent',
           CR_Branch_Master__c = branchMaster.Id,
            CR_Zonal_Head_Remarks__c = 'Test',
            CR_National_Head_Remarks__c = 'Test',
            CR_Approved_Date__c = system.today()
           );
        insert report;
         list<string> selectedIds1= new  list<string>();
        selectedIds1.add(report.id);
        list<string> toAddress2= new  list<string>();
        toAddress2.add('acd@fghcom');
        Test.startTest();
     try{
          CR_BSPReportEmailController.sendEmail(toAddress2, 'testbody', 'test body', selectedIds1);
        } catch (AuraHandledException e) {
             }
        Test.stopTest();
    }

}