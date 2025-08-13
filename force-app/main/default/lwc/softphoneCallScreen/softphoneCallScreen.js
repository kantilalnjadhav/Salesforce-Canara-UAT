import { LightningElement, api,track } from 'lwc';
import { NavigationMixin } from "lightning/navigation";

export default class SoftphoneCallScreen extends NavigationMixin(LightningElement) {
    @api outgoingCallNumber = '';
    @api outgoingCallerName = 'Searching...';
    callStatus = 'Outgoing Call';
    isMuted = false;
    @track isHold = false;
    isCallActive = false;
    @track timeElapsed = 0;
    timerInterval;
    @track isMuted = false; // Track mute state
    isCallAccepted = false;


    connectedCallback() {
        sforce.opencti.setSoftphonePanelVisibility({ visible: true});
    }
    disconnectedCallback() {
        this.stopTimer();
        
    
    }

     @api
    handleCallAccepted() {
        console.log('call handleAccepted');
        this.isCallActive = true;
        this.startTimer();
        this.isCallAccepted = true;
    }
     startTimer() {
        try {
            console.log('Starting timer...');
            this.isCallActive = true;
            this.timeElapsed = 0;
            this.timerInterval = setInterval(() => {
                this.timeElapsed += 1;
                console.log('Current time:', this.formattedTime); 
            }, 1000);
        } catch (error) {
            console.error('Error starting timer:', error);
        }
    }
    stopTimer() {
        clearInterval(this.timerInterval);
        this.timeElapsed = 0;
        this.isCallActive = false;
    }

    get formattedTime() {
    const hours = Math.floor(this.timeElapsed / 3600);
    const minutes = Math.floor((this.timeElapsed % 3600) / 60);
    const seconds = this.timeElapsed % 60;
    
    const formattedTime = `${hours.toString().padStart(2, '0')}:${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
    console.log('Formatted time:', formattedTime, 'timeElapsed:', this.timeElapsed, 'isCallActive:', this.isCallActive);
    
    return formattedTime;
}
     /*get formattedTime() {
        const minutes = Math.floor(this.timeElapsed / 60);
        const seconds = this.timeElapsed % 60;
        const formattedTime= `${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
                console.log('Formatted time:', formattedTime, 'timeElapsed:', this.timeElapsed, 'isCallActive:', this.isCallActive);

        return formattedTime;
    }*/

    declineCall() {
        console.log('Call Declined');
        this.stopTimer();
        const declineCallEvent = new CustomEvent('disconnectcall');
        this.dispatchEvent(declineCallEvent);

    
    }

    toggleMute() {
        this.isMuted = !this.isMuted;
        const muteCallEvent = new CustomEvent('toggelmic', {
            detail: { muted: this.isMuted }
        });
        this.dispatchEvent(muteCallEvent);
    }

    get muteIcon() {
        return this.isMuted ? 'utility:muted' : 'utility:unmuted';
    }

    /*toggleMute() {
        this.isMuted = !this.isMuted;
        console.log(`Muted: ${this.isMuted}`);
        const muteCallEvent = new CustomEvent('toggelmic');
        this.dispatchEvent(muteCallEvent);
    }

    get muteIcon() {
        return this.isMuted ? 'utility:unmuted' : 'utility:muted';
    }*/

       toggleHold() {
        this.isHold = !this.isHold;
        const holdCallEvent = new CustomEvent('toggelhold');
        this.dispatchEvent(holdCallEvent);
    }

     get holdIconClass() {
    if (this.isHold) {
        this.callStatus = 'On Hold';
        return 'hold-active';
    } else {
        this.callStatus = 'On Call';
        return 'hold-inactive';
    }
}

   /* toggleHold() {
        this.isHold = !this.isHold;
        console.log(`Hold: ${this.isHold}`);
        const muteCallEvent = new CustomEvent('toggelhold');
        this.dispatchEvent(muteCallEvent);
    }*/

    /*get holdIcon() {
        if(this.isHold) {
            this.callStatus = 'On Hold';
            return 'utility:play';
        } else {
            this.callStatus = 'Outgoing Call';
            return 'utility:pause';
        }
        // return this.isHold ? 'utility:play' : 'utility:pause';
    } */   
    

    openNewCase() {
        
        this[NavigationMixin.Navigate]({
            type: "standard__objectPage",
            attributes: {
                objectApiName: 'Case',
                actionName: "new",
            }
        });
    }
}