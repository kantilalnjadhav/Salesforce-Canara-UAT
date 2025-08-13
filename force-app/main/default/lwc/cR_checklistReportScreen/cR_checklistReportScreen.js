import { LightningElement, api, track, wire } from 'lwc';
import Toast from 'lightning/toast';
import { NavigationMixin } from 'lightning/navigation';
import LightningConfirm from 'lightning/confirm';
import getReport from '@salesforce/apex/CR_BranchChecklistReport.getReport';
import handleNextRole from '@salesforce/apex/CR_RoleBasedSharing.handleNextRole';
import checklistReportVisibility from '@salesforce/apex/CR_RoleBasedSharing.checklistReportVisibility';
import unblockRecord from '@salesforce/apex/CR_BranchChecklist.unblockRecord';
import getBranchesOfUser from '@salesforce/apex/CR_BranchChecklistReport.getBranchesOfUser';
import sendEmailToComplaintsTeam from '@salesforce/apex/CR_BranchChecklistReport.sendEmailToComplaintsTeam';

export default class CR_checklistReportScreen extends NavigationMixin(LightningElement) {

    @track isLoading = false;
    @track tableData = [];
    @track branchMap = {};
    branchHeaders = [];
    branchExcelHeaders = [];
    @track isopenRejectModal = false;
    @track branchOptions = [];
    @track allBranchOptions = [];
    @track unblockBranches = [];
    @track reportIds = [];
    @track selectedBranch = '';
    @track remarks = '';
    actionVal = '';
    @track rejrecIdList = [];
    @track apprecIdList = [];

    @track selectedMonth;
    @track selectedYear;
    @track viewTypeOptions;
    @track selectedViewType;
    selectedValue;
    @track picklistBranch = 'All Branches';
    @track isValidUser = false;
    @track selectedrecordId;
    isopenUnblockModal = false;
    unblockButtonView = true;
    rejectButtonView = true;
    isopenEmailBSPReportModal=false;
    @track picklistOptions=[];
    // monthOptionsData = [];
    monthOptionsData = [
        { label: 'January', value: 'January' },
        { label: 'February', value: 'February' },
        { label: 'March', value: 'March' },
        { label: 'April', value: 'April' },
        { label: 'May', value: 'May' },
        { label: 'June', value: 'June' },
        { label: 'July', value: 'July' },
        { label: 'August', value: 'August' },
        { label: 'September', value: 'September' },
        { label: 'October', value: 'October' },
        { label: 'November', value: 'November' },
        { label: 'December', value: 'December' },
    ];

    get yearOptions() {
        const currentYear = new Date().getFullYear();
        const years = [];
        for (let year = 2020; year <= currentYear + 10; year++) {
            years.push({ label: `${year}`, value: `${year}` });
        }
        return years;
    }
    get isZonalHead() {
        return this.selectedViewType === 'Zonal Head';
    }
    viewTypeOptions = [
        { label: 'National Head', value: 'National Head' },
        { label: 'Zonal Head', value: 'Zonal Head' }
    ];
    get ShowUnblockButton() {
        return this.selectedViewType === 'Zonal Head' && this.unblockBranches.length > 0;
    }

    handleViewTypeChange(event) {
        this.picklistBranch = 'All Branches';
        this.selectedValue = event.detail.value;
        console.log('this.selectedViewType' + this.selectedViewType);
        this.loadBranchOptions();
    }
    handleSelectedbranchValue(event) {
        this.picklistBranch = event.detail.value;
        console.log('this.picklistBranch' + this.picklistBranch);
    }
    loadBranchOptions() {
        let userRole = this.selectedValue;
        console.log('userRole' + userRole);

        getBranchesOfUser({ userRole })
            .then(result => {
                if (result) {
                    this.allBranchOptions = result.map(branch => ({
                        label: branch,
                        value: branch
                    }));
                }
            })
            .catch(error => {
                this.showToast('Error', 'Failed to load branches', 'error');
                console.error('Error fetching branches:', error);
            });
    }
    handleMonthChange(event) {
        this.selectedMonth = event.detail.value;
        console.log('this.selectedMonth ' + this.selectedMonth);
        console.log('this.selectedValue' + this.selectedValue);
        console.log('this.selectedViewType' + this.selectedViewType);
        // this.fetchChecklistReport();
    }

