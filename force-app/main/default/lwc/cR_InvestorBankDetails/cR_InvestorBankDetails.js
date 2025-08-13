import { LightningElement, api, track } from 'lwc';
import getBankDetails from '@salesforce/apex/CR_KfintechApiController.InvestorBankDetailsAPI'; 
import GetMultipleBankRegDetails from '@salesforce/apex/CR_KfintechApiController.GetMultipleBankRegDetails';
import GetCorporateDocuments from '@salesforce/apex/CR_KfintechApiController.GetCorporateDocuments';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CR_InvestorBankDetails extends LightningElement {
    @api folioNumber;
    @track bankDetailsData = [];
    @track multipleBankData = [];
    @track corporateDocumentData = [];
    @track isLoading = false;
    @track error;
    previousfolio;

    multipleBankColumns = [
        //{ label: 'Fund', fieldName: 'Fund', type: 'text' },
        //{ label: 'Account Number', fieldName: 'Acno', type: 'text' },
        { label: 'Bank Name', fieldName: 'BankName', type: 'text' },
        { label: 'Bank Account', fieldName: 'BankAcno', type: 'text' },
        { label: 'Default Bank', fieldName: 'DefaultBank', type: 'text' },
        { label: 'IFSC', fieldName: 'IFSC', type: 'text' },
        { label: 'City', fieldName: 'City', type: 'text' },
        { label: 'Penny Drop', fieldName: 'PennyDrop', type: 'text' },
    ];

corporateDocumentColumns = [
    { label: 'MOA', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'MOAIcon' }, iconPosition: 'right' } },
    { label: 'AOA', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'AOAIcon' }, iconPosition: 'right' } },
    { label: 'BR', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'BRIcon' }, iconPosition: 'right',} },
    { label: 'LA', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'LAIcon' }, iconPosition: 'right'} },
    { label: 'TD', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'TDIcon' }, iconPosition: 'right'} },
    { label: 'PD', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'PDIcon' }, iconPosition: 'right' } },
    { label: 'SD', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'SDIcon' }, iconPosition: 'right'} },
    { label: 'POA', fieldName: '', type: 'text', cellAttributes: { iconName: { fieldName: 'POAIcon' }, iconPosition: 'right' } }
];




   /* corporateDocumentColumns = [
        //{ label: 'Fund', fieldName: 'Fund', type: 'text' },
        //{ label: 'Account Number', fieldName: 'Acno', type: 'text' },
        { label: 'MOA', fieldName: 'MOA', type: 'text' },
        { label: 'AOA', fieldName: 'AOA', type: 'text' },
        { label: 'BR', fieldName: 'BR', type: 'text' },
        { label: 'LA', fieldName: 'LA', type: 'text' },
        { label: 'TD', fieldName: 'TD', type: 'text' },
        { label: 'PD', fieldName: 'PD', type: 'text' },
        { label: 'SD', fieldName: 'SD', type: 'text' },
        { label: 'POA', fieldName: 'POA', type: 'text' },
    ];*/

    /*connectedCallback() {
        if(this.folioNumber){
            this.fetchBankData(this.folioNumber);
        }

    }*/
    
    fetchBankData(folioNum){
        console.log('fetching bank details again');
        if (!folioNum) return;
        this.isLoading = true;
        const reqData = { Folio: folioNum };
        getBankDetails({ reqData })
            .then((result) => {
                if (result) {
                    if (result.status && result.status.length > 0 && result.status[0].statuscode != "200") {
                       // this.showToast('Warning', 'Investor Bank Details -' + result.status[0].message, 'warning');
                       console.log('warning Investor Bank Details -'+ result.status[0].message);
                        return;
                    }
                    this.formatBankDetails(result.response);
                    this.isLoading = false;
                   // this.showToast('Success', 'Investor Bank Details retrieved successfully', 'success');
                }
                this.previousfolio = folioNum;
            })
            .catch((error) => {
                this.error = error;
                this.isLoading = false;
            });

    }
    fetchMultippleBankDetails(folioNum){
        if (!folioNum) return;
        this.isLoading = true;
        const reqData = { Folio: folioNum };
        GetMultipleBankRegDetails({reqData})
        .then((result) => {
                if (result) {
                    if (result.status && result.status.length > 0 && result.status[0].statuscode != "200") {
                       // this.showToast('Warning', 'Multiple Bank Details -' + result.status[0].message, 'warning');
                       console.log('Warning Multiple Bank Details -'+result.status[0].message);
                        return;
                    }
                    console.log('multipple bank details result---'+ JSON.stringify(result));
                    //this.showToast('Success', 'Multiple Bank Details retrieved successfully', 'success');
                    this.multipleBankData = result.response.map((item, index) => ({
                    key: index + 1, // Assign a unique key
                    BankName: item.BankName || '',
                    BankAcno: item.BankAcno ? item.BankAcno.toString() : '', 
                    DefaultBank: item.DefaultBank || '',
                    IFSC: item.IFSC || '',
                    City: item.City || '',
                    PennyDrop: item.PennyDrop || 'N/A' 
                }));

                console.log('Formatted Bank Data:', JSON.stringify(this.multipleBankData));
            } else {
                this.multipleBankData = []; 
            }
            
            this.isLoading = false;
            this.previousfolio = folioNum;
            })
            .catch((error) => {
                this.error = error;
                this.isLoading = false;
            });

    }

