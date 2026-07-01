@IsTest
public class CommunityBillingControllerTest {
    
    private static Profile getNonAdminProfile() {
        return [
            SELECT Id
            FROM Profile
            WHERE Name = 'Bluebird Customer User'
            LIMIT 1
        ];
    }

    private static User createNonAdminUser(Contact con) {
        User u = new User(
            Username = 'portaluser+' + System.currentTimeMillis() + '@test.com',
            FirstName = 'Test',
            LastName = 'Portal',
            Alias = 'puser',
            Email = 'portal@test.com',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = getNonAdminProfile().Id,
            ContactId = con.Id
        );
        insert u;
        return u;
    }


    @TestSetup
    static void setupData() {
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact con = new Contact(
            FirstName = 'John',
            LastName = 'Smith',
            Email = 'fake@email.com',
            AccountId = acc.Id,
            Contact_Type__c = 'Billing',
            Phone = '4402221111'
        );
        insert con;

        BAN__c ban = new BAN__c(
            Name = 'BAN-TEST-001',
            Account__c = acc.Id,
            Outstanding_Balance__c = 100.00,
            Payment_Terms__c = 'Net 30',
            Automatic_Bill_Payment_Authorized__c = false,
            busUnit__c = 'BMW'
        );
        insert ban;
    }

    @IsTest
    static void testBillingAccessContext() {
        Test.startTest();
        CommunityBillingController.BillingAccessContext ctx =
            CommunityBillingController.getBillingAccessContext();
        Test.stopTest();

        System.assertNotEquals(null, ctx);
        System.assertEquals(true, ctx.isSystemAdmin);
        System.assertEquals(true, ctx.isAdminTestMode);
    }
    
    
@IsTest
    static void testSnapshotsAndDetails_RunAsNonAdmin() {

        Account acct = new Account(Name = 'Portal Account');
        insert acct;

        Contact con = new Contact(
            FirstName = 'Billing',
            LastName = 'User',
            AccountId = acct.Id,
            Contact_Type__c = 'Billing',
            Phone = '4402221111',
            Email = 'fake@email.com'
            
        );
        insert con;

        User portalUser = createNonAdminUser(con);

        BAN__c ban = new BAN__c(
            Name = 'BAN-TEST-001',
            Account__c = acct.Id,
            Outstanding_Balance__c = 100.00,
            Payment_Terms__c = 'Net 30',
            Automatic_Bill_Payment_Authorized__c = false,
            busUnit__c = 'BMW'
        );
        insert ban;

        System.runAs(portalUser) {
            Test.startTest();

            List<CommunityBillingController.BillingSnapshotWrapper> snapshots =
                CommunityBillingController.getBillingAccountSnapshots();

            List<CommunityBillingController.BillingAccountWrapper> details =
                CommunityBillingController.getBillingAccountDetails(ban.Id);

            Test.stopTest();

            System.assertEquals(1, snapshots.size());
            System.assertEquals(ban.Id, snapshots[0].recordId);

            System.assertEquals(1, details.size());
            System.assertEquals(true, details[0].paymentLink != null);
        }
    }
	
    @IsTest
    static void testUpdateAutoBillPayNonAdminAccessDenied() {
        Account acc = new Account(Name = 'Test Account2');
        insert acc;

        Contact con = new Contact(
            FirstName = 'John',
            LastName = 'Doe',
            Email = 'test@email.com',
            AccountId = acc.Id,
            Contact_Type__c = 'Billing',
            Phone = '4402221212'
        );
        insert con;
        	BAN__c ban = new BAN__c(
            Name = 'Other',
            Account__c = acc.Id,
            Outstanding_Balance__c = 200.00,
            Payment_Terms__c = 'Net 30',
            Automatic_Bill_Payment_Authorized__c = false,
            busUnit__c = 'BMW'
        );
        insert ban;
        User portalUser = createNonAdminUser(con);
        System.runAs(portalUser) {
            Test.startTest();
            String result = CommunityBillingController.updateAutoBillPay(
                '',
                null, null, null, null,
                null, null, null, null,
                null, null, null, null, null,
                ban.Id,
                null, null, false,
                null
            );
            Test.stopTest();
    
            System.assertEquals('Please select a payment profile.', result);
        }
    }
    
    @IsTest
    static void testBillingAccountSnapshots() {
        Test.startTest();
        List<CommunityBillingController.BillingSnapshotWrapper> results =
            CommunityBillingController.getBillingAccountSnapshots();
        Test.stopTest();

        System.assert(!results.isEmpty(), 'Should return BAN records for System Admin.');
        System.assertNotEquals(null, results[0].recordId);
        System.assertNotEquals(null, results[0].url);
    }

