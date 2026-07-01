@IsTest
private class MulesoftSmartyClientTest {

    @testSetup
    static void setupData() {
        SObjectType locType = Schema.getGlobalDescribe().get('Location');

        // VALID record
        SObject locValid = locType.newSObject();
        locValid.put('Name', 'UT Valid Location');
        locValid.put('Address__Street__s', '415 Mission Street');
        locValid.put('Address__City__s', 'San Francisco');
        locValid.put('Address__StateCode__s', 'CA');
        locValid.put('Address__PostalCode__s', '94105');
        insert locValid;

        // INVALID record (mock returns [])
        SObject locInvalid = locType.newSObject();
        locInvalid.put('Name', 'UT Invalid Location');
        locInvalid.put('Address__Street__s', 'INVALID ADDRESS');
        locInvalid.put('Address__City__s', 'San Francisco');
        locInvalid.put('Address__StateCode__s', 'CA');
        locInvalid.put('Address__PostalCode__s', '94105');
        insert locInvalid;

        // ERROR record
        SObject locError = locType.newSObject();
        locError.put('Name', 'UT Error Location');
        locError.put('Address__Street__s', 'FORCE_500');
        locError.put('Address__City__s', 'San Francisco');
        locError.put('Address__StateCode__s', 'CA');
        locError.put('Address__PostalCode__s', '94105');
        insert locError;
    }

    private static Id getLocIdByName(String name) {
        return (Id)[SELECT Id FROM Location WHERE Name = :name LIMIT 1].Id;
    }

    private static SObject locById(Id locId) {
        return [
            SELECT Id, Address__Street__s, Address__City__s, Address__StateCode__s, Address__PostalCode__s,
            County__c, Unique_Key__c, Address_API_Message__c  
            FROM Location WHERE Id = :locId LIMIT 1
        ];
    }

    private static String sha1Base64(String input) {
        Blob targetBlob = Blob.valueOf(input);
        Blob hashSHA1 = Crypto.generateDigest('SHA1', targetBlob);
        return EncodingUtil.base64Encode(hashSHA1);
    }

    @IsTest
    static void test_validateSingle_valid_setsUniqueKey() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Valid Location');
        SObject loc = locById(locId);

        Test.startTest();
    	MulesoftSmartyClient.ValidationResult vr = MulesoftSmartyClient.validateSingle(loc);
    	Test.stopTest();

        System.assertEquals(true, vr.isValid);
        System.assertNotEquals(null, vr.uniqueKey);

        // Mock returns: delivery_line_1 = "415 Mission St"
        String expectedCanonical = '415 MISSION ST|SAN FRANCISCO|CA|94105';
        String expectedHash = sha1Base64(expectedCanonical);
        System.assertEquals(expectedHash, vr.uniqueKey);
    }

    @IsTest
    static void test_validateSingle_invalid_returnsInvalid() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Invalid Location');
        SObject loc = locById(locId);

        Test.startTest();
        MulesoftSmartyClient.ValidationResult vr = MulesoftSmartyClient.validateSingle(loc);
    	Test.stopTest();

        System.assertEquals(false, vr.isValid);
        System.assertNotEquals(null, vr.message);
    }

    @IsTest
    static void test_applyStandardized_updatesFields() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Valid Location');
        SObject loc = locById(locId);

        Test.startTest();
    	MulesoftSmartyClient.ValidationResult vr = MulesoftSmartyClient.validateSingle(loc);
    	Test.stopTest();
        System.assertEquals(true, vr.isValid);

        MulesoftSmartyClient.applyStandardized(loc, vr);
        update loc;

        SObject re = locById(locId);

        System.assertEquals('415 Mission Street', (String)re.get('Address__Street__s'));
        System.assertEquals('San Francisco', (String)re.get('Address__City__s'));
        System.assertEquals('CA', (String)re.get('Address__StateCode__s'));
        System.assertEquals('94105', (String)re.get('Address__PostalCode__s'));
        System.assertEquals('San Francisco', (String)re.get('County__c'));
        System.assertNotEquals(null, re.get('Unique_Key__c'));
    }

    @IsTest
    static void test_buttonController_valid_updatesRecord_and_logs() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Valid Location');

        Test.startTest();
        LocationValidateAddressController.ResultDTO out =
            LocationValidateAddressController.validateNow(locId);
        Test.stopTest();

        System.assertEquals(true, out.isValid);

        SObject re = locById(locId);
        System.assertNotEquals(null, re.get('Address_API_Message__c'));
    }

    @IsTest
    static void test_buttonController_invalid_doesNotOverwrite_and_logs() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Invalid Location');

        Test.startTest();
        LocationValidateAddressController.ResultDTO out =
            LocationValidateAddressController.validateNow(locId);
        Test.stopTest();

        System.assertEquals(false, out.isValid);

        SObject re = locById(locId);
        System.assertEquals('INVALID ADDRESS', (String)re.get('Address__Street__s'));
        System.assertEquals(null, re.get('Unique_Key__c'));
        System.assertNotEquals(null, re.get('Address_API_Message__c'));
    }

    @IsTest
    static void test_invocable_enqueuesQueueable_and_updates() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Valid Location');

        LocationAutoValidateInvocable.Input input = new LocationAutoValidateInvocable.Input();
        input.locationId = locId;

        Test.startTest();
        LocationAutoValidateInvocable.run(new List<LocationAutoValidateInvocable.Input>{ input });
        Test.stopTest(); 

        SObject re = locById(locId);
        System.assertNotEquals(null, re.get('Address_API_Message__c'));
    }

    @IsTest
    static void test_queueable_error_logsError() {
        Test.setMock(HttpCalloutMock.class, new MulesoftSmartyCalloutMock());

        Id locId = getLocIdByName('UT Error Location');

        Test.startTest();
        System.enqueueJob(new LocationAutoValidateQueueable(new List<Id>{ locId }));
        Test.stopTest();

        SObject re = locById(locId);
        System.assertNotEquals(null, re.get('Address_API_Message__c'));

        Map<String, Object> logObj =
            (Map<String, Object>) JSON.deserializeUntyped((String)re.get('Address_API_Message__c'));

        System.assertEquals('ERROR', (String)logObj.get('status'));
    }
}