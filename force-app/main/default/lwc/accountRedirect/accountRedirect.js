import { LightningElement } from 'lwc';
import { NavigationMixin } from 'lightning/navigation';
import getLoggedInUser from '@salesforce/apex/CommunityRedirectController.getLoggedInUser';

export default class AccountRedirect extends NavigationMixin(LightningElement) {
    isLoading = true;
    errorMessage;

    connectedCallback() {
        this.redirectToAccount();
    }

    async redirectToAccount() {
        try {
            const loggedInUser = await getLoggedInUser();

            const accountId =
                loggedInUser &&
                loggedInUser.Contact &&
                loggedInUser.Contact.AccountId;

            if (!accountId) {
                this.errorMessage =
                    'No Account was found for the current user.';
                this.isLoading = false;
                return;
            }

            this[NavigationMixin.Navigate]({
                type: 'standard__recordPage',
                attributes: {
                    recordId: accountId,
                    objectApiName: 'Account',
                    actionName: 'view'
                }
            });
        } catch (error) {
            this.errorMessage = 'Unable to determine the current user account.';
            this.isLoading = false;
            // eslint-disable-next-line no-console
            console.error('Account redirect failed', error);
        }
    }
}