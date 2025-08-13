import { LightningElement, api,track} from 'lwc';
export default class CR_SchemeDetails extends LightningElement {
    //@api schemeData = [];

    @track _schemeData = [];  // Internal tracked variable

    @api
    set schemeData(value) {
        if (value) {
            console.log('schemeData updated:', JSON.stringify(value));
            this._schemeData = value.map(record => ({
                ...record,
                investAmount: this.formatCurrency(record.investAmount),
                currentNAV: this.formatCurrency(record.currentNAV),
                currentAmount: this.formatCurrency(record.currentAmount)
            }));
        }
    }
    
    get schemeData() {
        return this._schemeData;
    }
    @api scheme;
    @api folioNumber;
    
    schemecolumns = [
        { label: 'Scheme', fieldName: 'scheme', type: 'text', initialWidth: 700 },
        { label: 'Invest Amount', fieldName: 'investAmount', type: 'currency', cellAttributes: { alignment: 'left' } },
        { label: 'Nav Date', fieldName: 'navDate', type: 'date' },
        { label: 'Current NAV', fieldName: 'currentNAV', type: 'text' },
        { label: 'Balance Units', fieldName: 'balanceUnits', type: 'number', cellAttributes: { alignment: 'left' } },
        { label: 'Current Amount', fieldName: 'currentAmount', type: 'currency', cellAttributes: { alignment: 'left' } }
    ];
    connectedCallback() {
       console.log('schemeData' ,JSON.stringify(this.schemeData)) ;
        console.log('folioNumber' ,this.folioNumber) ;
    }

    formatCurrency(value) {
        if (!value) return '₹0.00'; // Default value if null/undefined
        return new Intl.NumberFormat('en-IN', {
            style: 'currency',
            currency: 'INR',
            minimumFractionDigits: 2
        }).format(value);
    }
    
  toggleAccordion(event) {
        console.log('inside');
         this.scheme = event.target.dataset.id;
          console.log(' this.scheme@', this.scheme);
            this._schemeData = this._schemeData.map(record => ({
                ...record, 
                selectedscheme: record.scheme === this.scheme
            }));
      
        console.log('schemeData' ,JSON.stringify(this._schemeData)) ;
        
    }
    unselectedAction(event){
        console.log('inside@@@');
         this.scheme = event.target.dataset.id;
         console.log(' this.scheme@@@', this.scheme);
            this._schemeData = this._schemeData.map(record => ({
                ...record, 
                selectedscheme: false
            }));
      
         console.log('schemeData' ,JSON.stringify(this._schemeData)) ; 
    }
   
}