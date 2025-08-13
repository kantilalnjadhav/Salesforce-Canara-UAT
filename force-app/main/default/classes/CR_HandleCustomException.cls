public class CR_HandleCustomException extends Exception {
    
    public static void LogException(Exception e, String relatedToId) {
        if (e == null) {
            System.debug('Error: Exception object is null.');
            return;
        }

        String className = 'UnknownClass';
        String methodName = 'UnknownMethod';
        String stackTrace = e.getStackTraceString();
        String exceptionMessage = String.isNotBlank(e.getMessage()) ? e.getMessage() : 'Unknown';
        String exceptionType = String.isNotBlank(e.getTypeName()) ? e.getTypeName() : 'Unknown';
        Integer lineNumber = e.getLineNumber();
        String relatedId = String.isNotBlank(relatedToId) ? relatedToId : 'Unknown';

        try {
            // Extract class and method name safely
            if (String.isNotBlank(stackTrace)) {
                String[] stackTraceParts = stackTrace.split('\n');
                if (!stackTraceParts.isEmpty()) {
                    String[] classMethodParts = stackTraceParts[0].split(':');
                    if (!classMethodParts.isEmpty() && classMethodParts[0].contains('.')) {
                        String[] classParts = classMethodParts[0].split('\\.');
                        className = classParts.size() > 1 ? classParts[1] : className;
                        methodName = classParts.size() > 2 ? classParts[2] : methodName;
                    }
                }
            }

            // Capture governor limits safely
            List<String> governorLimits = new List<String>{
                '1. SOQL Queries Used / Allowed: ' + Limits.getQueries() + '/' + Limits.getLimitQueries(),
                '2. Records Queried / Allowed: ' + Limits.getDmlRows() + '/' + Limits.getLimitDmlRows(),
                '3. DML Statements Used / Allowed: ' + Limits.getDmlStatements() + '/' + Limits.getLimitDmlStatements(),
                '4. CPU Time Used (ms) / Allowed (ms): ' + Limits.getCpuTime() + '/' + Limits.getLimitCpuTime()
            };

            // Fetch Record Type ID for 'Error Logs' using Schema API (No SOQL)
            Id recordTypeId =  CR_System_Log__c.sObjectType.getDescribe().getRecordTypeInfosByName().get('Error Logs').getRecordTypeId();

            // Create log record
            CR_System_Log__c logEntry = new CR_System_Log__c(
                RecordTypeId = recordTypeId, // Set record type
                RecordId__c = relatedId,
                Govt_Limit_in_Executing_Code__c = String.join(governorLimits, '\n'),
                Exception_Message__c = exceptionMessage,
                Exception_Type__c = exceptionType,
                Line_Number__c = lineNumber,
                StackTrace__c = stackTrace,
                MethodName__c = methodName,
                ClassName__c = className
            );

            // Insert the log record (failsafe)
            Database.insert(logEntry, false);

        } catch (Exception logError) {
            System.debug('Error logging exception: ' + logError.getMessage());

            // If logging fails, insert a minimal error record
            try {
                CR_System_Log__c fallbackLog = new CR_System_Log__c(
                    Exception_Message__c = 'Failed to log exception: ' + logError.getMessage(),
                    StackTrace__c = 'Original Exception: ' + exceptionMessage
                );
                Database.insert(fallbackLog, false);

            } catch (Exception fatalError) {
                System.debug('Critical Error: Could not log exception at all. ' + fatalError.getMessage());
            }
        }
    }
}