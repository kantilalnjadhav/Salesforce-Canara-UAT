import { LightningElement } from 'lwc';
import {FlowNavigationFinishEvent} from 'lightning/flowSupport';
import { loadScript } from 'lightning/platformResourceLoader';
const CONFETTI_CDN = 'https://cdn.jsdelivr.net/npm/canvas-confetti@1.5.1/dist/confetti.browser.min.js';

export default class CR_flowSuccessScreen extends LightningElement {
     isConfettiLoaded = false;

     launchConfetti() {
        if (!window.confetti) return;

        const duration = 3 * 1000;
        const animationEnd = Date.now() + duration;

        (function frame() {
            // Burst 1: Small hearts from left
            window.confetti({
                particleCount: 2,
                angle: 60,
                spread: 120,
                origin: { x: 0, y: 0.6 },
                shapes: ['star', 'heart'],
                colors: ['#a6efef', '#343b43'],
                scalar: 2 // smaller hearts
            });

            // Burst 2: Medium stars from right
            window.confetti({
                particleCount: 2,
                angle: 120,
                spread: 120,
                origin: { x: 1, y: 0.6 },
                shapes: ['star', 'heart'],
                colors: ['#a6efef', '#343b43'],
                scalar: 2
            });

            // Burst 3: Larger classic confetti from top
            window.confetti({
                particleCount: 2,
                angle: 90,
                spread: 120,
                origin: { x: 0.5, y: 0 },
                colors: ['#a6efef', '#343b43'],
                scalar: 2
            });

            if (Date.now() < animationEnd) {
                requestAnimationFrame(frame);
            }
        })();
    }
     connectedCallback() {
       
         if (!this.isConfettiLoaded) {
                    loadScript(this, CONFETTI_CDN)
                        .then(() => {
                            this.isConfettiLoaded = true;
                            this.launchConfetti(); // call confetti after load
                        })
                        .catch(error => {
                            console.error('Error loading confetti:', error);
                        });
                } else {
                    this.launchConfetti(); // already loaded
                }
        setTimeout(() => {
            this.handleGoNext();
        }, 3000); // 3000 milliseconds = 3 seconds
    }

    handleGoNext() {
        const navigateNextEvent = new FlowNavigationFinishEvent();
        this.dispatchEvent(navigateNextEvent);
    }
    

}