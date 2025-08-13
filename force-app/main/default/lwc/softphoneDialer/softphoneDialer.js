import { api, LightningElement, track, wire } from 'lwc';
import { loadScript } from 'lightning/platformResourceLoader';
import CLICK_TO_DIAL from '@salesforce/resourceUrl/OpenCTIScript';
import AGENT_CALL_LOG_OBJECT from '@salesforce/schema/Agent_Call_Log__c';
import TYPE_FIELD from '@salesforce/schema/Agent_Call_Log__c.Type__c';
import { getPicklistValues } from 'lightning/uiObjectInfoApi';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import createAgentStatusLog from '@salesforce/apex/CR_SoftPhoneCallLogs.createAgentStatusLog';
//import getCurrentAgentStatus from '@salesforce/apex/CR_SoftPhoneCallLogs.getCurrentAgentStatus';

export default class SoftphoneDialer extends LightningElement {
    @api connectionStatus = 'Not Connected';
    @api isAvailable = false;
    @track dialedNumber = '';
    @track selectedCountryCode = '+1';
    @track statusOptions = [];
    @track selectedStatus = '';
    @track previousStatus = '';
    @track isRinging = false;
    @track initialLoadComplete = false;
    @track showDialer = true;

    @track countryCodeOptions = [
        { label: '+1 (USA)', value: '+1' },
        { label: '+44 (UK)', value: '+44' },
        { label: '+91 (India)', value: '+91' },
        { label: '+61 (Australia)', value: '+61' },
        { label: '+81 (Japan)', value: '+81' }
    ];

    buttons = [
        { label: '1' }, { label: '2' }, { label: '3' },
        { label: '4' }, { label: '5' }, { label: '6' },
        { label: '7' }, { label: '8' }, { label: '9' },
        { label: '*' }, { label: '0' }, { label: '#' }
    ];

    isclicktodial = false;

    @wire(getObjectInfo, { objectApiName: AGENT_CALL_LOG_OBJECT })
    objectInfo;

    @wire(getPicklistValues, { recordTypeId: '$objectInfo.data.defaultRecordTypeId', fieldApiName: TYPE_FIELD })
    typePicklistValues({ error, data }) {
        if (data) {
            console.log('Type picklist values received:', data);
            this.statusOptions = data.values
                .filter(item => !['Call', 'Call Log','Wrap-up','Reserve','Talk','Hold','Dial'].includes(item.value))
                .map(item => ({
                    label: item.label,
                    value: item.value
                }));
                 // Always set to Available, regardless of saved status
        this.selectedStatus = 'Available';
        this.isAvailable = true;
        //this.connectionStatus = 'Connecting...';
        //this.connectionStatus = 'Connected';
        // Force the combobox to show Available
        const combobox = this.template.querySelector('lightning-combobox');
        if (combobox) {
            combobox.value = 'Available';
            
        }
        
        } else if (error) {
            console.error('Error loading Type picklist values:', error);
        }
    }
 /* async connectedCallback() {
    if (!this.isclicktodial) {
        console.log('connected call back');
        
        // NEW: Check current agent status before setting Available
        try {
            const currentStatus = await getCurrentAgentStatus();
            console.log('Current agent status:', currentStatus);
            
            // Only set Available if not currently on a call
            if (currentStatus && !['Talk', 'Hold', 'Ringing', 'Dial'].includes(currentStatus)) {
                this.selectedStatus = 'Available';
                this.isAvailable = true;
                this.connectionStatus = 'Connected'; // FIXED: Always Connected
                createAgentStatusLog({ agentType: 'Available' });
            } else if (currentStatus && ['Talk', 'Hold', 'Ringing', 'Dial'].includes(currentStatus)) {
                // Keep current call status but show Connected
                this.selectedStatus = currentStatus;
                this.isAvailable = true;
                this.connectionStatus = 'Connected'; // FIXED: Keep Connected even on call
            } else {
                // No active call, set to Available
                this.selectedStatus = 'Available';
                this.isAvailable = true;
                this.connectionStatus = 'Connected';
                createAgentStatusLog({ agentType: 'Available' });
            }
        } catch (error) {
            // Fallback to Available if error
            this.selectedStatus = 'Available';
            this.isAvailable = true;
            this.connectionStatus = 'Connected';
            createAgentStatusLog({ agentType: 'Available' });
        }
        
        this.clickToDial();
    }
}*/

