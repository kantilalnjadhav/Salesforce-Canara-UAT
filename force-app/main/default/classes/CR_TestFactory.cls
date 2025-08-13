@isTest
public class CR_TestFactory {
    public static Account createAccount(String name) {
        Account acc = new Account(Name = name);
        insert acc;
        return acc;
    }

    public static Contact createContact(String firstName, String lastName, String email, Id accountId) {
        Contact con = new Contact(FirstName = firstName, LastName = lastName, Email = email, AccountId = accountId);
        insert con;
        return con;
    }

    public static Entitlement createEntitlement(String name, Id accountId) {
        Entitlement ent = new Entitlement(Name = name, AccountId = accountId);
        insert ent;
        return ent;
    }

    public static Case createCase(String origin, String suppliedEmail, Id accountId, Id contactId, Id entitlementId, String status, String subject) {
        Case caseRec = new Case(
            Origin = origin,
            SuppliedEmail = suppliedEmail,
            AccountId = accountId,
            ContactId = contactId,
            EntitlementId = entitlementId,
            Status = status,
            Subject = subject
        );
        insert caseRec;
        return caseRec;
    }

    public static User createUser(String firstName, String lastName, String email, String profileName, String roleName) {

        Profile profile = [SELECT Id FROM Profile WHERE Name = :profileName LIMIT 1];

        Id userRoleId = null;
        if (String.isNotBlank(roleName)) {
            UserRole role = [SELECT Id FROM UserRole WHERE Name LIKE :('%' + roleName + '%') LIMIT 1];
            userRoleId = role != null ? role.Id : null;
        }

        User user = new User(
            FirstName = firstName,
            LastName = lastName,
            Email = email,
            Username = email+'CentelonTestUser',
            Alias = firstName.substring(0, 3),
            TimeZoneSidKey = 'America/Los_Angeles',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            ProfileId = profile.Id,
            LanguageLocaleKey = 'en_US',
            CR_Branch__c = 'Kochi',
            UserRoleId = userRoleId
        );
    
        insert user;
        return user;
    }
}