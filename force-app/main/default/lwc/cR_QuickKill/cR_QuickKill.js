import { LightningElement, api, track, wire } from 'lwc';
import downloadAccountStatement from '@salesforce/apex/CR_KfintechApiController.DownloadAccountStatement';
import investorSearchAPI from '@salesforce/apex/CR_KfintechApiController.InvestorSearchAPI';
import GetCapitalGainorLossStatement from '@salesforce/apex/CR_KfintechApiController.GetCapitalGainorLossStatement';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { createRecord, updateRecord, getRecord } from 'lightning/uiRecordApi';
import ACCOUNT_FIELD from '@salesforce/schema/Case.AccountId';
import CONTACT_FIELD from '@salesforce/schema/Case.ContactId';
import FOLIO_FIELD from '@salesforce/schema/Case.CR_Folio_Number__c';
import EMAIL_FIELD from '@salesforce/schema/Case.ContactEmail';
import ORIGINCASE_FIELD from '@salesforce/schema/Case.Origin';
import TYPECALLER_FIELD from '@salesforce/schema/Case.CR_Type_of_Callers__c';
import CASE_OBJECT from '@salesforce/schema/Case';
import USER_ID from '@salesforce/user/Id';
import CR_BRANCH from '@salesforce/schema/User.CR_Branch__c';
import getBranchByName from '@salesforce/apex/CR_InvestorSearchTabController.getBranchByName';
import { getObjectInfo } from 'lightning/uiObjectInfoApi';
import { IsConsoleNavigation, openTab } from 'lightning/platformWorkspaceApi';
import { NavigationMixin } from 'lightning/navigation';

const ALLOWED_RECORD_TYPES = ['Branch', 'Call Center', 'CEO', 'Compliance', 'IRO'];

export default class CR_QuickKill extends LightningElement {
    @api recordId;

    @track isRecordTypeModalOpen = false;
    @track recordTypeOptions = [];
    @track selectedRecordTypeId;

    @api accId;
    @api conId;
    @api folionum;
    @api email;

    @track comments;
    @track accountIdToUse;
    @track isICVisible = false;
    tempToDate;
    tempFromDate;
    @track allSchemeDetails = [];
    selectedRecords = []; //New change

    @wire(IsConsoleNavigation) isConsoleNavigation;
    schemecolumns = [
        { label: 'Scheme', fieldName: 'schemeName', type: 'text' },
        // { label: 'Plan', fieldName: 'Plan', type: 'text', cellAttributes: { alignment: 'left' } },
        // { label: 'Option', fieldName: 'Option', type: 'text', cellAttributes: { alignment: 'left' } },
        // { label: 'Invest Amount', fieldName: 'investAmount', type: 'currency', cellAttributes: { alignment: 'left' } },
        // { label: 'Nav Date', fieldName: 'navDate', type: 'date' },
        // { label: 'Current NAV', fieldName: 'currentNAV', type: 'text' },
        // { label: 'Balance Units', fieldName: 'balanceUnits', type: 'number', cellAttributes: { alignment: 'left' } },
        // { label: 'Current Amount', fieldName: 'currentAmount', type: 'currency', cellAttributes: { alignment: 'left' } }
    ];

    @track originToUse;
    @track typeCallerToUse;

    @track preselectedAccountId = '';

    @track statementrange = 'S';
    isRecordPage;
    @track folionumtouse;
    @track emailtouse;

    isModalOpen = false;
    isSpinnerVisible = false;
    @track selectedType = '';
    inputFields = {
        FolioNumber: '',
        EmailID: '',
        FromDate: '',
        ToDate: '',
        Frequency: 'M',
        SchemeAndPlan: [],
        StatementType: '',
        SOA_Detail: 'D',
    }; //New change

    userId = USER_ID;
    @track userBranchId = '';
    @track recordTypeName = '';

    radiobuttonoptions = [
        { label: 'Summary', value: 'S' },
        { label: 'Detailed', value: 'D' },
        { label: 'Current FY', value: 'Current FY' },
        { label: 'Previous FY', value: 'Previous FY' },
        { label: 'Since Inception', value: 'Since Inception' },
    ];

    isSOASelected = false;

