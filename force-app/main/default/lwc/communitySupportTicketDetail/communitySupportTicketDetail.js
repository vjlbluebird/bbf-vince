import { LightningElement, wire,api } from 'lwc';
import { CurrentPageReference } from 'lightning/navigation';
import { getRecord, getFieldValue } from 'lightning/uiRecordApi';

import CASE_NUMBER_FIELD from '@salesforce/schema/Case.CaseNumber';
import SUBJECT_FIELD from '@salesforce/schema/Case.Subject';
import EXTERNAL_STATUS_FIELD from '@salesforce/schema/Case.Status';
import RELATED_SERVICE_ORDER_TEXT_FIELD from '@salesforce/schema/Case.Related_Service_Name__c';
import DESCRIPTION_HTML_FIELD from '@salesforce/schema/Case.Description';

const FIELDS = [
    CASE_NUMBER_FIELD,
    SUBJECT_FIELD,
    EXTERNAL_STATUS_FIELD,
    RELATED_SERVICE_ORDER_TEXT_FIELD,
    DESCRIPTION_HTML_FIELD
];

export default class CommunitySupportTicketDetail extends LightningElement {
     @api recordId;
    caseRecord;
    error;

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
    }

    @wire(getRecord, { recordId: '$recordId', fields: FIELDS })
    wiredCase({ error, data }) {
        if (data) {
            this.caseRecord = data;
            this.error = undefined;
        } else if (error) {
            this.error = error;
            this.caseRecord = undefined;
            console.error('Error loading case record:', error);
        }
    }

    isSalesforceId(value) {
        return /^[a-zA-Z0-9]{15,18}$/.test(value);
    }

    get subject() {
        return getFieldValue(this.caseRecord, SUBJECT_FIELD);
    }

    get caseNumber() {
        return getFieldValue(this.caseRecord, CASE_NUMBER_FIELD);
    }

    get externalStatus() {
        return getFieldValue(this.caseRecord, EXTERNAL_STATUS_FIELD);
    }

    get relatedServiceOrderText() {
        return getFieldValue(this.caseRecord, RELATED_SERVICE_ORDER_TEXT_FIELD);
    }

    get descriptionHtml() {
        return getFieldValue(this.caseRecord, DESCRIPTION_HTML_FIELD);
    }
}