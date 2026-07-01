import { LightningElement, api, track } from 'lwc';
import getAccountName from '@salesforce/apex/CommunityGenericMethods.getAccountName';

export default class CommunityHeader extends LightningElement {
    @api recordId;
    @track accountName = '';

    connectedCallback() {
        this.loadAccountName();
    }

    async loadAccountName() {
        try {
            const result = await getAccountName();
            this.accountName = result || '';
        } catch (error) {
            this.accountName = '';
            // eslint-disable-next-line no-console
            console.error('Error retrieving account name', error);
        }
    }

    get hasAccountName() {
        return this.accountName !== '';
    }
}