    typeOptions = [
        { label: 'Valuation', value: 'Valuation' },
        { label: 'NAV', value: 'NAV' },
        { label: 'SOA', value: 'SOA' },
        { label: 'Fund Information', value: 'Fund Information' },
        { label: 'Capital Gains Statement', value: 'Capital Gains Statement' },
       
    ];

    statementOptions = [
        { label: 'Email', value: 'Email' },
        { label: 'Download', value: 'Download' },
    ];
    isCGSSelected = false;
    
    get templateSOACGS() {
        return (this.isCGSSelected || this.isSOASelected);
    }
    connectedCallback() {
        console.log('recordId:', this.recordId);
        console.log('originToUse:', this.originToUse);

        if (typeof this.recordId !== 'undefined' && this.recordId !== null) {
            this.isRecordPage = true;
        } else {
            this.isRecordPage = false;
            this.accountIdToUse = this.accId;
            this.contactIdToUse = this.conId;
            this.folioNumberToUse = this.folioNum;
            this.emailToUse = this.email;
        }
    }
    @wire(getRecord, { recordId: USER_ID, fields: [CR_BRANCH] })
    wiredUser({ error, data }) {
        if (data) {
            this.userBranchName = data.fields.CR_Branch__c.value;
            console.log('userBranchName===', this.userBranchName);
            this.fetchBranchId();
        } else if (error) {
            console.error('Error fetching user branch:', error);
        }
    }

    fetchBranchId() {
        getBranchByName({ branchName: this.userBranchName })
            .then(data => {
                this.userBranchId = data || null;
                console.log('Fetched Branch ID:', this.userBranchId);
            })
            .catch(error => {
                console.error('Error fetching branch record:', error);
            });
    }
    openModal() {
        if (this.isRecordPage) {
            this.isRecordTypeModalOpen = false;
            this.selectedRecordTypeId = null;
            this.isModalOpen = true;
            this.showToast('Info', 'Using the current case record for Quick Kill.', 'info');
        } else {
            if (this.recordTypeOptions.length === 1) {
                this.selectedRecordTypeId = this.recordTypeOptions[0].value;
                console.log('test', this.selectedRecordTypeId);
                this.recordTypeName = this.recordTypeOptions[0].label;
                this.isModalOpen = true;
            } else {
                this.isRecordTypeModalOpen = true;
            }
            this.inputFields.FolioNumber = this.folionum;
            this.inputFields.EmailID = this.email;
            this.showToast('Info', 'Please select a record type to create a new case.', 'info');
        }
    }

    handleTypeChange(event) {
        this.selectedType = event.detail.value;

        this.isSOASelected = this.selectedType === 'SOA';
        this.isCGSSelected = this.selectedType === 'Capital Gains Statement';
       
        if (this.isSOASelected || this.isCGSSelected ) {
            this.isICVisible = false;
            this.fetchInvestorData(this.inputFields.FolioNumber);
        } else {
            this.isICVisible = true;
        }

    }
    handleRadioChange(event) {
        this.statementrange = event.detail.value;
    }

    handleStatementTypeChange(event) {
        const selectedValue = event.detail.value;
        this.inputFields.StatementType = selectedValue;
    }

    handleInputChange(event) {
        const fieldName = event.target.dataset.name;
        const fieldValue = event.target.value;

        if (fieldName === 'Comments') {
            this.comments = fieldValue;
        } else if (fieldName === 'Origin') {
            this.originToUse = fieldValue;
        } else if (fieldName === 'TypeCaller') {
            this.typeCallerToUse = fieldValue;
        } else {
            this.inputFields = { ...this.inputFields, [fieldName]: fieldValue };
        }
        console.log('Updated Values:', {
            comments: this.comments,
            origin: this.originToUse,
            typeCaller: this.typeCallerToUse,
            inputFields: this.inputFields,
        });
    }

    showToast(title, message, variant) {
        const toastEvent = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(toastEvent);
    }

