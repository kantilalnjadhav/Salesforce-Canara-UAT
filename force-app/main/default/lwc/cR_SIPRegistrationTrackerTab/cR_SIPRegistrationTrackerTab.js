import { LightningElement,api,track,wire } from 'lwc';
import SIPRegistrationTrackerAPI from '@salesforce/apex/CR_KfintechApiController.SIPRegistrationTrackerAPI';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
export default class CR_SIPRegistrationTrackerTab extends LightningElement {
    @api folioNumber;
    @api SchemeVal ="DV";
    @api PlanVal ="G";
    columns = [
        { label: 'Fund', fieldName: 'fund',initialWidth: 100 },
        { label: 'Reporting Date', fieldName: 'reportingDate',initialWidth: 150 },
        { label: 'IHNO', fieldName: 'ihno',initialWidth: 150 },
        { label: 'Cycle ID', fieldName: 'cycleid',initialWidth: 150 },
        { label: 'Investment Amount', fieldName: 'instamt', type: 'currency', initialWidth: 200, cellAttributes: { alignment: 'left' }},
        { label: 'Registration Bank', fieldName: 'regbank',initialWidth: 200 },
        { label: 'Investor Debit Account', fieldName: 'invDebitacno',initialWidth: 150 },
        { label: 'Registration Status', fieldName: 'regstatus',initialWidth: 150 },
        { label: 'SIP Type', fieldName: 'sipType',initialWidth: 150 },
        { label: 'Registration Confirmation Number', fieldName: 'regconfon',initialWidth: 200 },
        { label: 'Branch Code', fieldName: 'branchCode',initialWidth: 150 },
        { label: 'Transaction Type', fieldName: 'trType',initialWidth: 150 },
        { label: 'Physical Record Flag', fieldName: 'phyRecFlag',initialWidth: 200 },
        { label: 'Physical Record Date', fieldName: 'phyRecDt',initialWidth: 200 }
    ];
    data = [];  // To store the processed data
    error = '';
    isLoading = false;
    previousfolio = null;




    /*connectedCallback() {
        if (this.folioNumber) {
            this.isLoading = true;
            this.fetchSIPTracker(this.folioNumber);
        }
    }*/

    fetchSIPTracker(folioNum){
        console.log('sip folio number', folioNum);
        const reqData = { Folio : folioNum};//, Scheme :this.SchemeVal, Plan : this.PlanVal 
        SIPRegistrationTrackerAPI({ reqData })
            .then(data => {

                if (data.status && data.status.length > 0 && data.status[0].statuscode != "200") {
                       // this.showToast('Warning', 'SIP Registration Tracker -' + data.status[0].message, 'warning');
                       console.log('Warning SIP Registration Tracker -'+data.status[0].message);
                        this.isLoading = false;
                        this.previousfolio = folioNum;
                        return;
                    }

                console.log('SIP Registration Tracker'+JSON.stringify(data));
                const status = data.status[0].statuscode;
                if (status === 200) {
                    //this.showToast('Success', 'SIP Registration Tracker retrieved successfully', 'success');
                    // If status is successful, extract the response data
                    this.data = data.response.map(record => {
                        return {
                            fund: record.fund,
                            reportingDate: record['Reporting Date'],
                            ihno: record.IHNO,
                            cycleid: record.cycleid,
                            instamt: record.instamt,
                            regbank: record.Regbank,
                            invDebitacno: record.InvDebitacno,
                            regstatus: record.regstatus,
                            sipType: record.SipType,
                            regconfon: record.regconfon || 'Not available',
                            branchCode: record.BranchCode,
                            trType: record.TrType,
                            phyRecFlag: record.PhyRecFlag,
                            phyRecDt: record.PhyRecDt
                        };
                    });
                    this.isLoading = false;
                this.previousfolio = folioNum;
                } else {
                    this.error = 'Failed to fetch data from SIPRegistrationTracker API.';
                }
                this.isLoading = false;
                this.previousfolio = folioNum;
                 })
            .catch(error => {
                console.error('Error fetching data:', error);
                this.error = 'Failed to fetch SIPRegistrationTracker details.';
                this.isLoading = false;
               
            })

    }
    @api
    handlefolioChange(folioNumber){
        this.folioNumber= folioNumber;
        if(this.previousfolio != this.folioNumber){
            this.isLoading = true;
            this.fetchSIPTracker(this.folioNumber);
        }
    }

    @api
    resetMaps() {
        this.data = [];
        this.folioNumber = null;
        this.previousfolio = null;
    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
}