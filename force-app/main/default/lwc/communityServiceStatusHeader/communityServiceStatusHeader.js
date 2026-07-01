import { LightningElement, api, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getServiceDetail from '@salesforce/apex/CommunityServiceController.getServiceDetail';

export default class CommunityServiceStatus extends LightningElement {
    @api recordId;

    @track service = {};
    spinner = false;

    steps = ['Inactive', 'Active Without Charges', 'Active With Charges'];

    connectedCallback() {
        this.loadService();
    }

    async loadService() {
        this.spinner = true;

        try {
            const result = await getServiceDetail({ recordId: this.recordId });
            this.service = result || {};
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
            // eslint-disable-next-line no-console
            console.error('Error loading service detail', error);
        } finally {
            this.spinner = false;
        }
    }

    get headerTitle() {
        return this.service?.pageLabel || 'Service Status';
    }

    get currentStep() {
        const status = this.service?.status;
        return this.steps.includes(status) ? status : 'Inactive';
    }

    get showProgressIndicator() {
        return !!this.service?.id;
    }

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map(e => e.message).join(', ');
        }
        return error?.body?.message || error?.message || 'Unknown error';
    }

    showToast(title, message, variant) {
        this.dispatchEvent(
            new ShowToastEvent({
                title,
                message,
                variant
            })
        );
    }
}