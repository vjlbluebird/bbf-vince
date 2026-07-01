import { LightningElement, api, track } from 'lwc';
import addCaseComment from '@salesforce/apex/CommunitySupportTickets.addCaseComment';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

export default class CommunitySupportTicketCreateComment extends LightningElement {
    @api recordId;
    newComment = '';
    isPublished = false;
    isLoading = false;

    handleCommentChange(event) {
        this.newComment = event.target.value;
    }
    handlePublishedChange(event) {
        this.isPublished = event.target.checked;
    }
    handleCancel() {
        this.dispatchEvent(new CustomEvent('close'));
    }

    handleAddComment() {
        const commentValue = this.newComment ? this.newComment.trim() : '';

        if (!commentValue) {
            this.showToast('Validation Error', 'Comment is required.', 'error');
            return;
        }

        this.isLoading = true;

        addCaseComment({
            caseId: this.recordId,
            commentBody: commentValue,
            IsPublished :this.isPublished
        })
            .then(() => {
                this.newComment = '';
                this.isPublished = false;

                this.showToast('Success', 'Comment added successfully.', 'success');

                this.dispatchEvent(new CustomEvent('success'));
            })
            .catch((error) => {
                // eslint-disable-next-line no-console
                console.error('Error adding comment:', error);

                this.showToast(
                    'Error',
                    this.reduceError(error),
                    'error'
                );
            })
            .finally(() => {
                this.isLoading = false;
            });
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
        if (error?.body?.message) {
            return error.body.message;
        }
        if (Array.isArray(error?.body)) {
            return error.body.map(e => e.message).join(', ');
        }
        return 'Unknown error occurred while saving the comment.';
    }
}