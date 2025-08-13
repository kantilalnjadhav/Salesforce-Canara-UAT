public with sharing class CR_ApprovalProcessController {
    // Response wrapper class
    public class ApprovalResponse {
        @AuraEnabled public Boolean isSuccess;
        @AuraEnabled public String message;
        @AuraEnabled public String approvalProcessId;

        public ApprovalResponse(Boolean isSuccess, String message, String approvalProcessId) {
            this.isSuccess = isSuccess;
            this.message = message;
            this.approvalProcessId = approvalProcessId;
        }
    }

    @AuraEnabled
    public static ApprovalResponse submitForApproval(Id recordId, String comment) {
        if (recordId == null || String.isBlank(comment)) {
            return new ApprovalResponse(false, 'Record ID or Comment is missing.', null);
        }
        try {
            // Submit the record for approval
            Approval.ProcessSubmitRequest req = new Approval.ProcessSubmitRequest();
            req.setObjectId(recordId);
            req.setComments(comment);
            req.setSubmitterId(UserInfo.getUserId());
            Approval.ProcessResult result = Approval.process(req);

            if (result.isSuccess()) {
                return new ApprovalResponse(true, 'Record submitted for approval successfully.', result.getInstanceId());
            } else {
                return new ApprovalResponse(false, 'Approval submission failed.', null);
            }
        } catch (Exception e) {
            // Handle unexpected errors gracefully
            return new ApprovalResponse(false, 'Error submitting for approval: ' + e.getMessage(), null);
        }
    }
}