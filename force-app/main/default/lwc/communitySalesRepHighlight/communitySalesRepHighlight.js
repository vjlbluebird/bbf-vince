import { LightningElement, api } from 'lwc';
import getReps from '@salesforce/apex/CommunitySalesRepInfo.getReps';
import BBSmallLogo from '@salesforce/resourceUrl/BBSmallLogo';

export default class CommunitySalesRepHighlight extends LightningElement {
    @api recordId;

    salesReps = [];
    isLoading = false;
    bbSmallLogo = BBSmallLogo;

    connectedCallback() {
        this.loadReps();
    }

    async loadReps() {
        this.isLoading = true;

        try {
            const result = await getReps({ recordId: this.recordId });

            this.salesReps = (result || []).map((rep, index) => {
                const validPhoto = !this.isDefaultProfilePhoto(rep.FullPhotoUrl);

                return {
                    ...rep,
                    key: rep.Id ? rep.Id : `rep-${index}`,
                    displayPhotoUrl: validPhoto ? rep.FullPhotoUrl : BBSmallLogo,
                    hasTitle: !!rep.Title,
                    hasPhone: !!rep.Phone,
                    hasEmail: !!rep.Email,
                    phoneHref: rep.Phone ? `tel:${rep.Phone}` : '',
                    emailHref: rep.Email ? `mailto:${rep.Email}` : ''
                };
            });
        } catch (error) {
            this.salesReps = [];
            // eslint-disable-next-line no-console
            console.error('Error loading sales reps', error);
        } finally {
            this.isLoading = false;
        }
    }

    isDefaultProfilePhoto(url) {
        if (!url) {
            return true;
        }

        const normalizedUrl = url.toLowerCase();

        return (
            normalizedUrl === '/profilephoto/005/f' ||
            normalizedUrl === '/profilephoto/005/t' ||
            normalizedUrl.includes('/profilephoto/005/f?') ||
            normalizedUrl.includes('/profilephoto/005/t?') ||
            normalizedUrl.endsWith('/profilephoto/005/f') ||
            normalizedUrl.endsWith('/profilephoto/005/t')
        );
    }

    get hasSalesReps() {
        return this.salesReps.length > 0;
    }

    get isSingleRep() {
        return this.salesReps.length === 1;
    }

    get hasMultipleReps() {
        return this.salesReps.length > 1;
    }
}