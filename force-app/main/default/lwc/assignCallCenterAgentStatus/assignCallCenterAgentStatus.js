import { LightningElement, track, wire } from 'lwc';
import manageAgentService from '@salesforce/apex/CallCenterAgentStatusController.manageAgentService';
import getAllAgentServices from '@salesforce/apex/CallCenterAgentStatusController.getAllAgentServices';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
export default class AssignCallCenterAgentStatus extends LightningElement {
    @track agentTableData = [];
    @track agentTableColumns = [
        { label: 'Agent Name', fieldName: 'AgentName' },
        { label: 'Port ID', fieldName: 'PortId' },
        { label: 'Service IDs', fieldName: 'ServiceIDs' },
        { label: 'Service Names', fieldName: 'ServiceNames' }
    ];
    @track selectedAgentIds = [];
    @track statusCode = 'Attach';
    @track serviceId = '';
    @track isLoading = false;
    @track error = '';
    @track allAgentServices = [];
    @track allAgentServicesColumns = [
        { label: 'Agent Name', fieldName: 'AgentName' },
        { label: 'Port ID', fieldName: 'PortId' },
        { label: 'Service IDs', fieldName: 'ServiceIDs' },
        { label: 'Service Names', fieldName: 'ServiceNames' }
    ];

    statusCodeOptions = [
        { label: 'Add Service', value: 'Attach' },
        { label: 'Remove Service', value: 'Detach' },
        { label: 'View Service', value: 'Read' }
    ];

    serviceIdOptions = [
        { label: 'CRMF Investor', value: '26' },
        { label: 'CRMF DIST - EAST', value: '93' },
        { label: 'CRMF DIST - WEST', value: '94' },
        { label: 'CRMF DIST - NORTH', value: '95' },
        { label: 'CRMF DIST - SOUTH', value: '96' }
    ];

    serviceIdNameMap = {
        '26': 'CRMF Investor',
        //'89': 'CRMF VRM Outbound',
       // '91': 'CRMF VRM Inbound',
        '93': 'CRMF DIST - EAST',
        '94': 'CRMF DIST - WEST',
        '95': 'CRMF DIST - NORTH',
        '96': 'CRMF DIST - SOUTH'
       // '97': 'CRMF DIST',
        //'99': 'CRMF SALES FORCE',
        //'100': 'CRMF Investor OUTBOUND',
       // '101': 'CRMF Distributor Outbound'
    };

    get isReadService() {
        return this.statusCode === 'Read';
    }

    connectedCallback() {
        this.loadAgentTable();
        this.loadAllAgentServices();
    }

    loadAgentTable() {
        this.isLoading = true;
        getAllAgentServices()
            .then(data => {
                this.agentTableData = data.map((item, idx) => {
                    let names = [];
                    if (item.ServiceIDs) {
                        console.log('ServiceIDs order for agent:', item.AgentName, item.ServiceIDs);
                        names = item.ServiceIDs.split(';')
                            .map(id => this.serviceIdNameMap[id] || id)
                            .filter(name => name);
                    }
                    return {
                        ...item,
                        ServiceNames: names.join('; ')
                    };
                });
                this.isLoading = false;
            })
            .catch(error => {
                this.error = error.body?.message || error.message || 'Unknown error';
                this.isLoading = false;
            });
    }

    loadAllAgentServices() {
        getAllAgentServices()
            .then(data => {
                this.allAgentServices = data.map((item, idx) => {
                    let names = [];
                    if (item.ServiceIDs) {
                        names = item.ServiceIDs.split(';')
                            .map(id => this.serviceIdNameMap[id] || id)
                            .filter(name => name);
                    }
                    return {
                        id: idx + 1,
                        ...item,
                        ServiceNames: names.join('; ')
                    };
                });
            })
            .catch(error => {
                this.error = error.body?.message || error.message || 'Unknown error';
            });
    }

    handleRowSelection(event) {
        this.selectedAgentIds = event.detail.selectedRows.map(row => row.PortId);
    }

    handleStatusCodeChange(event) {
        this.statusCode = event.detail.value;
        if (this.isReadService) this.serviceId = '';
    }

    handleServiceIdChange(event) {
        this.serviceId = event.detail.value;
    }

