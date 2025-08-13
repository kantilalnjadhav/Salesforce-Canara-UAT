import { LightningElement, wire,track } from 'lwc';
import getAgentDetails from '@salesforce/apex/CR_getCallcenterAgentDetails.getAgentDetails';
import customStyles from '@salesforce/resourceUrl/Agentscreen'; // Import static resource
import { loadStyle } from 'lightning/platformResourceLoader';


const colums = [
    { label: 'Agent Name', fieldName: 'agentName', type: 'text' },
    { label: 'Services', fieldName: 'services', type: 'string' },
    { label: 'Login Time', fieldName: 'logTime', type: 'Text' },
    { label: 'Port', fieldName: 'port', type: 'text' },
    { label: 'Agent Status', fieldName: 'callStatus', type: 'text', cellAttributes: { class: { fieldName: 'statusClass' } } },
    { label: 'Status Time', fieldName: 'statusTime', type: 'text' },
   { label: 'Since',  fieldName: 'Since', type: 'text',cellAttributes: { class: { fieldName: 'sinceClass' } } },
    { label: 'CLI', fieldName: 'cli', type: 'Text' },
     { label: 'Total Calls', fieldName: 'totalCalls', type: 'Number' },
      

];
const trunkColumns = [
    { label: 'Service', fieldName: 'trunkService', type: 'text' },
    { label: 'CLI', fieldName: 'trunkCli', type: 'text' },
    { label: 'Investor', fieldName: 'investorName', type: 'text' },
    { label: 'Start Time', fieldName: 'trunkStartTime', type: 'text' },
    { label: 'Call Duration', fieldName: 'trunkcallduration', type: 'text' },
    { label: 'Wait Duration', fieldName: 'trunkwaitduration', type: 'text' },
    { label: 'Status', fieldName: 'trunkstatus', type: 'text' },
    { label: 'Agent Name', fieldName: 'agentName', type: 'text' },
];
export default class CR_callcenterActivityScreen extends LightningElement {
    data = [];
    trunkData = [];
    columns = colums;
    trunkColumns = trunkColumns;
    @track totalIdle = 0;
    @track totalInCall = 0;
    @track totalBreak = 0;
    @track totalWrapUp = 0;
    @track totalCount = 0;

    connectedCallback() {
        this.fetchAgentDetails();
        this.refreshInterval = setInterval(() => {
            this.fetchAgentDetails();
        }, 3000);
        loadStyle(this, customStyles)
            .then(() => console.log('Custom CSS loaded successfully'))
            .catch(error => console.error('Error loading custom CSS:', error));
    }


    disconnectedCallback() {

        clearInterval(this.refreshInterval);
    }


    fetchAgentDetails() {
        getAgentDetails()
            .then(response => {
                const rawAgents = response.agents;
                this.trunkData = response.trunkCallDetails;
                // Set agent table data
                this.data = rawAgents.map(agent => ({
                    agentName: agent.agentName,
                    services:agent.services,
                    logTime: agent.logTime,
                    port: agent.port,
                    callType: agent.callType,
                    callStatus: agent.callStatus,
                    statusClass: this.getStatusClass(agent.callStatus),
                    Since: agent.since,
                    sinceClass: this.getSinceClass(agent.callStatus, agent.since),
                    cli: agent.cli,
                    totalCalls: agent.totalCalls,
                    statusTime : agent.statusTime
                }));

                // Set status counts
                this.totalIdle = response.totalIdle;
                this.totalInCall = response.totalInCall;
                this.totalBreak = response.totalBreak;
                this.totalWrapUp = response.totalWrapUp;
                this.totalCount = response.totalCount;

                console.log('Updated agent data:', this.data);
                this.trunkData = response.trunkCallDetails.map(trunk => ({
                trunkCli: trunk.trunkCli,
                investorName:trunk.investorName,
                trunkStartTime: trunk.trunkStartTime,
                trunkcallduration: trunk.trunkcallduration,
                trunkwaitduration: trunk.trunkwaitduration,
                trunkstatus: trunk.trunkstatus,
                trunkService: trunk.trunkService,
                agentName : trunk.agentName,
            }));
            })
            .catch(error => {
                console.error('Error fetching agent details:', error);
            });
    }





    getStatusClass(callStatus) {
        switch (callStatus) {
            case 'INCALL(DIAL)':
            case 'INCALL':
            case 'WRAP UP':
                return 'green-text';
            case 'IDLE':
                return 'yellow-text';
            default:
                return 'slds-text-color_default';
        }
    }

    getSinceClass(callStatus, since) {
        const sinceMinutes = this.convertSinceToMinutes(since);
        if (callStatus === 'Lunch Break' && sinceMinutes > 30 
        || callStatus === 'Short Break - Evening' && sinceMinutes > 10 || callStatus === 'Short Break - Morning' && sinceMinutes > 10 ) {
            return 'red-text';
        }
        return '';
    }


    convertSinceToMinutes(since) {
        const [hours, minutes, seconds] = since.split(':').map(Number);
        return hours * 60 + minutes + seconds / 60;
    }


    handleRefresh() {
        this.fetchAgentDetails();
    }
}