@IsTest
private class CommunityContactControllerTest {

    @TestSetup
    static void setupData() {

        Account acct = new Account(
            Name = 'Test Community Account'
        );
        insert acct;

        Contact activeContact = new Contact(
            FirstName = 'Active',
            LastName = 'Contact',
            AccountId = acct.Id,
            Email = 'active.contact@example.com',
            Phone = '555-111-2222',
            MobilePhone = '555-333-4444',
            Contact_Type__c = 'Billing;Decision Maker',
            Can_Maintain_Contacts_and_Portal_User__c = true,
            Community_User__c = true,
            Contact_Status__c = 'Active'
        );
        insert activeContact;

        Contact inactiveContact = new Contact(
            FirstName = 'Inactive',
            LastName = 'Contact',
            AccountId = acct.Id,
            Email = 'inactive.contact@example.com',
            Phone = '555-555-6666',
            MobilePhone = '555-777-8888',
            Contact_Type__c = 'Billing',
            Can_Maintain_Contacts_and_Portal_User__c = false,
            Community_User__c = false,
            Contact_Status__c = 'Inactive'
        );
        insert inactiveContact;
    }

    @IsTest
    static void testGetContacts_returnsLists() {

        Test.startTest();

        List<CommunityContactController.ContactWrapper> activeResults =
            CommunityContactController.getContacts('Active');

        List<CommunityContactController.ContactWrapper> inactiveResults =
            CommunityContactController.getContacts('Inactive');

        Test.stopTest();

        System.assertNotEquals(null, activeResults);
        System.assertNotEquals(null, inactiveResults);
    }

    @IsTest
    static void testGetAccountId_adminPath() {

        Test.startTest();

        String accountId = CommunityContactController.getAccountId();

        Test.stopTest();

        System.assertNotEquals(null, accountId);
    }

    @IsTest
    static void testGetPermissions_internalUserWithoutContact() {

        Test.startTest();

        Boolean result = CommunityContactController.getPermissions();

        Test.stopTest();

        System.assertEquals(true, result);
    }

    @IsTest
    static void testInitRecordDetail() {

        Test.startTest();

        Boolean result = CommunityContactController.initRecordDetail();

        Test.stopTest();

        System.assertEquals(
            CommunityContactController.getPermissions(),
            result
        );
    }

    @IsTest
    static void testCreateCommunityContact_permissionDenied() {
        CommunityContactController.testCanCreateContact = false;
    
        Contact c = new Contact(
            FirstName = 'Test',
            LastName = 'Denied',
            Email = 'denied@test.com'
        );
    
        Test.startTest();
    
        try {
            CommunityContactController.createCommunityContact(c);
            System.assert(false, 'Expected exception was not thrown');
        } catch (AuraHandledException e) {
            System.assert(true, 'Expected AuraHandledException was thrown');
        }
    
        Test.stopTest();
    }

    @IsTest
    static void testContactWrapper_constructor_populatesFields() {

        Contact c = [
            SELECT Id,
                   Name,
                   FirstName,
                   LastName,
                   Contact_Type__c,
                   Email,
                   Phone,
                   MobilePhone,
                   Can_Maintain_Contacts_and_Portal_User__c,
                   Community_User__c,
                   Contact_Status__c
            FROM Contact
            WHERE Email = 'active.contact@example.com'
            LIMIT 1
        ];

        CommunityContactController.baseURL =
            'https://example.force.com';

        Test.startTest();

        CommunityContactController.ContactWrapper wrapper =
            new CommunityContactController.ContactWrapper(c);

        Test.stopTest();

        System.assertEquals(c.Id, wrapper.id);
        System.assertEquals(c.Name, wrapper.name);

        System.assertEquals(
            'Billing, Decision Maker',
            wrapper.contactType
        );

        System.assertEquals(c.Email, wrapper.email);

        System.assertEquals(
            'mailto:' + c.Email,
            wrapper.emailURL
        );

        System.assertEquals(c.Phone, wrapper.phone);
        System.assertEquals(c.MobilePhone, wrapper.mobilePhone);

        System.assertEquals(
            true,
            wrapper.canMaintainUsers
        );

        System.assertEquals(
            'Billing;Decision Maker',
            wrapper.canAccessBilling
        );

        System.assertEquals(
            true,
            wrapper.activePortalUser
        );

        System.assertEquals(
            'https://example.force.com/contact/' + c.Id,
            wrapper.contactURL
        );
    }

    @IsTest
    static void testContactWrapper_singleValueHandling() {

        Contact c = [
            SELECT Id,
                   Name,
                   Contact_Type__c,
                   Email,
                   Phone,
                   MobilePhone,
                   Can_Maintain_Contacts_and_Portal_User__c,
                   Community_User__c
            FROM Contact
            WHERE Email = 'inactive.contact@example.com'
            LIMIT 1
        ];

        CommunityContactController.baseURL =
            'https://community.example.com';

        Test.startTest();

        CommunityContactController.ContactWrapper wrapper =
            new CommunityContactController.ContactWrapper(c);

        Test.stopTest();

        System.assertEquals(
            'Billing',
            wrapper.contactType
        );

        System.assertEquals(
            'mailto:' + c.Email,
            wrapper.emailURL
        );

        System.assertEquals(
            false,
            wrapper.canMaintainUsers
        );

        System.assertEquals(
            false,
            wrapper.activePortalUser
        );

        System.assertEquals(
            'https://community.example.com/contact/' + c.Id,
            wrapper.contactURL
        );
    }

    @IsTest
    static void testStaticProperties() {

        Test.startTest();

        CommunityContactController.contactName = 'Jane Doe';
        CommunityContactController.accountName = 'Acme Corp';
        CommunityContactController.baseURL =
            'https://test.example.com';
        CommunityContactController.canEditUsers = false;

        Test.stopTest();

        System.assertEquals(
            'Jane Doe',
            CommunityContactController.contactName
        );

        System.assertEquals(
            'Acme Corp',
            CommunityContactController.accountName
        );

        System.assertEquals(
            'https://test.example.com',
            CommunityContactController.baseURL
        );

        System.assertEquals(
            false,
            CommunityContactController.canEditUsers
        );
    }
    @IsTest
    static void testCreateCommunityContact_success() {
        Account acct = [
            SELECT Id, OwnerId
            FROM Account
            WHERE Name = 'Test Community Account'
            LIMIT 1
        ];
    
        CommunityContactController.testCanCreateContact = true;
        CommunityContactController.testRunningAccountId = acct.Id;
    
        Contact newContact = new Contact(
            FirstName = 'New',
            LastName = 'Portal Contact',
            Email = 'new.portal.contact@example.com',
            Phone = '555-123-4567',
            MobilePhone = '555-987-6543',
            Contact_Type__c = 'Billing',
            Can_Maintain_Contacts_and_Portal_User__c = true,
            Contact_Status__c = 'Active'
        );
    
        Test.startTest();
        Id newContactId = CommunityContactController.createCommunityContact(newContact);
        Test.stopTest();
    
        Contact insertedContact = [
            SELECT Id, AccountId, OwnerId, FirstName, LastName, Email, Contact_Status__c
            FROM Contact
            WHERE Id = :newContactId
            LIMIT 1
        ];
    
        System.assertEquals(acct.Id, insertedContact.AccountId);
        System.assertEquals(acct.OwnerId, insertedContact.OwnerId);
        System.assertEquals('New', insertedContact.FirstName);
        System.assertEquals('Portal Contact', insertedContact.LastName);
        System.assertEquals('new.portal.contact@example.com', insertedContact.Email);
        System.assertEquals('Active', insertedContact.Contact_Status__c);
    }
}