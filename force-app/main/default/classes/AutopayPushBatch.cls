public without sharing class AutopayPushBatch implements Database.Batchable<SObject>, Schedulable {

    private static final String TEST_ACCOUNT_SFID = '001cv00000l64pTAAQ';

    private Date billStartDate;
    private Date billEndDate;
    private Date billInvoiceDate;

    public AutopayPushBatch() {
        this.billStartDate = Date.today().toStartOfMonth();
        this.billEndDate = this.billStartDate.addMonths(1).addDays(-1);
        // Charge on the day the batch is run (Kulturra processes/charges recurring invoices on their
        // Next Invoice Date). Previously hardcoded to the "31st", which rolled to the 1st of next month
        // for short months (e.g. June -> July 1), deferring collection. Batch now runs on the 25th.
        this.billInvoiceDate = Date.today();
    }

    // Schedulable entry point
    public void execute(SchedulableContext sc) {
        Database.executeBatch(new AutopayPushBatch(), 2000);
    }

    public Database.QueryLocator start(Database.BatchableContext bc) {
        DateTime billStartDateTime = DateTime.newInstance(this.billStartDate, Time.newInstance(0, 0, 0, 0));

        return Database.getQueryLocator([
            SELECT Id,
                   Name,
                   Account__c,
                   Outstanding_Balance__c,
                   Automatic_Bill_Payment_Profile__c,
                   Automatic_Bill_Payment_Profile__r.fw1__Token__c,
                   Automatic_Bill_Payment_Profile__r.Name,
                   Automatic_Bill_Payment_Profile__r.fw1__First_Name__c,
                   Automatic_Bill_Payment_Profile__r.fw1__Last_Name__c,
            	   Automatic_Bill_Payment_Profile__r.fw1__Email__c,
                   Automatic_Bill_Payment_Profile__R.fw1__CreditCardType__c
            FROM BAN__c
            WHERE Automatic_Bill_Payment_Authorized__c = TRUE
              //AND Account__c = :TEST_ACCOUNT_SFID
            ORDER BY Automatic_Bill_Payment_Profile__r.CreatedDate DESC
        ]);
    }

    public void execute(Database.BatchableContext bc, List<BAN__c> scope) {
        List<fw1__Recurring_Invoice__c> recurringInvoices = new List<fw1__Recurring_Invoice__c>();
        Map<Integer, BAN__c> indexToBan = new Map<Integer, BAN__c>();

        // Build recurring invoice records
        Integer idx = 0;
        for (BAN__c ban : scope) {
            System.debug('BAN: '+ ban);
            String firstName = ban.Automatic_Bill_Payment_Profile__r.fw1__First_Name__c;
            String lastName = ban.Automatic_Bill_Payment_Profile__r.fw1__Last_Name__c;
            String creditcardType = ban.Automatic_Bill_Payment_Profile__r.fw1__CreditCardType__c;
            System.debug(creditcardType);
            fw1__Recurring_Invoice__c ri = new fw1__Recurring_Invoice__c(
                Name = ban.Name + ' - Automatic Payment for ' + this.getMonthYearLabel(),
                fw1__Is_Active__c = true,
                fw1__Start_Date__c = this.billStartDate,
                fw1__End_Date__c = this.billEndDate,
                fw1__Billing_Period_Start__c = this.billStartDate,
                fw1__Billing_Period_End__c = this.billEndDate,
                fw1__Next_Invoice_Date__c = this.billInvoiceDate,
                fw1__Billing_Period_Offset__c = -24,
                fw1__Account__c = ban.Account__c,
                fw1__Schedule__c = 'Monthly',
                fw1__Occurrences__c = 1,
                fw1__Auto_BillPay__c = true,
                fw1__Payment_Profile__c = ban.Automatic_Bill_Payment_Profile__c,
                fw1__Token__c = ban.Automatic_Bill_Payment_Profile__r.fw1__Token__c,
                fw1__first_name__c = String.isNotBlank(firstName) ? firstName : 'N/A',
                fw1__last_name__c = String.isNotBlank(lastName) ? lastName : 'N/A',
                fw1__Recipient_Email__c = ban.Automatic_Bill_Payment_Profile__r.fw1__Email__c,
                // fw1__Credit_Card_Type__c = creditcardType,
                // fw1__Expiry_Month__c = '00',
                // fw1__Expiry_Year__c = '0',
                // fw1__Credit_Card_Number__c = '0000000000000000',
                Billing_Account_Number__c = ban.Id,
                fw1__Auto_BillPay_Options__c = 'Invoice Due Date'
            );
            System.debug('RI ' + ri);
            recurringInvoices.add(ri);
            indexToBan.put(idx, ban);
            idx++;
        }
       
        // Insert recurring invoices, capture successes and failures
        List<Database.SaveResult> riResults = Database.insert(recurringInvoices, false);

        // Build line items for successfully inserted recurring invoices with positive balances
        List<fw1__Recurring_Invoice_Line__c> lineItems = new List<fw1__Recurring_Invoice_Line__c>();
        Integer processed = 0;
        Integer failed = 0;
		System.debug('results: '+ riResults);
        for (Integer i = 0; i < riResults.size(); i++) {
            if (riResults[i].isSuccess()) {
                BAN__c ban = indexToBan.get(i);
                Decimal balance = ban.Outstanding_Balance__c;
				System.debug('balane: ' +balance);
                if (balance != null && balance > 0) {
                    lineItems.add(new fw1__Recurring_Invoice_Line__c(
                        Name = 'Total Amount Due',
                        fw1__Quantity__c = 1,
                        fw1__Unit_Price__c = balance,
                        fw1__Recurring_Invoice__c = riResults[i].getId()
                    ));
                } else {
                    System.debug(LoggingLevel.WARN, 'NO NON-NEGATIVE BALANCE DUE for BAN: ' + ban.Name + ' (' + ban.Id + ')');
                }
                processed++;
            } else {
                failed++;
                for (Database.Error err : riResults[i].getErrors()) {
                    System.debug(LoggingLevel.ERROR, 'Failed to create Recurring Invoice for BAN ' 
                        + indexToBan.get(i).Name + ': ' + err.getMessage());
                }
            }
        }

        // Insert line items
        if (!lineItems.isEmpty()) {
            List<Database.SaveResult> liResults = Database.insert(lineItems, false);
            for (Integer i = 0; i < liResults.size(); i++) {
                if (!liResults[i].isSuccess()) {
                    for (Database.Error err : liResults[i].getErrors()) {
                        System.debug(LoggingLevel.ERROR, 'Failed to create Line Item: ' + err.getMessage());
                    }
                }
            }
        }

        System.debug(LoggingLevel.INFO, 'Results - Processed: ' + processed + ', Failed: ' + failed);
    }

    public void finish(Database.BatchableContext bc) {
        System.debug(LoggingLevel.INFO, 'AutopayPushBatch completed.');
    }

    private String getMonthYearLabel() {
        DateTime dt = DateTime.newInstance(this.billStartDate, Time.newInstance(0, 0, 0, 0));
        return dt.format('MMM, yyyy');
    }
}