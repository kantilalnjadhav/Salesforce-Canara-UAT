@isTest
public class CR_TaskHandlerTest {
    @testSetup
    static void setupTestData() {
        Case testCase = new Case(Status = 'Open', Subject = 'Test Case');
        insert testCase;
        List<Task> tasks = new List<Task>{
            new Task(WhatId = testCase.Id, Status = 'Not Started', Subject = 'Task 1'),
            new Task(WhatId = testCase.Id, Status = 'In Progress', Subject = 'Task 2')
        };
        insert tasks;
    }

    @isTest
    static void testCaseStatusUpdate() {
        Case testCase = [SELECT Id, Status FROM Case LIMIT 1];
        System.assertEquals('Open', testCase.Status);

        List<Task> tasks = [SELECT Id, Status FROM Task WHERE WhatId = :testCase.Id];
        System.assertEquals(2, tasks.size());

        for (Task t : tasks) {
            t.Status = 'Completed';
        }
        update tasks;

        Case updatedCase = [SELECT Id, Status FROM Case WHERE Id = :testCase.Id];
        System.assertEquals('Pending for Closure', updatedCase.Status);
    }
    @isTest
    static void testSendTaskUpdateNotifications() {
        Case testCase = [SELECT Id, Status FROM Case LIMIT 1];
        List<Task> tasks = [SELECT Id, Status, Subject, WhatId, OwnerId, Description FROM Task WHERE WhatId = :testCase.Id];

        Map<Id, Task> oldTaskMap = new Map<Id, Task>();
        for (Task t : tasks) {
            oldTaskMap.put(t.Id, t.clone(false, true, false, false));
        }

        for (Task t : tasks) {
            t.Status = 'Completed';
            t.Description = 'Task completed update';
        }
        update tasks;

        List<Task> updatedTasks = [SELECT Id, Status, Subject, WhatId, OwnerId, Description FROM Task WHERE WhatId = :testCase.Id];

        Test.startTest();
        CR_TaskHandler.sendTaskUpdateNotifications(updatedTasks, oldTaskMap);
        Test.stopTest();

        System.assertEquals(1, Limits.getEmailInvocations(), 'Expected email to be sent.');
    }
}