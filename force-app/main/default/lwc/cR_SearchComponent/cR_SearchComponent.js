import { LightningElement, api, track, wire } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { subscribe, unsubscribe } from 'lightning/empApi';
import investorSearchAPI from '@salesforce/apex/CR_KfintechApiController.InvestorSearchAPI';
import { CurrentPageReference } from 'lightning/navigation';
import { getRecord, getRecordNotifyChange  } from 'lightning/uiRecordApi';
import FOLIO_FIELD from '@salesforce/schema/Case.CR_Folio_Number__c';
import CASE_Status from '@salesforce/schema/Case.Status';
import Dummy_Contact from '@salesforce/label/c.Dummy_Contact';
import Dummy_Folio from '@salesforce/label/c.Dummy_Folio';
import { RefreshEvent } from 'lightning/refresh';

export default class CR_SearchComponent extends LightningElement {
    @track isRecordPage;
    @track tabpage;
    @api recordId;
    @track isDataLoaded = false;
    @track pan = '';
    @track folioNo = '';
    @track email = '';
    @track mobile = '';
    @track chequeNumber = '';
    @track bankAccount = '';
    @track bankAccountName = '';
    @track ihNumber = '';
    @track searchagainFlag = true;
    @track casestatus;

    @track folioOptions = [];
    @track selectedFolio = '';
    @track schemeData = [];
    @api isLoading = false;
    @track allSchemeDetails = [];
    @track responseMap = new Map();
    @track isFolioDisabled = false;

    @track isPanDisabled = false;
    @track isFolioNoDisabled = false;
    @track isEmailDisabled = false;
    @track isMobileDisabled = false;
    @track isChequeNumberDisabled = false;
    @track isBankAccountDisabled = false;
    @track isBankAccountNameDisabled = false;
    @track isIhNumberDisabled = false;

    isInvestorSearch = true;
    isDistributorSearch = false;
    defFolio;

    @wire(CurrentPageReference)
    getStateParameters(currentPageReference) {
        if (currentPageReference) {
            console.log('Current Page Reference:', currentPageReference);
            
            // For record pages
            if (currentPageReference.attributes?.recordId) {
                this.recordId = currentPageReference.attributes.recordId;
            }
            // For standard__recordPage
            else if (currentPageReference.state?.recordId) {
                this.recordId = currentPageReference.state.recordId;
            }
            
            if (this.recordId) {
                console.log('Record ID found:', this.recordId);
                this.isRecordPage = true;
                this.tabpage = false;
                //getRecordNotifyChange([{ recordId: this.recordId }]);
                this.subscribeToCaseChangeEvent();
            } else {
                console.log('No Record ID found');
                this.isRecordPage = false;
                this.tabpage = true;
            }
        }
    }

    @wire(getRecord, { recordId: '$recordId', fields: [FOLIO_FIELD, CASE_Status] })
    caseRecord({ error, data }) {
        if (data && !this.isDataLoaded) {
            this.folioNo = data.fields.CR_Folio_Number__c?.value || null;
            this.casestatus = data.fields.Status?.value || null;
            console.log('Folio Number:', this.folioNo);

            if (this.folioNo) {
                this.isDataLoaded = true;  
                this.initialFetch();
                this.selectedFolio = this.folioNo;
            }
        } else if (error) {
            console.error('Error fetching Case data', error);
        }
    }

    subscribeToCaseChangeEvent() {
        const eventChannel = '/data/CaseChangeEvent';
        subscribe(eventChannel, -1, (eventData) => {
            if (eventData.data.payload.ChangeEventHeader.recordIds.includes(this.recordId)) {
                console.log('Case updated, notifying LDS...');
                getRecordNotifyChange([{ recordId: this.recordId }]); // Notify LDS
            }
        }).then(response => {
            this.subscription = response;
        });
    }

    disconnectedCallback() {
        if (this.subscription) {
            unsubscribe(this.subscription, () => {
                console.log('Unsubscribed from CaseChangeEvent');
            });
        }
    }

    showInvestorSearch() {
        this.isInvestorSearch = true;
        this.handleReset();
        this.isDistributorSearch = false;

        const investorEvent = new CustomEvent('investorsearch', {
            detail: { type: 'investor' },
            bubbles: true,
            composed: true
        });

        this.dispatchEvent(investorEvent);
    }

