import { LightningElement, track, wire } from 'lwc';
import getServiceStatusList from '@salesforce/apex/CommunityServiceController.getServiceStatusList';

export default class ServiceStatusList extends LightningElement {
    @track rows = [];
    @track isLoading = true;
    @track sortBy;
    @track sortDirection = 'asc';

    columns = [
        {
            label: 'Service',
            fieldName: 'recordUrl',
            type: 'url',
            sortable: true,
            typeAttributes: {
                label: { fieldName: 'circuitCode' },
                target: '_self'
            }
        },
        {
            label: 'A Location',
            fieldName: 'Aaddress',
            type: 'text',
            sortable: true
        },
                {
            label: 'Z Location',
            fieldName: 'Zaddress',
            type: 'text',
            sortable: true
        },
        {
            label: 'PO Number',
            fieldName: 'poNumber',
            type: 'text',
            sortable: true
        },
        {
            label: 'Status',
            fieldName: 'status',
            type: 'text',
            sortable: true
        },
        {
            label: 'Due Date',
            fieldName: 'dueDateString',
            type: 'text',
            sortable: true
        },
        {
            label: 'Account Manager',
            fieldName: 'accountManager',
            type: 'text',
            sortable: true
        }
    ];

    @wire(getServiceStatusList)
    wiredServices({ data, error }) {
        this.isLoading = false;

        if (data) {
            this.rows = data;
        } else if (error) {
            this.rows = [];
            // optional: add toast/logging later
            console.error('Error loading service status list', error);
        }
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortBy = fieldName;
        this.sortDirection = sortDirection;

        const cloneData = [...this.rows];

        cloneData.sort((a, b) => {
            let valueA = a[fieldName] ?? '';
            let valueB = b[fieldName] ?? '';

            valueA = typeof valueA === 'string' ? valueA.toLowerCase() : valueA;
            valueB = typeof valueB === 'string' ? valueB.toLowerCase() : valueB;

            if (valueA > valueB) {
                return sortDirection === 'asc' ? 1 : -1;
            }
            if (valueA < valueB) {
                return sortDirection === 'asc' ? -1 : 1;
            }
            return 0;
        });

        this.rows = cloneData;
    }

    get hasRows() {
        return this.rows && this.rows.length > 0;
    }
}