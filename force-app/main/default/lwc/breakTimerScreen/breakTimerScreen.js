import { LightningElement } from 'lwc';
import lunchmaxBreakTime from '@salesforce/label/c.LunchBreakTime';
export default class BreakTimerScreen extends LightningElement {
    currentTime = 0;
    timerInterval;
    maxBreakTime =lunchmaxBreakTime;
    //maxBreakTime = 60;  //1800 second   30 min
    isBreachTime = false;

   /* connectedCallback() {
        this.startTimer();
        
    }*/
     connectedCallback() {
        // Check if there's an existing break timer in sessionStorage
        const storedState = sessionStorage.getItem('breakTimerState');
        
        if (storedState) {
            // Resume existing timer
            this.breakStartTime = JSON.parse(storedState).startTime;
            this.currentTime = this.calculateElapsedTime();
        } else {
            // Start new timer
            this.breakStartTime = new Date().getTime();
            sessionStorage.setItem('breakTimerState', JSON.stringify({
                startTime: this.breakStartTime,
                type: 'Break'
            }));
        }
        
        this.startTimer();
    }
    calculateElapsedTime() {
        if (!this.breakStartTime) return 0;
        
        const currentTime = new Date().getTime();
        return Math.floor((currentTime - this.breakStartTime) / 1000);
    }

    startTimer(){
        this.timerInterval = setInterval(()=>{
            this.currentTime++;
            if(this.currentTime >=this.maxBreakTime){
                this.isBreachTime = true;

            }
        }, 1000);
    }
    get formattedTime() {
    const hours = Math.floor(this.currentTime / (60 * 60)); // Divide by 3600 (60 minutes * 60 seconds)
    const minutes = Math.floor((this.currentTime % (60 * 60)) / 60); // Get remaining minutes after hours
    const seconds = this.currentTime % 60; // Get remaining seconds
    
    return `${hours.toString().padStart(2, '0')}:${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;

    }
    /*get formattedTime(){
        const minutes = Math.floor(this.currentTime / 60);
        const seconds = this.currentTime % 60;
        
        return `${hours.toString().padStart(2, '0')}:${minutes.toString().padStart(2, '0')}:${seconds.toString().padStart(2, '0')}`;
    }*/
    get timerClass() {
        return this.isBreachTime ? 'timer-breach' : 'timer-normal';
    }

    
    handleEndBreak(){
        clearInterval(this.timerInterval);
        // Clear stored timer state
        sessionStorage.removeItem('breakTimerState');
        this.dispatchEvent(new CustomEvent('endbreak'));
    }
disconnectedCallback() {
        if (this.timerInterval) {
            clearInterval(this.timerInterval);
        }
    }


}