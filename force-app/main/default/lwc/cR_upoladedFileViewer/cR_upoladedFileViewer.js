import { LightningElement, api } from 'lwc';
import getLatestRelatedFile from '@salesforce/apex/CR_FileController.getRelatedFilesByRecordId';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { NavigationMixin } from 'lightning/navigation';
export default class CR_upoladedFileViewer extends  NavigationMixin(LightningElement) {
     @api recordId;
    filesList = [];
    isModalOpen = false;
    attachmentData;
    filename;
    filetype;
    isImage=true;
    connectedCallback() {
        this.fetchLatestFile();
    }

    fetchLatestFile() {
        getLatestRelatedFile({ recordId: this.recordId })
            .then(data => {
                if (data) {
                    
                let url= `/sfc/servlet.shepherd/document/download/${data.ContentDocumentId}`;
               let  prurl= `/sfc/servlet.shepherd/version/renditionDownload?rendition=THUMB720BY480&versionId=${data.Id}&operationContext=CHATTER&contentId=${data.ContentDocumentId}`;
               this.attachmentData =prurl;
               this.filename =  data.Title; 
               this.filetype = data.FileExtension;
               this.isImage= this.filetype=='pdf' ? false:true;
                } else {
                    
                }
            })
            .catch(error => {
            });
    }
    showPreview(){
       this.isModalOpen=true;

    }
    handleCloseModal(){
      this.isModalOpen=false;  
    }
}