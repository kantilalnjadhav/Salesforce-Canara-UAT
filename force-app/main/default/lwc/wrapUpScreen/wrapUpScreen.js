import { LightningElement, api } from 'lwc';
import wrapup from '@salesforce/label/c.wrapup';
import createAgentStatusLog from '@salesforce/apex/CR_SoftPhoneCallLogs.createAgentStatusLog';

export default class WrapUpScreen extends LightningElement {
    currentTime = 0;
    timerInterval;
    maxWrapUpTime = wrapup;
    isBreachTime = false;
    breakStartTime;

    connectedCallback() {
        // Check for existing wrap-up timer in sessionStorage
        const storedState = sessionStorage.getItem('wrapUpTimerState');
        
        if (storedState) {
            // Resume existing timer
            this.breakStartTime = JSON.parse(storedState).startTime;
            this.currentTime = this.calculateElapsedTime();
        } else {
            // Start new timer
            this.breakStartTime = new Date().getTime();
            sessionStorage.setItem('wrapUpTimerState', JSON.stringify({
                startTime: this.breakStartTime,
                type: 'WrapUp'
            }));
        }
        
        this.startTimer();
        
        // Create agent status log
        createAgentStatusLog({ agentType: 'Wrap-up' })
            .then(result => {
                console.log('Agent status set to WrapUp');
            })
            .catch(error => {
                console.error('Error updating agent status:', error);
            });

        // Notify parent that wrap-up has started
        this.dispatchEvent(new CustomEvent('wrapupstarted'));
    }

    calculateElapsedTime() {
        if (!this.breakStartTime) return 0;
        
        const currentTime = new Date().getTime();
        return Math.floor((currentTime - this.breakStartTime) / 1000);
    }

    startTimer() {
        this.timerInterval = setInterval(() => {
            this.currentTime++;
            if (this.currentTime >= this.maxWrapUpTime) {
                this.isBreachTime = true;
            }
        }, 1000);
    }

    get formattedTime() {
        const hours = Math.floor(this.currentTime / (60 * 60));
        const minutes = Math.floor((this.currentTime % (60 * 60)) / 60);
        const seconds = this.currentTime % 60;
        
        return `${hours.toString().padStart(2, '0')}:${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
    }

    get timerClass() {
        return this.isBreachTime ? 'timer-breach' : 'timer-normal';
    }

    handleEndWrapUp() {
        clearInterval(this.timerInterval);
        // Clear stored timer state
        sessionStorage.removeItem('wrapUpTimerState');
        this.dispatchEvent(new CustomEvent('wrapupcomplete'));
    }

    disconnectedCallback() {
        if (this.timerInterval) {
            clearInterval(this.timerInterval);
        }
    }
}


/*import { LightningElement, api } from 'lwc';
import 	wrapup from '@salesforce/label/c.wrapup';
import createAgentStatusLog from '@salesforce/apex/CR_SoftPhoneCallLogs.createAgentStatusLog';

export default class WrapUpScreen extends LightningElement {
                    @api timeRemaining = wrapup;
    //@api timeRemaining = 60;
    timerInterval;

    connectedCallback() {
        this.startTimer();
        // Notify parent that wrap-up has started
        this.dispatchEvent(new CustomEvent('wrapupstarted'));
    }
   

    disconnectedCallback() {
        this.clearTimer();
    }

    startTimer() {
        this.timerInterval = setInterval(() => {
            if (this.timeRemaining > 0) {
                this.timeRemaining--;
            } else {
                this.clearTimer();
               this.handleTimerComplete();
                //this.dispatchEvent(new CustomEvent('wrapupcomplete'));
            }
        }, 1000);
    

         createAgentStatusLog({ agentType: 'Wrap-up' })
            .then(result => {
                console.log('Agent status set to WrapUp');
            })
            .catch(error => {
                console.error('Error updating agent status:', error);
            });
    }
    handleTimerComplete(){
        this.clearTimer;
        this.dispatchEvent(new CustomEvent('wrapupcomplete'));
    }

    handleEndWrapUp(){
        this.handleTimerComplete();
    }

    clearTimer() {
        if (this.timerInterval) {
            clearInterval(this.timerInterval);
        }
    }

    get formattedTime() {
        const minutes = Math.floor(this.timeRemaining / 60);
        const seconds = this.timeRemaining % 60;
        return `${minutes}:${seconds.toString().padStart(2, '0')}`;
    }
}*/