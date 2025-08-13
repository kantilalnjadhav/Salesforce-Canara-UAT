import { LightningElement, track, wire } from 'lwc';
import saveSurveyResponses from '@salesforce/apex/CR_SurveyQuestionController.saveSurveyResponses';
import getSurveyStatusAndQuestions from '@salesforce/apex/CR_SurveyQuestionController.getSurveyStatusAndQuestions';
import surveySiteHeader from '@salesforce/resourceUrl/surveySiteHeader';
import smileys from '@salesforce/resourceUrl/smileys';
import submitted from '@salesforce/resourceUrl/submitted';
import surveySiteFooter from '@salesforce/resourceUrl/surveySiteFooter';
import { CurrentPageReference } from "lightning/navigation";
import { loadScript } from 'lightning/platformResourceLoader';

const CONFETTI_CDN = 'https://cdn.jsdelivr.net/npm/canvas-confetti@1.5.1/dist/confetti.browser.min.js';

export default class CR_surveyPage extends LightningElement {

    caption = surveySiteHeader + '/Header/canara5.svg';
    logo = surveySiteHeader + '/Header/CRLogo.svg';
    canara1 = surveySiteHeader + '/Header/canaraq1.svg';
    canara2 = surveySiteHeader + '/Header/canara2.svg';
    canara3 = surveySiteHeader + '/Header/canara3.svg';
    canaralogo = surveySiteFooter + '/images/canaralogo.svg';
    tics = surveySiteFooter + '/images/tics.svg';
    qrc = surveySiteFooter + '/images/qrc.png';
    whts = surveySiteFooter + '/images/whts.svg';
    play1 = surveySiteFooter + '/images/play1.svg';
    ios2 = surveySiteFooter + '/images/ios2.svg';
    flw = surveySiteFooter + '/images/flw.svg';
    socialLinks = [
        { icon: surveySiteFooter + '/images/fb.svg', name: 'facebook.com/CanaraRobeco' },
        { icon: surveySiteFooter + '/images/x.svg', name: 'x.com/CanaraRobeco' },
        { icon: surveySiteFooter + '/images/in.svg', name: 'linkedin.com/company/canara-robeco-asset-management-company-limited' },
        { icon: surveySiteFooter + '/images/instas.svg', name: 'instagram.com/CanaraRobecoMutualFund' },
        { icon: surveySiteFooter + '/images/ytbe.svg', name: 'youtube.com/@CanaraRobecoMutualFundOfficial' }
    ];
    submittedimg = submitted;
    @track showSuccess = false;
    @track surveyQuestions = [];
    @wire(CurrentPageReference)
    currentPageReference;
    surveyid;
    surveyType;
    surveyStatus;
    isConfettiLoaded = false;
    @track surveyQuestionlists;
    //emoji
    emojiFiles = [
        { name: 'image-ak.svg', value: 1, selectedName: 'image-aj.svg' },
        { name: 'image-ao.svg', value: 2, selectedName: 'image-af.svg' },
        { name: 'image-ar.svg', value: 3, selectedName: 'image-ac.svg' },
        { name: 'image-av.svg', value: 4, selectedName: 'image-acx.svg' },
        { name: 'image-ax.svg', value: 5, selectedName: 'image-aa.svg' }
    ];
    //emoji
    emojiFilesten = [
        { name: 'image-ak.svg', value: 1, selectedName: 'image-aj.svg' },
        { name: 'image-am.svg', value: 2, selectedName: 'image-ah.svg' },
        { name: 'image-an.svg', value: 3, selectedName: 'image-ag.svg' },
        { name: 'image-ao.svg', value: 4, selectedName: 'image-af.svg' },
        { name: 'image-ap.svg', value: 5, selectedName: 'image-ae.svg' },
        { name: 'image-aq.svg', value: 6, selectedName: 'image-ad.svg' },
        { name: 'image-ar.svg', value: 7, selectedName: 'image-ac.svg' },
        { name: 'image-av.svg', value: 8, selectedName: 'image-acx.svg' },
        { name: 'image-aw.svg', value: 9, selectedName: 'image-ab.svg' },
        { name: 'image-ax.svg', value: 10, selectedName: 'image-aa.svg' }
    ];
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
        if (this.currentPageReference !== undefined && this.currentPageReference.state !== undefined) {
            if (this.surveyid === undefined && this.currentPageReference.state.surveyid) {
                let params = this.currentPageReference.state.surveyid;
                getSurveyStatusAndQuestions({ responseId: params })
                    .then(result => {
                        this.surveyid = result.ID[0];
                        this.surveyStatus = result.status[0];
                        this.surveyQuestionlists = JSON.parse(JSON.stringify(result.questions));
                        //console.log('Survey Status:', this.surveyStatus);
                        //console.log('Questions:', result.questions);
                        //console.log('Questions1:', JSON.stringify(this.surveyQuestionlists));
                        this.showSuccess = this.surveyStatus == 'Completed' ? true : false;
                        this.processSurveyquestion();


                    })
                    .catch(error => {
                        console.log('Error in connectedCallback111:', error.message);
                        console.log('Error in connectedCallback:', JSON.parse(JSON.stringify(error)));
                    });

            }
        }


    }


    processSurveyquestion() {

        //10point
        const scoreArray = this.emojiFilesten.map((emoj) => ({
            value: emoj.value,
            iconUrl: smileys + '/dip/' + emoj.name,
            class: 'smiley-icon '
        }));


        //5 point
        const starArray = this.emojiFiles.map((emoj) => ({
            value: emoj.value,
            iconUrl: smileys + '/dip/' + emoj.name,
            class: 'smiley-icon '
        }));


        this.surveyQuestions = this.surveyQuestionlists.map(q => ({
            ...q,

            starinputType: q.CR_Answer_Type__c == 'Rating in star' ? true : false,
            scoreinputType: q.CR_Answer_Type__c == 'Rating in Number' ? true : false,
            textinputType: q.CR_Answer_Type__c == 'Text' ? true : false,
            scoreArray,
            starArray,
            selectedValue: null
        }));
        //console.log('surveyquestions', JSON.stringify(this.surveyQuestions));
    }





    handleScoreClick(event) {
        const questionId = event.currentTarget.dataset.id;
        const selectedValue = parseInt(event.currentTarget.dataset.value, 10);
        this.surveyQuestions = this.surveyQuestions.map(q => {
            if (q.Id === questionId) {
                const updatedStarArray = this.emojiFilesten.map(emoji => {
                    return {
                        value: emoji.value,
                        iconUrl: smileys + '/dip/' + (emoji.value === selectedValue ? emoji.selectedName : emoji.name),
                        class: 'smiley-icon' + (emoji.value === selectedValue ? ' selected' : '')
                    };
                });

                return {
                    ...q,
                    selectedValue,
                    scoreArray: updatedStarArray
                };
            }
            return q;
        });

        //console.log('surveyquestions', JSON.stringify(this.surveyQuestions));
    }
    handleTextChange(event) {
        const questionId = event.target.dataset.id;
        const value = event.target.value;

        this.surveyQuestions = this.surveyQuestions.map(q => {
            if (q.Id === questionId) {
                return { ...q, selectedValue: value };
            }
            return q;
        });
    }
    handleSubmit() {
        const responses = this.surveyQuestions.map(q => {
            return {
                CR_Survey_Question__c: q.Id,
                CR_Answer__c: q.selectedValue != null ? String(q.selectedValue) : null,
                CR_Survey_Case_Response__c: this.surveyid,
                CR_Answer_Type__c: q.CR_Answer_Type__c,
                CR_Question__c: q.CR_Question__c


            };
        });

        saveSurveyResponses({ responses })
            .then(result => {
                console.log('Success:', result);
                this.showSuccess = true;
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
            })
            .catch(error => {
                console.log('Error:', error);
            });
    }
    handleSmileyClick(event) {
        const questionId = event.currentTarget.dataset.id;
        const selectedValue = parseInt(event.currentTarget.dataset.value, 10);
        this.surveyQuestions = this.surveyQuestions.map(q => {
            if (q.Id === questionId) {
                const updatedStarArray = this.emojiFiles.map(emoji => {
                    return {
                        value: emoji.value,
                        iconUrl: smileys + '/dip/' + (emoji.value === selectedValue ? emoji.selectedName : emoji.name),
                        class: 'smiley-icon' + (emoji.value === selectedValue ? ' selected' : '')
                    };
                });

                return {
                    ...q,
                    selectedValue,
                    starArray: updatedStarArray
                };
            }
            return q;
        });
        //console.log('surveyquestions', JSON.stringify(this.surveyQuestions));

    }

}