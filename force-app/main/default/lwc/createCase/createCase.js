import { LightningElement, wire, track, api } from 'lwc';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { getRecord } from 'lightning/uiRecordApi';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import CASE_OBJECT from '@salesforce/schema/Case';
import USER_ID from '@salesforce/user/Id';
import CR_BRANCH from '@salesforce/schema/User.CR_Branch__c';
import getBranchByName from '@salesforce/apex/CR_InvestorSearchTabController.getBranchByName';
import { IsConsoleNavigation , openTab } from 'lightning/platformWorkspaceApi';

export default class CreateCase extends NavigationMixin(LightningElement) {
    @track isModalOpen = false;
    @track isFormModalOpen = false;
    @track selectedRecordTypeId = '';
    @track recordTypeOptions = [];
    @track recordTypeName = '';
    @track selectedCaseType = '';
    @api accountId;
    @api contactId;
    @api folioNumber;
    @api email;
    objectInfo;
    userId = USER_ID;
    @track userBranchId = '';
    isSpinnerVisible = false;

    @track status = 'Assigned';
    @track origin = '';
    @track priority = 'Medium';
    @track callerType = '';
    @track caseType = '';
    @track issueType = '';

 @wire(IsConsoleNavigation) isConsoleNavigation;

    @wire(getRecord, { recordId: USER_ID, fields: [CR_BRANCH] })
    wiredUser({ error, data }) {
        if (data) {
            this.userBranchName = data.fields.CR_Branch__c.value;
            this.fetchBranchId();
        } else if (error) {
            console.error('Error fetching user branch:', error);
        }
    }

    fetchBranchId() {
        getBranchByName({ branchName: this.userBranchName })
            .then(data => {
                this.userBranchId = data || null;
            })
            .catch(error => {
                console.error('Error fetching branch record:', error);
            });
    }

    connectedCallback() {
        console.log('Connected with account, contact, and folio details:',
            JSON.stringify({
                accountId: this.accountId,
                contactId: this.contactId,
                folioNumber: this.folioNumber,
                email: this.email
            }));
    }

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    wiredObjectInfo({ data, error }) {
        if (data) {
            this.objectInfo = data;
            this.initializeRecordTypes(data);
        } else if (error) {
            this.handleError(error);
        }
    }

    get isBranchRecordType() {
        return this.recordTypeName === 'Branch';
    }

    initializeRecordTypes(objectInfo) {
        const rtNames = ['Branch', 'Call Center', 'CEO', 'Compliance', 'IRO'];
        const rtis = objectInfo.recordTypeInfos;

        this.recordTypeOptions = Object.values(rtis)
            .filter(rt => rtNames.includes(rt.name) && rt.available && !rt.master)
            .map(rt => ({
                label: rt.name,
                value: rt.recordTypeId
            }))
            .sort((a, b) => rtNames.indexOf(a.label) - rtNames.indexOf(b.label));
        console.log('recordtypes', JSON.stringify(this.recordTypeOptions));
        if (this.recordTypeOptions.length === 1) {
            this.selectedRecordTypeId = this.recordTypeOptions[0].value;
            this.recordTypeName = this.recordTypeOptions[0].label;
            this.isFormModalOpen = true;
        } else {
            this.isModalOpen = true;
        }
    }

    handleRecordTypeChange(event) {
        this.selectedRecordTypeId = event.detail.value;
        this.recordTypeName = this.fetchRecordTypeName(this.selectedRecordTypeId);
    }

    fetchRecordTypeName(recordTypeId) {
        const recordType = this.objectInfo?.recordTypeInfos[recordTypeId];
        return recordType ? recordType.name : '';
    }

    handleInputChange(event) {
        const fieldName = event.target.dataset.id;
        this[fieldName] = event.target.value;
        console.log(`Updated Field: ${fieldName}, Value: ${this[fieldName]}`);
    }

    handleNext() {
        if (this.selectedRecordTypeId) {
            this.isModalOpen = false;
            this.isFormModalOpen = true;
            if (this.recordTypeName !== 'Branch') {
                this.userBranchId = null;
            }
        }
    }

    submitForm() {
        // if (!this.status || !this.origin || !this.priority || !this.callerType || !this.caseType ||
        //     !this.issueType || !this.folioNumber) {

        //     this.showToast('Error', 'Please fill all required fields before submitting.', 'error');
        //     return;
        // }
        const form = this.template.querySelector('[data-id="caseForm"]');
        if (form) {
            this.isSpinnerVisible = true;
            form.submit();
        }
    }


    handleSubmit(event) {
        event.preventDefault();
        const fields = event.detail.fields;


        fields.RecordTypeId = this.selectedRecordTypeId;
        // fields.Branch__c = this.userBranchId;
        fields.AccountId = this.accountId;
        // fields.ContactId = this.contactId;
        // fields.CR_Folio_Number__c = this.folioNumber;
        fields.SuppliedEmail = this.email;

        this.template.querySelector('lightning-record-edit-form').submit(fields);
    }

    handleSuccess(event) {
        this.showToast('Success', 'Case created successfully', 'success');
        this.isSpinnerVisible = false;
        this.closeFormModal();
        this.resetForm();
        this.dispatchEvent(new CustomEvent('casecreated', {
            detail: { caseId: event.detail.id }
        }));
        if (this.isConsoleNavigation) {
            openTab({ recordId: event.detail.id, focus: true, overrideNavRules: false });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: event.detail.id,
                    objectApiName: 'Case',
                    actionName: 'view'
                }
            });
        }
    }

    handleError(error) {
        let message = 'Unknown error occurred';

        if (error.body && error.body.output && error.body.output.errors && error.body.output.errors.length > 0) {
            message = error.body.output.errors[0].message;
        } else if (error.body && error.body.message) {
            message = error.body.message;
        } else if (error.message) {
            message = error.message;
        }

        console.error(`Error occurred: ${message}`, error);
        this.showToast('Error', message, 'error');
        this.isSpinnerVisible = false;
        this.resetForm();
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }

    closeModal() {
        this.isModalOpen = false;
        this.dispatchEvent(new CustomEvent('close'));
    }

    closeFormModal() {
        this.isFormModalOpen = false;
        this.dispatchEvent(new CustomEvent('close'));
        this.resetForm();
    }

    get isNextDisabled() {
        return !this.selectedRecordTypeId;
    }

    resetForm() {
        this.status = 'Assigned';
        this.origin = '';
        this.priority = 'Medium';
        this.callerType = '';
        this.caseType = '';
        this.issueType = '';
        this.recordTypeName = '';
    }
}