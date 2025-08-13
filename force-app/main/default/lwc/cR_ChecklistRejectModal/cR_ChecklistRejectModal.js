import { LightningElement,api,track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from 'lightning/confirm';
import handleNextRole from '@salesforce/apex/CR_RoleBasedSharing.handleNextRole';
import sendBackToBranchMethod from '@salesforce/apex/CR_RoleBasedSharing.sendBackToBranchMethod';
export default class CR_ChecklistRejectModal  extends NavigationMixin(LightningElement)  {
@api recordId;
@track isopenRejectModal = false;
@track selectedBranch = ''; 
@track remarks = '';
@track rejrecIdList = [];
@track apprecIdList = [];
@track selectedViewType;
recStage;
recStatus;
recBranch;
isValidUser;
 connectedCallback() {

     setTimeout(() => {
        if (this.recordId) {
            console.log('Record ID after delay:', this.recordId);
            this.fetchRole();
        } 
    }, 500);
   
 }
 get branchLabel() {
    return `Branch - ${this.selectedBranch}`;
}
 handleRemarksChange(event) {
        this.remarks = event.target.value;
        console.log('remarks:', this.remarks);
    }
     closeRejectModal() {
        this.selectedBranch = '';
        this.remarks = ''; 
          this.navigateToRecord();
    }
     handleReject(){
    
         if (!this.remarks ) {
           
            this.ShowToast(
                'Validation Error',
                'Please provide Remarks before proceeding.',
                'error',
                'dismissable'
            );
            return; 
        }
             this.rejrecIdList =  this.recordId;
           console.log('this.rejrecIdList'+this.rejrecIdList);
            this.actionVal = 'Rejected';
            console.log ('this.actionVal'+this.actionVal);
              console.log('errorrrrrrr');
            console.log('in apex call');
        handleNextRole({
            remarkVal: this.remarks,
            recId: this.rejrecIdList,
            actionVal: this.actionVal,
            currentActor:this.selectedViewType,
       })
         .then(() => {
        this.isopenRejectModal = false;
        const toastMessage = 'The record has been successfully rejected.';
        this.ShowToast(
           'Rejected Succesfully',
            toastMessage,
            'success',
            'dismissable'
       );
        this.navigateToRecord();
        this.pageReload();
         })
    .catch((error) => {
        this.ShowToast(
            'Error',
            'An error occurred while processing the action. Please try again.',
            'error',
            'dismissable'
         );
    });
    }
    pageReload(){
 setTimeout(() => {
        window.location.reload();
    }, 1500);
}
    fetchRole() {
        sendBackToBranchMethod({recId :this.recordId})
            .then((result) => {
                this.selectedViewType = result.userRole;
                this.selectedBranch = result.branch;
                this.recStage = result.stage;
                this.recStatus = result.status;
                console.log('this.recStage'+this.recStage);
                console.log('this.recStatus'+this.recStatus);
                console.log('this.selectedViewType'+this.selectedViewType) ;
                this.handleRejectAction();
            })
            .catch((error) => {
                console.error('Error fetching role type:', error);
            });
            
    }
      ShowToast(title, message, variant, mode) {
    const evt = new ShowToastEvent({
        title: title,
        message: message,
        variant: variant,
        mode: mode
    });
    this.dispatchEvent(evt);
}
async handleRejectAction(){
    console.log('this.selectedViewType1'+this.selectedViewType);
    console.log('this.recStage2'+this.recStage);
    if(this.selectedViewType!== this.recStage){
     const confirmationLabel = `Confirmation Required`;
    const confirmationMessage = 
        `The checklist record is in stage: "${this.recStage}"\n` +
        `Current logged-in user Role: "${this.selectedViewType}"\n\n` +
        `Do you want to continue with this action?`;
    
    const result = await LightningConfirm.open({
        message: confirmationMessage,
        variant: 'header', 
        theme: 'shade', 
        label: confirmationLabel, 
    });

                if(result){
        //    this.selectedViewType == this.recStage;
        this.selectedViewType = this.recStage;
        console.log('this.selectedViewType2'+this.selectedViewType);
           this.isopenRejectModal = true;
                }else{
                    // return;
                     this.navigateToRecord();
                     return;
                }
    }else{
    this.selectedViewType = this.recStage;
      this.isopenRejectModal = true;  
    }
}
 navigateToRecord() {
        this[NavigationMixin.Navigate]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.recordId,
                actionName: 'view'
            },
        });
    }
}