@isTest
public class CR_TriggerUtilityTest {
    @isTest
    static void testIsTriggerActive_True() {
        Test.startTest();
        Boolean isActive = CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_CR_TAT_FieldsUpdate');
        Test.stopTest();
        System.assert(isActive, 'The trigger should be active for an existing active configuration.');
    }

    @isTest
    static void testIsTriggerActive_False() {
        Test.startTest();
        Boolean isActive = CR_TriggerUtility.isTriggerActive('CR_CaseTrigger_AfterUpdate_test');
        Test.stopTest();
        System.assert(!isActive, 'The trigger should be inactive for an existing inactive configuration.');
    }

    @isTest
    static void testIsTriggerActive_NoConfig() {
        Test.startTest();
        Boolean isActive = CR_TriggerUtility.isTriggerActive('NonExistentTrigger');
        Test.stopTest();
    }
}