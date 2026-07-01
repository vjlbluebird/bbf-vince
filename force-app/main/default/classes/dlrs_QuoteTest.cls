/**
 * Auto Generated and Deployed by the Declarative Lookup Rollup Summaries Tool package (dlrs)
 **/
@IsTest
private class dlrs_QuoteTest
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

    private static Opportunity createOpportunity() {
        Opportunity opportunity = new Opportunity(
            Name = 'DLRS Quote Test Opportunity',
            StageName = firstActivePicklistValue(Opportunity.StageName.getDescribe()),
            CloseDate = Date.today().addDays(30),
            Opportunity_Type__c = firstActivePicklistValue(Opportunity.Opportunity_Type__c.getDescribe())
        );
        insert opportunity;
        return opportunity;
    }

    @IsTest
    private static void testTrigger()
    {
        // Force the dlrs_QuoteTrigger to be invoked, fails the test if org config or other Apex code prevents this.
        Quote quoteRecord = new Quote(
            Name = 'DLRS Quote Test',
            OpportunityId = createOpportunity().Id
        );

        Test.startTest();
        dlrs.RollupService.testHandler(quoteRecord);
        Test.stopTest();
    }
}