    handleYearChange(event) {
        this.selectedYear = event.detail.value;
        console.log('this.selectedYear ' + this.selectedYear);
        // this.fetchChecklistReport();
    }
    handleSearch() {
        if (this.selectedValue) {
            this.selectedViewType = this.selectedValue;
        }
        this.fetchChecklistReport();
    }

    connectedCallback() {
        const currentDate = new Date();
        this.selectedYear = `${currentDate.getFullYear()}`;
        this.selectedMonth = this.monthOptionsData[currentDate.getMonth()].value;
        this.fetchRole();
        this.loadBranchOptions();
        this.fetchChecklistReport();
    }
    async fetchChecklistReport() {
        this.isLoading = true;
        try {
            //const rawData = await getReport(); 
            const rawData = await getReport({
                yearVal: this.selectedYear,
                monthName: this.selectedMonth,
                roleType: this.selectedViewType,
                branch: this.picklistBranch
            });
            console.log('rawData' + rawData);
            this.processData(rawData);
            this.isLoading = false;
        } catch (error) {
            console.error('Error fetching checklist report:', error);
            this.isLoading = false;
        }
    }

    processData(data) {
        // this.picklistOptions=[];
        const brancheSet = new Set();
        const transformedData = [];
        const branchOptions = [];
        const unblockBranches = [];
        const reportMasterIds = [];
        const branchStatusMap = {};///new
        const branchIdMap = {};
        const allBranchOptions = [];

        console.log('=== DEBUG: Raw data from Apex ===');
    console.log('Raw data:', JSON.stringify(data, null, 2));

        for (const question in data) {
            const questionRow = { question, answers: [] };
            
                for (const branch in data[question]) {
                    const record = data[question][branch];
                    questionRow.answers.push({
                        branch,
                        answer: record.CR_Answer__c || '  ',
                        remarks: record.CR_Remarks__c || '  ', // Added this line
                        reportMasterId: record.CR_Branch_Report_Master__c,
                        status: record.CR_Branch_Report_Master__r.CR_Status__c,///new
                        stage: record.CR_Branch_Report_Master__r.CR_Stage__c,
                    });
                    //    if (!allBranchOptions.has(branch)) {
                    //     allBranchOptions.push(branch, { label: branch, value: record.CR_Branch_Report_Master__c });
                    // }
                    if (!brancheSet.has(branch)) {
                        brancheSet.add(branch);
                        allBranchOptions.push({
                            label: branch,
                            value:record.CR_Branch_Report_Master__c ,

                        });
                        //  if ((record.CR_Branch_Report_Master__r.CR_Stage__c !== 'Agent') && (record.CR_Branch_Report_Master__r.CR_Stage__c !== 'Blocked')){
                        if ((this.selectedViewType === 'Zonal Head' && (record.CR_Branch_Report_Master__r.CR_Status__c == 'Zonal Head Review' || record.CR_Branch_Report_Master__r.CR_Status__c == 'National Head Rejected')) ||
                            (this.selectedViewType === 'National Head' && record.CR_Branch_Report_Master__r.CR_Status__c == 'National Head Review')) {
                            branchOptions.push({
                                label: branch,
                                value: record.CR_Branch_Report_Master__c,
                            });

                        }
                        if (record.CR_Branch_Report_Master__r.CR_Stage__c == 'Blocked') {
                            unblockBranches.push({
                                label: branch,
                                value: record.CR_Branch_Report_Master__c,
                            });

                        }
                        branchIdMap[branch] = record.CR_Branch_Report_Master__c;
                    }
                    const currentStatus = record.CR_Branch_Report_Master__r.CR_Status__c;
                    if (
                        !branchStatusMap[branch] ||
                        currentStatus === 'National Head Rejected' ||
                        (currentStatus === 'Zonal Head Rejected' && branchStatusMap[branch] !== 'National Head Rejected') ||
                        (currentStatus === 'Pending' && branchStatusMap[branch] !== 'Zonal Head Rejected' && branchStatusMap[branch] !== 'National Head Rejected')
                    ) {
                        branchStatusMap[branch] = currentStatus;
                    }


                    if (!reportMasterIds.includes(record.CR_Branch_Report_Master__c)) {
                        reportMasterIds.push(record.CR_Branch_Report_Master__c);
                    }
                }

                transformedData.push(questionRow);
            
        }
        this.branchExcelHeaders = Array.from(brancheSet);
        this.branchHeaders = Array.from(brancheSet).map(branch => ({
            name: branch,
            id: branchIdMap[branch],
            // class: branchStatusMap[branch] === 'National Head Rejected' 
            //     ? 'red-header' 
            //     : branchStatusMap[branch] === 'Zonal Head Rejected' || branchStatusMap[branch] === 'Pending' 
            //     ? 'yellow-header' 
            //     : '',
            class: branchStatusMap[branch] === 'Zonal Head Review'
                ? 'yellow-header'
                : branchStatusMap[branch] === 'National Head Review'
                ? 'brown-header'
                : branchStatusMap[branch] === 'National Head Rejected' || branchStatusMap[branch] === 'Zonal Head Rejected'
                    ? 'red-header'
                    : branchStatusMap[branch] === 'Approved'
                        ? 'green-header'
                        : 'black-header',
            
    //     showExclamation: ( 
    //     (selectedViewType === 'Zonal Head' && 
    //      (branchStatusMap[branch.name] === 'Zonal Head Review' || branchStatusMap[branch.name] === 'National Head Rejected')) ||
    //     (selectedViewType === 'National Head' && 
    //      branchStatusMap[branch.name] === 'National Head Review')
    // )
        }));
        // this.branchHeaders = Array.from(brancheSet);
        // this.allBranchOptions = allBranchOptions;
        this.tableData = transformedData;
        this.branchOptions = branchOptions;
        this.unblockBranches = unblockBranches;
        this.reportIds = reportMasterIds;
        this.picklistOptions=allBranchOptions;
        console.log('emailpicklistvaluetabledata' +  this.tableData);
        // console.log('this.allBranchOptions' + JSON.stringify(this.allBranchOptions));
        console.log('branches' + JSON.stringify(branchOptions));
        console.log('reportMasterIds' + this.reportIds);
    }
    openRejectModal() {
        this.isopenRejectModal = true;
        // this.recIdList = [this.selectedBranch];
    }
    openunblockModal() {
        this.isopenUnblockModal = true;
    }
    closeRejectModal() {
        this.isopenRejectModal = false;
        this.selectedBranch = '';
        this.remarks = '';
        this.isopenUnblockModal = false;
    }
    handleReject() {

        if (!this.remarks || !this.selectedBranch) {
            this.showToast('Validation Error', 'Please provide both Remarks and select a Branch before proceeding.', 'error');
            return;
        }
        this.rejrecIdList = this.selectedBranch;
        console.log('this.rejrecIdList' + this.rejrecIdList);
        this.actionVal = 'Rejected';
        console.log('this.actionVal' + this.actionVal);
        console.log('errorrrrrrr');
        console.log('in apex call');
        handleNextRole({
            remarkVal: this.remarks,
            recId: this.rejrecIdList,
            actionVal: this.actionVal,
            currentActor: this.selectedViewType,
        })
            .then(() => {
                this.isopenRejectModal = false;
                this.rejectButtonView = false;
                const toastMessage = 'The record has been rejected.';
                this.showToast('Rejected', toastMessage, 'Error');
                this.fetchChecklistReport();
            })
            .catch((error) => {
                this.showToast('Error', 'An error occurred while processing the action. Please try again.', 'error');
            });
    }
    async handleApproveAll() {
        try {
            const result = await LightningConfirm.open({
                message: 'Do you want to continue?',
                variant: '',
                theme: 'shade',
                label: 'Approval Confirmation',
            });


            if (result) {
                this.apprecIdList = this.reportIds;
                console.log('this.apprecIdList:', this.apprecIdList);

                this.actionVal = 'Approved';
                console.log('this.actionVal:', this.actionVal);

                console.log('Initiating Apex call...');


                await handleNextRole({
                    remarkVal: this.remarks,
                    recId: this.apprecIdList,
                    actionVal: this.actionVal,
                    currentActor: this.selectedViewType,
                });


                const toastMessage = 'The record has been successfully approved.';
                this.showToast('Approved Succesfully', toastMessage, 'success');
                this.fetchChecklistReport();

                if ((this.selectedViewType == 'National Head') && (this.actionVal == 'Approved')) {
                    this.saveApprovedReport(true,false);
                }

            }
        } catch (error) {

            console.error('Error during approval process:', error);
            this.showToast('Error', 'An error occurred while processing the action. Please try again.', 'error');
        }
    }



