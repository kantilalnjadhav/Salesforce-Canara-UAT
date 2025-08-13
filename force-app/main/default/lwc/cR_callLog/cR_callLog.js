import { LightningElement, wire, api } from 'lwc';
import getCallLogs from '@salesforce/apex/CR_callLogController.getCallLogs';
import { refreshApex } from '@salesforce/apex';
export default class CR_callLog extends LightningElement {
    callLogs;
    error;
    setColor = false;

    @wire(getCallLogs)
    wiredCallLogs({ error, data }) {
        if (data) {
            this.callLogs = data.map(record => {
                const userName = record.userName || 'Unknown Caller';
                const phNumber = record.fromPhoneNumber;
                const color = record.iconColour;
                console.log('phNumber' + phNumber);
                const userInitial = userName !== 'Unknown Caller' ? userName.charAt(0) : null;
                //const userInitial = userName ? userName.charAt(0) : null;
                const hasUserName = Boolean(userInitial);
                console.log('color' + color);
                //const iconColourIsRed = record.iconColour && record.iconColour.toLowerCase() === 'red';
                //const iconColourIsblue = record.iconColour && record.iconColour.toLowerCase() === 'blue';
                let iconClass = '';
                if (color === 'red') {
                    iconClass = 'slds-icon-text-red';
                } else if (color === 'blue') {
                    iconClass = 'slds-icon-text-blue';
                }else if(color === 'green'){
                    iconClass = 'slds-icon-text-green';
                }
                const formattedCallStartTime = this.formatDateTime(record.CallStartTime);
                return { ...record, userInitial, hasUserName, iconClass,formattedCallStartTime };
            });
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.callLogs = undefined;
        }
    }
    formatDateTime(isoString) {
        if (!isoString) return '';
        const date = new Date(isoString);
        return date.toLocaleString('en-GB', {
            day: '2-digit',
            month: '2-digit',
            year: 'numeric',
            hour: 'numeric',
            minute: '2-digit',
            hour12: true
        });
    }
    handleRefresh() {
        //refreshApex(this.callLogs);
    }

}