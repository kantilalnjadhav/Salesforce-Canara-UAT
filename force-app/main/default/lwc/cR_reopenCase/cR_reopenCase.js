import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import submitForApproval from '@salesforce/apex/CR_ApprovalProcessController.submitForApproval';
import { CloseActionScreenEvent } from 'lightning/actions';

export default class CR_reopenCase extends LightningElement {
    @api recordId;
    @track comment = '';
    @track isLoading = false;

    handleCommentChange(event) {
        this.comment = event.target.value;
    }

    handleCancel() {
        this.closeQuickAction();
    }

    handleSubmit() {
        if (!this.comment) {
            this.showToast('Error', 'Please enter a comment before submitting.', 'error');
            return;
        }

        this.isLoading = true;

        submitForApproval({ recordId: this.recordId, comment: this.comment })
            .then((response) => {
                if (response.isSuccess) {
                    this.showToast('Success', response.message, 'success');
                    this.closeQuickAction();
                } else {
                    this.showToast('Error', response.message, 'error');
                }
            })
            .catch((error) => {
                this.showToast('Error', error.body.message, 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    closeQuickAction() {
        this.dispatchEvent(new CloseActionScreenEvent());
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title,
            message,
            variant
        });
        this.dispatchEvent(event);
    }
}