    handleBranchChange(event) {
        this.selectedBranch = event.detail.value;
        console.log('Selected Branch ID:', this.selectedBranch);

    }
    handleunblockBranches(event) {
        this.selectedBranchtoUnblock = event.detail.value;
        console.log('Selected Branch ID:', this.selectedBranchtoUnblock);

    }

    handleRemarksChange(event) {
        this.remarks = event.target.value;
        console.log('remarks:', this.remarks);
    }

    fetchRole() {
        checklistReportVisibility({ recId: this.apprecIdList })
            .then((result) => {
                this.selectedViewType = result.ReportVisibility;
                console.log('this.selectedViewType' + this.selectedViewType);
                if (this.selectedViewType.includes('Zonal Head') || this.selectedViewType.includes('National Head')) {
                    this.isValidUser = true;
                } else {
                    this.isValidUser = false;
                }
            })
            .catch((error) => {
                console.error('Error fetching role type:', error);
            });
    }
    get isApproveAllDisabled() {

        if (this.selectedViewType === 'Zonal Head' && this.tableData.length > 0) {

            const allZonalHeadReview = this.tableData.every(row =>
                row.answers.every(answer => answer.status === 'Zonal Head Review')
            );

            const pendingZonalHeadReview = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'Zonal Head Review')
            );
            const pending = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'Pending')
            );
            const zhReject = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'Zonal Head Rejected')
            );
            const nhRejected = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'National Head Rejected')
            );
            const nhReview = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'National Head Review')
            );



            return !((allZonalHeadReview || (pendingZonalHeadReview && nhReview && !pending && !zhReject && !nhRejected)) && (this.picklistBranch === 'All Branches'));
        }
        if (this.selectedViewType === 'National Head' && this.tableData.length > 0) {
            const allNationalHeadReview = this.tableData.every(row =>
                row.answers.every(answer => answer.status === 'National Head Review')
            );

            return (!allNationalHeadReview) || !(this.picklistBranch === 'All Branches');
        }
        return true;
    }
    get ShowrejectButton() {
        if (this.selectedViewType === 'Zonal Head' && this.tableData.length > 0) {
            const zonalview = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'Zonal Head Review')
            );
            return !zonalview;
        }
        if (this.selectedViewType === 'National Head' && this.tableData.length > 0) {
            const nationalview = this.tableData.some(row =>
                row.answers.some(answer => answer.status === 'National Head Review')
            );
            return !nationalview;
        }
        return true;
    }
     get showEmailBSPReport(){
        if (this.selectedViewType === 'National Head' && this.tableData.length > 0 ) {
            const allNationalHeadReview = this.tableData.every(row =>
                row.answers.every(answer => answer.status ==='Approved')
            );

            return !allNationalHeadReview;
        }
        return true;

     }
     get showDownloadReport(){
        if (this.selectedViewType === 'National Head'){
            return true;
        } 
        return false;
     }
    handleView(event) {
        event.preventDefault();
        this.selectedrecordId = event.target.dataset.id;
        console.log('Navigating to record ID:', this.selectedrecordId);

        this[NavigationMixin.GenerateUrl]({
            type: 'standard__recordPage',
            attributes: {
                recordId: this.selectedrecordId,
                objectApiName: 'CR_Branch_Report_Master__c',
                actionName: 'view',
            },
        }).then(url => {
            window.open(url, '_blank');
        });
    }
    handleunblock() {
        console.log('before calling unblock');
        unblockRecord({ recordId: this.selectedBranchtoUnblock })
            .then(() => {
                this.showToast('Success', 'Checklist Unblocked', 'success');
                this.isopenUnblockModal = false;
                this.unblockButtonView = false;

            })
            .catch(error => {
                this.isopenUnblockModal = false;
                console.error('Error:', error);
                this.showToast('Error', 'An error occurred.', 'error');
            });
        console.log('done unlock');
    }

    saveApprovedReport(sendEmail,download) {
        console.log('sendEmail:', sendEmail, 'download:', download);
        this.isLoading = true;
        function escapeCSV(value) {
        if (typeof value === 'string') {
           
            if (value.includes(',') || value.includes('"') || value.includes('\n')) {
                return `"${value.replace(/"/g, '""')}"`;
            }
        }
        return value;
    }
        // Create headers with branch names and remarks columns
             var headers = [];
        //var headers = this.branchExcelHeaders.map(escapeCSV);;
        headers.unshift("Question");

         // Add branch headers with both Answer and Remarks columns
       this.branchExcelHeaders.forEach(branch => {
        headers.push(escapeCSV(branch)); // Branch Answer column
        headers.push(escapeCSV(branch + " Remarks")); // Branch Remarks column
    });

        var xlsxdata = [headers].concat(this.tableData.map(item => {
            const row = [escapeCSV(item.question)]; // Start with the question

            // Add each branch's answer
            item.answers.forEach(answer => {
                 console.log('Answer value:', answer.answer);
           console.log('Remarks value:', answer.remarks);
                row.push(escapeCSV(answer.answer)); // Add the answer for each branch
                 row.push(escapeCSV(answer.remarks)); // Add the remarks
            });

            return row;
        }));
        console.log('=== DEBUG: Final CSV data ===');
    console.log('xlsxdata:', xlsxdata);
        console.log('selectedMonth:' + this.selectedMonth);
        console.log('selectedYear:' + this.selectedYear);
        // Convert array to CSV format
        let csvContent = xlsxdata.map(row => row.join(',')).join('\n');
        console.log('csvContent'+csvContent);

        // Convert CSV to Base64
        const blob = new Blob([csvContent], { type: 'text/csv;charset=utf-8;' });
        let fileName = `Branch Checklist Report ${this.selectedMonth} ${this.selectedYear}.csv`;
        console.log('fileName'+fileName);
       
    // Download the file only if requested
         if (download) {
             let downloadElement = document.createElement('a');
        downloadElement.href = 'data:text/csv;charset=utf-8,' + encodeURI(csvContent);
        downloadElement.target = '_self';
        downloadElement.download = fileName;
        document.body.appendChild(downloadElement);
        downloadElement.click(); 
         this.showToast('Success', 'BSP Report Downloaded.', 'Success');
         
          }

            // Call Apex method to sendEmail 
             if (sendEmail) {
            console.log('in send email');
             let reader = new FileReader();
             reader.onloadend = () => {
             let base64Data = reader.result.split(',')[1];
            sendEmailToComplaintsTeam({ fileName, base64Data })
                .then(() => {

                    console.log('Uploaded');
                    this.isLoading = false;
                     this.showToast('Success', 'Report Send to National Head.', 'Success');
                })
                .catch(error => {

                    console.log('error::' + error);
                    this.isLoading = false;
                    this.showToast('Error', 'An error occurred.', 'error');
                });
        };

        reader.readAsDataURL(blob); // Read Blob as Data URL
             }else{
                this.isLoading = false;
             }
      this.isLoading = false;
    }
    showToast(title, message, variant) {
        Toast.show({
            label: title,
            message: message,
            mode: 'dismissible',
            variant: variant
        }, this);
    }
    openReportModal(){
     this.isopenEmailBSPReportModal=true;
    }
    closeModal(){
       this.isopenEmailBSPReportModal=false; 
    }
    hanldecsvMail(){
        console.log('click on Down load report');
       this.saveApprovedReport(false,true);

    }

}