    showDistributorSearch() {
        this.isInvestorSearch = false;
        this.handleReset();
        this.isDistributorSearch = true;
        console.log('test');

        const distributorEvent = new CustomEvent('distributorsearch', {
            detail: {type :'distributor'},
            bubbles: true,
            composed: true
       });

        this.dispatchEvent(distributorEvent);
    }

    get investorButtonVariant() {
        return this.isInvestorSearch ? 'brand' : 'neutral';
    }

    get distributorButtonVariant() {
        return this.isDistributorSearch ? 'brand' : 'neutral';
    }

    initialFetch() {
        if (this.folioNo && this.folioNo !== Dummy_Folio && this.casestatus != 'Closed' && !this.folioNo.startsWith('ARN')) {
            const requestData = {
                PAN: this.pan,
                Folio: this.folioNo || '0',
                Email: this.email || '',
                Mobile: this.mobile || '',
                ChequeNumber: this.chequeNumber || '',
                BankAccountNumber: this.bankAccount || '',
                BankName: this.bankAccountName || '',
                Ihno: this.ihNumber || '0',
            };
            console.log('Calling Apex with:', requestData);
            this.defFolio = this.folioNo;
            this.updateInputDisabling();
            this.fetchInvestorData(requestData);
        }else if(this.folioNo.startsWith('ARN')){
            this.showDistributorSearch();
        }
    }

    handleInputChange(event) {
        const fieldName = event.target.dataset.id;
        this[fieldName] = event.target.value;
        this.updateInputDisabling();
    }

    updateInputDisabling() {
        const fields = ['pan', 'folioNo', 'email', 'mobile', 'chequeNumber', 'bankAccount', 'bankAccountName', 'ihNumber'];
        const nonEmptyField = fields.find(field => this[field] && this[field].trim() !== '');

        fields.forEach(field => {
            this[`is${this.capitalize(field)}Disabled`] = nonEmptyField && nonEmptyField !== field;
        });
    }

    capitalize(str) {
        return str.charAt(0).toUpperCase() + str.slice(1);
    }

    handleSearch() {
        if (!this.pan && !this.folioNo && !this.email && !this.mobile && !this.chequeNumber && !this.bankAccount && !this.bankAccountName && !this.ihNumber) {
            this.showToast('Error', 'At least one search parameter is required', 'error');
            return;
        }
        console.log('Dummy_Folio',Dummy_Folio);
         console.log('Dummy_Contact',Dummy_Contact);
        if(this.folioNo==Dummy_Folio){
            let contactId=Dummy_Contact;

            const dummyfolioEvent = new CustomEvent('dummyfolio', {
                detail: { folio: this.folioNo, contactid: contactId },
                bubbles: true,
                composed: true,
            });
            this.dispatchEvent(dummyfolioEvent);

            this.searchagainFlag = false;
            this.selectedFolio=this.folioNo;
            this.showToast('Success', 'Dummy Folio Added', 'success');
            this.isFolioDisabled= true;

            return;
          }
          
            const requestData = {
            PAN: this.pan,
            Folio: this.folioNo || '0',
            Email: this.email || '',
            Mobile: this.mobile || '',
            ChequeNumber: this.chequeNumber || '',
            BankAccountNumber: this.bankAccount || '',
            BankName: this.bankAccountName || '',
            Ihno: this.ihNumber || '0',
        };

         // Disable Folio Number combobox if Folio No is entered
        if (this.folioNo) {
            this.isLoading = true;
            this.isFolioDisabled = true;
            this.fetchInvestorData(requestData);
            this.searchagainFlag = false;
            this.selectedFolio=this.folioNo;
            console.log('request data', requestData);
        }else{
            this.isLoading=true;
            this.fetchInvestorData(requestData);
        }

        const searchEvent = new CustomEvent('search', {
            detail: requestData,
            bubbles: true,
            composed: true,
        });
        this.dispatchEvent(searchEvent);
    }

