/**
 * Auto Generated and Deployed by the Declarative Lookup Rollup Summaries Tool package (dlrs)
 **/
@IsTest
private class dlrs_QuoteLineItemTest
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

    private static Quote createQuote() {
        Id standardPricebookId = Test.getStandardPricebookId();
        update new Pricebook2(Id = standardPricebookId, IsActive = true);

        Opportunity opportunity = new Opportunity(
            Name = 'DLRS Quote Line Item Opportunity',
            StageName = firstActivePicklistValue(Opportunity.StageName.getDescribe()),
            CloseDate = Date.today().addDays(30),
            Opportunity_Type__c = firstActivePicklistValue(Opportunity.Opportunity_Type__c.getDescribe()),
            Pricebook2Id = standardPricebookId
        );
        insert opportunity;

        Quote quoteRecord = new Quote(
            Name = 'DLRS Quote Line Item Quote',
            OpportunityId = opportunity.Id
        );
        insert quoteRecord;
        return quoteRecord;
    }

    private static PricebookEntry createPricebookEntry() {
        Product2 product = new Product2(
            Name = 'DLRS Quote Line Item Product',
            Family = 'Primary',
            Bandwidth__c = 100,
            IsActive = true
        );
        Map<String, Schema.SObjectField> productFields = Schema.SObjectType.Product2.fields.getMap();
        if (productFields.containsKey('Product_Category__c')) {
            product.put(
                'Product_Category__c',
                firstActivePicklistValue(productFields.get('Product_Category__c').getDescribe())
            );
        }
        if (productFields.containsKey('Service_Type__c')) {
            product.put(
                'Service_Type__c',
                firstActivePicklistValue(productFields.get('Service_Type__c').getDescribe())
            );
        }
        if (productFields.containsKey('Product_Type__c')) {
            product.put(
                'Product_Type__c',
                firstActivePicklistValue(productFields.get('Product_Type__c').getDescribe())
            );
        }
        insert product;

        PricebookEntry pricebookEntry = new PricebookEntry(
            Pricebook2Id = Test.getStandardPricebookId(),
            Product2Id = product.Id,
            UnitPrice = 100,
            IsActive = true
        );
        insert pricebookEntry;
        return pricebookEntry;
    }

    @IsTest
    private static void testTrigger()
    {
        // Force the dlrs_QuoteLineItemTrigger to be invoked, fails the test if org config or other Apex code prevents this.
        Quote quoteRecord = createQuote();
        PricebookEntry pricebookEntry = createPricebookEntry();
        QuoteLineItem quoteLineItem = new QuoteLineItem(
            QuoteId = quoteRecord.Id,
            PricebookEntryId = pricebookEntry.Id,
            Quantity = 1,
            UnitPrice = 100
        );

        Test.startTest();
        dlrs.RollupService.testHandler(quoteLineItem);
        Test.stopTest();
    }
}