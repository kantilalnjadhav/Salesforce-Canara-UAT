import { LightningElement, track } from 'lwc';
import fetchAgentData from '@salesforce/apex/CallCenterAgentStatusController.fetchAgentData';
import getAgentFullNames from '@salesforce/apex/CallCenterAgentStatusController.getAgentFullNames';
export default class CallCenterAgentStatus extends LightningElement {
    @track agentId = '4018';
    @track serviceId = '26'; // Default service id is 26
    @track statusCode = '11'; // Default status code is 11
    @track isLoading = false;
    // Define picklist options for status code
    statusCodeOptions = [
        { label: 'IDLE', value: '1' },
        { label: 'BREAK', value: '2' },
        { label: 'TALK', value: '3' },
        { label: 'RESERVE', value: '4' },
        { label: 'WRAPUP', value: '5' },
        { label: 'LOGOFF', value: '0' },
        { label: 'Attach Service', value: '6' },
        { label: 'Detach Service', value: '7' },
        { label: 'Read Service', value: '8' },
        { label: 'Read Extension Status', value: '9' },
        { label: 'All Extension Status', value: '10' },
        { label: 'All service Extension Status', value: '11' },
        { label: 'Activate Inbound', value: '13' },
        { label: 'Activate Outbound', value: '14' },
        { label: 'Deactivate Inbound', value: '15' },
        { label: 'Deactivate Outbound', value: '16' }
    ];

    // Define picklist options for service id
    serviceIdOptions = [
        { label: 'CRMF', value: '26' },
        { label: 'CRMF VRM Outbound', value: '89' },
        { label: 'CRMF VRM Inbound', value: '91' },
        { label: 'CRMF DIST - EAST', value: '93' },
        { label: 'CRMF DIST - WEST', value: '94' },
        { label: 'CRMF DIST - NORTH', value: '95' },
        { label: 'CRMF DIST - SOUTH', value: '96' },
        { label: 'CRMF DIST', value: '97' },
        { label: 'CRMF SALES FORCE', value: '99' },
        { label: 'CRMF Investor OUTBOUND', value: '100' },
        { label: 'CRMF Distributor Outbound', value: '101' }
    ];

    // Handle input changes
    handleAgentIdChange(event) {
        this.agentId = event.target.value;
    }

    handleServiceIdChange(event) {
        this.serviceId = event.target.value;
    }

    handleStatusCodeChange(event) {
        this.statusCode = event.target.value;
    }

    fetchData() {
        debugger
        this.isLoading = true;
        this.error = '';
        this.showTable = false;
        this.showJson = false;
        this.tableData = [];
        this.formattedJson = '';

        fetchAgentData({
            agentId: this.agentId,
            serviceId: this.serviceId,
            statusCode: this.statusCode
        })
            .then((result) => {
                const list = result?.response?.list || [];

                const agentMap = new Map();
                list.forEach(item => {
                    if (!agentMap.has(item.AgentName)) {
                        agentMap.set(item.AgentName, item);
                    }
                });

                const uniqueAgentData = Array.from(agentMap.values());
                const agentNames = uniqueAgentData.map(item => item.AgentName).filter(Boolean);

                // Fetch user full names from Apex
                return getAgentFullNames({ agentNames })
                    .then(userMap => {
                        // Append full names
                        const enrichedData = uniqueAgentData.map(row => ({
                            ...row,
                            UserFullName: userMap[row.AgentName] || '—'
                        }));

                        if (this.statusCode === '11') {
                            this.columns = [
                                { label: 'Agent Name', fieldName: 'AgentName' },
                                { label: 'User Full Name', fieldName: 'UserFullName' },
                                { label: 'Login ID', fieldName: 'LoginId' },
                                { label: 'Extension Status', fieldName: 'ExtStatus' },
                                { label: 'Service Name', fieldName: 'ServiceName',wrapText: true },
                                { label: 'Service ID', fieldName: 'ServiceID' ,wrapText: true},
                                 { label: 'Inbound', fieldName: 'Inbound' },
                                  { label: 'Outbound', fieldName: 'Outbound' }
                            ];
                        } else if (this.statusCode === '10') {
                            this.columns = [
                                { label: 'Agent Name', fieldName: 'AgentName' },
                                { label: 'User Full Name', fieldName: 'UserFullName' },
                                { label: 'Login ID', fieldName: 'LoginId' },
                                { label: 'Extension Status', fieldName: 'ExtStatus' }
                            ];
                        } else if (this.statusCode === '12') {
                            this.columns = [
                                { label: 'Service Name', fieldName: 'ServiceName' },
                                { label: 'Call CLI', fieldName: 'CallCLI' },
                                { label: 'Call Start Time', fieldName: 'CallStartTime' },
                                { label: 'Call Duration', fieldName: 'CallDuration' },
                                { label: 'Status Duration', fieldName: 'StatusDuration' },
                                { label: 'Wait Time', fieldName: 'WaitTime' },
                                { label: 'Call Last Status', fieldName: 'CallLastStatus' },
                                { label: 'All Status', fieldName: 'AllStatus' }
                            ];
                        } else {
                            this.formattedJson = JSON.stringify(result, null, 2);
                            this.showJson = true;
                            this.isLoading = false;
                            return;
                        }

                        this.tableData = enrichedData;
                        this.showTable = true;
                        this.isLoading = false;
                    });
            })
            .catch((error) => {
                this.isLoading = false;
                console.error('Fetch error:', JSON.stringify(error));
                this.error = error.body?.message || error.message || 'Unknown error';
            });
    }


}