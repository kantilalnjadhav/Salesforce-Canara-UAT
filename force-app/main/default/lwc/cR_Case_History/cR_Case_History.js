import { LightningElement, api, track, wire } from 'lwc';
import searchCasesByFolio from '@salesforce/apex/CR_Case_History_Controller.searchCasesByFolio';
import getCasesByFolioNumber from '@salesforce/apex/CR_Case_History_Controller.getCasesByFolioNumber';
import { NavigationMixin } from 'lightning/navigation';

import { IsConsoleNavigation , openTab } from 'lightning/platformWorkspaceApi';

const COLUMNS = [
    /*{
        label: 'Case Number',
        fieldName: 'caseLink',
        type: 'url',
        typeAttributes: { label: { fieldName: 'CaseNumber' }, target: '_blank' }
    },*/
    {
        label: 'Case Number',
        fieldName: 'CaseNumber',
        type: 'button',
        typeAttributes: {
            label: { fieldName: 'CaseNumber' },
            name: 'openCase',
            variant: 'base'
        }
    },
    { label: 'Folio Number', fieldName: 'CR_Folio_Number__c', type: 'text' },
    { label: 'Status', fieldName: 'Status', type: 'text' },
    { label: 'Origin', fieldName: 'Origin', type: 'text' },
    { label: 'Date Opened', fieldName: 'CreatedDate', type: 'date' },
    { label: 'Subject', fieldName: 'Subject', type: 'text' },
    { label: 'Owner', fieldName: 'OwnerName', type: 'text' }
];

const MAX_ROWS = 5;

export default class CR_Case_History extends NavigationMixin(LightningElement) {
    @api recordId;
    @track cases = [];
    @track visibleCases = [];
    @track isLoading = false;
    @track isCaseRecordPage = false;
    @track showViewAll = false;
    @track viewAllLabel = 'View All';
    @track _folioNumber;

    //@wire(CurrentPageReference)
    //pageRef;

    @wire(IsConsoleNavigation) isConsoleNavigation;
    columns = COLUMNS;
    searchTimeout;

    @api
    get folioNumber() {
        return this._folioNumber;
    }
    set folioNumber(value) {
        this._folioNumber = value;
        if (value) {
            this.fetchCases(value); // React to folio number changes
        }
    }

    connectedCallback() {
        if (this.recordId && this.recordId !== '') {
            this.isCaseRecordPage = true;
            this.fetchRelatedCases();
        }
    }

    handleManualRefresh() {
        this.cases = [];
        this.visibleCases = [];
        if (this.isCaseRecordPage) {
            this.fetchRelatedCases();
        } else if (this._folioNumber && this._folioNumber.trim()) {
            console.log('inside handle refresh', this._folioNumber);
            this.fetchCases(this._folioNumber);
        }
    }


    handleSearchChange(event) {
        const searchValue = event.target.value;

        if (searchValue && searchValue.length >= 3) {
            clearTimeout(this.searchTimeout);
            this.searchTimeout = setTimeout(() => {
                this.fetchCases(searchValue);
            }, 300);
        } else {
            this.cases = [];
            this.visibleCases = [];
        }
    }

    fetchCases(searchKeyword) {
        this.isLoading = true;

        searchCasesByFolio({ searchKeyword })
            .then(data => {
                this.cases = data.map(caseRecord => ({
                    ...caseRecord,
                    caseLink: `/lightning/r/Case/${caseRecord.Id}/view`,
                    OwnerName: caseRecord.Owner.Name
                }));
                this.updateVisibleCases();
                console.log('inside searchCasesByFolio refresh', JSON.stringify(data));
            })
            .catch(error => {
                console.error('Error fetching cases:', error);
                this.cases = [];
                this.visibleCases = [];
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    fetchRelatedCases() {
        this.isLoading = true;

        getCasesByFolioNumber({ currentCaseId: this.recordId })
            .then(data => {
                if (data.length > 0) {
                    this.cases = data.map(caseRecord => ({
                        ...caseRecord,
                        caseLink: `/lightning/r/Case/${caseRecord.Id}/view`,
                        OwnerName: caseRecord.Owner.Name
                    }));
                    this.updateVisibleCases();
                } else {
                    this.cases = [];
                    this.visibleCases = [];
                }
            })
            .catch(error => {
                console.error('Error fetching related cases:', error);
                this.cases = [];
                this.visibleCases = [];
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    updateVisibleCases() {
        this.visibleCases = this.cases.slice(0, MAX_ROWS);
        this.showViewAll = this.cases.length > MAX_ROWS;
    }

    handleViewAll() {
        if (this.viewAllLabel === 'View All') {
            this.visibleCases = [...this.cases];
            this.viewAllLabel = 'Show Less';
        } else {
            this.visibleCases = this.cases.slice(0, MAX_ROWS);
            this.viewAllLabel = 'View All';
        }
    }
    @api
    resetCaseHistory() {
        this.cases = [];
        this.visibleCases = [];
        this._folioNumber = null;
    }

    handleRowAction(event) {
        const row = event.detail.row;
        const actionName = event.detail.action.name;

        if (actionName === 'openCase') {
            const caseId = row.Id;

            // Check if console navigation is available
            if (this.isConsoleNavigation) {
                openTab({ recordId: caseId, focus: true, overrideNavRules: false });
            } else {
                // Standard navigation, open in new tab
                //window.open(`/lightning/r/Case/${caseId}/view`, '_blank');
                this[NavigationMixin.Navigate]({
                    type: 'standard__recordPage',
                    attributes: {
                        recordId: caseId,
                        objectApiName: 'Case',
                        actionName: 'view'
                    }
                });
            }
        }
    }
}