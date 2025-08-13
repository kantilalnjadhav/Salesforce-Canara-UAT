import { LightningElement, api, track, wire } from 'lwc';
import generateCheckList from '@salesforce/apex/CR_BranchChecklist.generateCheckList';
import saveResponse from '@salesforce/apex/CR_BranchChecklist.saveResponse';
import checkUserRole from '@salesforce/apex/CR_RoleBasedSharing.checkUserRole';
import getStage from '@salesforce/apex/CR_BranchChecklist.getStage';
import unblockRecord from '@salesforce/apex/CR_BranchChecklist.unblockRecord';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CR_NISMChecklist extends LightningElement {
    @api recordId;
    @track questions = [];
    @track checklistVal = [];
    @track error;
    userRole;
    stage;
    showButton = false;
    @track agentUser = false;
    @track action;
    @track openModal = false;
    get isDisabled() {
        return !this.agentUser;
    }

    connectedCallback() {
        if (this.recordId) {
            this.loadQuestions();
            this.getUserRole();
            this.getStageValues()
        } else {
            this.error = 'No recordId provided';
        }
    }


    loadQuestions() {
        generateCheckList({ recId: this.recordId })
            .then(result => {
                this.checklistVal = result;
                console.log('result' + JSON.stringify(result));
                this.questions = result.map(question => {
                    const optionsArray = question.options.map(opt => ({
                        label: opt,
                        value: opt
                    }));
                    return {
                        ...question,
                        optionst: optionsArray,
                        selectedOption: question.selectedOption || '',
                        showRemarks: true, // Show remarks by default
                        //showRemarks: (question.selectedOption === 'No' || question.selectedOption === 'Not Available'),
                        remarks: question.remarks || '' 
                    };
                });
            })
            .catch(error => {
                this.error = error.body ? error.body.message : error.message;
                this.questions = [];
            });
    }


    handleOptionChange(event) {
        const questionId = event.target.dataset.id;
        console.log('questionId'+questionId);
        const selectedValue = event.detail.value;
        const isRemarksNeeded = (selectedValue != null);
       //const isRemarksNeeded = (selectedValue === 'No' || selectedValue === 'Not Available');
        console.log('isRemarksNeeded'+isRemarksNeeded);

        console.log('selectedValue '+selectedValue);
        // Update the selected option for the specific question
         this.questions =  this.questions.map(question => {
             console.log('Processing question:', question.questionId, question.selectedOption);
            if (question.questionId === questionId) {
                            console.log(`Updating questionId ${questionId} with new value: ${selectedValue}`);

                return { ...question, selectedOption: selectedValue , showRemarks :isRemarksNeeded};
            }
            
            return question;
            
        });
        console.log('question '+JSON.stringify( this.questions));
        if (selectedValue.trim() !== '') {
        event.target.classList.remove('slds-has-error');
    }
    }
    handleRemarksChange(event) {
    const questionId = event.target.dataset.id;
    const remarksValue = event.target.value;

    this.questions = this.questions.map(question => {
        if (question.questionId === questionId) {
            return { ...question, remarks: remarksValue };
        }
        return question;
    });

    }

    handleSave() {
        this.checklistVal=[...this.questions];
        console.log('question@save '+JSON.stringify(this.checklistVal));
        const unansweredQuestions = this.checklistVal.filter(
            question => !question.selectedOption || question.selectedOption.trim() === ''
        );
         const incompleteRemarks = this.checklistVal.filter(
        question => (question.selectedOption === 'No' || question.selectedOption === 'Not Available') &&
                     (!question.remarks || question.remarks.trim() === '')
        );

        // Mark invalid fields
        this.template.querySelectorAll('lightning-combobox').forEach(combobox => {
            const questionId = combobox.dataset.id;
            if (unansweredQuestions.some(question => question.questionId === questionId)) {
                combobox.classList.add('slds-has-error');
            } else {
                combobox.classList.remove('slds-has-error');
            }
        });

        this.template.querySelectorAll('lightning-textarea').forEach(textarea => {
        const questionId = textarea.dataset.id;
        if (incompleteRemarks.some(question => question.questionId === questionId)) {
            textarea.classList.add('slds-has-error');
        } else {
            textarea.classList.remove('slds-has-error');
        }
        });

        if (unansweredQuestions.length > 0 ) {
            this.showToast(
                'Error',
                'Please Answer All Questions before saving.',
                'error'
            );
            return;
        } else if(incompleteRemarks.length > 0){
             this.showToast(
                'Error',
                'Please complete All Remarks before saving.',
                'error'
            );
            return;
        }

        // If all fields are valid, save responses
        this.saveResponses();

    }


    saveResponses() {
        const responseWrapperJson = JSON.stringify(this.checklistVal);
        console.log('response###' + responseWrapperJson);
       saveResponse({ responseString: responseWrapperJson, recId: this.recordId })
            .then(() => {
                console.log('Responses saved successfully');
                this.showToast(
                    'Success',
                    'All details are saved successfully and forwarding to Zonal Head .',
                    'success'
                );
                this.agentUser = false;
            })
            .catch(error => {
                this.error = error.body ? error.body.message : error.message;
                this.showToast('Error', this.error, 'error');
            });
        setTimeout(() => {
            window.location.reload();
        }, 1500);
    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title,
            message,
            variant,
        });
        this.dispatchEvent(evt);

    }
    getUserRole() {
        checkUserRole({ recId: this.recordId })
            .then(response => {
                console.log('Response from Apex:', response);
                this.userRole = response;
                console.log('this.userRole ' + this.userRole);
                if (this.userRole === 'Agent') {
                    this.agentUser = true;
                }
            })
            .catch(error => {
                console.error('Error from Apex:', error);
            });
    }
    getStageValues() {
        console.log('recordId inside getStageValues' + this.recordId);
        getStage({ recId: this.recordId })
            .then(response => {
                this.stage = response;
                console.log('this.stage ' + this.stage);
                if (this.stage == 'Blocked') {
                    this.showButton = true;
                }

            })
            .catch(error => {
                console.error('Error from Apex:', error);
            });
    }
    handleAction(event) {
        this.action = event.target.dataset.action;
        this.openModal = true;
    }
    handlecloseModal() {
        this.openModal = false;

    }
    handlesuccess() {
        this.openModal = false;
        this.loadQuestions();

    }
    handleUnblock() {
        console.log('before calling unblock');
        unblockRecord({ recordId: this.recordId })
            .then(() => {
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Stage updated to Agent.',
                        variant: 'success'
                    })
                );
                //this.showButton = false; 
            })
            .catch(error => {
                // Show error toast message
                this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Error',
                        message: error.body.message || 'An error occurred.',
                        variant: 'error'
                    })
                );
                console.error('Error:', error);
            });
        console.log('done unlock');
    }
}