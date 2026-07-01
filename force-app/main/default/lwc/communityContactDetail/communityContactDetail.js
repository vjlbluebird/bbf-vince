import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import initRecordDetail from '@salesforce/apex/CommunityContactController.initRecordDetail';

export default class CommunityContactDetail extends LightningElement {
    @api recordId;
    @track canEditUsers = false;

    activeSections = ['communications', 'portal-access'];

    @wire(CurrentPageReference)
    getPageReference(pageRef) {
        if (!this.recordId && pageRef?.state) {
            this.recordId =
                pageRef.state.recordId ||
                pageRef.state.c__recordId ||
                pageRef.attributes?.recordId;
        }
    }

    connectedCallback() {
        this.loadPermissions();
    }

    async loadPermissions() {
        try {
            const result = await initRecordDetail();
            this.canEditUsers = result;
            console.log('canEditUsers',result);
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        }
    }

    handleSuccess() {
        this.showToast('Success!', 'Contact Updated', 'success');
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

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map(e => e.message).join(', ');
        }
        return error?.body?.message || error?.message || 'Unknown error';
    }
}