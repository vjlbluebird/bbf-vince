import { LightningElement, track } from 'lwc';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import getContacts from '@salesforce/apex/CommunityContactController.getContacts';
import getAccountId from '@salesforce/apex/CommunityContactController.getAccountId';
import getPermissions from '@salesforce/apex/CommunityContactController.getPermissions';
import createCommunityContact from '@salesforce/apex/CommunityContactController.createCommunityContact';
import { NavigationMixin } from 'lightning/navigation';


const COLUMNS = [
    {
        label: 'Name',
        fieldName: 'name',
        type: 'button',
        sortable: true,
        typeAttributes: {
            label: { fieldName: 'name' },
            name: 'open_contact',
            title: 'Open Contact',
            variant: 'base'
        }
    },
    {
        label: 'Type',
        fieldName: 'contactType',
        sortable: true
    },
    {
        label: 'Email',
        fieldName: 'emailURL',
        type: 'url',
        typeAttributes: {
            label: { fieldName: 'email' },
            target: '_self'
        }
    },
    {
        label: 'Phone',
        fieldName: 'phone',
        sortable: true
    },
    {
        label: 'Customer Portal Administrator',
        fieldName: 'canMaintainUsers',
        type: 'boolean',
        wrapText: true
    },
    {
        label: 'Access Billing Information',
        fieldName: 'canAccessBilling',
        type: 'boolean',
        wrapText: true
    }
];

export default class CommunityContactList extends NavigationMixin(LightningElement) {
    
    @track contacts = [];
    @track showNewContactDialog = false;
    @track isLoading = false;

    ownerId = '005WJ00000QdtCIYAZ';

    columns = COLUMNS;
    accountId;
    canMaintainContacts = false;
    statusRequested = '';
    sortBy;
    sortDirection;
    //ownerId = '005Ea00000bknEvIAI'; // for testing purposes

    statusOptions = [
        { label: 'Active', value: '' },
        { label: 'Inactive', value: 'Inactive' }
    ];

    connectedCallback() {
        this.initializeData();
    }

    async initializeData() {
        this.isLoading = true;
        try {
            const [contactsResult, accountIdResult, permissionResult] = await Promise.all([
                getContacts({ statusRequested: this.statusRequested }),
                getAccountId(),
                getPermissions()
            ]);

            this.contacts = contactsResult || [];
            this.accountId = accountIdResult;
            this.canMaintainContacts = permissionResult;
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async loadContacts() {
        this.isLoading = true;
        try {
            const result = await getContacts({ statusRequested: this.statusRequested });
            this.contacts = result || [];
            this.sortData(this.sortBy, this.sortDirection);
        } catch (error) {
            this.showToast('Error', this.reduceError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    handleStatusChange(event) {
        this.statusRequested = event.detail.value;
        this.loadContacts();
    }

    handleSort(event) {
        this.sortBy = event.detail.fieldName;
        this.sortDirection = event.detail.sortDirection;
        this.sortData(this.sortBy, this.sortDirection);
    }

    sortData(fieldName, sortDirection) {
        if (!fieldName || !sortDirection) {
            return;
        }

        const cloneData = [...this.contacts];
        const isAsc = sortDirection === 'asc' ? 1 : -1;

        cloneData.sort((x, y) => {
            let a = x[fieldName] ? String(x[fieldName]).toLowerCase() : '';
            let b = y[fieldName] ? String(y[fieldName]).toLowerCase() : '';
            return isAsc * ((a > b) - (b > a));
        });

        this.contacts = cloneData;
    }

    openModal() {
        if (!this.accountId) {
            this.showToast('Error', 'No AccountId was found for the current user.', 'error');
            return;
        }
        this.showNewContactDialog = true;
    }

    closeModal() {
        this.showNewContactDialog = false;
    }

    async handleSubmit(event) {
        event.preventDefault();
        this.isLoading = true;

        const fields = event.detail.fields;

        try {
            await createCommunityContact({ newContact: fields });

            this.showNewContactDialog = false;
            this.showToast('Success!', 'The contact has been created.', 'success');
            await this.loadContacts();
        } catch (error) {
            this.showToast('An Error Occurred', this.reduceError(error), 'error');
        } finally {
            this.isLoading = false;
        }
    }

    async handleSuccess() {
        this.isLoading = false;
        this.showNewContactDialog = false;

        this.showToast('Success!', 'The contact has been created.', 'success');
        await this.loadContacts();
    }

    handleError(event) {
        this.isLoading = false;
        const message = event.detail?.message || 'The contact could not be created. Please try again.';
        this.showToast('An Error Occurred', message, 'error');
    }

    get hasContacts() {
        return this.contacts && this.contacts.length > 0;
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
    handleRowAction(event) {
    const row = event.detail.row;

    this[NavigationMixin.Navigate]({
        type: 'standard__recordPage',
        attributes: {
            recordId: row.id,
            objectApiName: 'Contact',
            actionName: 'view'
        }
    });
    }  
}