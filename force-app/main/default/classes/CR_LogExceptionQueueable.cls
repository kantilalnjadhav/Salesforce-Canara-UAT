public class CR_LogExceptionQueueable implements Queueable {
    private String className;
    private String methodName;
    private String stackTrace;
    private String exceptionMessage;
    private String exceptionType;
    private Integer lineNumber;
    private String relatedToId;
    
    public CR_LogExceptionQueueable(String className ,String methodName, String stackTrace, String exceptionMessage, String exceptionType, Integer lineNumber, String relatedToId) {
        this.className = className;
        this.methodName = methodName;
        this.stackTrace = stackTrace;
        this.exceptionMessage = exceptionMessage;
        this.exceptionType = exceptionType;
        this.lineNumber = lineNumber;
        this.relatedToId = relatedToId;
    }
    
    public void execute(QueueableContext context) {
        System.debug('::logException Queueable::');
        
        try {
            relatedToId = String.isNotBlank(relatedToId) ? relatedToId : 'Unknown';
            String msg = String.isNotBlank(exceptionMessage) ? exceptionMessage : 'Unknown';
            String type = String.isNotBlank(exceptionType) ? exceptionType : 'Unknown';
            
            Id recordTypeId = CR_System_Log__c.SObjectType.getDescribe()
                .getRecordTypeInfosByName().get('Error Logs').getRecordTypeId();
            
            CR_System_Log__c logEntry = new CR_System_Log__c(
                RecordTypeId = recordTypeId,
                Exception_Message__c = msg,
                Exception_Type__c = type,
                Line_Number__c = lineNumber,
                StackTrace__c = stackTrace,
                MethodName__c = methodName,
                ClassName__c = className,
                RecordId__c = relatedToId
            );
            
            Database.insert(logEntry, false);
            
        } catch (Exception logError) {
            System.debug('Error logging exception: ' + logError.getMessage());
            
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