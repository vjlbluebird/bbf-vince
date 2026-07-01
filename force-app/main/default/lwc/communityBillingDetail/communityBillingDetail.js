import { LightningElement, track } from 'lwc';
import getBillingAccountSnapshots from '@salesforce/apex/CommunityBillingController.getBillingAccountSnapshots';
import getBillingAccessContext from '@salesforce/apex/CommunityBillingController.getBillingAccessContext';

const COLUMNS = [
    {
        label: 'Account',
        fieldName: 'url',
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'accountNumber' },
            target: '_self'
        }
    },
    {
        label: 'Balance',
        fieldName: 'balance',
        type: 'currency'
    },
    {
        label: 'Payment Terms',
        fieldName: 'paymentTerms',
        type: 'text'
    }
];

export default class CommunityBillingDetail extends LightningElement {
    @track data = [];
    @track isLoading = true;
    @track isAdminTestMode = false;
    @track adminMessage = '';

    columns = COLUMNS;

    connectedCallback() {
        this.loadData();
    }

    async loadData() {
        this.isLoading = true;

        try {
            const [contextResult, dataResult] = await Promise.all([
                getBillingAccessContext(),
                getBillingAccountSnapshots()
            ]);

            this.isAdminTestMode = contextResult?.isAdminTestMode || false;
            this.adminMessage = contextResult?.message || '';

            this.data = (dataResult || []).map(row => {
                return {
                    ...row
                };
            });
        } catch (error) {
            console.error('Error loading billing accounts', error);
            this.data = [];
            this.isAdminTestMode = false;
            this.adminMessage = '';
        } finally {
            this.isLoading = false;
        }
    }

    get hasData() {
        return this.data && this.data.length > 0;
    }

    get hasNoData() {
        return !this.isLoading && (!this.data || this.data.length === 0);
    }

    get tableTitle() {
        return this.isAdminTestMode
            ? 'All Active Billing Accounts (Admin Test Mode)'
            : 'All Active Billing Accounts';
    }

    get emptyMessage() {
        return this.isAdminTestMode
            ? 'Admin Test Mode is enabled, but no BAN records were found.'
            : 'Billing information is not available at this time or you do not have access to that information.';
    }
}