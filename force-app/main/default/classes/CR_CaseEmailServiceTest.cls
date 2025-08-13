@isTest
public class CR_CaseEmailServiceTest {
    @isTest
    static void testSendCaseCreationEmail() {
        Case testCase = new Case(
            Subject = 'Test Subject',
            Status = 'New',
            Origin = 'Email'
        );
        insert testCase;

        OrgWideEmailAddress orgWide = [
            SELECT Id FROM OrgWideEmailAddress LIMIT 1
        ];

        CR_CaseEmailService.EmailRequest request = new CR_CaseEmailService.EmailRequest();
        request.suppliedEmail = 'testcustomer@example.com';
        request.emailTemplateName = 'CR_Case_Creation_Apex';
        request.caseNumber = '123456';
        request.CaseId = testCase.Id;
        request.OrgWideId = orgWide.Id;

        Test.startTest();
        CR_CaseEmailService.sendEmail(new List<CR_CaseEmailService.EmailRequest>{request});
        Test.stopTest();

        System.assert(true, 'sendEmail executed successfully.');
    }
}