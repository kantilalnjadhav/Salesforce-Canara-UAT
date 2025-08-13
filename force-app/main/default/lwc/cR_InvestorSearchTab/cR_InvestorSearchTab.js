import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import searchAccountByPAN from '@salesforce/apex/CR_InvestorSearchTabController.searchAccountByPAN';
import getcontactOfDistributor from '@salesforce/apex/CR_InvestorSearchTabController.getcontactOfDistributor';

export default class CR_InvestorSearchTab extends LightningElement {
    @api recordId; 
    @api objectApiName = 'Case';
    @track isdistributorActive;
    
    @track AccrecordId = null;
    @track ConId;
    @track selectedFolio = '';
    @track email;
    @track schemeData = [];
    @track cases = [];
    @track isLoading = false;
    @track activeTab;
    @track userType;

    
    isprospectcase=false;
    isModalOpenRecordtype = false;


    get isInvestor() {
        return this.userType === 'Investor';
    }

    get isDistributor() {
        return this.userType === 'Distributor';
    }

    handleSchemeDataChange(event) {
        this.selectedFolio = event.detail.selectedFolio;
        this.schemeData = event.detail.schemeData;
        this.updateFolioInChild();
        this.updateCreateCaseComponent();
        console.log('Selected Folio:', this.selectedFolio);
        console.log('Scheme Data:', this.schemeData);
    }

    handleSelectedFolioResponse(event) {
        const folioData = event.detail.folioData;
        console.log('test foliodata' + JSON.stringify(folioData));
        this.email = folioData.Email;
        console.log('email', this.email);
        const fetchdata = {
            name: folioData.Name,
            pan: folioData.PAN,
            mobile: folioData.Mobile,
            email: folioData.Email
        };

       // this.fetchAccountData(fetchdata);
    }
    
    handleloading(event){
        this.isLoading =event.detail.loading;
    }

    connectedCallback() {
        this.template.addEventListener('resetgrandchild', this.handleResetEvent.bind(this));
    }

    handleResetEvent(){
        this.handleInvestorClose();
        const childComponent = this.template.querySelector('c-c-r_-case_-history');
        if (childComponent) {
            childComponent.resetCaseHistory();
        }
    }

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

    fetchAccountData(fetchdata) {
        this.isLoading = true;
         console.log('Fetching account data with:', JSON.stringify(fetchdata));
        searchAccountByPAN({
            name: fetchdata.name,
            pan: fetchdata.pan,
            mobile: fetchdata.mobile,
            email: fetchdata.email
        })
        .then((result) => {
            console.log('Raw API Response:', JSON.stringify(result));
            if (result) {
                this.AccrecordId = result.accountId ? result.accountId : null;
                //this.AccrecordId = result.accountId || null;
                this.ConId = result.contactId; 
                this.isInvestor = true;

        console.log('Updated Values:', {
                AccrecordId: this.AccrecordId,
                ConId: this.ConId,
                selectedFolio: this.selectedFolio
            });
        this.updateCreateCaseComponent();

                console.log('AccrecordId:', this.AccrecordId);
                console.log('ContactId:', this.ConId);
                
            } else {
                this.AccrecordId = null;
                this.ConId = null;
            }
        })
        .catch((error) => {
            console.error('Error fetching account and contact:', error);
            //this.showToast('Error', 'Failed to fetch Investor data.', 'error');
        })
        .finally(() => {
            this.isLoading = false;
        });
    }
    
    updateCreateCaseComponent(){
        const createCaseComponent = this.template.querySelector('c-create-case');
        if(createCaseComponent){
            createCaseComponent.updatePrePopulatedData();
        }

    }

    handleInvestorClose() {
        this.AccrecordId = null;
        this.ConId =null;
    }

    casehandleButtonClick(){
        console.log('Case create button click');
        console.log('Values being passed to CreateCase:', { 
        AccountId: this.AccrecordId,
        ContactId: this.ConId,
        FolioNumber: this.selectedFolio,
        
    });
    
        this.isModalOpenRecordtype = true;
        /* setTimeout(() => {
            const createCaseComponent = this.template.querySelector('c-create-case');
            if (createCaseComponent) {
                createCaseComponent.resetComponent();
            }
        }, 0);*/
    }
    

    closeRecordTypeModal() {
        this.isModalOpenRecordtype = false;
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
    handleprospectcase(){
        console.log('inside button click');
         this.isprospectcase=true;
        
       
    }
    closeprospectcase(event){
        const closemodal=event.detail.isclose;
        if(closemodal){
            this.isprospectcase=false;
        }

    }
    handledummyfolio(event){
        console.log('inside event');
        this.ConId=event.detail.contactid;
        this.selectedFolio=event.detail.folio;
        console.log('this.ConId',this.ConId);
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
                this.email = fetchcontact.email
                console.log('Updated Values:', {
                    AccrecordId: this.AccrecordId,
                    ConId: this.ConId,
                
                });
                this.updateCreateCaseComponent();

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