    connectedCallback() {
        if (!this.isclicktodial) {


            console.log('connected call back');
            this.selectedStatus = 'Available';
        this.isAvailable = true;
       // this.connectionStatus = 'Connecting...'; // Start with Connecting
       //this.connectionStatus = 'Connected';
        this.initialLoadComplete = true;
         localStorage.setItem('lastActiveStatus', 'Available');

         createAgentStatusLog({ agentType: 'Available' })
            .then(result => {
                console.log('Agent status set to Available');
                this.clickToDial();
                
            })
            .catch(error => {
                console.error('Error updating agent status:', error);
                this.connectionStatus = 'Not Connected';
            });
            
        
            this.clickToDial();
           
        }
    }
  // Added new method to handle SIP connection status updates
     @api updateConnectionStatus(status) {
        console.log('Updating connection status:', status);
        this.connectionStatus = status;

       
    }
   

    @api preserveCurrentStatus() {
        // Store current status regardless of what it is
        localStorage.setItem('lastActiveStatus', this.selectedStatus);
    }

    @api restoreStatus() {
        // Modified to maintain Available status after call
         this.selectedStatus = 'Available';
    this.isAvailable = true;
    this.connectionStatus = 'Connected';
    localStorage.setItem('lastActiveStatus', 'Available');
       /* if (this.connectionStatus === 'Connected') {
            const savedStatus = localStorage.getItem('lastActiveStatus');
            if (savedStatus) {
                this.selectedStatus = savedStatus;
                this.isAvailable = savedStatus === 'Available';
            } else if (this.selectedStatus === 'Available') {
                // Maintain Available status if it was previously set
                localStorage.setItem('lastActiveStatus', 'Available');
            }
        }*/
    }

    clickToDial() {
        console.log('click to dial');
        loadScript(this, CLICK_TO_DIAL)
            .then(() => {
                console.log('click to dial loaded');
                if (typeof sforce !== 'undefined' && sforce.opencti) {
                    if (this.isAvailable) {
                        setTimeout(() => {
                            sforce.opencti.enableClickToDial();
                        }, 2000);
                        this.isclicktodial = true;
                    }
                } else {
                    this.callStatus = 'sforce is not defined. Please ensure the Open CTI library is properly loaded.';
                }
            })
            .catch(error => {
                this.callStatus = 'Error loading scripts: ' + error.message;
            });
    }

    handleNumberClick(event) {
        const value = event.target.dataset.value;
        this.dialedNumber += value;
    }

    handleInputChange(event) {
        this.dialedNumber = event.target.value;
    }

    handleCountryCodeChange(event) {    
        this.selectedCountryCode = event.target.value;
    }

    handleCall() {
       // if (this.isAvailable) {
            if (this.dialedNumber) {
                const fullNumber = `${this.selectedCountryCode}${this.dialedNumber}`;
                console.log('Calling:', fullNumber);
                this.dispatchEvent(new CustomEvent('make_call', {
                    detail: { phoneNumber: this.dialedNumber }
                }));
            } else {
                alert('Please enter a number to call.');
            }
       // } 
       // else {
           // alert('You are unavailable. Please select available option.');
        //}
    }


   
handleToggleChange(event) {
    if (this.isRinging) {
        event.preventDefault();
        return;
    }
    
    const newStatus = event.target.value;
    if (!newStatus) return;
    
    // Use setStatus method only
    this.setStatus(newStatus);
}

@api setStatus(newStatus) {
    if (!this.isRinging) {
        console.log('Setting status to:', newStatus);
        
        // Force update the combobox value
        this.selectedStatus = newStatus;
        this.isAvailable = newStatus === 'Available';

        if (typeof sforce !== 'undefined' && sforce.opencti) {
            sforce.opencti.enableClickToDial();
        }
        
        // Update connection status
       /* if (this.isAvailable) {
            this.connectionStatus = 'Connected';
            if (typeof sforce !== 'undefined' && sforce.opencti) {
                sforce.opencti.enableClickToDial();
            }
        }*/
        
        // Save to localStorage
        localStorage.setItem('lastActiveStatus', newStatus);
        
        // Create agent status log
        createAgentStatusLog({ agentType: newStatus })
            .then(result => {
                console.log('Agent status updated:', newStatus);
                
                // Force refresh the combobox
                this.template.querySelector('lightning-combobox').value = newStatus;
                
                // Dispatch status change event
                this.dispatchEvent(new CustomEvent('change_user_status', {
                    detail: {
                        available: this.isAvailable,
                        status: newStatus,
                        previousStatus: this.previousStatus
                    }
                }));
                
                // Update previous status after event dispatch
                this.previousStatus = newStatus;
            })
            .catch(error => {
                console.error('Error updating agent status:', error);
            });
    }
}

    get toggleLabel() {
        return this.isAvailable ? 'Available  ' : 'Unavailable';
    }

    get statusCircleStyle() {
        switch (this.connectionStatus) {
            case 'Connected':
                return 'background-color: green;';
            case 'Connecting...':
                return 'background-color: yellow;';
            case 'Not Connected':
                return 'background-color: red;';
            case 'Busy...':
                return 'background-color: blue;';
            default:
                return 'background-color: grey;';
        }
    }
}