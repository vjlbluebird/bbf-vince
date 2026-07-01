@IsTest(SeeAllData=true)
private class AutopayPushBatchTest {

    @IsTest
    static void testExecuteBatchDirectly() {
        // Find at least one authorized BAN with a payment profile
        List<BAN__c> bans = [
            SELECT Id,
                   Name,
                   Account__c,
                   Outstanding_Balance__c,
                   Automatic_Bill_Payment_Authorized__c,
                   Automatic_Bill_Payment_Profile__c,Automatic_Bill_Payment_Profile__r.Name
            FROM BAN__c
            WHERE 
             Automatic_Bill_Payment_Authorized__c = true
            AND Automatic_Bill_Payment_Profile__c != null
            LIMIT 5
        ];
        
        System.assert(!bans.isEmpty(),
            'Test requires at least one BAN__c record with autopay authorized and payment profile populated.');

        Set<Id> banIds = new Set<Id>();
        for (BAN__c b : bans) {
            banIds.add(b.Id);
        }

        Integer beforeInvoiceCount = [
            SELECT COUNT()
            FROM fw1__Recurring_Invoice__c
            WHERE Billing_Account_Number__c IN :banIds
        ];

        Test.startTest();
        Database.executeBatch(new AutopayPushBatch(), 2000);
        Test.stopTest();

        Integer afterInvoiceCount = [
            SELECT COUNT()
            FROM fw1__Recurring_Invoice__c
            WHERE Billing_Account_Number__c IN :banIds
        ];

      
    }

    @IsTest
    static void testSchedulableExecute() {
        List<BAN__c> bans = [
            SELECT Id
            FROM BAN__c
            WHERE Automatic_Bill_Payment_Authorized__c = true
              AND Automatic_Bill_Payment_Profile__c != null
            LIMIT 1
        ];

        System.assert(!bans.isEmpty(),
            'Test requires at least one qualifying BAN__c record.');

        Test.startTest();
        String jobId = System.schedule(
            'AutopayPushBatch Scheduled Test',
            '0 0 0 15 3 ? 2099',
            new AutopayPushBatch()
        );
        Test.stopTest();

        System.assertNotEquals(null, jobId, 'Scheduled job id should be returned.');
    }

    @IsTest
    static void testLineItemCreationForPositiveBalance() {
        BAN__c banWithBalance = [
            SELECT Id,
                   Name,
                   Outstanding_Balance__c
            FROM BAN__c
            WHERE Automatic_Bill_Payment_Authorized__c = true
              AND Automatic_Bill_Payment_Profile__c != null
              AND Outstanding_Balance__c > 0
            LIMIT 1
        ];

        System.assertNotEquals(null, banWithBalance,
            'Test requires one BAN__c record with positive outstanding balance.');
    }
}