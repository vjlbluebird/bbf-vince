@IsTest(SeeAllData=true)
private class PopulatePrimaryQuoteLineBatchTest {

    @IsTest
    static void testBatchPopulatesPrimaryQuoteLineLookup() {
        QuoteLineItem addonQli = [
            SELECT Id, QuoteId, Service_Detail__c, Primary_Quote_Line_Item__c
            FROM QuoteLineItem
            WHERE Product_Family__c = 'Add-On'
              AND Primary_Quote_Line_Item__c = null
              AND QuoteId != null
              AND Service_Detail__c != null
            LIMIT 1
        ];

        QuoteLineItem primaryQli = [
            SELECT Id
            FROM QuoteLineItem
            WHERE Product_Family__c = 'Primary'
              AND Line_Type__c != 'Removed'
              AND QuoteId = :addonQli.QuoteId
              AND Service_Detail__c = :addonQli.Service_Detail__c
            LIMIT 1
        ];

        PopulatePrimaryQuoteLineBatch.testQuoteLineItemIds = new Set<Id>{
            addonQli.Id
        };

        Test.startTest();
        Database.executeBatch(new PopulatePrimaryQuoteLineBatch(), 200);
        Test.stopTest();

        QuoteLineItem updatedAddonQli = [
            SELECT Id, Primary_Quote_Line_Item__c
            FROM QuoteLineItem
            WHERE Id = :addonQli.Id
            LIMIT 1
        ];

        System.assertEquals(
            primaryQli.Id,
            updatedAddonQli.Primary_Quote_Line_Item__c,
            'The Add-On QLI should be populated with the matching Primary QLI.'
        );
    }
}