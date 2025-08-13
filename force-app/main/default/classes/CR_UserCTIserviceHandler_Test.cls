@isTest
public class CR_UserCTIserviceHandler_Test {
 @testSetup
    static void setupData() {
        DateTime dateNow = System.now();
        Date dateToday = dateNow.date();
        // Create test user with CTI_Port__c populated
        Profile p = [SELECT Id FROM Profile WHERE Name = 'System Administrator' LIMIT 1];
        User u = new User(
            Alias = 'tuser',
            Email = 'testuser@example.com',
            EmailEncodingKey = 'UTF-8',
            LastName = 'User',
            LanguageLocaleKey = 'en_US',
            LocaleSidKey = 'en_US',
            ProfileId = p.Id,
            TimeZoneSidKey = 'America/Los_Angeles',
            Username = 'testuser' + DateTime.now().getTime() + '@example.com',
            CTI_Port__c = '12345',
            CR_CTI_Services__c = Null
        );
        insert u;
    }
    @isTest
    static void testctiserviceupdate(){
        User testUser = [SELECT Id,CR_CTI_Services__c FROM User WHERE CTI_Port__c = '12345' LIMIT 1];
         Test.startTest();
        testUser.CR_CTI_Services__c = '26';
        Update testUser;
         Test.stopTest();
    }
}