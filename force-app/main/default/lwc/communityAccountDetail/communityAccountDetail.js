import { LightningElement, api } from 'lwc';

export default class CommunityAccountDetail extends LightningElement {
    @api recordId;

    get hasRecordId() {
        return !!this.recordId;
    }
}