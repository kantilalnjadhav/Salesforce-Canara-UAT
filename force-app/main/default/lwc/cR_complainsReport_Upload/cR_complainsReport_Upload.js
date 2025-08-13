import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { CurrentPageReference } from 'lightning/navigation';
import { NavigationMixin } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';
import sendEmailWithAttachments from '@salesforce/apex/CR_SendEmailWithAttachment.sendEmailWithAttachments';
import uploadFileToServer from '@salesforce/apex/CR_SendEmailWithAttachment.uploadFileToServer';
import getUserAndManager from '@salesforce/apex/CR_SendEmailWithAttachment.getUserAndManager';
import CR_Status__c from '@salesforce/schema/CR_Complaince_Reporting__c.CR_Status__c';



export default class CR_complainsReport_Upload extends NavigationMixin(LightningElement) {

    @api recordId;
    @track createdRecordId;
    @track contentDocumentIds;
    @track userName;
    @track managerName;
    @track successMessage = '';
    @track errorMessage = '';
    isMultiple = false;
    @track filesToUpload = [];
    dataFetched = false;
    showUpload = false;
    status;
    currentPageReference;
    @api isEditMode = false;
    @track fileName;
    @track errorMessage = '';
    validFromDate = '';
    validToDate = '';
    fileName;

    @wire(CurrentPageReference)
    setCurrentPageReference(pageRef) {
        console.log('inside here');
        console.log('pageRef ' + pageRef.type);
        console.log('recordId' + this.recordId);
        if (pageRef && pageRef.type === 'standard__quickAction') {
            console.log('Component launched from an Action Button');
            this.isEditMode = true;
        } else {
            console.log('Component launched from a Record Page or elsewhere');
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: [CR_Status__c] })
    partnerRecord({ data, error }) {
        if (data) {
            this.status = getFieldValue(data, CR_Status__c);
            console.log(' this.status++++ ' + this.status);
            if (this.status == 'Rejected') {
                this.showUpload = true;
                console.log('this.showUpload ' + this.showUpload);
            }
        }
    }



    get modalTitle() {
        return this.recordId ? 'Edit Compliance Report' : 'New Compliance Report';
    }

