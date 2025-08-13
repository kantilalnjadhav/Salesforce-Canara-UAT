import { LightningElement,api,wire } from 'lwc';
import getApprovalHistory from '@salesforce/apex/CR_ApprovalHistoryController.getApprovalHistory';
export default class CR_ApprovalHistory extends LightningElement {
    @api recordId;
    approvalHistory = [];
    isLoading = true;
    columns = [
        { label: 'Step Name', fieldName: 'stepname', type: 'text', initialWidth: 200 },
        { label: 'Status', fieldName: 'status', type: 'text' },
        { label: 'Comments', fieldName: 'comments', type: 'text', wrapText: true },
        { label: 'AssignTo', fieldName: 'AssignTo', type: 'text' },
        { label: 'ActualApprover', fieldName: 'approver', type: 'text' },
        { label: 'Date', fieldName: 'formattedDate', type: 'text' }
    ];
  connectedCallback() {
   this.getApprovalHistory();
  }
    getApprovalHistory(){
        getApprovalHistory({ recordId: this.recordId })
            .then(data => {
                  this.isLoading = false;
            if (data) {
            this.approvalHistory = data.map((item, index) => ({
                ...item,
                rowNumber: index + 1,
                formattedDate: this.formatDateToDDMMYYYY(item.actionDate),
            }));
             }
     })
            .catch(error => {
               
            });

    }
    formatDateToDDMMYYYY(dateString) {
     if (!dateString) {
        return '';
    }
    const date = new Date(dateString);
    const day = String(date.getDate()).padStart(2, '0');
    const month = String(date.getMonth() + 1).padStart(2, '0'); // Months are 0-based
    const year = date.getFullYear();
    //return `${day}/${month}/${year}`;
     // Format time
    const hours = date.getHours() % 12 || 12; // Convert 0 to 12-hour format
    const minutes = String(date.getMinutes()).padStart(2, '0');
    const amPm = date.getHours() >= 12 ? 'PM' : 'AM';

    return `${day}/${month}/${year} ${hours}:${minutes} ${amPm}`;
   

}

}