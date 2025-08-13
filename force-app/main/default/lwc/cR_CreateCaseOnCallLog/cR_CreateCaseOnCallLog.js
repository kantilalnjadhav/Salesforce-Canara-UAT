import { LightningElement, api } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import createCaseFromCallLog from '@salesforce/apex/SoftphoneController.createCaseFromCallLog';
export default class CR_CreateCaseOnCallLog extends NavigationMixin(LightningElement) {
    @api recordId;
   
   
    handleCreateCase(){
        console.log("Click on save Case");
        console.log('Update button clicked, recordId:', this.recordId);
    createCaseFromCallLog({callLogid:this.recordId})
    
    .then((result)=>{
        console.log('Update button clicked, recordId:');
         console.log('Case created successfully:', result);
         this.dispatchEvent(
                    new ShowToastEvent({
                        title: 'Success',
                        message: 'Case Created successfully.',
                        variant: 'success'
                    })
                );
                this.dispatchEvent(new CloseActionScreenEvent());
                this.navigateToCase(result.Id);
    })
    .catch(error =>{
        console.log(error);
      
    });

    }
    navigateToCase(caseId) {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: caseId,
                objectApiName: 'Case',
                actionName: 'view'
            }
        });
    }
    handleCancel(){
       console.log("Click on cancel ");
       this.dispatchEvent(new CloseActionScreenEvent());
    }

}