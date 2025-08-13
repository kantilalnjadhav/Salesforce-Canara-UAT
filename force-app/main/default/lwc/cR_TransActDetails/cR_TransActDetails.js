import { LightningElement,api } from 'lwc';
import TransActDetailsAPI from '@salesforce/apex/CR_KfintechApiController.TransActDetailsAPI';
export default class CR_TransActDetails extends LightningElement {
 @api folioNumber;
 @api scheme;
data=[];

isloader=false;
columns = [
   // { label: 'Scheme', fieldName: 'schdesc', initialWidth: 600 },
    { label: 'IHNO', fieldName: 'Ihno', initialWidth: 150 },
    { label: 'Branch', fieldName: 'branch', initialWidth: 250 },
    { label: 'Transaction Type', fieldName: 'trtype', initialWidth: 150 },
    { label: 'Transaction Date', fieldName: 'trdate', type: 'text', initialWidth: 150 },
    { label: 'NAV Date', fieldName: 'NavDt', type: 'text', initialWidth: 150 },
    { label: 'Gross', fieldName: 'Amount', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' } },
    { label: 'NAV', fieldName: 'nav', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' } },
    { label: 'Price', fieldName: 'pop', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' }  },
    { label: 'Units', fieldName: 'Unt', initialWidth: 150 },
    { label: 'Stamp Duty Charges', fieldName: 'Stampdutycharges', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' } },
    { label: 'Load', fieldName: 'Load', initialWidth: 150 },
    { label: 'Transaction Charges', fieldName: 'Trxnchages', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' }  },
    { label: 'STT Amount', fieldName: 'sttamt', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' } },
    { label: 'TDS', fieldName: 'TDS', type: 'currency', initialWidth: 150, cellAttributes: { alignment: 'left' } },
    //{ label: 'Pop', fieldName: 'pop', initialWidth: 150 },
    //{ label: 'Unt', fieldName: 'Unt', initialWidth: 150 },
   // { label: 'STT Amount', fieldName: 'sttamt', type: 'currency', initialWidth: 150 },
    //{ label: 'Broker Code', fieldName: 'brokcode', initialWidth: 150 },
    //{ label: 'Payment Mode', fieldName: 'PayMode', initialWidth: 150 },
    //{ label: 'Payment Bank', fieldName: 'PayBank', initialWidth: 150 },
    //{ label: 'Micr Chq No', fieldName: 'MicrChqNo', initialWidth: 150 },
    //{ label: 'TDS', fieldName: 'TDS', type: 'currency', initialWidth: 150 },
    //{ label: 'Net Amount', fieldName: 'NetAmt', type: 'currency', initialWidth: 150 },
    //{ label: 'Application No', fieldName: 'appno', initialWidth: 150 },
    //{ label: 'Transaction Type', fieldName: 'trtype', initialWidth: 150 },
    //{ label: 'Branch', fieldName: 'branch', initialWidth: 250 },
    //{ label: 'Clear Status', fieldName: 'Clear Status', initialWidth: 150 },
    //{ label: 'Load', fieldName: 'Load', initialWidth: 150 },
    //{ label: 'Processed Date', fieldName: 'ProcessedDate', type: 'date', initialWidth: 150 },
    //{ label: 'Funding Date', fieldName: 'FundingDate', type: 'date', initialWidth: 150 },
    //{ label: 'Realization Date', fieldName: 'RealizationDate', type: 'date', initialWidth: 150 },
    //{ label: 'Instrument Date', fieldName: 'InstrumentDate', type: 'date', initialWidth: 150 },
    //{ label: 'IHNO', fieldName: 'Ihno', initialWidth: 150 },
    //{ label: 'NAV Date', fieldName: 'NavDt', type: 'date', initialWidth: 150 },
    //{ label: 'Sub Broker', fieldName: 'subbroker', initialWidth: 150 },
    //{ label: 'EUIN', fieldName: 'EUIN', initialWidth: 150 },
    //{ label: 'EUIN Validation', fieldName: 'EUIN Validation', initialWidth: 150 },
    //{ label: 'EUIN Declaration', fieldName: 'EUIN Declaration', initialWidth: 150 },
    //{ label: 'Sub Broker ARN', fieldName: 'Sub Broker ARN', initialWidth: 150 },
    //{ label: 'City Category', fieldName: 'CityCategory', initialWidth: 150 },
    //{ label: 'RIACode', fieldName: 'RIACode', initialWidth: 150 },
    //{ label: 'UTR No', fieldName: 'Utrno', initialWidth: 150 },
    //{ label: 'Stamp Duty Charges', fieldName: 'Stampdutycharges', type: 'currency', initialWidth: 150 },
    //{ label: 'Transaction Charges', fieldName: 'Trxnchages', type: 'currency', initialWidth: 150 }
];
connectedCallback() {
    this.onload();
}
onload(){
    this.isloader=true;
   // const request = {"Folio":"19963970292","Scheme":"BA","Plan":"GP","Option":""};
   console.log('scheme@@trans',this.scheme);
    console.log('scheme@@transff', this.folioNumber);
   //this.scheme='';
   //this.folioNumber="19963970292";
   //const request = {"Folio":"19963970292"};
   console.log('scheme@@transf',this.folioNumber);
   console.log('scheme@@transSC',this.scheme);
    const request = {"Folio":this.folioNumber,"Scheme":this.scheme};
     
     //const request = {"Folio":this.folioNumber};
        TransActDetailsAPI({ reqData: request })
            .then((result) => {
               
               console.log('result',result);
               let response=result.response;
            //    this.columns = Object.keys(response[0]).map((key,index) => ({
            //     label: key,
            //     fieldName: key,
            //     type: this.determineColumnType(response[0][key]),
            //     initialWidth: 200, // Set column width
            //  cellAttributes: {alignment: 'left' }
            //     //initialWidth:index==0 ? 400 :initialWidth,
            //     //cellAttributes: index!=0 ? { alignment: 'left' } :cellAttributes,
            // }));
               this.data = response.map((item, index) => ({
                ...item,
                Id: index + 1,
            }));
              this.isloader=false;
            })
            .catch((error) => {
                console.log('Error calling Investor API:', error);
            
            })
            
}
  determineColumnType(value) {
        if (value === null || value === '') {
            return 'text';
        }
        if (!isNaN(value) && value !== '') {
            return 'number';
        }
        if (Date.parse(value)) {
            return 'date';
        }
        return 'text';
    }

}