    handleAgentStatus() {
        this.error = '';
        if (!this.selectedAgentIds || this.selectedAgentIds.length === 0) {
            const evt = new ShowToastEvent({
       
        message: 'Please select at least one Agent',
        variant: 'error',
        mode: 'dismissable'
    });
    this.dispatchEvent(evt);
           // this.error = 'Please select at least one Agent';
            //return;
        }
        if (!this.isReadService && !this.serviceId) {
            const evt = new ShowToastEvent({
        
        message: 'Please select a Service',
        variant: 'error',
        mode: 'dismissable'
    });
    this.dispatchEvent(evt);
           // this.error = 'Please select a Service ID';
           // return;
        }
        this.isLoading = true;
        manageAgentService({
            agentIds: this.selectedAgentIds,
            serviceId: this.serviceId,
            action: this.statusCode
        })
        .then(() => {
            this.loadAgentTable();
            this.loadAllAgentServices();
            this.isLoading = false;
            // Show success toast
            this.dispatchEvent(
                new ShowToastEvent({
                    title: 'Success',
                    message: 
                        this.statusCode === 'Attach'
                            ? 'Service(s) added successfully!'
                            : this.statusCode === 'Detach'
                                ? 'Service(s) removed successfully!'
                                : 'Service(s) loaded successfully!',
                    variant: 'success'
                })
            );
        })
        .catch(error => {
            this.error = error.body?.message || error.message || 'Unknown error';
            this.isLoading = false;
        });
    }
}

/*import { LightningElement, track, wire } from 'lwc';
import manageAgentService from '@salesforce/apex/CallCenterAgentStatusController.manageAgentService';
import getAllAgents from '@salesforce/apex/CallCenterAgentStatusController.getAllAgents';
import getAllAgentServices from '@salesforce/apex/CallCenterAgentStatusController.getAllAgentServices';

export default class AssignCallCenterAgentStatus extends LightningElement {
    @track agentIds = [];
    @track serviceId = '';
    @track statusCode = 'Attach';
    @track isLoading = false;
    @track showTable = false;
    @track error = '';
    @track tableData = [];
    @track agentOptions = [];
    @track allAgentServices = [];

    @track allAgentServicesColumns = [
        { label: 'Agent Name', fieldName: 'AgentName' },
        { label: 'Port ID', fieldName: 'PortId' },
        { label: 'Service IDs', fieldName: 'ServiceIDs' },
        { label: 'Service Names', fieldName: 'ServiceNames' }
    ];

    @track columns = [
        { label: 'Agent Name', fieldName: 'AgentName' },// Add AgentName
        { label: 'Agent ID', fieldName: 'AgentId' },
       { label: 'Service ID', fieldName: 'ServiceID' },
        { label: 'Service Name', fieldName: 'ServiceName' }
    ];

    statusCodeOptions = [
        { label: 'Attach Service', value: 'Attach' },
        { label: 'Detach Service', value: 'Detach' },
        { label: 'Read Service', value: 'Read' }
    ];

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

    serviceIdNameMap = {
        '26': 'CRMF',
        '89': 'CRMF VRM Outbound',
        '91': 'CRMF VRM Inbound',
        '93': 'CRMF DIST - EAST',
        '94': 'CRMF DIST - WEST',
        '95': 'CRMF DIST - NORTH',
        '96': 'CRMF DIST - SOUTH',
        '97': 'CRMF DIST',
        '99': 'CRMF SALES FORCE',
        '100': 'CRMF Investor OUTBOUND',
        '101': 'CRMF Distributor Outbound'
    };

    @wire(getAllAgents)
    wiredAgents({ error, data }) {
        if (data) {
            this.agentOptions = data;
        } else if (error) {
            this.error = 'Failed to load agents';
        }
    }

    handleAgentIdsChange(event) {
        this.agentIds = event.detail.value;
    }
    handleServiceIdChange(event) {
        this.serviceId = event.detail.value;
    }
    get isReadService() {
        return this.statusCode === 'Read';
    }
    handleStatusCodeChange(event) {
        this.statusCode = event.target.value;
        if (this.isReadService) this.serviceId = '';
    }
    connectedCallback() {
        this.allAgentServices;
    }

    handleAgentStatus() {
        this.error = '';
        this.showTable = false;
        this.tableData = [];
        if (!this.agentIds || this.agentIds.length === 0) {
            this.error = 'Please select at least one Agent';
            return;
        }
        if (!this.isReadService && !this.serviceId) {
            this.error = 'Please select a Service ID';
            return;
        }
        this.isLoading = true;
        manageAgentService({
            agentIds: this.agentIds,
            serviceId: this.serviceId,
            action: this.statusCode
        })
        .then(result => {
            this.tableData = result.map((item, idx) => ({
                id: idx + 1,
                ...item,
                ServiceName: this.serviceIdNameMap[item.ServiceID] || item.ServiceID
            }));
            this.showTable = true;
            // Fetch all agent services for the second table
            return getAllAgentServices();
        })
        .then(allServices => {
            this.allAgentServices = allServices.map((item, idx) => {
                let names = [];
                if (item.ServiceIDs) {
                    names = item.ServiceIDs.split(';')
                        .map(id => this.serviceIdNameMap[id] || id)
                        .filter(name => name);
                }
                return {
                    id: idx + 1,
                    ...item,
                    ServiceNames: names.join('; ')
                };
            });
            this.isLoading = false;
        })
        .catch(error => {
            this.error = error.body?.message || error.message || 'Unknown error';
            this.isLoading = false;
        });
    }
}*/