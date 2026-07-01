/**
 * Auto Generated and Deployed by the Declarative Lookup Rollup Summaries Tool package (dlrs)
 **/
@IsTest
private class dlrs_OpportunityTest
{
    private static String firstActivePicklistValue(Schema.DescribeFieldResult fieldDescribe) {
        for (Schema.PicklistEntry entry : fieldDescribe.getPicklistValues()) {
            if (entry.isActive()) {
                return entry.getValue();
            }
        }

        Assert.fail('No active picklist value available for ' + fieldDescribe.getName());
        return null;
    }

    @IsTest
    private static void testTrigger()
    {
        // Force the dlrs_OpportunityTrigger to be invoked, fails the test if org config or other Apex code prevents this.
        Opportunity opportunity = new Opportunity(
            Name = 'DLRS Opportunity Test',
            StageName = firstActivePicklistValue(Opportunity.StageName.getDescribe()),
            CloseDate = Date.today().addDays(30),
            Opportunity_Type__c = firstActivePicklistValue(Opportunity.Opportunity_Type__c.getDescribe())
        );

        Test.startTest();
        dlrs.RollupService.testHandler(opportunity);
        Test.stopTest();
    }
}