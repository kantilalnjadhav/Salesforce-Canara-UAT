import { LightningElement, track, wire, api } from 'lwc';
import sendEmail from '@salesforce/apex/CR_BSPReportEmailController.sendEmail';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CloseActionScreenEvent } from 'lightning/actions';
import { getRecord } from 'lightning/uiRecordApi';
import BRANCH_NAME_FIELD from '@salesforce/schema/CR_Branch_Report_Master__c.CR_Branch_Master__r.Name';
import MONTH_FIELD from '@salesforce/schema/CR_Branch_Report_Master__c.CR_Month__c';
import YEAR_FIELD from '@salesforce/schema/CR_Branch_Report_Master__c.CR_Year__c';

export default class CR_BSPReportEmail extends LightningElement {
    @api recordId;
    @track isLoading = false;
    @track toAddress = '';
    @track subject = 'BSP Report';
    @track body = '';
    @track selectedValues = [];
    @track selectedOption = '';
    @api picklistOptions;
    @track options=[];
   
   @wire(getRecord, { recordId: '$recordId', fields: [BRANCH_NAME_FIELD, MONTH_FIELD, YEAR_FIELD] })
    wiredRecord({ error, data }) {
        if (data) {
            const fields = data.fields;
            const branchName = fields.CR_Branch_Master__r.value.fields.Name.value;
            const month = fields.CR_Month__c.value;
            const year = fields.CR_Year__c.value;

            this.subject = `BSP Report - ${branchName} - ${month} ${year}`;
             
        } else if (error) {
            this.showToast('Error', 'Failed to retrieve record details.', 'error');
        }
    }
    connectedCallback() {
         this.options=[...this.picklistOptions];
    }

    handleChange(event) {
        this[event.target.name] = event.target.value;
    }

    handleSelectOption(event) {
    
        const selectedValue = event.detail.value;
        const selectedLabel = this.picklistOptions.find(opt => opt.value === selectedValue).label;

        // Check if value is already selected
        if (!this.selectedValues.find(item => item.value === selectedValue)) {
            this.selectedValues = [...this.selectedValues, { label: selectedLabel, value: selectedValue }];
        }
         // Remove from dropdown
            this.picklistOptions = this.picklistOptions.filter(opt => opt.value !== selectedValue);
    }

    handleRemove(event) {
      
        const valueToRemove = event.target.dataset.value;
         // Find the removed item in `allOptions` to ensure we restore the correct label
        const removedItem = this.options.find(opt => opt.value === valueToRemove);
        this.selectedValues = this.selectedValues.filter(item => item.value !== valueToRemove);
        this.picklistOptions = [...this.picklistOptions, removedItem];
    }

    validateEmails(emailString) {
        const emailList = emailString.split(',').map(email => email.trim());
        const emailPattern = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
        return emailList.every(email => emailPattern.test(email));
    }

    handleSend() {
     let isValid = true;

        // Validate required fields
        const inputs = this.template.querySelectorAll('lightning-input');
        inputs.forEach(input => {
            if (!input.value) {
                input.setCustomValidity('This field is required');
                input.reportValidity();
                isValid = false;
            } else {
                input.setCustomValidity('');
                input.reportValidity();
            }
        });

        // Validate email addresses
        if (!this.validateEmails(this.toAddress)) {
            this.showToast('Error', 'Invalid email format. Use comma-separated emails.', 'error');
            isValid = false;
        }

        // Ensure at least one value is selected
        if (this.selectedValues.length === 0) {
            this.showToast('Error', 'Please select at least one option.', 'error');
            isValid = false;
        }

        if (!isValid) return;
        const toAddressList = this.toAddress.split(',').map(email => email.trim());
        const selectedIds = this.selectedValues.map(item => item.value);
        // Send Email
        this.isLoading = true;
        sendEmail({ toAddress: toAddressList, subject: this.subject, body: this.body, selectedIds: selectedIds })
            .then(() => {
                this.showToast('Success', 'Email sent successfully!', 'success');

                // Reset fields
                this.toAddress = '';
                this.subject = '';
                this.body = '';
                this.selectedValues = [];

                // Close Quick Action
                this.dispatchEvent(new CloseActionScreenEvent());
                  // Also dispatch a custom event to the parent
                this.dispatchEvent(new CustomEvent('closemodal'));
                this.isLoading = false;
            })
            .catch(error => {
                this.showToast('Error', error.body.message, 'error');
                this.isLoading = false;
            });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
            mode: 'dismissable'
        }));
    }
}