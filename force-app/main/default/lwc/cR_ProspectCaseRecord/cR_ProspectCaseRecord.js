import { LightningElement, wire, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getRecordTypes from '@salesforce/apex/CR_InvestorSearchTabController.getRecordTypes';
import { IsConsoleNavigation, openTab } from 'lightning/platformWorkspaceApi';
import { NavigationMixin } from 'lightning/navigation';

export default class CR_ProspectCaseRecord extends NavigationMixin(LightningElement) {
    @track selectedRecordType;

    @wire(IsConsoleNavigation) isConsoleNavigation;

    @wire(getRecordTypes, { objectName: 'Case' })
    wiredRecordTypes({ data, error }) {
        if (data) {
            this.recordTypeOptions = data.map(recordType => ({
                label: recordType.Name,
                value: recordType.Id,
            }));
            const prospectRecordType = data.find(recordType => recordType.Name === 'Prospect');
            if (prospectRecordType) {
                this.selectedRecordType = prospectRecordType.Id;
            }
        } else if (error) {
            console.error(error);
        }
    }

    closeModal() {

        this.dispatchEvent(new CustomEvent('closemodal', {
            detail: {
                isclose: true

            }
        }));
    }

    handleSuccess(event) {
        const evt = new ShowToastEvent({
            title: 'Success',
            message: 'Case Created successfully!',
            variant: 'success',
        });
        this.dispatchEvent(evt);
        console.log('new record id ', event.detail.id);
        const recordId = event.detail.id;
        const baseUrl = window.location.origin;
       // const recordUrl = `${baseUrl}/lightning/r/Case/${recordId}/view`;

       // window.location.href = recordUrl;

        // Check if console navigation is available
        if (this.isConsoleNavigation) {
            openTab({ recordId: recordId, focus: true, overrideNavRules: false });
        } else {
            // Standard navigation, open in new tab
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: recordId,
                    objectApiName: 'Case',
                    actionName: 'view'
                }
            });
        }

        this.closeModal();
    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
}