    @wire(getRecord, { recordId: '$recordId', fields: [ACCOUNT_FIELD, CONTACT_FIELD, EMAIL_FIELD, FOLIO_FIELD, TYPECALLER_FIELD, ORIGINCASE_FIELD] })
    caseRecord({ error, data }) {
        if (this.recordId) {
            if (data) {
                this.accountIdToUse = data.fields.AccountId.value;
                this.conIdToUse = data.fields.ContactId.value;
                this.folionumtouse = data.fields.CR_Folio_Number__c.value;
                this.emailtouse = data.fields.ContactEmail.value;
                this.originToUse = data.fields.Origin.value;
                console.log('origin from', this.originToUse);
                this.typeCallerToUse = data.fields.CR_Type_of_Callers__c.value;

                this.inputFields.FolioNumber = this.folionumtouse;
                this.inputFields.EmailID = this.emailtouse;

            } else if (error) {
                console.error('Error fetching Case data', error);
            }
        }
    }

    @wire(getObjectInfo, { objectApiName: CASE_OBJECT })
    wiredObjectInfo({ data, error }) {
        if (data) {
            this.objectInfo = data;
            this.initializeRecordTypes(data);
        } else if (error) {
            this.handleError(error);
        }
    }

    initializeRecordTypes(objectInfo) {
        const rtis = objectInfo.recordTypeInfos;

        this.recordTypeOptions = Object.values(rtis)
            .filter(rt => ALLOWED_RECORD_TYPES.includes(rt.name) && rt.available && !rt.master)
            .map(rt => ({
                label: rt.name,
                value: rt.recordTypeId
            }))
            .sort((a, b) => ALLOWED_RECORD_TYPES.indexOf(a.label) - ALLOWED_RECORD_TYPES.indexOf(b.label));

    }

    fetchRecordTypeName(recordTypeId) {
        if (this.objectInfo && this.objectInfo.recordTypeInfos) {
            const recordType = Object.values(this.objectInfo.recordTypeInfos)
                .find(rt => rt.recordTypeId === recordTypeId);
            return recordType ? recordType.name : '';
        }
        return '';
    }

    handleRecordTypeSelection(event) {
        this.selectedRecordTypeId = event.detail.value;
        this.recordTypeName = this.fetchRecordTypeName(this.selectedRecordTypeId);
    }

    proceedToQuickKillModal() {
        if (this.selectedRecordTypeId) {
            this.isRecordTypeModalOpen = false; // Hide record type modal
            this.isModalOpen = true; // Show Quick Kill modal
            if (this.recordTypeName && this.recordTypeName !== 'Branch') {
                this.userBranchId = null;
            }
        } else {
            this.showToast('Error', 'Please select a record type before proceeding.', 'error');
        }
    }

    closeRecordTypeModal() {
        this.isRecordTypeModalOpen = false; // Close record type modal
    }

    get isRecordPage() {
        return !!this.recordId;
    }

    get effectiveValues() {
        return {
            accountId: this.isRecordPage ? this.accountIdToUse : this.accId,
            contactId: this.isRecordPage ? this.conIdToUse : this.conId,
            folioNumber: this.isRecordPage ? this.folionumtouse : this.folionum,
            email: this.isRecordPage ? this.emailtouse : this.email,
        };
    }

    get isDateRangeDisabled() {
        return ['Current FY', 'Previous FY', 'Since Inception'].includes(this.statementrange);
    }

    handleDateRanges() {
        const today = new Date();
        const currentYear = today.getFullYear();

        let fromDate, toDate;

        switch (this.statementrange) {
            case 'Current FY':
                if (today.getMonth() < 3) {
                    fromDate = `01/04/${currentYear - 1}`;
                    toDate = `31/03/${currentYear}`;
                } else {
                    fromDate = `01/04/${currentYear}`;
                    toDate = `31/03/${currentYear + 1}`;
                }
                break;

            case 'Previous FY':
                if (today.getMonth() < 3) {
                    fromDate = `01/04/${currentYear - 2}`;
                    toDate = `31/03/${currentYear - 1}`;
                } else {
                    fromDate = `01/04/${currentYear - 1}`;
                    toDate = `31/03/${currentYear}`;
                }
                break;

            case 'Since Inception':
                fromDate = '';
                toDate = this.formatDate(today);
                break;

            default:
                //this.showToast('Error', 'Invalid statement range selected', 'error');
                return;
        }

        this.inputFields = {
            ...this.inputFields,
            FromDate: fromDate,
            ToDate: toDate
        };
        this.inputFields.SOA_Detail = 'D';
    }

