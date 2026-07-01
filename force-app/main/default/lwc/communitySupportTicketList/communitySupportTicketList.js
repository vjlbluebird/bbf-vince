import { LightningElement, track } from 'lwc';
import getCases from '@salesforce/apex/CommunitySupportTickets.getCases';

const COLUMNS = [
    {
        label: 'Ticket Number',
        fieldName: 'caseUrl',
        type: 'url',
        sortable: true,
        initialWidth: 150,
        typeAttributes: {
            label: { fieldName: 'CaseNumber' },
            target: '_self'
        }
    },
    {
        label: 'Date/Time Opened',
        fieldName: 'CreatedDate',
        type: 'date',
        sortable: true,
        initialWidth: 200,
        typeAttributes: {
            day: 'numeric',
            month: 'numeric',
            year: 'numeric',
            hour: '2-digit',
            minute: '2-digit',
            hour12: true
        }
    },
    {
        label: 'Status',
        fieldName: 'Status',
        sortable: true,
        initialWidth: 150
    },

    {
        label: 'Subject',
        fieldName: 'Subject'
    }
];

export default class CommunitySupportTicketsList extends LightningElement {
    @track caseList = [];
    @track isLoading = false;
    @track sortBy;
    @track sortDirection;

    selectedStatus = '';
    columns = COLUMNS;

    statusOptions = [
        { label: 'Open', value: '' },
        { label: 'Closed', value: 'Closed' }
    ];

    connectedCallback() {
        this.loadCases();
    }

    get caseCount() {
        return this.caseList ? this.caseList.length : 0;
    }

    get showNoRecordsMessage() {
        return !this.isLoading && this.caseList && this.caseList.length === 0;
    }

    loadCases() {
        this.isLoading = true;

        getCases({ statusRequested: this.selectedStatus })
            .then((result) => {
                this.caseList = result.map((row) => {
                    return {
                        ...row,
                        caseUrl: `/s/case/${row.Id}`
                    };
                });

                if (this.sortBy && this.sortDirection) {
                    this.sortData(this.sortBy, this.sortDirection);
                }
            })
            .catch((error) => {
                console.error('Error loading cases:', error);
                this.caseList = [];
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    handleStatusChange(event) {
        this.selectedStatus = event.detail.value;
        this.loadCases();
    }

    handleSort(event) {
        const { fieldName, sortDirection } = event.detail;
        this.sortBy = fieldName;
        this.sortDirection = sortDirection;
        this.sortData(fieldName, sortDirection);
    }

    sortData(fieldName, sortDirection) {
        const clonedData = [...this.caseList];
        const isAsc = sortDirection === 'asc';

        clonedData.sort((a, b) => {
            let valueA = a[fieldName];
            let valueB = b[fieldName];

            valueA = valueA === null || valueA === undefined ? '' : valueA;
            valueB = valueB === null || valueB === undefined ? '' : valueB;

            if (typeof valueA === 'string') {
                valueA = valueA.toLowerCase();
            }
            if (typeof valueB === 'string') {
                valueB = valueB.toLowerCase();
            }

            if (valueA > valueB) {
                return isAsc ? 1 : -1;
            }
            if (valueA < valueB) {
                return isAsc ? -1 : 1;
            }
            return 0;
        });

        this.caseList = clonedData;
    }
}