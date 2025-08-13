import { LightningElement, api, wire } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import PARENT_CASE_ID from '@salesforce/schema/Case.ParentId';
import { getRecord } from 'lightning/uiRecordApi';

export default class CR_NvigateToParentCase extends NavigationMixin(LightningElement) {

    @api recordId;
    parentCaseId;

    @api invoke(){
        this.navigateToParent();
    }

    @wire(getRecord, { recordId: '$recordId', fields: [PARENT_CASE_ID] })
    wiredCase({ error, data }) {
        if (data) {
            this.parentCaseId = data.fields.ParentId.value;
        } else if (error) {
            console.error('Error fetching Parent Case:', error);
        }
    }

    navigateToParent() {
        if (this.parentCaseId) {
            // Use NavigationMixin to navigate without opening the Quick Action modal
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: this.parentCaseId,
                    objectApiName: 'Case',
                    actionName: 'view'
                }
            });
        } else {
            alert('Parent Case ID not found!');
        }
    }

}