    fetchInvestorData(requestData) {
        this.isLoading = true;
        investorSearchAPI({ reqData: requestData })
            .then((result) => {
                console.log('Investor Search'+JSON.stringify(result));
                this.isLoading = false;

                if (result.status && result.status.length > 0 && result.status[0].statuscode != "200") {
                    this.showToast('Warning', result.status[0].message, 'warning');
                    return;
                }

                this.folioOptions = result.response.map((folio) => ({
                    label: `${folio.Folio} - ${folio.Name}`,
                    value: folio.Folio.toString(),
                }));
                console.log('Stored response map:', JSON.stringify(result, null, 2));
                this.allSchemeDetails = result.SchemeDetails;
                console.log('allscheme', JSON.stringify(this.allSchemeDetails, null, 2));
                this.schemeData = [];
                this.responseMap.clear();

                result.response.forEach((folio) => {
                    this.responseMap.set(String(folio.Folio), folio);
                });
                console.log('Stored response map:', JSON.stringify(this.responseMap, null, 2));
                if(this.selectedFolio){
                    this.updateSchemeData(this.selectedFolio);
                }
            })
            .catch((error) => {
               
                console.error('Error calling Investor API:', error);
                this.showToast('Error', 'Failed to fetch investor data.', 'error');
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleFolioChange(event) {
        this.selectedFolio = event.detail.value;
        this.updateSchemeData(this.selectedFolio);
    }

    updateSchemeData(selectedFolio) {
        console.log('inside updatescheme data');
        this.selectedFolio = selectedFolio;

        this.schemeData = this.allSchemeDetails
            .filter((scheme) => scheme.acno.toString() === this.selectedFolio)
            .map((scheme) => {
                const navDate = new Date(scheme.NavDate);
                const formattedNavDate = `${String(navDate.getDate()).padStart(2, '0')}/${String(navDate.getMonth() + 1).padStart(2, '0')}/${navDate.getFullYear()}`;

                return {
                    scheme: `${scheme.schdesc} - ${scheme.scheme} - ${scheme.Plan} - ${scheme.Option}`,
                    acno: scheme.acno,
                    investAmount: scheme.InvestAmount,
                    navDate: formattedNavDate,
                    currentNAV: scheme.CurrentNAV,
                    balanceUnits: scheme.BalanceUnits,
                    currentAmount: scheme.CurrrentAmount,
                    shortscheme: scheme.scheme,
                   SchemeFullName: scheme.SchemeFullName,
                };
            });

        const schemeEvent = new CustomEvent('schemedatachange', {
            detail: { schemeData: this.schemeData, selectedFolio: this.selectedFolio },
            bubbles: true,
            composed: true,
        });
        this.dispatchEvent(schemeEvent);

        console.log('Dispatched schemeData:', this.schemeData);
        console.log('Dispatched selectedFolio:', this.selectedFolio);
        this.handleSendSelectedFolioMap(this.selectedFolio);
    }

    
    handleSendSelectedFolioMap(selectedFolio) {
        console.log('inside folio data map', String(selectedFolio));
        const folioData = this.responseMap.get(selectedFolio);
        console.log('allscheme', JSON.stringify(folioData, null, 2));
        if (folioData) {
            console.log('Sending data for selected Folio:', selectedFolio, folioData);

            const folioEvent = new CustomEvent('selectedfoliomap', {
                detail: { folioData },
                bubbles: true,
                composed: true,
            });

            this.dispatchEvent(folioEvent);
        } else {
            console.log('No data found for the selected Folio:', selectedFolio);
        //     const resetEvent = new CustomEvent('resetgrandchild', {
        //     bubbles: true,
        //     composed: true
        // });
        // this.dispatchEvent(resetEvent);
        }
    }

    handleReset() {
        const inputFields = this.template.querySelectorAll('lightning-input, lightning-combobox');
        if (inputFields) {
            inputFields.forEach((field) => (field.value = ''));
        }
        this.selectedFolio= null;
        this.folioOptions= null;
        this.isFolioDisabled=false;
        this.isPanDisabled = false;
        this.isFolioNoDisabled = false;
        this.isEmailDisabled = false;
        this.isMobileDisabled = false;
        this.isChequeNumberDisabled = false;
        this.isBankAccountDisabled = false;
        this.isBankAccountNameDisabled = false;
        this.isIhNumberDisabled = false;
        this.schemeData = [];
        this.allSchemeDetails = [];
        this.pan = '';
        this.folioNo = '';
        this.email = '';
        this.mobile = '';
        this.chequeNumber = '';
        this.bankAccount = '';
        this.bankAccountName = '';
        this.ihNumber = '';
        this.defFolio= null;

        this.updateSchemeData(null);
        const resetEvent = new CustomEvent('resetgrandchild', {
            bubbles: true,
            composed: true
        });
        this.dispatchEvent(resetEvent);
        
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
}