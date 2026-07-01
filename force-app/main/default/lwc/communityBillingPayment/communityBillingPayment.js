import { LightningElement, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

import getBillingAccountDetails from '@salesforce/apex/CommunityBillingController.getBillingAccountDetails';
import getBillingAccessContext from '@salesforce/apex/CommunityBillingController.getBillingAccessContext';
import getPaymentProfiles from '@salesforce/apex/CommunityBillingController.getPaymentProfiles';
import updateAutoBillPay from '@salesforce/apex/CommunityBillingController.updateAutoBillPay';
import unenrollInAutoPayments from '@salesforce/apex/CommunityBillingController.unenrollInAutoPayments';
export default class CommunityBillingPayment extends LightningElement {
    @track isLoading = true;
    @track account;
    @track paymentProfiles = [];
    @track isAdminTestMode = false;
    @track adminMessage = '';
    @track showModal = false;

    recordId;

    selectedPaymentProfile = '';
    paymentType = 'eCheck';
    businessChecking = true;

    cardHolderFirstName = '';
    cardHolderLastName = '';
    email = '';
    phone = '';
    street = '';
    city = '';
    province = '';
    postalCode = '';
    cardType = 'Visa';
    cardNumber = '';
    expirationMonth = '';
    expirationYear = '';
    cvv = '';
    accountNumber = '';
    routingNumber = '';

    @wire(CurrentPageReference)
    setPageRef(pageRef) {
        if (pageRef?.state?.recordId) {
            this.recordId = pageRef.state.recordId;
            this.loadData();
        }
    }

    async loadData() {
        if (!this.recordId) {
            return;
        }

        this.isLoading = true;
        try {
            const [contextResult, detailsResult, paymentProfilesResult] = await Promise.all([
                getBillingAccessContext(),
                getBillingAccountDetails({ recordId: this.recordId }),
                getPaymentProfiles()
            ]);

            this.isAdminTestMode = contextResult?.isAdminTestMode || false;
            this.adminMessage = contextResult?.message || '';
            this.paymentProfiles = paymentProfilesResult || [];
            this.account = detailsResult?.length ? detailsResult[0] : null;

            const defaultProfile = this.paymentProfiles.find(p => p.defaultMethod);
            this.selectedPaymentProfile =
                defaultProfile?.profileId ||
                (this.paymentProfiles.length ? this.paymentProfiles[0].profileId : 'new');
        } catch (e) {
            this.account = null;
            this.paymentProfiles = [];
            this.toast('Error', 'Unable to load billing details.', 'error');
            // eslint-disable-next-line no-console
            console.error(e);
        } finally {
            this.isLoading = false;
        }
    }

    get showMakePayment() {
        return this.account?.paymentLink && this.account?.balance > 0;
    }

    get showNewPaymentProfile() {
        return this.selectedPaymentProfile === 'new' || this.paymentProfiles.length === 0;
    }

    get modalTitle() {
        return this.account?.automaticPaymentEnabled
            ? 'Update Automatic Payments'
            : 'Enroll in Automatic Payments';
    }

    get paymentProfileOptions() {
        const existing = (this.paymentProfiles || []).map(p => ({
            label: p.profileName,
            value: p.profileId
        }));
        return [...existing, { label: '-- New --', value: 'new' }];
    }

    get paymentTypeOptions() {
        return [
            { label: 'eCheck', value: 'eCheck' },
            { label: 'Credit Card', value: 'Credit Card' }
        ];
    }

    get cardTypeOptions() {
        return [
            { label: 'Visa', value: 'Visa' },
            { label: 'MasterCard', value: 'MasterCard' },
            { label: 'American Express', value: 'American Express' },
            { label: 'Discover', value: 'Discover' }
        ];
    }

    get isEcheck() {
        return this.paymentType === 'eCheck';
    }

    openModal() {
        this.showModal = true;
        if (!this.selectedPaymentProfile) {
            this.selectedPaymentProfile = this.paymentProfiles.length
                ? this.paymentProfiles[0].profileId
                : 'new';
        }
    }

    closeModal() {
        this.showModal = false;
    }

    handleFieldChange(event) {
        const { name, value, type, checked } = event.target;
        this[name] = type === 'checkbox' ? checked : value;
    }

    async saveAutoPay() {
        this.isLoading = true;
        try {
            const result = await updateAutoBillPay({
                selectedPaymentProfile: this.selectedPaymentProfile,
                cardHolderFirstName: this.cardHolderFirstName,
                cardHolderLastName: this.cardHolderLastName,
                email: this.email,
                phone: this.phone,
                street: this.street,
                city: this.city,
                state: this.province,
                zip: this.postalCode,
                cardType: this.cardType,
                cardNumber: this.cardNumber,
                expirationMonth: this.expirationMonth,
                expirationYear: this.expirationYear,
                cvv: this.cvv,
                billingAccountId: this.account.billingAccountId,
                accountNumber: this.accountNumber,
                routingNumber: this.routingNumber,
                businessChecking: this.businessChecking,
                paymentType: this.paymentType
            });

            if (result === 'success') {
                this.toast('Success', 'Your Auto Bill Pay Information Has Been Updated!', 'success');
                this.showModal = false;
                await this.loadData();
            } else {
                this.toast('Error', result, 'error');
            }
        } catch (e) {
    let message = 'Something went wrong. Please try again.';

    if (e?.body?.message) {
        message = e.body.message;
    } else if (e?.body?.pageErrors?.length) {
        message = e.body.pageErrors[0].message;
    } else if (e?.message) {
        message = e.message;
    }

    this.toast('Error', message, 'error');
    // eslint-disable-next-line no-console
    console.error('updateAutoBillPay error', JSON.stringify(e));
        } finally {
            this.isLoading = false;
        }
    }

    toast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

    async handleUnenrollAutoPay() {
    const confirmed = window.confirm(
        'Clicking OK will submit your unenroll request to our Customer Care team.'
    );

    if (!confirmed) {
        return;
    }

    this.isLoading = true;

    try {
        const result = await unenrollInAutoPayments({
            billingAccountId: this.account.billingAccountId
        });

        if (result === 'success') {
            this.toast('Success', 'Your unenroll request has been submitted!', 'success');

            // optional UI refresh
            this.showModal = false;
        } else {
            this.toast('Error', result, 'error');
        }
    } catch (e) {
        let message = 'Something went wrong. Please try again.';

        if (e?.body?.message) {
            message = e.body.message;
        } else if (e?.message) {
            message = e.message;
        }

        this.toast('Error', message, 'error');
        // eslint-disable-next-line no-console
        console.error('unenrollInAutoPayments error', e);
    } finally {
        this.isLoading = false;
    }
}
}