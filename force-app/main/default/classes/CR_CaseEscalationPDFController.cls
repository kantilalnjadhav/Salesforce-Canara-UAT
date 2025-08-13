public with sharing class CR_CaseEscalationPDFController {
    public List<CaseWrapper> caseList { get; set; }
    public String reportType { get; set; }

    public String getReportTitle() {
        if (String.isBlank(reportType)) return 'Case Escalation Report';
        if (reportType == 'Approaching') return 'Cases Approaching Escalation';
        if (reportType == 'Zonal') return 'Escalated to Zonal Head';
        if (reportType == 'National') return 'Escalated to National Head';
        return 'Case Escalation Report';
    }

    public CR_CaseEscalationPDFController() {
        caseList = new List<CaseWrapper>();

        String caseIdsParam = ApexPages.currentPage().getParameters().get('caseIds');
        reportType = ApexPages.currentPage().getParameters().get('reportType');

        if (!String.isBlank(caseIdsParam)) {
            List<Id> caseIds = new List<Id>();
            for (String idStr : caseIdsParam.split(',')) {
                if (!String.isBlank(idStr)) {
                    caseIds.add(Id.valueOf(idStr.trim()));
                }
            }

            if (!caseIds.isEmpty()) {
                List<Case> cases = [
                    SELECT Id, CaseNumber, Subject, CR_Aging_In_Days__c, Owner.Name
                    FROM Case
                    WHERE Id IN :caseIds
                ];

                for (Case c : cases) {
                    caseList.add(new CaseWrapper(
                        c.CaseNumber,
                        c.Subject,
                        String.valueOf(c.CR_Aging_In_Days__c),
                        c.Owner != null ? c.Owner.Name : '',
                        URL.getOrgDomainUrl().toExternalForm() + '/lightning/r/Case/' + c.Id + '/view'
                    ));
                }
            }
        }
    }

    public class CaseWrapper {
        public String caseNumber { get; set; }
        public String subject { get; set; }
        public String aging { get; set; }
        public String owner { get; set; }
        public String link { get; set; }

        public CaseWrapper(String caseNumber, String subject, String aging, String owner, String link) {
            this.caseNumber = caseNumber;
            this.subject = subject;
            this.aging = aging;
            this.owner = owner;
            this.link = link;
        }
    }
}