    async createStatement() {
        if (!this.validateInputs()) {
            return; // Stop execution if validation fails
        }

        if (this.isSOASelected) {
            this.inputFields.StatementType = 'Email';

            if (this.statementrange === 'S' || this.statementrange === 'D') {
                if (!this.validateDateRange()) {
                    return;
                }
                if (this.inputFields.FromDate) {
                    this.inputFields.FromDate = this.formatDate(new Date(this.inputFields.FromDate));
                }
                if (this.inputFields.ToDate) {
                    this.inputFields.ToDate = this.formatDate(new Date(this.inputFields.ToDate));
                }
            }

            await this.createSOAStatement();
        } else {
            await this.handleCaseOnly();
        }
    }

    validateInputs() {

        if (!this.originToUse || this.originToUse.trim() === '') {
            this.showToast('Error', 'Origin cannot be blank.', 'error');
            return false;
        }
        if (!this.typeCallerToUse || this.typeCallerToUse.trim() === '') {
            this.showToast('Error', 'Type of Caller cannot be blank.', 'error');
            return false;
        }
        const requiredFields = ['selectType'];
        for (const field of requiredFields) {
            const inputElement = this.template.querySelector(`[data-name="${field}"]`);
            if (!inputElement?.value?.trim()) {
                inputElement?.reportValidity();
                return false;
            }
        }
        if (this.isSOASelected || this.isCGSSelected) {
            const requiredFields = ['FolioNumber', 'EmailID'];
            for (const field of requiredFields) {
                const inputElement = this.template.querySelector(`[data-name="${field}"]`);
                if (!this.inputFields[field] || this.inputFields[field].trim() === '') {
                    inputElement.reportValidity();
                    return false;
                }
            }
        } else {
            if (!this.comments || this.comments.trim() === '') {
                return false;
            }
        }
        return true;
    }

    validateDateRange() {
        const { FromDate, ToDate } = this.inputFields;

        if (!FromDate || !ToDate) {
            this.showToast('Error', 'From Date and To Date cannot be blank for the selected range.', 'error');
            return false;
        }

        const fromDate = new Date(FromDate);
        const toDate = new Date(ToDate);
        const today = new Date();

        if (toDate <= fromDate) {
            this.showToast('Error', 'To Date should be greater than From Date.', 'error');
            return false;
        }

        if (toDate > today) {
            this.showToast('Error', 'To Date cannot be greater than today.', 'error');
            return false;
        }

        return true;
    }


    async createSOAStatement() {
        this.isSpinnerVisible = true;

        if (this.statementrange === 'S') {
            this.inputFields.SOA_Detail = 'S';
        } else if (this.statementrange === 'D') {
            this.inputFields.SOA_Detail = 'D';
        }
        this.handleDateRanges();

        try {

            console.log('request data', JSON.stringify(this.inputFields));
            const response = await downloadAccountStatement({ reqData: this.inputFields });

            if (response.statuscode === '200') {
                if (this.inputFields.StatementType === 'Download') {
                    window.open(response.response.SOAlink, '_blank');
                } else if (this.inputFields.StatementType === 'Email') {
                    await this.handleCaseOnly();
                    this.showToast('Success', response.response.SOA, 'success');
                    this.closeModal();
                }
            } else {
                this.showToast('Error', response.message || 'Unexpected error occurred', 'error');
                this.closeModal();
            }
        } catch (error) {
            this.showToast('Error', 'An error occurred while processing your request', 'error');
            this.closeModal();
        } finally {
            this.isSpinnerVisible = false;
            this.inputFields.FromDate = this.tempFromDate;
            this.inputFields.ToDate = this.tempToDate;

        }
    }

    async handleCaseOnly() {
        this.isSpinnerVisible = true;
        console.log('comments==>', this.comments);
        try {
            if (this.recordId) {
                await this.closeCase(this.recordId, this.selectedType);
            } else {
                await this.createCaseRecord(this.selectedType);
            }
        } catch (error) {
            this.showToast('Error', 'An error occurred while saving record', 'error');
        } finally {
            this.isSpinnerVisible = false;
            this.closeModal();
        }
    }

