@isTest
public class CR_CreateBranchReportMasterTest {
   @TestSetup
static void Datasetup()
{
      UserRole Agent = new UserRole(
            Name = 'Agent',
            DeveloperName = 'Agent_Test'
        );
        Insert Agent;
        // Setup test data
        User testUser = new User(
            Username = 'testuser@cramc.com',
            Alias = 'tuser',
            Email = 'testuser@cramc.com',
            ProfileId = [SELECT Id FROM Profile WHERE Name = 'Standard User' LIMIT 1].Id,
            TimeZoneSidKey = 'America/Los_Angeles', // Use a valid time zone ID
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            FirstName = 'abc',
            LastName = 'bcd',
            UserRoleId = Agent .Id,
            CR_Branch__c = 'Kochi'
        );
        insert testUser;
}

    @isTest
    static void testExecute() {
       
        // Test setup
        String queueName = 'Kochi Agent Queue';
        String branchName = 'Kochi';
        String email = 'zonal.head@example.com';
        System.runAs(new User(Id = UserInfo.getUserId())) {
        Group queue = new Group(Name = queueName, Type = 'Queue', DeveloperName = 'Kochi_Agent_Queue');
        insert queue;

        GroupMember member = new GroupMember(GroupId = queue.Id, UserOrGroupId = UserInfo.getUserId());
        insert member;
    }

        User zonalHead = [SELECT Id FROM User WHERE Username = :UserInfo.getUserName()];
        CR_Branch_Master__c branchMaster = new CR_Branch_Master__c(Name = branchName);
    insert branchMaster;

        // Execute test
        Test.startTest();
        CR_CreateBranchReportMaster scheduler = new CR_CreateBranchReportMaster();
        scheduler.execute(null);
        Test.stopTest();

        // Assertions
        List<CR_Branch_Report_Master__c> reports = [
            SELECT Id, Name, OwnerId, CR_Branch_Master__c, CR_Status__c
            FROM CR_Branch_Report_Master__c
            WHERE Name LIKE :('Branch Report for ' + branchName + '%')
        ];

        Group branchQueue = [SELECT Id FROM Group WHERE Name = :queueName LIMIT 1];
    }

    @isTest
    static void testEmailNotification() {
        // Test setup
        String queueName = 'Kochi Agent Queue';
        String branchName = 'Kochi';

        System.runAs(new User(Id = UserInfo.getUserId())) {
            Group queue = new Group(Name = queueName, Type = 'Queue', DeveloperName = 'Kochi_Agent_Queue');
            insert queue;

            GroupMember member = new GroupMember(GroupId = queue.Id, UserOrGroupId = UserInfo.getUserId());
            insert member;
        }

        CR_Branch_Master__c branchMaster = new CR_Branch_Master__c(Name = branchName);
        insert branchMaster;

        User zonalHead = [SELECT Id FROM User WHERE Username = :UserInfo.getUserName()];

        // Execute
        Test.startTest();
        CR_CreateBranchReportMaster scheduler = new CR_CreateBranchReportMaster();
        scheduler.execute(null);
        Test.stopTest();

    }

    @isTest
    static void testBranchWithoutQueue() {
        // Test setup for a branch without a corresponding queue
        String branchName = 'Alappuzha';

        insert new CR_Branch_Master__c(Name = branchName);
        Test.startTest();
        CR_CreateBranchReportMaster scheduler = new CR_CreateBranchReportMaster();
        scheduler.execute(null);
        Test.stopTest();

        // Assert no branch report was created
        List<CR_Branch_Report_Master__c> reports = [
            SELECT Id FROM CR_Branch_Report_Master__c WHERE Name LIKE :('Branch Report for ' + branchName + '%')
        ];
        System.assertEquals(0, reports.size(), 'No branch report should be created for branches without a queue.');
    }
     @isTest
    static void testGetMonthName() {
        
        System.assertEquals('December', CR_CreateBranchReportMaster.getMonthName(12), 'Expected December for month 12');
        System.assertEquals('Unknown', CR_CreateBranchReportMaster.getMonthName(0), 'Expected Unknown for invalid month 0');
        System.assertEquals('Unknown', CR_CreateBranchReportMaster.getMonthName(13), 'Expected Unknown for invalid month 13');
    }
   
    @isTest
    static void testSendEmailToQueueAgents() {
        Group queue;
        
        user testUser = [SELECT ID FROM USER WHERE Username = 'testuser@cramc.com' ];
        System.runAs(new User(Id = UserInfo.getUserId())) {
        queue = new Group(Name = 'Kochi Agent Queue', Type = 'Queue', DeveloperName = 'Kochi_Agent_Queue');
        insert queue;

        GroupMember member = new GroupMember(GroupId = queue.Id, UserOrGroupId = UserInfo.getUserId());
        insert member;
    }

        // Create branch masters
        CR_Branch_Master__c branch1 = new CR_Branch_Master__c(Name = 'Branch1');
        CR_Branch_Master__c branch2 = new CR_Branch_Master__c(Name = 'Branch2');
        insert new List<CR_Branch_Master__c>{ branch1, branch2 };

        // Create a CR_Branch_Report_Master__c record
        CR_Branch_Report_Master__c testReport = new CR_Branch_Report_Master__c(
            Name = 'Branch Report for Branch1 -- January 2025',
            CR_Branch_Master__c = branch1.Id,
            CR_Status__c = 'Pending',
            CR_Zonal_Head_Id__c = testUser.Id,
            OwnerId = testUser.Id,
            CR_Month__c = 'January',
            CR_Stage__c = 'Agent',
            CR_Year__c = '2025'
        );
        insert testReport;
      /*  CR_Branch_Checklist__c checklist = new CR_Branch_Checklist__c();
                    checklist.CR_Branch_Report_Master__c = testReport.Id;
                    checklist.CR_Question__c = 'ttetette';
                    checklist.CR_Metadata_Serial_Number__c = '00';
                    checklist.CR_Answer__c = 'test';
        Insert checklist;
      List<CR_Branch_Checklist__c> test = new List<CR_Branch_Checklist__c>();
        test.add(checklist); */
        List<CR_Branch_Report_Master__c> reports = new List<CR_Branch_Report_Master__c> ();
        reports.add(testReport);
        Test.startTest();
        CR_CreateBranchReportMaster.sendEmailToQueueAgents(queue.Id, testReport);
        CR_CreateBranchReportMaster.createBranchChecklists(reports);
        Integer emailInvocations = Limits.getEmailInvocations();

        Test.stopTest();
    }
    
}