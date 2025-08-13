import { LightningElement, api, track } from 'lwc';
import getInvestorProfileDetails from '@salesforce/apex/CR_KfintechApiController.InvestorprofiledetailsAPI';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CR_Investorprofiledetails extends LightningElement {
    @api folioNumber;
    @track investorDetailsData = [];
    @track investorProfileData = [];
    @track error;
    @track isLoading = false;
    @track agentCode;
    previousfolio;

    fetchInvestorProfileData(folioNum) {
        console.log('inside profile details');
        if (!folioNum) return;
        this.isLoading = true;
        const reqData = { Folio: folioNum };

        getInvestorProfileDetails({ reqData })
            .then((result) => {
                console.log('API Result:', JSON.stringify(result));
                if (result) {
                    if (result.status && result.status.length > 0 && result.status[0].statuscode != "200") {
                        console.log('Warning: ' + result.status[0].message);
                        this.isLoading = false;  // Stop loading here as well in case of failure.
                        return;
                    }
                    console.log('InvestorDetails:', JSON.stringify(result.InvestorDetails));
                    console.log('InvestorProfile:', JSON.stringify(result.InvestorProfile));
                    this.agentCode = result.InvestorProfile[0].Agent;
                    console.log('agent 1', this.agentCode);

                    // Dispatch custom event with the mapped data
                    const event = new CustomEvent('investordetailsready', {
                        detail: result.InvestorDetails[0],
                        bubbles: true,
                        composed: true
                    });
                    this.dispatchEvent(event);

                    this.formatInvestorDetails(result.InvestorDetails);
                    this.formatInvestorProfile(result.InvestorProfile);
                    if (this.agentCode) {
                        const agentCodeEvent = new CustomEvent('agentcodeevt', {
                            detail: this.agentCode,
                            bubbles: true,
                            composed: true,
                        });
                        this.dispatchEvent(agentCodeEvent);
                    }
                }
                this.isLoading = false;
                this.previousfolio = folioNum;
            })
            .catch((error) => {
                this.error = error;
                console.error('Error fetching data:', error);
                this.isLoading = false;
            });
    }



    formatInvestorDetails(investorDetails) {
        if (investorDetails && Array.isArray(investorDetails)) {
            const investorFieldMapping =
            {
                AccountNumber: "Account Number",
                Name: "Name",
                Gender: "Gender",
                Address1: "Address 1",
                Address2: "Address 2",
                Address3: "Address 3",
                City: "City",
                State: "State",
                Country: "Country",
                PINCode: "PINCode",
                PhoneOffice: "Phone Office",
                PhoneResidence: "Phone Residence",
                Fax: "Fax",
                Email: "Email",
                EmailRelationship: "Email Relationship",
                Mobile: "Mobile Number",
                MobileRelationship: "Mobile Relationship",
                PAN: "PAN",
                KYCStatus: "KYC Status",
                CustomerID: "Customer ID",
                ModeOfHolding: "Mode Of Holding",
                JointHolderPAN1: "Joint Holder PAN",
                JointHolderName1: "Joint Holder Name 1",
                JointHolderKYC1: "Joint Holder KYC 1",
                JointHolder1EmailID: "Joint Holder1 EmailID",
                JointHolder1EmailRelationship: "Joint Holder1 Email Relationship",
                JointHolder1PhoneNum: "Joint Holder1 Phone Number",
                JointHolder1PhoneRelationship: "Joint Holder1 Phone Relationship",
                JointHolderPAN2: "Joint Holder PAN 2",
                JointHolderName2: "Joint Holder Name 2",
                JointHolderKYC2: "Joint Holder KYC 2",
                JointHolder2EmailID: "Joint Holder 2 EmailID",
                JointHolder2EmailRelationship: "Joint Holder2 Email Relationship",
                JointHolder2PhoneNum: "Joint Holder2 Phone Number",
                JointHolder2PhoneRelationship: "Joint Holder2 Phone Relationship",
                UBOFlag: "UBO Flag",
                FolioStatus: "Folio Status",
                FormNo15: "Form No15"
            }
            const details = investorDetails[0];
            this.investorDetailsData = Object.keys(details).map((key) => ({
                key: key,
                // field: key,
                field: investorFieldMapping[key] || key,
                value: details[key],
            }));

        }


    }

    @api
    handlefolioChange(folioNumber) {
        this.folioNumber = folioNumber;
        if (this.previousfolio != this.folioNumber) {
            this.fetchInvestorProfileData(this.folioNumber);
        }
    }

    @api
    resetMaps() {
        console.log('Resetting investor profile data');
        this.investorDetailsData = [];
        this.investorProfileData = [];
        this.folioNumber = null;
        this.previousfolio = null;
    }

    formatInvestorProfile(investorProfile) {
        if (investorProfile && Array.isArray(investorProfile)) {
            const profileFieldMapping = {
                Agent: "Agent",
                Occupation: "Occupation",
                Status: "Status",
                ModeOfHolding: "Mode Of Holding",
                DateOfBirth: "Date Of Birth",
                NomineeName: "Nominee Name",
                NomineeName1: "Nominee Name1",
                NomineeName2: "Nominee Name2",
                Nominee1Relation: "Nominee1 Relation",
                Nominee2Relation: "Nominee2 Relation",
                Nominee3Relation: "Nominee3 Relation",
                Nominee1Percentage: "Nominee1 Percentage",
                Nominee2Percentage: "Nominee2 Percentage",
                Nominee3Percentage: "Nominee3 Percentage",
                NomineeGuard: "Nominee Guard",
                PhysicalStop: "Physical Stop",
                FolioStatus: "Folio Status",
                DPID: "DPID",
                ClientID: "ClientID",
                AppliedPIN: "Applied PIN",
                MaturityPreference: "Maturity Preference",
                OnlineUserStatus: "Online User Status",
                ConPerson: "Contact Person",
                SpecifiedPerson: "Specified Person",
                AadharLinking: "Aadhar Linking",
                EmailStatus: "Email Status",
                MobileStatus: "Mobile Status",
                NomineeStatus: "Nominee Status"

            }

            const profile = investorProfile[0];
            this.investorProfileData = Object.keys(profile).map((key) => ({
                key: key,
                field: profileFieldMapping[key] || key,
                // value: (profile[key] && profile[key]!= "" ) ? profile[key] : 'N/A',
                value: profile[key],
            }));
        }
    }
    showToast(title, message, variant) {
        const evt = new ShowToastEvent({ title, message, variant });
        this.dispatchEvent(evt);
    }
}