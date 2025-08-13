import { LightningElement, api, track} from 'lwc';
import { NavigationMixin } from "lightning/navigation";

export default class IncomingCallScreen extends NavigationMixin(LightningElement) {
    @api incomingCallNumber = '';
    @api incomingCallerName = 'Searching...';
    @api callerTypeandLanguage = '';
    callStatus = 'Incoming Call';
    isAnswered = false;
    @track isMuted = false;
    @track isHold = false;
     @track holdCount = 0;
    
    @track elapsedTime = 0;
    @track timerInterval;

     // Wrap-up related properties
    @track isInWrapUp = false;
    @track wrapUpTimeRemaining = 60;
    @track wrapUpInterval;


    connectedCallback() {
        console.log('=== IncomingCallScreen Initialized ===');
        console.log('Initial State:', {
            callNumber: this.incomingCallNumber,
            isAnswered: this.isAnswered,
            isInWrapUp: this.isInWrapUp
        });
    }



    get formattedTime() {
    const hours = Math.floor(this.elapsedTime / 3600);
    const minutes = Math.floor((this.elapsedTime % 3600) / 60);
    const seconds = this.elapsedTime % 60;
    
    return `${hours < 10 ? '0' : ''}${hours}:${minutes < 10 ? '0' : ''}${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
}

    
    /*get formattedTime() {
        const minutes = Math.floor(this.elapsedTime / 60);
        const seconds = this.elapsedTime % 60;
        return `${minutes}:${seconds < 10 ? '0' : ''}${seconds}`;
    }*/

    acceptCall() {
        console.log('Call Accepted');
        this.isAnswered = true;
        this.isCallActive = true;
        this.startTimer(); 
        this.callStatus = 'On Call';

        const acceptCallEvent = new CustomEvent('accept_call');
        this.dispatchEvent(acceptCallEvent);
    }

    declineCall() {
        console.log('Call Declined');
        this.isAnswered = false;
         this.stopAndResetTimer(); 

        const declineCallEvent = new CustomEvent('disconnect_call');
        this.dispatchEvent(declineCallEvent);
    }
   
   
   
    startTimer() {
        this.stopAndResetTimer(); 
        this.timerInterval = setInterval(() => {
            this.elapsedTime += 1;
        }, 1000);
    }

    stopAndResetTimer() {
        clearInterval(this.timerInterval);
        this.elapsedTime = 0;
    }

    toggleMute() {
        this.isMuted = !this.isMuted;
        console.log(`Muted: ${this.isMuted}`);
        const muteCallEvent = new CustomEvent('toggel_mic');
        this.dispatchEvent(muteCallEvent);
    }
    get muteIcon() {
        return this.isMuted ? 'utility:muted' : 'utility:unmuted';
    }

    toggleHold() {
        this.isHold = !this.isHold;
        console.log(`Hold: ${this.isHold}`);
        const muteCallEvent = new CustomEvent('toggelhold');
        this.dispatchEvent(muteCallEvent);
    }

   /* get holdIconClass() {
    return this.isHold ? 'hold-active' : 'hold-inactive';
}*/
    get holdIconClass() {
    if (this.isHold) {
        this.callStatus = 'On Hold';
        return 'hold-active';
    } else {
        this.callStatus = 'On Call';
        return 'hold-inactive';
    }
}

   /* get holdIcon() {
        if(this.isHold) {
            this.callStatus = 'On Hold';
            return 'utility:play';
        } else {
            this.callStatus = 'On call';
            return 'utility:pause';
        }
    }*/

    /*get muteIcon() {
        return this.isMuted ? 'utility:unmuted' : 'utility:muted';
    }*/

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