    async closeCase(recordId, description) {
        if (this.isSOASelected) {
            var fields = { Id: recordId, Description: description, CR_Resolution_Type__c: 'FTR', Comments: `Quick Kill - Request - ${this.selectedType} - SOA` };
        } else {
            var fields = { Id: recordId, Description: description, CR_Resolution_Type__c: 'FTR', Comments: `Quick Kill - Request - ${this.selectedType} - ${this.comments}` };
        }
        const recordInput = { fields };

        try {
            await updateRecord(recordInput);
            this.showToast('Success', 'The case has been successfully updated with Case Comments.', 'success');
        } catch (error) {
            this.showToast('Error', 'Failed to update the Case Comments. Please try again.', 'error');
        }
    }

    async createCaseRecord(description) {
        const fields = {
            AccountId: this.accId,
            ContactId: this.conId,
            RecordTypeId: this.selectedRecordTypeId,
            Subject: `Quick Kill - Request - ${description}`,
            Origin: this.originToUse,
            CR_Type_of_Callers__c: this.typeCallerToUse,
            Description: description,
            Type: 'Request',
            Status: 'Closed',
            SuppliedEmail: this.inputFields.EmailID,
            CR_Resolution_Type__c: 'FTR',
            Branch__c: this.userBranchId,
            CR_Quick_Kill__c: true,
            CR_Issue_Type__c: 'Others',
            CR_Description__c: 'Others',
            CR_Folio_Number__c: this.inputFields.FolioNumber,
            Comments: this.comments && this.comments.trim() !== '' ? `Quick Kill - Request - ${this.comments}` : `Quick Kill - Request - ${description}`,
        };
        const recordInput = { apiName: 'Case', fields };
        console.log('fields', JSON.stringify(recordInput));

        try {
            const response = await createRecord(recordInput);
            this.showToast('Success', `Case created successfully with ID: ${response.id}`, 'success');
           

            if (this.isConsoleNavigation) {
                openTab({ recordId: response.id, focus: true, overrideNavRules: false });
            } else {
                const baseUrl = window.location.origin;
                const recordUrl = `${baseUrl}/lightning/r/Case/${response.id}/view`;
                window.location.href = recordUrl;
            }
        } catch (error) {
            this.showToast('Error', 'Failed to create the case', 'error');
        }
    }

    async handleViewStatement() {
        if (this.statementrange === 'S' || this.statementrange === 'D') {
            if (!this.validateDateRange()) {
                return; // Exit if validation fails
            }
        }
        if (!this.validateInputs()) {
            this.showToast('Error', 'Please fill in all required fields before proceeding.', 'error');
            return;
        }
        if (this.inputFields.FromDate) {
            this.tempFromDate = this.inputFields.FromDate;
            this.inputFields.FromDate = this.formatDate(new Date(this.inputFields.FromDate));
        }
        if (this.inputFields.ToDate) {
            this.tempToDate = this.inputFields.ToDate;
            this.inputFields.ToDate = this.formatDate(new Date(this.inputFields.ToDate));
        }

        this.inputFields.StatementType = 'Download';
        await this.createSOAStatement();
    }

    fetchInvestorData(folioNo) {
        this.isSpinnerVisible = true;
        const requestData = {
            Folio: folioNo || '0'
        };

        investorSearchAPI({ reqData: requestData })
            .then(result => {
                this.isSpinnerVisible = false;
                
                if (result && result.SchemeDetails && result.SchemeDetails.length > 0) {

                    this.allSchemeDetails = result.SchemeDetails.map((scheme) => {
                        return {
                            schemeName: scheme.SchemeFullName,
                            scheme: `${scheme.schdesc} - ${scheme.scheme} - ${scheme.Plan} - ${scheme.Option}`,
                        };
                    });


                } else {
                    this.error = 'No SchemeDetails found for the given folio number.';
                }
            })
            .catch(error => {
                this.isSpinnerVisible = false;
                this.error = 'Failed to fetch investor data.';
                console.error('Error calling Investor API:', error);
            });
    }

