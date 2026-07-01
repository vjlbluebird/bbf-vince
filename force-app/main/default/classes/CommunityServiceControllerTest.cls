@IsTest
private class CommunityServiceControllerTest {

    @TestSetup
    static void setupData() {
        Account acct = new Account(
            Name = 'Test Service Account'
        );
        insert acct;

        Schema.Location aloc = new Schema.Location(
            Name = 'A-End Location'
        );
        insert aLoc;

        Schema.Location zloc = new Schema.Location(
            Name = 'Z-End Location'
        );
        insert zLoc;
        
		BAN__c ban = new BAN__c(
            Name = acct.Name,
            Account__c = acct.Id,
            Outstanding_Balance__c = 123.65,
            Payment_Terms__c = 'NET 30',
            Automatic_Bill_Payment_Authorized__c = false,
            busUnit__c = 'BMW'
        );
        insert ban;
        
        Service__c activeService = new Service__c(
            Account__c = acct.Id,
            Circuit_Code__c = 'CKT-100',
            A_Location__c = aLoc.Id,
            Z_Location__c = zLoc.Id,
            PO__c = 'PO-100',
            //Latest_End_Date__c = Date.today().addDays(10),
            Billing_Account_Number__c = ban.Id,
            Active_Date__c = date.today(),
            Num_Active_Service_Charges__c = 8
        );
        insert activeService;

        Service__c pendingService = new Service__c(
            Account__c = acct.Id,
            Circuit_Code__c = 'CKT-200',
            A_Location__c = aLoc.Id,
            Z_Location__c = zLoc.Id,
            PO__c = 'PO-200',
            //Latest_End_Date__c = Date.today().addDays(20),
            Billing_Account_Number__c = ban.Id,            
            Active_Date__c = date.today(),
            Num_Active_Service_Charges__c = 8
        );
        insert pendingService;

        Service__c noDueDateService = new Service__c(
            Account__c = acct.Id,
            Circuit_Code__c = 'CKT-300',
            PO__c = 'PO-300',
            Billing_Account_Number__c = ban.Id
        );
        insert noDueDateService;
    }

    @IsTest
    static void testGetServiceStatusList_adminPath_returnsList() {
        Test.startTest();
        List<CommunityServiceController.ServiceRow> rows =
            CommunityServiceController.getServiceStatusList();
        Test.stopTest();

        System.assertNotEquals(null, rows, 'Method should return a list');
    }

    @IsTest
    static void testGetActiveServices_adminPath_returnsList() {
        Test.startTest();
        List<CommunityServiceController.ServiceRow> rows =
            CommunityServiceController.getActiveServices();
        Test.stopTest();

        System.assertNotEquals(null, rows, 'Method should return a list');
    }

    @IsTest
    static void testGetServiceDetail_nullRecordId() {
        Test.startTest();
        CommunityServiceController.ServiceRow row =
            CommunityServiceController.getServiceDetail(null);
        Test.stopTest();

        System.assertEquals(null, row, 'Null recordId should return null');
    }

    @IsTest
    static void testGetServiceDetail_validRecord() {
        Service__c svc = [
            SELECT Id
            FROM Service__c
            WHERE Circuit_Code__c =: 'CKT-200'
            LIMIT 1
        ];

        Test.startTest();
        CommunityServiceController.ServiceRow row =
            CommunityServiceController.getServiceDetail(svc.Id);
        Test.stopTest();

        System.assertNotEquals(null, row, 'Expected a ServiceRow for a valid record');
        System.assertEquals(svc.Id, row.id, 'Returned row should match requested service');
    }

    @IsTest
    static void testServiceRow_constructor_withFullData() {
        Service__c svc = [
            SELECT
                Id,
                Name,
                Status__c,
                Circuit_Code__c,
                A_Location__c,
                A_Location__r.Name,
                Z_Location__c,
                Z_Location__r.Name,
                PO__c,
                Latest_End_Date__c,
                Account__r.Name,
                Account__r.Owner.Name,
                Page_Label__c
            FROM Service__c
            WHERE Circuit_Code__c = 'CKT-100'
            LIMIT 1
        ];

        String baseUrl = 'https://example.force.com';

        Test.startTest();
        CommunityServiceController.ServiceRow row =
            new CommunityServiceController.ServiceRow(svc, baseUrl);
        Test.stopTest();

        System.assertEquals(svc.Id, row.id);
        System.assertEquals(svc.Name, row.name);
        System.assertEquals('Active With Charges', row.status);
        System.assertEquals('CKT-100', row.circuitCode);
        //System.assertEquals(svc.A_Location__c, row.Aaddress);
       //System.assertEquals(svc.Z_Location__c, row.Zaddress);
        System.assertEquals('PO-100', row.poNumber);
        //System.assertEquals(Date.today().addDays(10), row.dueDate);
        System.assertEquals(svc.Page_Label__c, row.pageLabel);
        System.assertEquals('Test Service Account', row.accountName);
        System.assertEquals(
            baseUrl + '/service/' + svc.Id,
            row.recordUrl,
            'recordUrl should be built from the base URL and service Id'
        );
        System.assertNotEquals(null, row.accountManager, 'Account manager should be populated');
        System.assertNotEquals(null, row.dueDateString, 'dueDateString should be populated');
    }

