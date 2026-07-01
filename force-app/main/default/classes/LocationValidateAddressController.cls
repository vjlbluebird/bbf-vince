public without sharing class LocationValidateAddressController {

    public class ResultDTO {
        @AuraEnabled public Boolean isValid;
        @AuraEnabled public String message;
    }

    @AuraEnabled
    public static ResultDTO validateNow(Id locationId) {
        sObject loc = [
            SELECT Id, Address__Street__s, Address__City__s, Address__StateCode__s, Address__PostalCode__s, County__c, Unique_Key__c,Address_API_Message__c
                   
            FROM Location
            WHERE Id = :locationId
            LIMIT 1
        ];

        MulesoftSmartyClient.ValidationResult vr = MulesoftSmartyClient.validateSingle(loc);
        ResultDTO out = new ResultDTO();
        out.isValid = vr.isValid;

        if (!vr.isValid) {
            loc.put('Address_API_Message__c',
                MulesoftSmartyClient.buildResponseLog('INVALID', 'MANUAL_VALIDATE', vr.message));
            	loc.put('Address_Validation_Status__c', 'Failed');
            update loc;

            out.message = vr.message;
            return out;
        }

        MulesoftSmartyClient.applyStandardized(loc, vr);

        loc.put('Address_API_Message__c',
            MulesoftSmartyClient.buildResponseLog('VALID', 'MANUAL_VALIDATE', 'Validated successfully.'));
        	loc.put('Address_Validation_Status__c', 'Validated');
        update loc;

        out.message = 'Address validated and standardized.';
        return out;
    }
}