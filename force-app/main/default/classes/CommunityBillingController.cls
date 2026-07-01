public without sharing class CommunityBillingController {    
    // Access / mode
    @AuraEnabled(cacheable=true)
    public static BillingAccessContext getBillingAccessContext() {
        BillingAccessContext ctx = new BillingAccessContext();
        ctx.isSystemAdmin = isSystemAdmin();
        ctx.isAdminTestMode = ctx.isSystemAdmin;
        ctx.message = ctx.isAdminTestMode
            ? 'Admin Test Mode: showing billing data without portal-account restrictions.'
            : null;
        return ctx;
    }

    private static Boolean isSystemAdmin() {
        User u = [
            SELECT Id, Profile.Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
        return u.Profile != null && u.Profile.Name == 'System Administrator';
    }

    private static User getCurrentUserContext() {
        return [
            SELECT Id,
                   Name,
                   Email,
                   ContactId,
                   Contact.AccountId,
                   Contact.Contact_Type__c,
                   Profile.Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];
    }

    private static Id getPortalAccountId() {
        if (isSystemAdmin()) {
            return null;
        }

        User u = getCurrentUserContext();
		List<String> selectedValues = u.Contact.Contact_Type__c.split(';');
        if (!selectedValues.contains('Billing')) {
            return null;
        }

        if (u.Contact == null || u.Contact.AccountId == null) {
            return null;
        }

        return u.Contact.AccountId;
    }

    // ---------------------------
    // List page
    // ---------------------------
    @AuraEnabled(cacheable=true)
    public static List<BillingSnapshotWrapper> getBillingAccountSnapshots() {
        List<BillingSnapshotWrapper> results = new List<BillingSnapshotWrapper>();
        List<BAN__c> bans;

        if (isSystemAdmin()) {
            bans = [ SELECT Id,
                Name,
                Account__c,
                Outstanding_Balance__c,
                Payment_Terms__c,
                Automatic_Bill_Payment_Authorized__c,
                Automatic_Bill_Payment_Profile__c,
                Automatic_Bill_Payment_Profile__r.Name
                From BAN__c
                ORDER BY LastModifiedDate DESC
                LIMIT 10
            ];
        } else {
            Id portalAccountId = getPortalAccountId();
            if (portalAccountId == null) {
                return results;
            }

            bans = [
                SELECT Id,
                Name,
                Account__c,
                Outstanding_Balance__c,
                Payment_Terms__c,
                Automatic_Bill_Payment_Authorized__c,
                Automatic_Bill_Payment_Profile__c,
                Automatic_Bill_Payment_Profile__r.Name
                FROM BAN__c
                WHERE Account__c = :portalAccountId
                ORDER BY Name
            ];
        }

        for (BAN__c ban : bans) {
            results.add(new BillingSnapshotWrapper(ban));
        }

        return results;
    }

    // ---------------------------
    // Detail page
    // ---------------------------
    @AuraEnabled(cacheable=true)
    public static List<BillingAccountWrapper> getBillingAccountDetails(String recordId) {
        List<BillingAccountWrapper> results = new List<BillingAccountWrapper>();

        if (String.isBlank(recordId)) {
            return results;
        }

        BAN__c ban;

        if (isSystemAdmin()) {
            List<BAN__c> adminRows = [
                SELECT Id,
                       Name,
                       Account__c,
                       Outstanding_Balance__c,
                       Payment_Terms__c,
                       Automatic_Bill_Payment_Authorized__c,
                       Automatic_Bill_Payment_Profile__c,
                       Automatic_Bill_Payment_Profile__r.Name
                FROM BAN__c
                WHERE Id = :recordId
                LIMIT 1
            ];
            if (adminRows.isEmpty()) {
                return results;
            }
            ban = adminRows[0];
        } else {
            Id portalAccountId = getPortalAccountId();
            if (portalAccountId == null) {
                return results;
            }

            List<BAN__c> rows = [
                SELECT Id,
                       Name,
                       Account__c,
                       Outstanding_Balance__c,
                       Payment_Terms__c,
                       Automatic_Bill_Payment_Authorized__c,
                       Automatic_Bill_Payment_Profile__c,
                       Automatic_Bill_Payment_Profile__r.Name
                FROM BAN__c
                WHERE Id = :recordId
                  AND Account__c = :portalAccountId
                LIMIT 1
            ];
            if (rows.isEmpty()) {
                return results;
            }
            ban = rows[0];
        }

        results.add(new BillingAccountWrapper(ban, isSystemAdmin()));
        return results;
    }

    // ---------------------------
    // Payment profiles
    // ---------------------------
    @AuraEnabled(cacheable=true)
    public static List<PaymentProfileWrapper> getPaymentProfiles() {
        List<PaymentProfileWrapper> results = new List<PaymentProfileWrapper>();
        User u = getCurrentUserContext();

        if (!isSystemAdmin() && (u.ContactId == null || u.Contact.AccountId == null)) {
            return results;
        }

        Id accountId = isSystemAdmin() ? null : u.Contact.AccountId;

        List<fw1__PaymentProfile__c> rows;
        if (accountId != null) {
            rows = [
                SELECT Id, Name, fw1__UseAsDefault__c
                FROM fw1__PaymentProfile__c
                WHERE fw1__Account__c = :accountId
                  AND Invalid_Profile__c = false
                ORDER BY Name
            ];
        } else {
            rows = [
                SELECT Id, Name, fw1__UseAsDefault__c
                FROM fw1__PaymentProfile__c
                WHERE OwnerId = :UserInfo.getUserId()
                  AND Invalid_Profile__c = false
                ORDER BY Name
            ];
        }

        for (fw1__PaymentProfile__c row : rows) {
            results.add(new PaymentProfileWrapper(row));
        }

        return results;
    }

    // ---------------------------
    // Auto pay enrollment / update
    // ---------------------------
    @AuraEnabled
    public static String updateAutoBillPay(
        String selectedPaymentProfile,
        String cardHolderFirstName,
        String cardHolderLastName,
        String email,
        String phone,
        String street,
        String city,
        String state,
        String zip,
        String cardType,
        String cardNumber,
        String expirationMonth,
        String expirationYear,
        String cvv,
        String billingAccountId,
        String accountNumber,
        String routingNumber,
        Boolean businessChecking,
        String paymentType
    ) {
        String returnMessage;
        User u = getCurrentUserContext();

        BAN__c ban;
        if (isSystemAdmin()) {
            List<BAN__c> adminRows = [
                SELECT Id, Name, Account__c
                FROM BAN__c
                WHERE Id = :billingAccountId
                LIMIT 1
            ];
            if (adminRows.isEmpty()) {
                return 'Billing account not found.';
            }
            ban = adminRows[0];
        } else {
            if (u.Contact == null || u.Contact.AccountId == null) {
                return 'Unable to determine your account.';
            }

            List<BAN__c> rows = [
                SELECT Id, Name, Account__c
                FROM BAN__c
                WHERE Id = :billingAccountId
                  AND Account__c = :u.Contact.AccountId
                LIMIT 1
            ];
            if (rows.isEmpty()) {
                return 'Billing account not found or access denied.';
            }
            ban = rows[0];
        }

        fw1__PaymentProfile__c pro = new fw1__PaymentProfile__c();

        if (selectedPaymentProfile == 'new') {
            if (u.ContactId == null && !isSystemAdmin()) {
                return 'Contact is required to create a payment profile.';
            }

            pro.fw1__Account__c = ban.Account__c;
            pro.fw1__Billing_Street__c = street;
            pro.fw1__Billing_City__c = city;
            pro.fw1__Billing_State__c = state;
            pro.fw1__Billing_Zip__c = zip;
            pro.fw1__Contact__c = u.ContactId;
            pro.fw1__Email__c = email;
            pro.fw1__First_Name__c = cardHolderFirstName;
            pro.fw1__Last_Name__c = cardHolderLastName;
            pro.fw1__Phone__c = phone;
            pro.fw1__Type__c = 'Charge';
            pro.fw1__UseAsDefault__c = true;
            pro.fw1__Request_Token__c = 'true';

            if (paymentType == 'eCheck') {
                pro.fw1__Token_Payment_Method__c = 'eCheck';
                pro.fw1__Bank_ABA_Code__c = routingNumber;
                pro.fw1__Bank_Account_Number__c = accountNumber;
                pro.fw1__Is_Business_Checking__c = businessChecking;
                pro.fw1__Name_On_Account__c = (cardHolderFirstName != null ? cardHolderFirstName : '') +
                                              ' ' +
                                              (cardHolderLastName != null ? cardHolderLastName : '');

                if (!String.isBlank(accountNumber) && accountNumber.length() > 4) {
                    pro.fw1__Bank_Last_Four_Digits__c = accountNumber.right(4);
                }

                pro.Name = 'eCheck-' + cardHolderFirstName + ' ' + cardHolderLastName +
                           '-' + pro.fw1__Bank_Last_Four_Digits__c;

                if (String.isBlank(accountNumber) || String.isBlank(routingNumber) ||
                    String.isBlank(cardHolderFirstName) || String.isBlank(cardHolderLastName)) {
                    return 'Some bank account information was missing. Please try again.';
                }

            } else {
                pro.fw1__Token_Payment_Method__c = 'Credit Card';
                pro.fw1__CreditCardType__c = cardType;
                pro.fw1__CreditCardNumber__c = cardNumber;
                pro.fw1__ExpiryMonth__c = expirationMonth;
                pro.fw1__ExpiryYear__c = expirationYear;

                String cardLast4 = (!String.isBlank(cardNumber) && cardNumber.length() >= 4)
                    ? cardNumber.right(4)
                    : '';
                pro.Name = cardType + '-' + cardHolderFirstName + ' ' + cardHolderLastName + '-' + cardLast4;

                if (String.isBlank(cardNumber) || String.isBlank(expirationMonth) ||
                    String.isBlank(expirationYear) || String.isBlank(cardType) ||
                    String.isBlank(cvv) || String.isBlank(cardHolderFirstName) ||
                    String.isBlank(cardHolderLastName)) {
                    return 'Some card information was missing. Please try again.';
                }
            }

            pro.fw1__Payment_Processor__c = 'a0acv00000V4ljVAAR';

            insert pro;
            
        } else if (!String.isBlank(selectedPaymentProfile)) {
            pro.Id = selectedPaymentProfile;
            pro.fw1__UseAsDefault__c = true;
            update pro;
        } else {
            return 'Please select a payment profile.';
        }

        if (pro.Id != null) {
            BAN__c updateBan = new BAN__c(
                Id = ban.Id,
                Automatic_Bill_Payment_Authorized__c = true,
                Automatic_Bill_Payment_Profile__c = pro.Id
            );
            update updateBan;
        }

        return 'success';
    }
    
    @AuraEnabled
    public static String unenrollInAutoPayments(String billingAccountId) {
        try {
            User u = getCurrentUserContext();
    
            BAN__c ban;
            if (isSystemAdmin()) {
                List<BAN__c> adminRows = [
                    SELECT Id, Name, Account__c
                    FROM BAN__c
                    WHERE Id = :billingAccountId
                    LIMIT 1
                ];
                if (adminRows.isEmpty()) {
                    return 'Billing account not found.';
                }
                ban = adminRows[0];
            } else {
                if (u.ContactId == null || u.Contact == null || u.Contact.AccountId == null) {
                    return 'Unable to determine your account.';
                }
    
                List<BAN__c> rows = [
                    SELECT Id, Name, Account__c
                    FROM BAN__c
                    WHERE Id = :billingAccountId
                      AND Account__c = :u.Contact.AccountId
                    LIMIT 1
                ];
                if (rows.isEmpty()) {
                    return 'Billing account not found or access denied.';
                }
                ban = rows[0];
            }
    
            Case c = new Case();
            c.RecordTypeId = Schema.SObjectType.Case.getRecordTypeInfosByName().get('Customer Care').getRecordTypeId();
            c.Origin = 'Web';
            c.AccountId = isSystemAdmin() ? ban.Account__c : u.Contact.AccountId;
            c.SuppliedEmail = u.Email;
            c.ContactId = u.ContactId;
            //c.Unread_Email__c = true;
            c.Subject = ban.Name + ' - Unenroll In Automatic Payments';
            c.Description =
                u.Name + ' has requested to be unenrolled in automatic bill payments for billing account ' +
                ban.Name + '.';
    
            insert c;
    
            return 'success';
        } catch (DmlException e) {
            throw new AuraHandledException('DML Error: ' + e.getDmlMessage(0));
        } catch (Exception e) {
            throw new AuraHandledException('Error: ' + e.getMessage());
        }
    }

    // ---------------------------
    // Wrappers
    // ---------------------------
    public class BillingAccessContext {
        @AuraEnabled public Boolean isSystemAdmin { get; set; }
        @AuraEnabled public Boolean isAdminTestMode { get; set; }
        @AuraEnabled public String message { get; set; }
    }

  public class BillingSnapshotWrapper {
    @AuraEnabled public Id recordId { get; set; }
    @AuraEnabled public String accountNumber { get; set; }
    @AuraEnabled public Decimal balance { get; set; }
    @AuraEnabled public String paymentTerms { get; set; }
    @AuraEnabled public String url { get; set; }

    public BillingSnapshotWrapper(BAN__c ban) {
        if (ban == null) {
            return;
        }

        recordId = ban.Id;
        accountNumber = ban.Name;
        balance = ban.Outstanding_Balance__c;
        paymentTerms = ban.Payment_Terms__c;
        url = '/billing?recordId=' + ban.Id;
    }
}

    public class BillingAccountWrapper {
        @AuraEnabled public Id billingAccountId { get; set; }
        @AuraEnabled public String billingAccountName { get; set; }
        @AuraEnabled public Decimal balance { get; set; }
        @AuraEnabled public String paymentTerms { get; set; }
        @AuraEnabled public Boolean automaticPaymentEnabled { get; set; }
        @AuraEnabled public String automaticPaymentProfileName { get; set; }
        @AuraEnabled public String paymentLink { get; set; }
        @AuraEnabled public Boolean isAdminTestMode { get; set; }
        @AuraEnabled public BillingSnapshotLike snapshot { get; set; }
        
        public BillingAccountWrapper(BAN__c ban, Boolean adminMode) {
            if (ban == null) {
                return;
            }
            
            billingAccountId = ban.Id;
            billingAccountName = ban.Name;
            balance = ban.Outstanding_Balance__c;
            paymentTerms = ban.Payment_Terms__c;
            automaticPaymentEnabled = (ban.Automatic_Bill_Payment_Authorized__c == true);
            isAdminTestMode = adminMode;
            automaticPaymentProfileName = null;
            paymentLink = null;
            
            if (ban.Automatic_Bill_Payment_Profile__c != null) {
                try {
                    SObject profileObj = ban.getSObject('Automatic_Bill_Payment_Profile__r');
                    if (profileObj != null) {
                        automaticPaymentProfileName = (String) profileObj.get('Name');
                    }
                } catch (Exception e) {
                    automaticPaymentProfileName = null;
                }
            }
            
            snapshot = new BillingSnapshotLike();
            snapshot.accountName = ban.Name;
            snapshot.accountBalance = ban.Outstanding_Balance__c;
            snapshot.paymentTerms = ban.Payment_Terms__c;
            
            // Only build payment link when there is a positive balance
            if (ban.Outstanding_Balance__c != null && ban.Outstanding_Balance__c > 0) {
                paymentLink = '/apex/fw1__Payment?amount=' + (String.valueOf(ban.Outstanding_Balance__c)) +
                    '&accountId=' +(String.valueOf(ban.Account__c)) +
                    '&lookupField=Billing_Account_Number__c' +
                    '&lookupId=' +ban.Id +
                    '&reference=' + ban.Name +
                    '&lookupObject=BAN__c' +
                    '&paidAmountField=' + (String.valueOf(ban.Outstanding_Balance__c));
            }
        }
    }

    public class BillingSnapshotLike {
        @AuraEnabled public String accountName { get; set; }
        @AuraEnabled public Decimal accountBalance { get; set; }
        @AuraEnabled public String paymentTerms { get; set; }
    }
    public class PaymentProfileWrapper {
        @AuraEnabled public Id profileId { get; set; }
        @AuraEnabled public String profileName { get; set; }
        @AuraEnabled public Boolean defaultMethod { get; set; }

        public PaymentProfileWrapper(fw1__PaymentProfile__c row) {
            profileId = row.Id;
            profileName = row.Name;
            defaultMethod = row.fw1__UseAsDefault__c;
        }
    }
}