    @IsTest
    static void testBillingAccountDetailsWithValidId() {
        List<BAN__c> bans = [
            SELECT Id
            FROM BAN__c
            LIMIT 1
        ];
        
        System.assertEquals(1, bans.size(), 'Expected BAN__c from @TestSetup.');
        BAN__c ban = bans[0];

        Test.startTest();
        List<CommunityBillingController.BillingAccountWrapper> results =
            CommunityBillingController.getBillingAccountDetails(ban.Id);
        Test.stopTest();

        System.assertEquals(1, results.size());
        System.assertEquals(ban.Id, results[0].billingAccountId);
        System.assertEquals(true, results[0].isAdminTestMode);
        System.assertNotEquals(null, results[0].snapshot);
        System.assertNotEquals(null, results[0].paymentLink);
    }

    @IsTest
    static void testGetPaymentProfiles() {
        Test.startTest();
        List<CommunityBillingController.PaymentProfileWrapper> results =
            CommunityBillingController.getPaymentProfiles();
        Test.stopTest();

        System.assertNotEquals(null, results);
    }

    @IsTest
    static void testUpdateAutoBillPayMissingSelection() {
        List<BAN__c> bans = [
            SELECT Id
            FROM BAN__c
            LIMIT 1
        ];
        
        System.assertEquals(1, bans.size(), 'Expected BAN__c from @TestSetup.');
        BAN__c ban = bans[0];

        Test.startTest();
        String result = CommunityBillingController.updateAutoBillPay(
            '',
            'John',
            'Smith',
            'fake@email.com',
            '5555555555',
            '123 Fake St',
            'Holt',
            'MI',
            '48842',
            'Visa',
            '4111111111111111',
            '01',
            '2030',
            '123',
            ban.Id,
            null,
            null,
            false,
            'Credit Card'
        );
        Test.stopTest();

        System.assertEquals('Please select a payment profile.', result);
    }

    @IsTest
    static void testUpdateAutoBillPayMissingCardInfo() {
        List<BAN__c> bans = [
            SELECT Id
            FROM BAN__c
            LIMIT 1
        ];
        
        System.assertEquals(1, bans.size(), 'Expected BAN__c from @TestSetup.');
        BAN__c ban = bans[0];

        Test.startTest();
        String result = CommunityBillingController.updateAutoBillPay(
            'new',
            'John',
            'Smith',
            'fake@email.com',
            '5555555555',
            '123 Fake St',
            'Holt',
            'MI',
            '48842',
            'Visa',
            null,
            '01',
            '2030',
            '123',
            ban.Id,
            null,
            null,
            false,
            'Credit Card'
        );
        Test.stopTest();

        System.assertEquals('Some card information was missing. Please try again.', result);
    }

    @IsTest
    static void testUpdateAutoBillPayMissingECheckInfo() {
        List<BAN__c> bans = [
            SELECT Id
            FROM BAN__c
            LIMIT 1
        ];
        
        System.assertEquals(1, bans.size(), 'Expected BAN__c from @TestSetup.');
        BAN__c ban = bans[0];

        Test.startTest();
        String result = CommunityBillingController.updateAutoBillPay(
            'new',
            'John',
            'Smith',
            'fake@email.com',
            '5555555555',
            '123 Fake St',
            'Holt',
            'MI',
            '48842',
            null,
            null,
            null,
            null,
            null,
            ban.Id,
            null,
            '123456789',
            true,
            'eCheck'
        );
        Test.stopTest();

        System.assertEquals('Some bank account information was missing. Please try again.', result);
    }

    @IsTest
    static void testUnenrollInAutoPayments() {
        List<BAN__c> bans = [
            SELECT Id
            FROM BAN__c
            LIMIT 1
        ];
        
        System.assertEquals(1, bans.size(), 'Expected BAN__c from @TestSetup.');
        BAN__c ban = bans[0];

        Test.startTest();
        String result = CommunityBillingController.unenrollInAutoPayments(ban.Id);
        Test.stopTest();

        System.assertEquals('success', result);

        Case createdCase = [
            SELECT Id, Subject, Origin
            FROM Case
            WHERE Subject LIKE '%Unenroll In Automatic Payments%'
            LIMIT 1
        ];

        System.assertEquals('Web', createdCase.Origin);
    }
        @IsTest
    static void testWrapperNullCoverage() {
        Test.startTest();
        CommunityBillingController.BillingSnapshotWrapper snap =
            new CommunityBillingController.BillingSnapshotWrapper(null);

        CommunityBillingController.BillingAccountWrapper detail =
            new CommunityBillingController.BillingAccountWrapper(null, false);

        CommunityBillingController.PaymentProfileWrapper profileWrap =
            new CommunityBillingController.PaymentProfileWrapper(
                new fw1__PaymentProfile__c(
                    Id = 'a0Ucv00000ZwsoiEAB',
                    Name = 'Wrapper Only',
                    fw1__UseAsDefault__c = true
                )
            );
        Test.stopTest();

        System.assertEquals(null, snap.recordId);
        System.assertEquals(null, detail.billingAccountId);
        System.assertEquals('Wrapper Only', profileWrap.profileName);
        System.assertEquals(true, profileWrap.defaultMethod);
    }
}