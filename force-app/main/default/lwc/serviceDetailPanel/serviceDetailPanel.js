import { LightningElement, api, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getServiceDetail from '@salesforce/apex/CommunityServiceController.getServiceDetail';

export default class ServiceDetailPanel extends LightningElement {
    @api recordId;
    service;
    isLoading = true;
    pageRef;

    @wire(CurrentPageReference)
    async wiredPageRef(pageRef) {
        this.pageRef = pageRef;
        await this.loadServiceIfReady();
    }

    async renderedCallback() {
        // Fallback in case recordId is injected after first render
        if (!this._hasTriedLoad) {
            this._hasTriedLoad = true;
            await this.loadServiceIfReady();
        }
    }

    get resolvedRecordId() {
        return (
            this.recordId ||
            this.pageRef?.state?.recordId ||
            this.pageRef?.state?.c__recordId ||
            this.pageRef?.attributes?.recordId ||
            null
        );
    }

    async loadServiceIfReady() {
        const rid = this.resolvedRecordId;

        console.log('input recordId:', this.recordId);
        console.log('pageRef:', JSON.stringify(this.pageRef));
        console.log('resolvedRecordId:', rid);

        if (!rid) {
            this.isLoading = false;
            return;
        }

        this.isLoading = true;
        try {
            const result = await getServiceDetail({ recordId: rid });
            console.log('Apex result:', JSON.stringify(result));
            this.service = result || null;
        } catch (error) {
            this.service = null;
            console.error('Error loading service detail', error);
        } finally {
            this.isLoading = false;
        }
    }

    get hasService() {
        return !!this.service;
    }
}