@isTest
private class CR_CaseEscalationPDFControllerTest {

    @isTest
    static void testWithValidCase() {

        User u = new User(
            FirstName = 'Test',
            LastName = 'User',
            Alias = 'tusr',
            Email = 'testuser@example.com',
            Username = 'testuser' + DateTime.now().getTime() + '@test.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US'
        );
        insert u;


        Case c = new Case(
            Subject = 'Test Subject',
            OwnerId = u.Id,
            CR_Aging_In_Days__c = 3
        );
        insert c;

        Test.setCurrentPage(Page.CR_Case_Escalation_PDF); 
        ApexPages.currentPage().getParameters().put('caseIds', c.Id);
        ApexPages.currentPage().getParameters().put('reportType', 'National');

        CR_CaseEscalationPDFController controller = new CR_CaseEscalationPDFController();

        System.assertEquals(1, controller.caseList.size());
        System.assertEquals('Escalated to National Head', controller.getReportTitle());
    }

    @isTest
    static void testWithNoCaseIds() {

        Test.setCurrentPage(Page.CR_Case_Escalation_PDF); 
        ApexPages.currentPage().getParameters().put('caseIds', '');
        ApexPages.currentPage().getParameters().put('reportType', '');


        CR_CaseEscalationPDFController controller = new CR_CaseEscalationPDFController();


        System.assertEquals(0, controller.caseList.size());
        System.assertEquals('Case Escalation Report', controller.getReportTitle());
    }
}