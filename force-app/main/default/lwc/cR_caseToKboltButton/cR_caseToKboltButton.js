import { LightningElement, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import SendCaseDetailsToKBOLT from '@salesforce/apex/CR_KfintechApiController.SendCaseDetailsToKBOLT';

export default class CR_caseToKboltButton extends LightningElement {
    @api recordId;
    isLoading = false;

    @api invoke() {
        this.handleSendCaseDetails();
    }

    handleSendCaseDetails() {
        this.isLoading = true;
       SendCaseDetailsToKBOLT({ recId: this.recordId })
            .then(() => {
                this.showToast('Success', 'Case details sent successfully', 'success');
            })
            .catch(error => {
                this.showToast('Error', 'Failed to send case details', 'error');
                console.error('Error sending case details:', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(event);
    }
}