fetchCorporateDocuments(folioNum) {
    if (!folioNum) return;
    this.isLoading = true;
    const reqData = { Folio: folioNum };

    GetCorporateDocuments({ reqData })
        .then((result) => {
            if (result) {
                if (result.status && result.status.length > 0 && result.status[0].statuscode != "200") {
                        //this.showToast('Warning', 'Corporate Documents -' + result.status[0].message, 'warning');
                        console.log('Warning Corporate Documents -'+result.status[0].message);
                        return;
                    }
                console.log('GetCorporateDocuments result --' + JSON.stringify(result));
                //this.showToast('Success', 'Corporate Documents retrieved successfully', 'success');
                this.corporateDocumentData = result.response.map((item, index) => ({
                    key: index + 1,
                    MOAIcon: item.MOA === 'Y' ? 'action:approval' : (item.MOA === 'N' ? 'action:close' : ''),

                    AOAIcon: item.AOA === 'Y' ? 'action:approval' : (item.AOA === 'N' ? 'action:close' : ''),
                    BRIcon: item.BR === 'Y' ? 'action:approval' : (item.BR === 'N' ? 'action:close' : ''),
                    LAIcon: item.LA === 'Y' ? 'action:approval' :(item.LA === 'N' ? 'action:close' : ''),
                    TDIcon: item.TD === 'Y' ? 'action:approval' :  (item.TD === 'N' ? 'action:close' : ''),
                    PDIcon: item.PD === 'Y' ? 'action:approval' :(item.PD === 'N' ? 'action:close' : ''),
                    SDIcon: item.SD === 'Y' ? 'action:approval' : (item.SD === 'N' ? 'action:close' : ''),
                    POAIcon: item.POA === 'Y' ? 'action:approval' : (item.POA === 'N' ? 'action:close' :'')
                }));
            } else {
                this.corporateDocumentData = [];
            }
            this.isLoading = false;
        })
        .catch((error) => {
            this.error = error;
            this.isLoading = false;
        });
}



    /*fetchCorporateDocuments(folioNum){
        if (!folioNum) return;
        this.isLoading = true;
        const reqData = { Folio: folioNum};
        GetCorporateDocuments({ reqData })
            .then((result) => {
                if (result) {
                    console.log('GetCorporateDocuments result --'+JSON.stringify(result));
                     this.corporateDocumentData = result.response.map((item, index) => ({
                        key: index + 1, 
                        MOA: item.MOA || '',
                        AOA: item.AOA || '',
                        BR: item.BR || '',
                        LA: item.LA || '',
                        TD: item.TD || '',
                        PD: item.PD || '',
                        SD: item.SD || '',
                        POA: item.POA || ''
                    }));
                } else {
                    this.corporateDocumentData = []; 
                }
                this.isLoading = false;
            })
            .catch((error) => {
                this.error = error;
                this.isLoading = false;
            });

    }*/

    @api
    handlefolioChange(folioNumber){
        this.folioNumber= folioNumber;
        if(this.previousfolio != this.folioNumber){
            this.fetchBankData(this.folioNumber);
            this.fetchMultippleBankDetails(this.folioNumber);
            this.fetchCorporateDocuments(this.folioNumber);
        }
    }

    @api
    resetMaps() {
        this.bankDetailsData = [];
        this.multipleBankData = [];
        this.corporateDocumentData = [];
        this.folioNumber = null;
        this.previousfolio = null;
    }

    formatBankDetails(bankDetails) {
        if (bankDetails && Array.isArray(bankDetails)) {
            const fieldLabelMapping = {
                BankAcno: "Bank Account Number",
                BankName: "Bank Name",
                BnkAcType: "Bank Account Type",
                BankAdd1: "Address Line 1",
                BankAdd2: "Address Line 2",
                BankAdd3: "Address Line 3",
                BankCity: "City",
                BankPIN: "PIN Code",
                micrno: "MICR Number",
                Ifsccode: "IFSC Code",
                BankVerificationStatus: "Bank Verification Status",
                paymode: "Payment Mode",
                PennyDrop: "Penny Drop Status",
                PennyDropRemarks: "Penny Drop Remarks",
                Nameasperourrecords: "Name as per Our Records",
                NameasperBankrecords: "Name as per Bank Records",
                NameasperIT: "Name as per IT Records",
                NameasperKYC: "Name as per KYC",
                NPODeclaration: "NPO Declaration",
                NPORegitrationNo: "NPO Registration Number",
                PennyDropBankAccountNo: "Penny Drop Bank Account Number",
                IMPSFlag: "IMPS Flag Success / Rejected",
                IMPSFlagmatched: "IMPS Flag Matched",
                SourceFolio: "Source Folio",
                SourceofKflagupdation: "Source of K Flag Updation",
            };

            const details = bankDetails[0]; 
            this.bankDetailsData = Object.keys(details).map((key) => ({
                key: key,
                field: fieldLabelMapping[key] || key, // Use the long form if available, otherwise fallback to key
                value: details[key],
            }));
        }
    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }

}