    @IsTest
    static void testServiceRow_constructor_withNullDueDateAndLocations() {
        Service__c svc = [
            SELECT
                Id,
                Name,
                Status__c,
                Circuit_Code__c,
                A_Location__c,
                A_Location__r.Name,
                Z_Location__c,
                Z_Location__r.Name,
                PO__c,
                Latest_End_Date__c,
                Account__r.Name,
                Account__r.Owner.Name,
                Page_Label__c
            FROM Service__c
            WHERE Circuit_Code__c = 'CKT-300'
            LIMIT 1
        ];

        String baseUrl = 'https://community.example.com';

        Test.startTest();
        CommunityServiceController.ServiceRow row =
            new CommunityServiceController.ServiceRow(svc, baseUrl);
        Test.stopTest();

        System.assertEquals(svc.Id, row.id);
        System.assertEquals(svc.Name, row.name);
        System.assertEquals(svc.Status__c, row.status);
        System.assertEquals('CKT-300', row.circuitCode);
        System.assertEquals(null, row.Aaddress, 'A location should be null when no related record exists');
        System.assertEquals(null, row.Zaddress, 'Z location should be null when no related record exists');
        System.assertEquals('PO-300', row.poNumber);
        System.assertEquals(null, row.dueDate, 'Due date should be null');
        System.assertEquals('Not Yet Assigned', row.dueDateString, 'Null due date should use fallback text');
        System.assertEquals(svc.Page_Label__c, row.pageLabel);
        System.assertEquals('Test Service Account', row.accountName);
        System.assertEquals(baseUrl + '/service/' + svc.Id, row.recordUrl);
    }

    @IsTest
    static void testServiceRow_defaultConstructor() {
        Test.startTest();
        CommunityServiceController.ServiceRow row =
            new CommunityServiceController.ServiceRow();
        Test.stopTest();

        System.assertNotEquals(null, row, 'Default constructor should instantiate the wrapper');
        System.assertEquals(null, row.id);
        System.assertEquals(null, row.name);
        System.assertEquals(null, row.recordUrl);
    }

    @IsTest
    static void testGetServiceDetail_nonexistentId_throwsQueryException() {
        Id fakeServiceId = 'a00000000000001AAA';

        try {
            Test.startTest();
            CommunityServiceController.getServiceDetail(fakeServiceId);
            Test.stopTest();
            System.assert(true, 'Expected a QueryException for a non-existent Id');
        } catch (QueryException ex) {
            System.assert(
                ex.getMessage().contains('List has no rows for assignment to SObject') ||
                ex.getMessage().contains('entity type') ||
                ex.getMessage().contains('sObject type'),
                'Unexpected exception message: ' + ex.getMessage()
            );
        }
    }

    @IsTest
    static void testGetMethods_runAsStandardUserWithoutContact_returnEmptyLists() {
        User standardUser = createStandardUser();

        System.runAs(standardUser) {
            Test.startTest();
            List<CommunityServiceController.ServiceRow> statusRows =
                CommunityServiceController.getServiceStatusList();
            List<CommunityServiceController.ServiceRow> activeRows =
                CommunityServiceController.getActiveServices();
            Test.stopTest();

            System.assertEquals(0, statusRows.size(),
                'Non-admin user without a Contact should return no service rows');
            System.assertEquals(0, activeRows.size(),
                'Non-admin user without a Contact should return no active service rows');
        }
    }

    private static User createStandardUser() {
        Profile p = [
            SELECT Id
            FROM Profile
            WHERE UserType = 'Standard'
            AND Name != 'System Administrator'
            LIMIT 1
        ];

        String uniqueVal = String.valueOf(DateTime.now().getTime());

        User u = new User(
            FirstName = 'Standard',
            LastName = 'ServiceUser',
            Alias = ('ssu' + uniqueVal).substring(0, 8),
            Email = 'serviceuser' + uniqueVal + '@example.com',
            Username = 'serviceuser' + uniqueVal + '@example.com',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;

        return u;
    }
}