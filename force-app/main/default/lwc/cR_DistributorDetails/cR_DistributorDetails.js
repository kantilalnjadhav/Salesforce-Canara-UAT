import { LightningElement, track, api } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getDistributorDetails from '@salesforce/apex/CR_KfintechApiController.getDistributorDetailsAPI';

export default class CR_DistributorDetails extends LightningElement {
    @track DistributorDetailsData = [];
    @track DistributorBankDetailsData = [];
    @track DistributorSelfDeclarationDetailsData = [];
    @track name = '';
    @track isLoading = false;
    @track error;
    @track Distributordata = false;
    @api isdistributor;
    @api arnCode;
    @track oldARN;

    connectedCallback() {
        console.log('arn in distrubutor', this.arnCode);
        if(this.arnCode != this.oldARN){
            this.name = this.arnCode;
            this.fetchDistributorDetails(this.arnCode);
        }
    }

    handleInputChange(event) {
        this.resetMaps();
        this.name = event.target.value;
    }
    renderedCallback(){
        console.log('arn===', this.arnCode);
    }

    @api
    resetMaps() {
        this.DistributorDetailsData = [];
        this.DistributorBankDetailsData = [];
        this.DistributorSelfDeclarationDetailsData = [];
        this.error = undefined;
        this.name = null;
        this.arnCode = null;
        this.oldARN = null;
    }

    handleSearch() {
        if (!this.name) {
            this.showToast('Error', 'Please enter an ARN number', 'error');
            return;
        }
        this.Distributordata = true;
        console.log('arncode inside search'+this.name);
        this.fetchDistributorDetails(this.name);
    }

    @api
    fetchDistributorDetails(arnCode) {

        if (this.oldARN === arnCode) return;

        this.isLoading = true;
        console.log('fetchDistributorDetails'+arnCode);
        const requestData = {
            'ARNcode': arnCode
        };

        getDistributorDetails({ reqData: requestData })
            .then(result => {
                console.log('API Result:', JSON.stringify(result));
                if (result) {
                    if (result.status && result.status.length > 0 && result.status[0].statuscode != "200") {
                        console.log('Warning result.status[0].message' + result.status[0].message);
                        return;
                    }
                    this.processApiResponse(result);
                } else {
                    console.log('Warning No data found for this ARN number');
                }

                console.log('result'+JSON.stringify(result));
                console.log('result.distributorDetails[0]'+result.DistributorDetails[0]);

                if(this.isdistributor){

                    const event = new CustomEvent('distributordetailsready', {
                        detail: result.DistributorDetails[0],
                        bubbles: true,
                        composed: true
                    });
                    this.dispatchEvent(event);
                }
            })
            .catch(error => {
                console.error('Error:', error);
                this.error = error;
                this.showToast('Error', 'Error fetching distributor details', 'error');
            })
            .finally(() => {
                this.isLoading = false;
                this.oldARN = arnCode;
            });
    }


    processApiResponse(result) {
        try {
            if (result.DistributorDetails) {
                this.formatDistributorDetails(result.DistributorDetails);
            }
            if (result.BankDetails) {
                this.formatDistributorBankDetails(result.BankDetails);
            }
            if (result.SelfDeclarationDetails) {
                this.formatSelfDeclarationDetails(result.SelfDeclarationDetails);
            }
        } catch (error) {
            console.error('Error processing response:', error);
            this.showToast('Error', 'Error processing response data', 'error');
        }
    }

