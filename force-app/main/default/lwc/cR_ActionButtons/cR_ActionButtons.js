import { LightningElement, api } from 'lwc';
export default class CR_ActionButtons extends LightningElement {
    @api recordId;
    isExternalSpecialist=false;

    externalSpecialistButtonClick(){
        const childComponent = this.template.querySelector('c-c-r_-external-specialist');
        if (childComponent) {
            childComponent.getchilddetails();
        }
        console.log('inside button click');
         //this.isExternalSpecialist=true;
    }
}