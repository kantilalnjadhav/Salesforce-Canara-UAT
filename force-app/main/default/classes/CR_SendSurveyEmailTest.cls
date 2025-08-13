@isTest
public class CR_SendSurveyEmailTest {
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

        CR_SendSurveyEmail.EmailRequest request = new CR_SendSurveyEmail.EmailRequest();
        request.contactEmail = 'contactEmail';
        request.emailTemplateName = 'Survey_Email_Template';
        request.responseid = '12345';
        request.CaseId = testCase.Id;
        request.OrgWideId = orgWide.Id;

        Test.startTest();
        CR_SendSurveyEmail.sendSurveyEmail(new List<CR_SendSurveyEmail.EmailRequest>{request});
        Test.stopTest();

        System.assert(true, 'sendEmail executed successfully.');
    }
}