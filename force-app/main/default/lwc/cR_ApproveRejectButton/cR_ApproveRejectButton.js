import { LightningElement,api} from 'lwc';
import ApproveRejectAction from '@salesforce/apex/CR_ApprovalHistoryController.approveRejectRequest';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from "lightning/refresh";
import userInfo from '@salesforce/apex/CR_ApprovalHistoryController.logedinuserInfo';

export default class CR_ApproveRejectButton extends LightningElement {
  @api recordId;
  process;
  showModal=false;
  comment;
  isapprove;
  isLoading=false;
  disableaction=true;

  connectedCallback() {
    this.userInformation();
  }
  userInformation(){
      userInfo({ recordid: this.recordId })
            .then(data => {
                  
            this.disableaction=data;
              
          }).catch(error => {
             console.log('error');
               
            });
  }
    handleApprove(){
        this.showModal=true;
        this.process='Approve';
        this.isapprove=true;

    }
    handleReject(){
         this.showModal=true;
        this.process='Reject';
        this.isapprove=false;
    }
    closeModal(){
       this.showModal=false; 
    }
    handleCommentChange(event){
       this.comment= event.target.value;
    }
    handleSubmit(){

        this.isLoading =true;
          ApproveRejectAction({ recordIdStr: this.recordId,isApprove:this.isapprove,comments:this.comment })
            .then(data => {
                  this.isLoading = false;
            if (data) {
                console.log('result' ,data);
                  const evt = new ShowToastEvent({
            title: 'Success',
            message: data  + ' successfully!',
            variant: 'success',
        });
        this.dispatchEvent(evt);
         this.dispatchEvent(new RefreshEvent());
         this.userInformation();
         this.showModal=false;
            }
              
     }).catch(error => {
                   const errorevt = new ShowToastEvent({
            title: 'Error',
            message: error,
            variant: 'error',
        });
        this.dispatchEvent(errorevt);
               
            });

    }

}