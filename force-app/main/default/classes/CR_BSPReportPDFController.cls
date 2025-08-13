public class CR_BSPReportPDFController {
    public List<checklistDataWrapper> checklistData { get; set; }
    public CR_Branch_Report_Master__c branchReportRecord { get; set; }
    public String branchName { get; set; }

    public CR_BSPReportPDFController() {
        checklistData = new List<checklistDataWrapper>(); // Initialize list

        String recordId = ApexPages.CurrentPage().getParameters().get('Id');
        if (recordId != null) {
            try {
                // Fetch branch report record
                branchReportRecord = [
                    SELECT Id, Name, CR_Branch_Master__r.Name, CR_Month__c, CR_Year__c 
                    FROM CR_Branch_Report_Master__c 
                    WHERE Id = :recordId 
                    LIMIT 1
                ];
                branchName = branchReportRecord.CR_Branch_Master__r.Name;

                // Fetch branch checklist data
                List<CR_Branch_Checklist__c> branchCheckList = [
                    SELECT Id, Name, CR_Metadata_Serial_Number__c, CR_Question__c, CR_Answer__c,CR_Remarks__c 
                    FROM CR_Branch_Checklist__c 
                    WHERE CR_Branch_Report_Master__c = :recordId
                ];
                
                // Populate checklistData list
                for (CR_Branch_Checklist__c bc : branchCheckList) {
                    checklistData.add(new checklistDataWrapper(bc.CR_Question__c, bc.CR_Answer__c,bc.CR_Remarks__c));
                }
            } catch (Exception e) {
                //CR_HandleCustomException.LogException(e,null);
                System.debug('Error fetching records: ' + e.getMessage());
            }
        }
    }

    public class checklistDataWrapper {
        public String Question { get; set; }
        public String Answer { get; set; }
        public String Remarks { get; set; }

        public checklistDataWrapper(String q, String a,String r) {
            this.Question = q;
            this.Answer = a;
            this.Remarks = r;
        }
    }
}