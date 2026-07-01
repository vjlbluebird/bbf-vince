public with sharing class LocationAutoValidateInvocable {
    public class Input {
        @InvocableVariable(required=true)
        public Id locationId;
    }

    @InvocableMethod(label='Auto Validate Location Address')
    public static void run(List<Input> inputs) {
        if (inputs == null || inputs.isEmpty()) return;

        for (Input i : inputs) {
            if (i != null && i.locationId != null) {
                System.enqueueJob(new LocationAutoValidateQueueable(new List<Id>{ i.locationId }));
            }
        }
    }
}