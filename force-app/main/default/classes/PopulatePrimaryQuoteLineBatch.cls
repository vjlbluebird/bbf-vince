// Database.executeBatch(new PopulatePrimaryQuoteLineBatch(), 200);

public without sharing class PopulatePrimaryQuoteLineBatch
    implements Database.Batchable<SObject>, Database.Stateful {

    @TestVisible
    private static Set<Id> testQuoteLineItemIds;

    private Integer updatedCount = 0;
    private Integer skippedCount = 0;
    private Integer errorCount = 0;

    public Database.QueryLocator start(Database.BatchableContext bc) {
        String query =
            'SELECT Id, QuoteId, Service_Detail__c, Primary_Quote_Line_Item__c, Product_Family__c ' +
            'FROM QuoteLineItem ' +
            'WHERE Product_Family__c = \'Add-On\' ' +
            'AND Primary_Quote_Line_Item__c = null ' +
            'AND QuoteId != null ' +
            'AND Service_Detail__c != null';

        if (Test.isRunningTest() && testQuoteLineItemIds != null && !testQuoteLineItemIds.isEmpty()) {
            query += ' AND Id IN :testQuoteLineItemIds';
        }

        return Database.getQueryLocator(query);
    }

    public void execute(Database.BatchableContext bc, List<QuoteLineItem> scope) {
        Set<Id> quoteIds = new Set<Id>();
        Set<Id> serviceDetailIds = new Set<Id>();

        for (QuoteLineItem addonQli : scope) {
            quoteIds.add(addonQli.QuoteId);
            serviceDetailIds.add(addonQli.Service_Detail__c);
        }

        Map<String, Id> primaryQliByQuoteAndService = new Map<String, Id>();

        for (QuoteLineItem primaryQli : [
            SELECT Id, QuoteId, Service_Detail__c
            FROM QuoteLineItem
            WHERE Product_Family__c = 'Primary'
              AND Line_Type__c != 'Removed'
              AND QuoteId IN :quoteIds
              AND Service_Detail__c IN :serviceDetailIds
        ]) {
            String key = buildKey(primaryQli.QuoteId, primaryQli.Service_Detail__c);
            if (!primaryQliByQuoteAndService.containsKey(key)) {
                primaryQliByQuoteAndService.put(key, primaryQli.Id);
            }
        }

        List<QuoteLineItem> qlisToUpdate = new List<QuoteLineItem>();

        for (QuoteLineItem addonQli : scope) {
            Id primaryQliId = primaryQliByQuoteAndService.get(
                buildKey(addonQli.QuoteId, addonQli.Service_Detail__c)
            );

            if (primaryQliId == null) {
                skippedCount++;
                continue;
            }

            qlisToUpdate.add(new QuoteLineItem(
                Id = addonQli.Id,
                Primary_Quote_Line_Item__c = primaryQliId
            ));
        }

        if (!qlisToUpdate.isEmpty()) {
            Database.SaveResult[] results = Database.update(qlisToUpdate, false);

            for (Database.SaveResult result : results) {
                if (result.isSuccess()) {
                    updatedCount++;
                } else {
                    errorCount++;
                }
            }
        }
    }

    public void finish(Database.BatchableContext bc) {
        System.debug('Updated Add-On QLIs: ' + updatedCount);
        System.debug('Skipped Add-On QLIs: ' + skippedCount);
        System.debug('Errors: ' + errorCount);
    }

    private static String buildKey(Id quoteId, Id serviceDetailId) {
        return String.valueOf(quoteId) + '-' + String.valueOf(serviceDetailId);
    }
}