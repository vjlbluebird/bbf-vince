/******************************************************************************
// File Name:       ServiceOrderActionsTest
// Summary:         Focused test coverage for Generate Verify Report
*******************************************************************************/
@IsTest
private class ServiceOrderActionsTest {
    private class TestContext {
        Service_Order__c serviceOrder;
    }

    @testSetup
    static void setupData() {
        Account accountRecord = new Account(Name = 'Service Order Test Account', Type = 'Enterprise');
        insert accountRecord;

        BAN__c ban = new BAN__c(Account__c = accountRecord.Id, busUnit__c = 'MNA');
        insert ban;

        Opportunity opportunity = new Opportunity(
            AccountId = accountRecord.Id,
            Name = 'Service Order Test Opportunity',
            StageName = 'Proposed',
            CloseDate = Date.today(),
            Opportunity_Type__c = 'Enterprise New',
            Number_of_Services__c = 1,
            Billing_Account_Number__c = ban.Id
        );
        insert opportunity;

        insert new Service_Order__c(
            Account__c = accountRecord.Id,
            Opportunity__c = opportunity.Id,
            BAN__c = ban.Id
        );
    }

    private static TestContext getContext() {
        TestContext ctx = new TestContext();
        ctx.serviceOrder = [
            SELECT Id, BAN__c
            FROM Service_Order__c
            LIMIT 1
        ];
        return ctx;
    }

    private static Service_Order_Line__c createServiceOrderLine(Id serviceOrderId) {
        Service_Order__c serviceOrder = [
            SELECT BAN__c
            FROM Service_Order__c
            WHERE Id = :serviceOrderId
        ];

        Service_Order_Line__c line = new Service_Order_Line__c(
            Service_Order__c = serviceOrderId,
            Billing_Account_Number__c = serviceOrder.BAN__c,
            PON__c = 'PON-123'
        );
        insert line;
        return line;
    }

    private static ServiceOrderActions.FlowInputs buildInput(String methodName, List<String> parameters) {
        ServiceOrderActions.FlowInputs input = new ServiceOrderActions.FlowInputs();
        input.methodName = methodName;
        input.parameters = parameters;
        return input;
    }

    private static ServiceOrderActions.ResultToFlow invoke(String methodName, List<String> parameters) {
        return ServiceOrderActions.runApex(
            new List<ServiceOrderActions.FlowInputs>{ buildInput(methodName, parameters) }
        ).get(0);
    }

    @IsTest
    static void testGenerateServiceOrderVerifyReportHappyPath() {
        TestContext ctx = getContext();
        Service_Order_Line__c line = createServiceOrderLine(ctx.serviceOrder.Id);

        Test.startTest();
        ServiceOrderActions.ResultToFlow result = invoke(
            'GenerateServiceOrderVerifyReport',
            new List<String>{ line.Id }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals('The report was successfully generated.', result.summary);

        List<ContentDocumentLink> links = [
            SELECT Id, ContentDocument.Title
            FROM ContentDocumentLink
            WHERE LinkedEntityId = :ctx.serviceOrder.Id
        ];
        System.assertEquals(1, links.size());
        System.assert(
            links.get(0).ContentDocument.Title.startsWith('Verify Report ('),
            'Expected generated verify report file.'
        );
    }

    @IsTest
    static void testGenerateServiceOrderVerifyReportIgnoresBadIds() {
        TestContext ctx = getContext();
        Service_Order_Line__c line = createServiceOrderLine(ctx.serviceOrder.Id);

        Test.startTest();
        ServiceOrderActions.ResultToFlow result = invoke(
            'GenerateServiceOrderVerifyReport',
            new List<String>{ 'not-an-id', '', line.Id }
        );
        Test.stopTest();

        System.assertEquals(true, result.success);
        System.assertEquals('The report was successfully generated.', result.summary);
    }

    @IsTest
    static void testGenerateServiceOrderVerifyReportMissingLines() {
        ServiceOrderActions.ResultToFlow result = invoke(
            'GenerateServiceOrderVerifyReport',
            new List<String>{ 'a0K000000000000AAA' }
        );

        System.assertEquals(false, result.success);
        System.assertEquals('Service Order Lines was not found.', result.summary);
    }

    @IsTest
    static void testGenerateServiceOrderVerifyReportNoParameters() {
        ServiceOrderActions.ResultToFlow result = invoke(
            'GenerateServiceOrderVerifyReport',
            new List<String>()
        );

        System.assertEquals(false, result.success);
        System.assertEquals('No Service Order Lines.', result.summary);
    }

    @IsTest
    static void testUnknownMethod() {
        ServiceOrderActions.ResultToFlow result = invoke('Nope', new List<String>());

        System.assertEquals(false, result.success);
        System.assertEquals('Unknown method', result.summary);
    }

    @IsTest
    static void testRunApexEmptyInput() {
        ServiceOrderActions.ResultToFlow result = ServiceOrderActions.runApex(null).get(0);

        System.assertEquals(false, result.success);
        System.assertEquals('Empty input', result.summary);
    }
}