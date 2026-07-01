public class LocationAutoValidateQueueable implements Queueable, Database.AllowsCallouts {

    private List<Id> locationIds;

    public LocationAutoValidateQueueable(List<Id> locationIds) {
        this.locationIds = locationIds;
    }

    public void execute(QueueableContext context) {
        if (locationIds == null || locationIds.isEmpty()) return;

        List<SObject> locs = Database.query(
            'SELECT Id, Address__Street__s, Address__City__s, Address__StateCode__s, Address__PostalCode__s, ' +
            'County__c, Unique_Key__c, Address_API_Message__c ' +
            'FROM Location WHERE Id IN :locationIds'
        );

        List<SObject> updates = new List<SObject>();

        for (SObject loc : locs) {
            try {

                MulesoftSmartyClient.ValidationResult vr = MulesoftSmartyClient.validateSingle(loc);

                if (!vr.isValid) {

                    loc.put('Address_API_Message__c',
                        MulesoftSmartyClient.buildResponseLog('INVALID', 'AUTO_VALIDATE', vr.message)
                    );
                    loc.put('Address_Validation_Status__c', 'Failed');
                    updates.add(loc);
                    continue;
                }

                MulesoftSmartyClient.applyStandardized(loc, vr);

                loc.put('Address_API_Message__c',
                    MulesoftSmartyClient.buildResponseLog('VALID', 'AUTO_VALIDATE', 'Validated successfully.')
                        
                );
                loc.put('Address_Validation_Status__c', 'Validated');
                updates.add(loc);

            } catch (Exception e) {
                loc.put('Address_API_Message__c',
                    MulesoftSmartyClient.buildResponseLog('ERROR', 'AUTO_VALIDATE', e.getMessage())
                );
                updates.add(loc);
            }
        }

        if (!updates.isEmpty()) {
            update updates;
        }
    }
}