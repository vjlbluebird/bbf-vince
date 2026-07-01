import { LightningElement, api } from 'lwc';
import validateNow from '@salesforce/apex/LocationValidateAddressController.validateNow';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';
import { RefreshEvent } from 'lightning/refresh';

export default class LocationValidateAddress extends LightningElement {
  @api recordId;
  isLoading = false;

  async handleClick() {
    this.isLoading = true;
    try {
      const res = await validateNow({ locationId: this.recordId });

      if (res.isValid) {
        this.dispatchEvent(new ShowToastEvent({
          title: 'Success',
          message: res.message,
          variant: 'success'
        }));

        this.dispatchEvent(new RefreshEvent());

      } else {
        this.dispatchEvent(new ShowToastEvent({
          title: 'Invalid Address',
          message: res.message,
          variant: 'error'
        }));

      }
    } catch (e) {
      this.dispatchEvent(new ShowToastEvent({
        title: 'Validation Error',
        message: (e?.body?.message || e.message || 'Unknown error'),
        variant: 'error'
      }));
    } finally {
      this.isLoading = false;
    }
  }
}