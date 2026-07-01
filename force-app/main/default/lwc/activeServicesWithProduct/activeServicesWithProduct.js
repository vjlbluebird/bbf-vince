import { LightningElement, track, wire } from 'lwc';
import getActiveServices from '@salesforce/apex/CommunityServiceController.getActiveServices';

export default class ActiveServicesWithProducts extends LightningElement {
    @track services = [];
    @track isLoading = true;

    @wire(getActiveServices)
    wiredServices({ data, error }) {
        this.isLoading = false;

        if (data) {
            this.services = data;
        } else if (error) {
            this.services = [];
            console.error('Error loading active services', error);
        }
    }

    get hasServices() {
        return this.services && this.services.length > 0;
    }
}