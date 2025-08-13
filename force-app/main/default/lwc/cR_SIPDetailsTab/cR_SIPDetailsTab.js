import { LightningElement,api,track } from 'lwc';
import SIPDetailsAPI from '@salesforce/apex/CR_KfintechApiController.SIPDetailsAPI';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CR_SIPDetailsTab extends LightningElement {
    @api folioNumber; //= '19923755173';
    @api SchemeVal ="DV";
    @api PlanVal ="G";
 
    @track statusMessage = '';
    @track sipDetails = [];    
    @track error = '';
    @track isLoading = false;
 
    previousfolio = null;
 
    columns = [
        { label: 'Scheme', fieldName: 'Scheme',initialWidth: 400 },
        { label: 'Register IHNO', fieldName: 'Register IHNO', type: 'text',initialWidth: 150 },
        { label: 'Reg Date', fieldName: 'Reg Date', type: 'text',initialWidth: 150 },
        { label: 'Start Date', fieldName: 'Start Date', type: 'text',initialWidth: 150 },
        { label: 'End Date', fieldName: 'End Date', type: 'text',initialWidth: 150 },
        { label: 'Installment Amount', fieldName: 'Installment Amount', type: 'currency',initialWidth: 200, cellAttributes: { alignment: 'left' } },
        { label: 'Frequency', fieldName: 'Frequency',initialWidth: 150 },
        { label: 'Registration Mode', fieldName: 'Registration Mode',initialWidth: 150 },
        { label: 'UMRN No', fieldName: 'UMRN No',initialWidth: 150 },
        { label: 'Status', fieldName: 'Status',initialWidth: 150 },
        { label: 'SIP Cancellation Date', fieldName: 'SIP Cancellation Date', type: 'text',initialWidth: 200},
        { label: 'Remarks', fieldName: 'Remarks',initialWidth: 150 },
        { label: 'Cancellation Reason', fieldName: 'cancellationreason',initialWidth: 200 },
        { label: 'Step Up Flag', fieldName: 'StepUp Flag',initialWidth: 150 },
        { label: 'Pause SIP flag', fieldName: 'sippauseflag',initialWidth: 150 },
        { label: 'Pause From Date', fieldName: 'PausesipStartdt',initialWidth: 150 },
        { label: 'Pause To Date', fieldName: 'PausesipEnddt',initialWidth: 150 },
        { label: 'URN Active Date', fieldName: 'URN Active Date',initialWidth: 150 },
        { label: 'URN Bank Name', fieldName: 'URN Bankname',initialWidth: 150 },
        { label: 'TOP SIP Frequency', fieldName: 'TOPSIP Frequency',initialWidth: 200 },
        { label: 'TOP SIP ', fieldName: 'TOPSIP ',initialWidth: 150 },
        { label: 'URN NO', fieldName: 'URNNO',initialWidth: 150 },
    ];        
 
 
    /*connectedCallback() {
        if (this.folioNumber) {
            this.isLoading = true;
            this.fetchSIPDetails(this.folioNumber);
        }
    }*/

    fetchSIPDetails(){
        console.log('sip folio number', this.folioNumber);
        const reqData = { Folio : this.folioNumber};//, Scheme :this.SchemeVal, Plan : this.PlanVal 
        SIPDetailsAPI({ reqData })
            .then(data => {
                console.log('SIPresult'+JSON.stringify(data));
                if (data.status && data.status.length > 0 && data.status[0].statuscode != "200") {
                   // this.showToast('Warning', 'SIP Details -' + data.status[0].message, 'warning');
                   console.log('Warning SIP Details'+ data.status[0].message);
                    this.isLoading = false;
                    this.previousfolio = this.folioNumber;
                    return;
                }
                if (data && data.response) {
                    console.log('hfhf');
                      this.sipDetails = data.response.map(record => ({
                    ...record,
                    // Process or format specific fields if needed
                    InstallmentAmount: record['Installment Amount'], // Example: rename key or handle formatting
                    RegDate: record['Reg Date'], // Example: rename or format date
                    StartDate: record['Start Date'],
                    EndDate: record['End Date']}));
 
                    this.isLoading = false;
                    this.previousfolio = this.folioNumber;
                   // this.showToast('Success', 'SIP Details retrieved successfully', 'success');
                }
                else {
                    this.sipDetails = [];
                }
                this.isLoading = false;
                this.previousfolio = this.folioNumber;
               
            })
            .catch(error => {
                console.error('Error fetching data:', error);
                this.error = 'Failed to fetch SIP details.';
                this.isLoading = false;
               
            })
    }

    @api
    handlefolioChange(folioNumber){
        this.folioNumber= folioNumber;
        if(this.previousfolio != this.folioNumber){
            this.isLoading = true;
            this.fetchSIPDetails(this.folioNumber);
        }
    }

    @api
    resetMaps() {
        this.sipDetails = [];
        this.folioNumber = null;
        this.previousfolio = null;
    }

    formatDateToDDMMYYYY(dateString) {
     console.log('datestring'+dateString);
    if(dateString!=null && dateString!=undefined){
        const [year, month, day] =  dateString.split('-');
        return `${day}/${month}/${year}`;
    }else{
         return '';
    }
       
    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
 
}