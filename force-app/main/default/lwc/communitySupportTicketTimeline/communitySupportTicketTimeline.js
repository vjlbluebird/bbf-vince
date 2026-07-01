import { LightningElement, api, track, wire } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import getTimeline from '@salesforce/apex/CommunitySupportTickets.getTimeline';

export default class CommunitySupportTicketTimeline extends LightningElement {
    @api recordId;

    @track timelineData;
    @track isLoading = false;
    @track showCommentModal = false;
    @track errorMessage;

    @wire(CurrentPageReference)
    getPageReference(currentPageReference) {
        if (!currentPageReference || this.recordId) {
            return;
        }

        let resolvedRecordId =
            currentPageReference.state?.c__recordId ||
            currentPageReference.state?.recordId;

        if (!resolvedRecordId) {
            resolvedRecordId =
                currentPageReference.attributes?.recordId ||
                currentPageReference.attributes?.id;
        }

        if (!resolvedRecordId) {
            const pathParts = window.location.pathname
                .split('/')
                .filter(part => part);

            const lastPart = pathParts[pathParts.length - 1];

            if (lastPart && this.isSalesforceId(lastPart)) {
                resolvedRecordId = lastPart;
            }
        }

        this.recordId = resolvedRecordId;

        if (this.recordId) {
            this.loadTimeline();
        }
    }

    connectedCallback() {
        if (this.recordId) {
            this.loadTimeline();
        }
    }

    loadTimeline() {
        if (!this.recordId) {
            this.timelineData = undefined;
            this.errorMessage = 'No ticket was specified.';
            return;
        }

        this.isLoading = true;
        this.errorMessage = undefined;

        getTimeline({ caseId: this.recordId })
            .then((result) => {
                this.timelineData = result;
            })
            .catch((error) => {
                this.timelineData = undefined;
                this.errorMessage = this.reduceError(error);
                console.error('Error loading timeline:', error);
            })
            .finally(() => {
                this.isLoading = false;
            });
    }

    displayAddComment() {
        this.showCommentModal = true;
    }

    hidePopup() {
        this.showCommentModal = false;
    }

    handleCommentClose() {
        this.hidePopup();
    }

    handleCommentSuccess() {
        this.hidePopup();
        this.loadTimeline();
    }

    get timelineItems() {
        const outputData = this.timelineData?.outputData || [];

        return outputData.map((item, index) => {
            const isStatus = item.type === 'Status';
            const isInternal =
                item.type === 'Internal Comment' || item.type === 'Internal Email';

            let iconName = 'standard:today';
            switch (item.type) {
                case 'Email':
                    iconName = 'standard:email';
                    break;
                case 'Comment':
                    iconName = 'standard:answer_public';
                    break;
                case 'Status':
                    iconName = 'standard:today';
                    break;
                case 'Internal Comment':
                    iconName = 'standard:answer_private';
                    break;
                case 'Internal Email':
                    iconName = 'standard:read_receipts';
                    break;
                default:
                    iconName = 'standard:today';
            }

            let headerText = item.type;
            if (!isStatus) {
                headerText = isInternal
                    ? item.type
                    : `${item.type} from ${item.createdBy || ''}`;
            }

            return {
                ...item,
                key: `${item.type}-${item.createdDate}-${index}`,
                showDivider: index > 0,
                isStatus,
                isInternal,
                iconName,
                iconClass: isInternal ? 'internal-icon' : '',
                headerText,
                showBody: !isStatus && !isInternal && (!!item.htmlDetail || !!item.textDetail),
                showTextDetail: !!item.textDetail && !item.htmlDetail
            };
        });
    }

    get hasTimelineItems() {
        return this.timelineItems.length > 0;
    }

    isSalesforceId(value) {
        return /^[a-zA-Z0-9]{15,18}$/.test(value);
    }

    reduceError(error) {
        if (Array.isArray(error?.body)) {
            return error.body.map((e) => e.message).join(', ');
        }
        if (error?.body?.message) {
            return error.body.message;
        }
        return 'Unknown error loading timeline.';
    }
}