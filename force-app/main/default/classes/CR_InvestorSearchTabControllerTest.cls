@isTest
public class CR_InvestorSearchTabControllerTest {

    static Id accId1;
    static Id accId2;
    static Id contactId1;
    static Id contactId2;
    static Id contactId3;
     static Id contactId4;
    

    @testSetup
    static void setupTestData() {
        Account acc = new Account(Name = 'Test Account', PAN__c = 'ABCDE1234F');
        insert acc;
        accId1 = acc.Id;

        Account acc2 = new Account(Name = 'Investor Account', PAN__c = 'ABCDE1235F');
        insert acc2;
        accId2 = acc2.Id;

        Contact contact1 = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'john.doe@example.com',
            Phone = '1234567890',
            CR_PAN__c = 'ABCDE1234F',
            AccountId = acc.Id
        );
        insert contact1;
        contactId1 = contact1.Id;

        Contact contact2 = new Contact(
            FirstName = 'Jane',
            LastName = 'Doe',
            Email = 'jane.doe@example.com',
            Phone = '0987654321',
            CR_PAN__c = 'ABCDE1235F',
            AccountId = acc2.Id
        );
        insert contact2;
        
           Contact contact3= new Contact(
            FirstName = 'Jane',
            LastName = 'Doe',
            Email = '',
            Phone = '',
            CR_PAN__c = 'ABCDE1235H'
           
        );
        insert contact3;
        contactId3 = contact3.Id;
        
           Contact contact4= new Contact(
            FirstName = 'Jane',
            LastName = 'Doe',
            Email = 'test@abc.com',
            Phone = '8687755439',
            CR_PAN__c = ''
            
        );
        insert contact4;
        contactId4 = contact4.Id;

        Case caseRecord = new Case(Subject = 'Test Case', Status = 'Open');
        insert caseRecord;

        CR_Branch_Master__c testBranch = new CR_Branch_Master__c(Name = 'Test Branch');
        insert testBranch;
 
        // Create a test Account for 'CRAMC Distributor'
        Account acc1 = new Account(
            Name = 'CRAMC Distributor',
            Type = 'Distributor'
        );
        insert acc1;

        // Create an existing Contact to test the "existing" path
        Contact existingContact = new Contact(
            LastName = 'Test User',
            Email = 'existing@example.com',
            Phone = '1234567890',
            AccountId = acc.Id,
            CR_ARN_Number__c = 'ARN123'
           
        );
        insert existingContact;
    }
    

    @isTest
    static void testSearchAccountByPAN_ExactMatch() {
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'John Doe', 'ABCDE1234F', '1234567890', 'john.doe@example.com'
        );
        Test.stopTest();

        //System.assertNotEquals(null, result.contactId);
        //System.assertNotEquals(null, result.accountId);
    }

    @isTest
    static void testSearchAccountByPAN_PAN_Email_Fallback() {
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'John Doe', 'ABCDE1234F', '0000000000', 'john.doe@example.com'
        );
        Test.stopTest();

        //System.assertNotEquals(null, result.contactId);
        //System.assertNotEquals(null, result.accountId);
    }

    @isTest
    static void testSearchAccountByPAN_PAN_Phone_Fallback() {
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'John Doe', 'ABCDE1234F', '1234567890', 'wrong.email@example.com'
        );
        Test.stopTest();

        //System.assertNotEquals(null, result.contactId);
        //System.assertNotEquals(null, result.accountId);
    }

    @isTest
    static void testSearchAccountByPAN_PAN_Name_Fallback() {
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'John Doe', 'ABCDE1234F', '0000000000', 'wrong.email@example.com'
        );
        Test.stopTest();

        //System.assertNotEquals(null, result.contactId);
        //System.assertNotEquals(null, result.accountId);
    }
     @isTest
    static void testSearchAccountByPAN() {
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'John Doe', 'ABCDE1234F', '0000000000', 'wrong.email@example.com'
        );
        Test.stopTest();

        //System.assertNotEquals(null, result.contactId);
        //System.assertNotEquals(null, result.accountId);
    }

    @isTest
    static void testSearchAccountByPAN_NoMatch() {
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'Random Name', 'WRONGPAN1234', '1111111111', 'notfound@example.com'
        );
        Test.stopTest();

        //System.assertEquals(null, result.contactId);
        //System.assertEquals(null, result.accountId);
    }

    @isTest
    static void testAddInvestorToCase() {
        Case caseRecord = [SELECT Id FROM Case LIMIT 1];
        Account investorAccount = [SELECT Id FROM Account WHERE PAN__c = 'ABCDE1235F' LIMIT 1];

        Test.startTest();
        String result = CR_InvestorSearchTabController.addInvestorToCase(caseRecord.Id, investorAccount.Id);
        Test.stopTest();

        System.assertEquals('Success', result);
    }

    @isTest
    static void testGetBranchByName() {
        Test.startTest();
        Id branchId = CR_InvestorSearchTabController.getBranchByName('Test Branch');
        Test.stopTest();

        System.assertNotEquals(null, branchId);
    }

    @isTest
    static void testGetRecordTypes() {
        Test.startTest();
        List<RecordType> recordTypes = CR_InvestorSearchTabController.getRecordTypes('Case');
        Test.stopTest();
        System.assert(recordTypes.size() > 0);
    }
      @isTest
    static void testPAN() {
          Account testAccount = new Account(Name = 'CRAMC Investor', Type = 'Investor');
        insert testAccount;
        Test.startTest();
        CR_InvestorSearchTabController.AccountAndContactResult result = CR_InvestorSearchTabController.searchAccountByPAN(
            'Random Name', 'ABCDE1235H', '', ''
        );
         CR_InvestorSearchTabController.AccountAndContactResult result1 = CR_InvestorSearchTabController.searchAccountByPAN(
            'Random Name', 'ABCDE1235P', '8687755439', 'test@abc.com'
        );
        CR_InvestorSearchTabController.getcontactOfDistributor(
            'Test User', 'ARN123','existing@example.com', '1234567890' 
        );
        Test.stopTest();

       
    }
}