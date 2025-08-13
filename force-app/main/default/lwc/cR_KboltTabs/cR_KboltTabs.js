import { LightningElement, api, track } from 'lwc';

export default class CR_KboltTabs extends LightningElement {
    @api isdistributorSearch;
    @api selectedFolio;
    @api schemeData = [];
    @track agentCode;
    @track activeTabValue = 'investorProfile';
    previousFolio = {};

    connectedCallback() {
        this.template.addEventListener('schemedatachange', this.handleSchemeDataChange.bind(this));
        this.template.addEventListener('resetgrandchild', this.handleResetGrandchild.bind(this));
       
        //this.template.addEventListener('agentCodeEvt', this.handleagentCodeEvt.bind(this));
        //this.template.addEventListener('distributorsearch', this.handleDistributorSearch.bind(this));
    }
    handleagentCodeEvt(event) {
        this.agentCode = event.detail;
        console.log('agentcode', this.agentCode);
    }
    @api distributorSearch(){
        console.log('dis cmp 2');
        this.activeTabValue = 'distributorDetails';
        this.isdistributorSearch = true;
        this.handleResetGrandchild();
    }
    @api investorSearch(){
       console.log('inv cmp 2');
        this.activeTabValue = 'investorProfile';
        this.isdistributorSearch = false; 
    }

    handleSchemeDataChange(event) {
        const { schemeData } = event.detail;
        this.schemeData = schemeData.schemeData;
        console.log('tab folio', this.selectedFolio);
        this.selectedFolio = schemeData.selectedFolio;
    }

    handleActive(event) {
        const activeTabId = event.target.value;
        console.log('Active Tab:', activeTabId);
        this.activeTabValue = activeTabId

        const activeTabChangeEvent = new CustomEvent('activetabchange', {
            detail: { activeTabvalue: this.activeTabValue },
            bubbles: true,
            composed: true,
        });
        this.dispatchEvent(activeTabChangeEvent);

        if (this.isValidFolio(this.selectedFolio)) {
            console.log('Inside active tab folio:', this.selectedFolio);
            this.invokeGrandchildMethod();
        } else {
            console.warn('Selected folio is invalid or not set.');
        }
    }

    @api activeComponent() {
        return this;
    }

    @api handleFolioChange(folio) {
        if (this.isValidFolio(folio)) {
            console.log('Child received handleFolioChange:', folio);
            this.selectedFolio = folio;
            this.invokeGrandchildMethod();
        } else {
            console.warn('Invalid folio received in handleFolioChange.');
            this.handleResetGrandchild();
        }
    }

    invokeGrandchildMethod() {
        const activeTab = this.activeTabValue;
        console.log('active tab in invoke grandchild', activeTab);
        if (this.selectedFolio != null && activeTab !== 'schemeDetails') {
            setTimeout(() => {
                const componentMap = {
                    investorProfile: 'c-c-r_-investorprofiledetails',
                    schemeDetails: 'c-c-r_-scheme-details',
                    bankDetails: 'c-c-r_-investor-bank-details',
                    sipDetails: 'c-c-r_-s-i-p-details-tab',
                    sipRegistrationTracker: 'c-c-r_-s-i-p-registration-tracker-tab',
                    nctQuery: 'c-c-r_-n-c-t-query',
                    distributorDetails: 'c-c-r_-distributor-details'
                };

                const componentName = componentMap[activeTab];
                console.log('componentName in invoke grandchild', componentName);
                if (componentName) {
                    const grandchildComponent = this.template.querySelector(
                        `${componentName}`
                    );
                    if (activeTab === 'distributorDetails') {
                        if (
                            grandchildComponent &&
                            typeof grandchildComponent.fetchDistributorDetails === 'function'
                        ) {
                            console.log(`Calling  fetchDistributorDetails on distributorDetails` + this.agentCode);
                            grandchildComponent.fetchDistributorDetails(this.agentCode);
                        } else {
                            console.error(
                                `Component not found or  fetchDistributorDetails not defined for distributorDetails`
                            );
                        }
                    } else if (
                        grandchildComponent &&
                        typeof grandchildComponent.handlefolioChange === 'function'
                    ) {
                        console.log(
                            `Calling handlefolioChange on component for tab: ${activeTab}`
                        );
                        grandchildComponent.handlefolioChange(this.selectedFolio);
                    } else {
                        console.error(
                            `Component not found or handlefolioChange not defined for tab: ${activeTab}`
                        );
                    }
                } else {
                    console.warn(`No component mapped for the active tab: ${activeTab}`);
                }
            }, 0);
        }
    }

    isValidFolio(folio) {
        return folio !== null && folio !== undefined && folio.trim() !== '';
    }

    handleResetGrandchild() {
        const activeTab = this.activeTabValue;
        console.log('Reset event received, active tab:', activeTab);

        const componentMap = {
            investorProfile: 'c-c-r_-investorprofiledetails',
            bankDetails: 'c-c-r_-investor-bank-details',
            sipDetails: 'c-c-r_-s-i-p-details-tab',
            sipRegistrationTracker: 'c-c-r_-s-i-p-registration-tracker-tab',
            nctQuery: 'c-c-r_-n-c-t-query',
            distributorDetails: 'c-c-r_-distributor-details'
        };

        const componentName = componentMap[activeTab];
        if (componentName) {
            const grandchildComponent = this.template.querySelector(componentName);

            if (grandchildComponent && typeof grandchildComponent.resetMaps === 'function') {
                console.log(`Calling resetMaps() on ${componentName}`);
                grandchildComponent.resetMaps();
            } else {
                console.error(`Component not found or resetMaps() not defined for ${activeTab}`);
            }
        }
        else {
            console.warn(`No mapped component for active tab: ${activeTab}`);
        }
    }
}