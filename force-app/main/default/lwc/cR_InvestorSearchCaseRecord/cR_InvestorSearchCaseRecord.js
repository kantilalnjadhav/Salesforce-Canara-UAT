import { LightningElement, track,api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { updateRecord } from 'lightning/uiRecordApi';
import searchAccountByPAN from '@salesforce/apex/CR_InvestorSearchTabController.searchAccountByPAN'; 
/*import getFieldSetFields from '@salesforce/apex/CR_InvestorSearchTabController.getFieldSetFields';*/
import getcontactOfDistributor from '@salesforce/apex/CR_InvestorSearchTabController.getcontactOfDistributor';
export default class CR_InvestorSearchCaseRecord extends LightningElement {
    @api recordId;
    @track selectedFolio = '';
    @track schemeData = [];
    @track isdistributorActive;
    @track AccrecordId = null;
    @track ConId;
    @track formMode = 'view';
    @track isEditMode = false;
    @track fields = [];
    @track isLoading = false;

   toggleMode() {
        if (this.isEditMode) {
            this.handleSave();
        } else {
            this.formMode = 'edit';
            this.isEditMode = true;
        }
    }

   /* handleSave() {
        const inputFields = this.template.querySelectorAll('lightning-input-field');
        const fields = { Id: this.recordId };

        inputFields.forEach(field => {
            if (field.value !== undefined) {
                fields[field.fieldName] = field.value;
            }
        });

        const recordInput = { fields };

        updateRecord(recordInput)
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Case updated successfully',
                        variant: 'success',
                    })
                );
                this.isEditMode = false;
                this.formMode = 'view';
            })
            .catch(error => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error updating record',
                        message: error.body.message,
                        variant: 'error',
                    })
                );
            });
    }*/

    /*handleCancel() {
        this.formMode = 'view';
        this.isEditMode = false;
    }*/

    handleSelectedFolioRes(event) {
        const folioData = event.detail.folioData;

        const fetchdata = {
            name: folioData.Name,
            pan: folioData.PAN,
            mobile: folioData.Mobile,
            email: folioData.Email
        };

        this.fetchAccountData(fetchdata);
    }

    handleSchemeDataChange(event) {
        this.selectedFolio = event.detail.selectedFolio;
        this.schemeData = event.detail.schemeData;
        this.isLoading = event.detail.loading;
        this.updateFolioInChild();
        console.log('Selected Folio:', this.selectedFolio);
        console.log('Scheme Data:', this.schemeData);
        
    }

    handleloading(event){
        this.isLoading =event.detail.loading;
    }

    connectedCallback() {
    /* this.loadFieldSetFields();*/
    }

    fetchAccountData(fetchdata) {
        this.isLoading = true;
        searchAccountByPAN({
            name: fetchdata.name,
            pan: fetchdata.pan,
            mobile: fetchdata.mobile,
            email: fetchdata.email
        })
        .then((result) => {
            if (result) {
                this.AccrecordId = result.accountId;
                this.ConId = result.contactId; 

                console.log('AccrecordId:', this.AccrecordId);
                console.log('ContactId:', this.ConId);

                this.updatecase();
            } else {
                this.AccrecordId = null;
                this.ConId = null;
            }
        })
        .catch((error) => {
            console.error('Error fetching account and contact:', error);
            this.showToast('Error', 'Failed to fetch Investor data.', 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    }
    async updatecase(){
        const fields = { Id: this.recordId, AccountId: this.AccrecordId, ContactId: this.ConId, CR_Folio_Number__c: this.selectedFolio };
        const recordInput = { fields };
        console.log('inside update');

        try {
            await updateRecord(recordInput);
            //this.showToast('Success', 'Investor included in the case', 'success');
        } catch (error) {
            //this.showToast('Error', 'No Investor located with the provided search details', 'error');
        }
    }

    /* handleAccountChange(event) {
        const accountId = event.target.value;
        if (accountId) {
            const fields = { Id: this.recordId, AccountId: accountId };

            updateRecord({ fields })
                .then(() => {
                    this.showToast('Success', 'Account updated successfully', 'success');
                })
                .catch(error => {
                    this.showToast('Error', error.body.message, 'error');
                });
        }
    }*/

    /*loadFieldSetFields() {
        this.isLoading = true;
        getFieldSetFields({ caseId: this.recordId })
            .then((result) => {
                this.fields = result;
            })
            .catch((error) => {
                this.showToast('Error', 'Failed to load field set fields.', 'error');
                console.error('Error fetching field set fields:', error);
            })
             .finally(() => {
                this.isLoading = false;
            });
    }*/

    
    handleActiveTabChange(event) {
        this.activeTab = event.detail.activeTabvalue;
        console.log('Received active tab ID from child:', this.activeTab);

        this.updateFolioInChild();
    }

    updateFolioInChild() {
        const childComponent = this.template.querySelector('c-c-r_-kbolt-tabs');
        if (childComponent) {
            childComponent.handleFolioChange(this.selectedFolio);
        }
    }

    showToast(title, message, variant) {
        const event = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        });
        this.dispatchEvent(event);
    } 
    handledummyfolio(event){
        console.log('inside event');
        this.selectedFolio=event.detail.folio;
        this.ConId=event.detail.contactid;
        console.log('this.ConId',this.ConId);
        this.updatecase();
    }
    handleDistributorSearch(event){
        console.log('inside event dis');
        this.isdistributorActive = true;
        this.template.querySelector('c-c-r_-kbolt-tabs')?.distributorSearch();
    }
    handleinvestorSearch(event){
        console.log('inside event inves');
        this.isdistributorActive = false;
        this.template.querySelector('c-c-r_-kbolt-tabs')?.investorSearch();
    }
     handleInvestorDetails(event) {
        const investorDetailsArray = event.detail;
        this.userType = 'Investor';
        console.log('investorDetailsArray',JSON.stringify(investorDetailsArray));
        const fetchdata = {
            name: investorDetailsArray.Name,
            pan: investorDetailsArray.PAN,
            mobile: investorDetailsArray.Mobile,
            email: investorDetailsArray.Email
        };
        console.log('fetchdata',JSON.stringify(fetchdata));

        if(!this.isdistributorActive){
            this.fetchAccountData(fetchdata);
        }
    }
    handleDistributirDetails(event){
        const distributorDetailsArray = event.detail;
        this.userType = 'Distributor';
        console.log('distributorDetailsArray',JSON.stringify(distributorDetailsArray));
        const fetchcontact = {
            name:distributorDetailsArray.Name,
            arn: distributorDetailsArray.BrokerCode,
            email: distributorDetailsArray['E-Mail'] !== 'BLANK' ? distributorDetailsArray['E-Mail'] : '',
            mobile: distributorDetailsArray.Mobile !== 'BLANK' ? distributorDetailsArray.Mobile : ''
        }; 
        if(this.isdistributorActive){
            this.fetchContactDetails(fetchcontact); 
        }
    }
    fetchContactDetails(fetchcontact) {
        this.isLoading = true;
         console.log('Fetching contact data with:', JSON.stringify(fetchcontact));
        getcontactOfDistributor({
           name: fetchcontact.name,
           arnNo:fetchcontact.arn,
           email:fetchcontact.email,
           mobile:fetchcontact.mobile
        })
        .then((result) => {
            console.log('Raw API Response:', JSON.stringify(result));
            if (result) {
                this.AccrecordId = result.accountId ? result.accountId : null;
                this.ConId = result.contactId ? result.contactId : null; 
                this.selectedFolio = result.arnNo;
        
                this.updatecase();
                console.log('AccrecordId:', this.AccrecordId);
                console.log('ContactId:', this.ConId);
                
            } else {
                this.AccrecordId = null;
                this.ConId = null;
            }
        })
        .catch((error) => {
           
            this.showToast('Error', 'Failed to fetch contact Details.', 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    } 
    
    
}