    closeModal() {
        this.isModalOpen = false;

        this.comments = '';
        this.selectedType = '';
        this.inputFields = {
            FolioNumber: '',
            EmailID: '',
            FromDate: '',
            ToDate: '',
            Frequency: 'M',
            SchemeAndPlan: [],
            StatementType: '',
            SOA_Detail: '',
        };
        this.isSOASelected = false;
        this.isSpinnerVisible = false;
        this.selectedRecordTypeId = null;
        this.statementrange = 'S';
        this.allSchemeDetails = [];
        this.typeCallerToUse = null;
        this.originToUse = null;
        this.isICVisible = false;
        this.email = null;
    }
    formatDate(date) {
        const month = (date.getMonth() + 1).toString().padStart(2, '0');
        const day = date.getDate().toString().padStart(2, '0');
        const year = date.getFullYear();
        return `${day}/${month}/${year}`;
    }

    handleRowSelection(event) {

        if (event.detail.config.action === 'selectAllRows') {
            if (this.isCGSSelected) {
                let rowdata = { schemesSelected: "ALL", PlanSelected: "", OptionSelected: "" };
                this.selectedRecords = [...this.selectedRecords, rowdata];
            }
            else {
                let rowdata = { schemes: "ALL", Plan: "", Option: "" };
                this.selectedRecords = [...this.selectedRecords, rowdata];
            }
        } else {
            if (this.isCGSSelected) {
                this.selectedRecords = event.detail.selectedRows.map(row => {
                    let schemeParts = row.scheme.split(' - ');

                    return {
                        schemesSelected: schemeParts[1],
                        PlanSelected: schemeParts[2],
                        OptionSelected: schemeParts[3]
                    };
                });
            } else {
                this.selectedRecords = event.detail.selectedRows.map(row => {
                    // Split the concatenated scheme string
                    let schemeParts = row.scheme.split(' - ');

                    return {
                        schemes: schemeParts[1],
                        Plan: schemeParts[2],
                        Option: schemeParts[3]
                    };
                });
            }

        }
        this.inputFields.SchemeAndPlan = this.selectedRecords;


    }
    async handleCGSViewStatement() {
        if (this.statementrange === 'S' || this.statementrange === 'D') {
            if (!this.validateDateRange()) {
                return; // Exit if validation fails
            }
        }
        if (!this.validateInputs()) {
            this.showToast('Error', 'Please fill in all required fields before proceeding.', 'error');
            return;
        }
        if (this.inputFields.FromDate) {
            this.tempFromDate = this.inputFields.FromDate;
            this.inputFields.FromDate = this.formatDate(new Date(this.inputFields.FromDate));
        }
        if (this.inputFields.ToDate) {
            this.tempToDate = this.inputFields.ToDate;
            this.inputFields.ToDate = this.formatDate(new Date(this.inputFields.ToDate));
        }

        this.inputFields.StatementType = 'Download';
        await this.createCGSStatement();

    }
    async createCGSStatement() {
        this.isSpinnerVisible = true;

        if (this.statementrange === 'S') {
            this.inputFields.SOA_Detail = 'S';
        } else if (this.statementrange === 'D') {
            this.inputFields.SOA_Detail = 'D';
        }
        this.handleDateRanges();

        try {
             let response;
            console.log('request data@@', JSON.stringify(this.inputFields));
           
             response = await GetCapitalGainorLossStatement({ reqData: this.inputFields });
           

            if (response.statuscode === '200') {
                console.log('so')
                if (this.inputFields.StatementType === 'Download') {
                    window.open(response.response.DownloadLink, '_blank');
                } else if (this.inputFields.StatementType === 'Email') {
                    await this.handleCaseOnly();
                    this.showToast('Success', response.response.SOA, 'success');
                    this.closeModal();
                }
            } else {
                this.showToast('Error', response.message || 'Unexpected error occurred', 'error');
                this.closeModal();
            }
        } catch (error) {
            this.showToast('Error', 'An error occurred while processing your request', 'error');
            this.closeModal();
        } finally {
            this.isSpinnerVisible = false;
            this.inputFields.FromDate = this.tempFromDate;
            this.inputFields.ToDate = this.tempToDate;

        }

    }
   
   
}