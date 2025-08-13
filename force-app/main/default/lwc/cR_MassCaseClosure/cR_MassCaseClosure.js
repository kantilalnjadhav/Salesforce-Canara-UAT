import { LightningElement,api,track } from 'lwc';
import getRecords from '@salesforce/apex/CR_MassCaseClosureController.getSelectedCases';
import updateCasesWithMap from '@salesforce/apex/CR_MassCaseClosureController.updateCasesWithMap';
import {FlowNavigationFinishEvent} from 'lightning/flowSupport';

export default class CR_MassCaseClosure extends LightningElement {
	
 @api recordIds = []; // coming from flow
    @track records;
    @track error;
    draftValues = [];
  @track recordTypeid;
    submitted=false;
    @track inputjson;

    columns = [
        { label: 'Name', fieldName: 'CaseNumber', editable: false },
        { label: 'CallerType', fieldName: 'CR_Type_of_Callers__c', editable: false },
        { label: 'Case Type', fieldName: 'Type', editable: false },
         { label: 'Issue Type', fieldName: 'CR_Issue_Type__c', editable: false },
    ];

    connectedCallback() {
        console.log('recordids',JSON.stringify(this.recordIds));
        if (this.recordIds?.length > 0) {
            console.log('recordidsinside',JSON.stringify(this.recordIds));
            const caseids=JSON.parse(JSON.stringify(this.recordIds));
            getRecords({ caseRecordids: this.recordIds })
                .then(data => {
                    console.log('getdata', data);

                    // Check for IRO record types
                    const hasIROCase = data.some(caseRecord => caseRecord.RecordType?.Name === 'IRO');

                    if (hasIROCase) {
                        this.error = 'IRO cases are not allowed for mass closure.';
                        this.records = [];
                        return;
                    }

                    this.records = data;
                    this.recordTypeid = data[0]?.RecordTypeId;
                    this.error = null;
                })
                .catch(error => {
                    this.error = error.body?.message || 'An error occurred while processing the request.';
                    console.log('error', JSON.stringify(error));
                });
        }
    }

    // handleSave(event) {
    //     const updatedFields = event.detail.draftValues;
    //     updateRecords({ data: updatedFields })
    //         .then(() => {
    //             this.draftValues = [];
    //             return getRecords({ recordIds: this.recordIds });
    //         })
    //         .then(data => {
    //             this.records = data;
    //         })
    //         .catch(error => {
    //             this.error = error;
    //         });
    // }

    // handleCancel() {
    //     this.draftValues = [];
    // }
    handleSubmit(event) {
        console.log('inside handlesubmit');
        event.preventDefault(); // 🔒 Stop record-edit-form from doing its default save

        const fields = event.detail.fields;
        console.log('fields',JSON.stringify(event.detail.fields));
        const inputMap = {};
         let isValid = true;

       
         for (let key in fields) {
            // if (!fields[key]) {
            //     isValid = false;
            //     console.log('error in required');
            //     //this.showToast('Error', `${key} is required`, 'error');
            // } else {
                inputMap[key] = fields[key];
                this.inputjson=inputMap;
            //     const caseType = fields['Case_Type__c'];
            //         if (caseType === 'Complaint') {
            //             console.log('inside');
            //   if (!fields['CR_Source_of_Complaint__c'] && !fields['CR_SEBI_Categorization__c']) {
            //         isValid = false;
            //    }
            //     }
                console.log('else in required',JSON.stringify( this.inputjson));
            
        }

        if (!isValid) {
            console.log('error in required 2');
            return; // Stop execution if validation fails
        }else{
          console.log('testing ');

        console.log('inputMap BEFORE apex',JSON.stringify(this.inputjson));
        updateCasesWithMap({
            inputValues:JSON.stringify(this.inputjson),
            caseIds: this.recordIds
        })
        .then(() => {
            console.log('Cases updated successfully!');
            this.submitted=true;
            // You can show a toast or success message here
        })
        .catch(error => {
            console.error('Error updating cases:', error);
        });
        }
    }
    closeModal(){
      const navigateNextEvent = new FlowNavigationFinishEvent();
        this.dispatchEvent(navigateNextEvent);
    }

}