    formatDistributorDetails(distributorDetails) {
        if (distributorDetails && Array.isArray(distributorDetails)) {
            const distributorFieldMapping = {
                BrokerCode: "Broker Code",
                Name: "Name",
                address1: "Address 1",
                address2: "Address 2",
                address3: "Address 3",
                address4: "Address 4",
                PINCode: "PIN Code",
                Phone: "Phone",
                Fax: "Fax",
                "E-Mail": "Email",
                AdditionalEmailID: "Additional Email ID",
                PhoneResidence: "Phone Residence",
                Mobile: "Mobile",
                AdditionalMobileNo: "Additional Mobile No",
                GSTNumber: "GST Number",
                RMName: "RM Name",
                DateOfBirth: "Date of Birth",
                WeddingDate: "Wedding Date",
                Type: "Type",
                Active: "Active",
                Category: "Category",
                Status: "Status",
                ContactPerson: "Contact Person",
                EmpanelmentDate: "Empanelment Date",
                EmpanelStatus: "Empanel Status",
                EmpanelmentRecdDt: "Empanelment Received Date",
                AMFIRegisteredDate: "AMFI Registered Date",
                ValidityDate: "Validity Date",
                TierStatus: "Tier Status",
                TierStatusApplicableFrom: "Tier Status Applicable From",
                NomineeName: "Nominee Name",
                PANNo: "PAN Number",
                KYDStatus: "KYD Status"
            };

        const dateFields = ['DateOfBirth','WeddingDate','EmpanelmentDate','ValidityDate','EmpanelmentRecdDt','AMFIRegisteredDate'];

        const details = distributorDetails[0];
            const formattedData = [];

            for (const [key, label] of Object.entries(distributorFieldMapping)) {
                const value = details[key];

                // Skip undefined, null, empty string, or "BLANK"
                if (value !== undefined && value !== null && value !== "" && value !== "BLANK") {
                    formattedData.push({
                        key: key,
                        field: label,
                        value: dateFields.includes(key) ? this.formatDateString(value) : value
                    });
                }
            }

            this.DistributorDetailsData = formattedData;
        }
    }

    formatDistributorBankDetails(bankDetails) {
        if (bankDetails && Array.isArray(bankDetails)) {
            const bankFieldMapping = {
                BankName: "Bank Name",
                Address1: "Address 1",
                Address2: "Address 2",
                Address3: "Address 3",
                BankBranch: "Bank Branch",
                PIN: "PIN",
                BankAccountNumber: "Bank Account Number",
                BankAccountType: "Bank Account Type",
                City: "City",
                PayMode: "Pay Mode",
                IFSCCode: "IFSC Code",
                EmpanelmentApprovedDate: "Empanelment Approved Date",
                MICRNo: "MICR No",
                DCBStatus: "DCB Status",
                DispMode: "Display Mode"
            };

            const dateFields = ['EmpanelmentApprovedDate'];

            const details = bankDetails[0];
            this.DistributorBankDetailsData = Object.keys(details).map((key) => ({
                key: key,
                field: bankFieldMapping[key] || key,
                value: dateFields.includes(key) ? this.formatDateString(details[key]) : details[key]
            }));
        }
    }

    formatDateString(dateString) {
        if (!dateString) return '';
        try {
            const date = new Date(dateString);
            if (isNaN(date.getTime())) return dateString;
            
            const year = date.getFullYear();
            const month = String(date.getMonth() + 1).padStart(2, '0');
            const day = String(date.getDate()).padStart(2, '0');

            return `${day}/${month}/${year}`;

        } catch (e) {
            return dateString;
        }
    }



    formatSelfDeclarationDetails(selfDeclarationDetails) {
        if (selfDeclarationDetails && Array.isArray(selfDeclarationDetails)) {
            const details = selfDeclarationDetails[0];
            const years = [];
            
            const keys = Object.keys(details);
            const fromYearKeys = keys.filter(key => 
                key.startsWith('FromYear') || key === 'FromYear'
            );

            fromYearKeys.forEach(fromYearKey => {
                const index = fromYearKey === 'FromYear' ? '' : fromYearKey.replace('FromYear', '');
                const toYearKey = `ToYear${index}`;
                const receivedDateKey = `ReceivedDate${index}`;

                if (details[fromYearKey] && details[toYearKey]) {
                    years.push({
                        fromYear: details[fromYearKey],
                        toYear: details[toYearKey],
                        receivedDate: this.formatDateString(details[receivedDateKey])
                    });
                }
            });

            
            years.sort((a, b) => a.fromYear - b.fromYear);

            this.DistributorSelfDeclarationDetailsData = years;
        }
    }

    showToast(title, message, variant) {
        const evt = new ShowToastEvent({
            title: title,
            message: message,
            variant: variant,
        });
        this.dispatchEvent(evt);
    }

    get hasDistributorDetails() {
        return this.DistributorDetailsData.length > 0;
    }

    get hasBankDetails() {
        return this.DistributorBankDetailsData.length > 0;
    }

    get hasSelfDeclarationDetails() {
        return this.DistributorSelfDeclarationDetailsData.length > 0;
    }

    get hasError() {
        return this.error != null;
    }

    get hasNoData() {
        return !this.isLoading && 
               !this.hasDistributorDetails && 
               !this.hasBankDetails && 
               !this.hasSelfDeclarationDetails;
    }
}