import { LightningElement, api } from 'lwc';
export default class SipRefreshUtility extends LightningElement {
  @api
    handleRefresh() {
       
        this.dispatchEvent(new CustomEvent('refreshsip'));
    }

}