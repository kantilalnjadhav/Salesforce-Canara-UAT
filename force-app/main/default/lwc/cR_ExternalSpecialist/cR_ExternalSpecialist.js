import { LightningElement, api, wire } from "lwc";
import getChildCaseId from "@salesforce/apex/CR_ExternalSpecialist_Handler.getChildCaseId";
import { getRecord } from "lightning/uiRecordApi";
import { ShowToastEvent } from "lightning/platformShowToastEvent";
import { RefreshEvent } from 'lightning/refresh';

import CASE_ORIGIN_FIELD from '@salesforce/schema/Case.Origin';
import CASE_TYPE_OF_CALLERS_FIELD from '@salesforce/schema/Case.CR_Type_of_Callers__c';
import CASE_TYPE_FIELD from '@salesforce/schema/Case.Type';
import CASE_FOLIO_NUMBER_FIELD from '@salesforce/schema/Case.CR_Folio_Number__c';
import CASE_PRIORITY_FIELD from '@salesforce/schema/Case.Priority';
import CASE_CONTACT_FIELD from '@salesforce/schema/Case.ContactId';

export default class CR_ExternalSpecialist extends LightningElement {
    @api recordId;
    isLoading = false;
    showConfirmModal = false;
    childRecId;

    @wire(getRecord, { 
        recordId: '$recordId', 
        fields: [
            CASE_ORIGIN_FIELD,
            CASE_TYPE_OF_CALLERS_FIELD,
            CASE_TYPE_FIELD,
            CASE_FOLIO_NUMBER_FIELD,
            CASE_PRIORITY_FIELD,
            CASE_CONTACT_FIELD
        ]
    })
    parentCase;

    @api
    getchilddetails() {
        this.showConfirmModal = true;
    }

    handleYes() {
    
        if (!this.validateRequiredFields()) {
            this.showToast("Error", "Please complete the case categorization.", "error");
            return;
        }

        this.isLoading = true;
        getChildCaseId({ parentId: this.recordId })
            .then((result) => {
                this.isLoading = false;
                this.childRecId = result;
                
                this.showConfirmModal = false;
                this.dispatchEvent(new RefreshEvent());
                if (this.childRecId) {
                    const url = `${window.location.origin}/${this.childRecId}`;
                    window.open(url, "_blank");
                } else {
                    this.showToast("Error", "Failed to retrieve or create the child case.", "error");
                }
            })
            .catch((error) => {
                this.isLoading = false;
                this.showToast("Error", "Error occurred, please try again later.", "error");
            });
    }

    handleNo() {
        this.showConfirmModal = false;
    }

    validateRequiredFields() {
        if (!this.parentCase.data) {
            console.log('No parent case data available');
            return false;
        }

        const caseData = this.parentCase.data.fields;
        console.log('Case Data:', JSON.stringify(caseData, null, 2));

        const origin = caseData.Origin?.value;
        const typeOfCallers = caseData.CR_Type_of_Callers__c?.value;
        const caseType = caseData.Type?.value;
        const folioNumber = caseData.CR_Folio_Number__c?.value;
        const priority = caseData.Priority?.value;
        const contactId = caseData.ContactId?.value;

        if (!origin || 
            !typeOfCallers || 
            !caseType || 
            !folioNumber || 
            !priority || 
            !contactId) {
            console.log('Validation failed - missing fields detected');
            return false;
        }
        console.log('Validation passed - all fields are filled');
        return true;
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }
}