    renderedCallback() {
        if (!this.dataFetched) {
            this.dataFetched = true; // Ensure it runs only once
            console.log('renderedCallback invoked');
            this.fetchUserAndManager();
        }
    }
    fetchUserAndManager() {
        getUserAndManager()
            .then((result) => {

                if (result) {
                    this.userName = result.userId;
                    this.managerName = result.managerId;
                    console.log(' this.userName ' + this.userName);
                    console.log('this.managerName ' + this.managerName);
                }
            })
            .catch((error) => {
                console.error('Error fetching user and manager info:', error);
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: 'There was an error fetching user and manager data.',
                        variant: 'error',
                    })
                );
            });
    }

    handleFilesChange(event) {
        const files = event.target.files;
        console.log(files[0].name);
        this.fileName = files[0].name;



        this.filesToUpload = Array.from(files); // Store selected files
        console.log(JSON.stringify(files));
        this.showToast('Success', `File uploaded: ${this.fileName}`, 'success');

    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant, // 'success', 'info', 'warning', 'error'
        });
        this.dispatchEvent(evt); // Dispatch the toast event
    }


    /*handleDateChange(event) {
        const fieldName = event.target.fieldName;
        if (fieldName === 'CR_Valid_From_Date__c') {
            this.validFromDate = event.target.value;
        } else if (fieldName === 'CR_Valid_to_Date__c') {
            this.validToDate = event.target.value;
        }

        // If both dates are set, perform validation
        if (this.validFromDate && this.validToDate) {
            const fromDate = new Date(this.validFromDate);
            const toDate = new Date(this.validToDate);

            // Calculate the exact date 3 years later
            let threeYearsLater = new Date(fromDate);
            threeYearsLater.setFullYear(threeYearsLater.getFullYear() + 3);

            // Check if the dates match the exact 3 years difference
            if (toDate.getTime() !== threeYearsLater.getTime()) {
                this.errorMessage = 'The Valid To Date should be exactly 3 years from the Valid From Date.';
                this.template.querySelector('[data-id="validToError"]').classList.remove('slds-hide');
            } else {
                this.errorMessage = '';
                this.template.querySelector('[data-id="validToError"]').classList.add('slds-hide');
            }
        }
    }*/
    handleDateChange(event) {
        const fieldName = event.target.fieldName;
        if (fieldName === 'CR_Valid_From_Date__c') {
            this.validFromDate = event.target.value;
        } else if (fieldName === 'CR_Valid_to_Date__c') {
            this.validToDate = event.target.value;
        }

        // If both dates are set, perform validation
        if (this.validFromDate && this.validToDate) {
            const fromDate = new Date(this.validFromDate);
            const toDate = new Date(this.validToDate);
            const today = new Date();
            today.setHours(0, 0, 0, 0); // Clear time portion for accurate comparison

            // Calculate the exact date 3 years later from Valid From Date
            let threeYearsLater = new Date(fromDate);
            threeYearsLater.setFullYear(threeYearsLater.getFullYear() + 3);

            const validToErrorEl = this.template.querySelector('[data-id="validToError"]');

            // Validation 1: To Date must be today or future
            if (toDate < today) {
                this.errorMessage = 'The Valid To Date cannot be in the past.';
                validToErrorEl.classList.remove('slds-hide');
            }
            // Validation 2: To Date must be exactly 3 years from From Date
            else if (toDate.getTime() !== threeYearsLater.getTime()) {
                this.errorMessage = 'The Valid To Date should be exactly 3 years from the Valid From Date.';
                validToErrorEl.classList.remove('slds-hide');
            } else {
                this.errorMessage = '';
                validToErrorEl.classList.add('slds-hide');
            }
        }
    }



    handleSubmit(event) {
        console.log('inside submit');
        event.preventDefault();

        const today = new Date();
        today.setHours(0, 0, 0, 0);

        const fields = event.detail.fields;

        const selectedDate = new Date(fields.CR_Valid_From_Date__c);
        selectedDate.setHours(0, 0, 0, 0);



        if (selectedDate > today) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Valid From Date cannot be a future date.',
                    variant: 'error'
                })
            );
            return;
        }
        
        const validFromDate = new Date(fields.CR_Valid_From_Date__c);
        const validToDate = new Date(fields.CR_Valid_to_Date__c);

        validFromDate.setHours(0, 0, 0, 0);
        validToDate.setHours(0, 0, 0, 0);

        if (validToDate < today) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'The Valid To Date cannot be in the past.',
                    variant: 'error'
                })
            );
            return;
        }


        const yearDiff = validToDate.getFullYear() - validFromDate.getFullYear();
        const monthDiff = validToDate.getMonth() - validFromDate.getMonth();
        const dayDiff = validToDate.getDate() - validFromDate.getDate();

        if (yearDiff !== 3 || monthDiff !== 0 || dayDiff !== 0) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Certificate validity must be exactly 3 years.',
                    variant: 'error'
                })
            );
            return;
        }




        if (this.filesToUpload.length === 0) {
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Error',
                    message: 'Please upload at least one file before saving.',
                    variant: 'error'
                })
            );
            return;

        }



        fields.CR_Status__c = 'Pending';
        fields.CR_Person__c = this.userName;
        fields.CR_Manager__c = this.managerName;
        fields.CR_Document_Uploaded_Date__c = new Date().toISOString().split('T')[0];
        //fields.CR_Comment__c = 'sdnakdj';
        // Add any pre-submit processing here if needed
        this.template.querySelector('lightning-record-edit-form').submit(fields);



    }


    handleSuccess(event) {

        this.createdRecordId = this.recordId ? this.recordId : event.detail.id;
        console.log('createdRecordId ' + this.createdRecordId);
        this.dispatchEvent(
            new ShowToastEvent({
                title: "Record Saved",
                message: "Record Submitted successfully",
                variant: "success"
            })
        );
        if (this.filesToUpload.length > 0) {
            console.log('inside this.filesToUpload ');
            this.uploadFiles()
                .then(() => {

                })
                .catch(error => {
                    this.showToast('Error', `File upload failed: ${error.message}`, 'error');
                });
        } else {
            console.log('before calling send email functionality');
            console.log('after calling send email functionality');
        }


        // Redirect to the created record's view page
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.createdRecordId, // Use the ID from the event
                actionName: 'view'
            }
        });
    }

    handleError(event) {
        const evt = new ShowToastEvent({
            title: "Error",
            message: event.detail.message,
            variant: "error"
        });
        this.dispatchEvent(evt);
    }

    resetForm(event) {
        let navigateToRecordId = this.recordId || this.createdRecordId;

        if (navigateToRecordId) {
            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: navigateToRecordId,
                    actionName: 'view' // Navigate to the record's detail page
                }
            });
        } else {
            this[NavigationMixin.Navigate]({
                type: 'standard__objectPage',
                attributes: {
                    objectApiName: 'CR_Complaince_Reporting__c',
                    actionName: 'list'
                },
                state: {
                    filterName: 'Recent'
                }
            });
        }
    }


    uploadFiles() {
        this.successMessage = '';
        this.errorMessage = '';
        console.log('inside UploadFiles');
        const uploadPromises = this.filesToUpload.map((file) => this.uploadSingleFile(file));
        console.log('uploadPromises ' + JSON.stringify(uploadPromises));
        return Promise.all(uploadPromises)
            .then((contentDocumentIds) => {
                console.log('All files uploaded successfully. ContentDocumentIds:', contentDocumentIds);
                this.handleUploadFinished();
            })
            .catch((error) => {
                console.error('Error during file uploads:', error);
            });
    }
    uploadSingleFile(file) {
        console.log('inside upload single file');
        return new Promise((resolve, reject) => {
            const reader = new FileReader();
            reader.onload = () => {
                const base64 = reader.result.split(',')[1];
                console.log('recordId in uploadsinglefile' + this.createdRecordId);
                console.log('fileName ' + file.name);
                console.log('base64Data ' + base64);
                uploadFileToServer({ recordId: this.createdRecordId, fileName: file.name, base64Data: base64 })
                    .then((contentDocumentId) => {
                        this.contentDocumentIds = contentDocumentId;
                        console.log('Uploaded ContentDocumentId: ', contentDocumentId);
                        resolve(contentDocumentId); // Resolve with the ContentDocumentId
                    })
                    .catch(reject);
            };
            reader.onerror = () => reject(new Error('File reading error'));
            reader.readAsDataURL(file);

        });
    }


    handleUploadFinished() {
        // Get the uploaded file details
        console.log('recordId ' + this.createdRecordId);

        console.log('contentDocumentId ' + this.contentDocumentIds);
        console.log('before calling the apex');
        sendEmailWithAttachments({ contentDocumentId: this.contentDocumentIds, recordId: this.createdRecordId })

            .then(() => {
                console.log('after calling the apex');
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Success',
                    message: 'The document has been successfully uploaded, and the manager has been notified.',
                    variant: 'success'
                }));
                this.successMessage = 'The document has been successfully uploaded, and the manager has been notified.';
                this.errorMessage = '';
            })
            .catch((error) => {
                this.dispatchEvent(new ShowToastEvent({
                    title: 'Error',
                    message: 'An error occurred while sending the email: ' + error.body.message,
                    variant: 'error'
                }));
                this.errorMessage = 'An error occurred while sending the email: ' + error.body.message;
                this.successMessage = ''; // Clear any previous success message
            });

    }

}