@IsTest
private class CommunitySupportTicketsTest {

    @TestSetup
    static void setupData() {
        Account acct = new Account(
            Name = 'Test Account'
        );
        insert acct;

        Case openCase = new Case(
            AccountId = acct.Id,
            Subject = 'Open Support Ticket',
            Status = 'New',
            Origin = 'Web',
            SuppliedEmail = 'customer@example.com'
        );
        insert openCase;

        Case closedCase = new Case(
            AccountId = acct.Id,
            Subject = 'Closed Support Ticket',
            Status = 'Closed',
            Origin = 'Web',
            SuppliedEmail = 'customer@example.com',
            Root_Cause__c = 'Accounts',
            Resolution__c = 'Document Sent'
        );
        insert closedCase;

        EmailMessage publicEmail = new EmailMessage(
            ParentId = closedCase.Id,
            FromName = 'Support Agent',
            FromAddress = 'agent@company.com',
            ToAddress = 'customer@example.com',
            CcAddress = 'other@example.com',
            Subject = 'Public Email',
            TextBody = 'Plain text body',
            HtmlBody = '<p>HTML body</p>',
            Incoming = false,
            Status = '3',
            MessageDate = System.now(),
            IsExternallyVisible = true
        );
        insert publicEmail;

        EmailMessage hiddenEmail = new EmailMessage(
            ParentId = closedCase.Id,
            FromName = 'Internal Agent',
            FromAddress = 'internal@company.com',
            ToAddress = 'internal-only@company.com',
            Subject = 'Internal Email',
            TextBody = 'Do not show externally',
            Incoming = false,
            Status = '3',
            MessageDate = System.now(),
            IsExternallyVisible = false
        );
        insert hiddenEmail;

        CaseComment publishedComment = new CaseComment(
            ParentId = closedCase.Id,
            CommentBody = 'Published comment',
            IsPublished = true
        );
        insert publishedComment;

        CaseComment internalComment = new CaseComment(
            ParentId = closedCase.Id,
            CommentBody = 'Internal comment',
            IsPublished = false
        );
        insert internalComment;

        Test.setCreatedDate(openCase.Id, System.now().addDays(-10));
        Test.setCreatedDate(closedCase.Id, System.now().addDays(-9));
        Test.setCreatedDate(publicEmail.Id, System.now().addDays(-3));
        Test.setCreatedDate(hiddenEmail.Id, System.now().addDays(-2));
        Test.setCreatedDate(publishedComment.Id, System.now().addDays(-1));
        Test.setCreatedDate(internalComment.Id, System.now());
    }

    @IsTest
    static void testGetTimeline_returnsExpectedVisibleItems() {
        Case testCase = [
            SELECT Id, CreatedDate, ClosedDate, SuppliedEmail
            FROM Case
            WHERE Subject = 'Closed Support Ticket'
            LIMIT 1
        ];

        Test.startTest();
        CommunitySupportTickets.CaseTimeline timeline =
            CommunitySupportTickets.getTimeline(testCase.Id);
        Test.stopTest();

        System.assertNotEquals(null, timeline, 'Timeline should be returned');
        System.assertNotEquals(null, timeline.outputData, 'Output data should be populated');
        System.assert(timeline.outputData.size() >= 3,
            'Expected at least Created status, visible email, and published comment');

        Boolean foundCreatedStatus = false;
        Boolean foundClosedStatus = false;
        Boolean foundEmail = false;
        Boolean foundComment = false;

        for (CommunitySupportTickets.GenericOutputFormat row : timeline.outputData) {
            if (row.type == 'Status' && row.textDetail == 'Support Ticket Created') {
                foundCreatedStatus = true;
            }
            if (row.type == 'Status' && row.textDetail == 'Support Ticket Closed') {
                foundClosedStatus = true;
            }
            if (row.type == 'Email') {
                foundEmail = true;
                System.assertEquals('Support Agent', row.createdBy);
                System.assertEquals(null, row.textDetail,
                    'When HtmlBody is present, textDetail should be nulled by constructor');
            }
            if (row.type == 'Comment') {
                foundComment = true;
                System.assertEquals('Published comment', row.textDetail);
            }
        }

        System.assertEquals(true, foundCreatedStatus, 'Created status entry should exist');
        System.assertEquals(true, foundClosedStatus, 'Closed status entry should exist');
        System.assertEquals(true, foundEmail, 'Visible public email should be included');
        System.assertEquals(true, foundComment, 'Published comment should be included');

        for (Integer i = 0; i < timeline.outputData.size() - 1; i++) {
            System.assert(
                timeline.outputData[i].createdDate >= timeline.outputData[i + 1].createdDate,
                'Timeline should be sorted descending by createdDate'
            );
        }
    }

    @IsTest
    static void testAddCaseComment_reopensClosedCase() {
        Case closedCase = [
            SELECT Id, Status, IsClosed
            FROM Case
            WHERE Subject = 'Closed Support Ticket'
            LIMIT 1
        ];

        Test.startTest();
        CaseComment insertedComment =
            CommunitySupportTickets.addCaseComment(closedCase.Id, 'Customer replied', true);
        Test.stopTest();

        System.assertNotEquals(null, insertedComment.Id, 'CaseComment should be inserted');

        CaseComment storedComment = [
            SELECT Id, ParentId, CommentBody, IsPublished
            FROM CaseComment
            WHERE Id = :insertedComment.Id
        ];
        System.assertEquals(closedCase.Id, storedComment.ParentId);
        System.assertEquals('Customer replied', storedComment.CommentBody);
        System.assertEquals(true, storedComment.IsPublished);

        Case refreshedCase = [
            SELECT Id, Status
            FROM Case
            WHERE Id = :closedCase.Id
        ];
        System.assertEquals('ReOpened', refreshedCase.Status,
            'Closed case should be moved to ReOpened');
    }

    @IsTest
    static void testShouldEmailBePublic_trueAndFalse() {
        EmailMessage matchingEmail = new EmailMessage(
            FromAddress = 'agent@company.com',
            ToAddress = 'customer@example.com;another@example.com',
            CcAddress = 'ccperson@example.com'
        );

        EmailMessage nonMatchingEmail = new EmailMessage(
            FromAddress = 'agent@company.com',
            ToAddress = 'someoneelse@example.com',
            CcAddress = 'different@example.com'
        );

        Test.startTest();
        Boolean shouldBePublic = CommunitySupportTickets.shouldEmailBePublic(
            matchingEmail,
            'customer@example.com',
            'current.user@mycompany.com'
        );
        Boolean shouldNotBePublic = CommunitySupportTickets.shouldEmailBePublic(
            nonMatchingEmail,
            'customer@example.com',
            'current.user@mycompany.com'
        );
        Test.stopTest();

        System.assertEquals(true, shouldBePublic,
            'Email should be public when suppliedEmail appears in email addresses');
        System.assertEquals(false, shouldNotBePublic,
            'Email should not be public when suppliedEmail is absent');
    }

    @IsTest
    static void testGenericOutputFormat_constructorAndCompareTo() {
        Datetime olderDate = System.now().addDays(-5);
        Datetime newerDate = System.now().addDays(-1);

        CommunitySupportTickets.GenericOutputFormat newerItem =
            new CommunitySupportTickets.GenericOutputFormat(
                'Email',
                'Agent',
                newerDate,
                '<p>HTML</p>',
                'Text should be cleared'
            );

        CommunitySupportTickets.GenericOutputFormat olderItem =
            new CommunitySupportTickets.GenericOutputFormat(
                'Comment',
                'User',
                olderDate,
                null,
                'Keep this text'
            );

        System.assertEquals(null, newerItem.textDetail,
            'textDetail should be nulled when htmlDetail is present');
        System.assertEquals('Keep this text', olderItem.textDetail,
            'textDetail should remain when htmlDetail is null');

        Integer compareResult = newerItem.compareTo(olderItem);
        System.assertEquals(-1, compareResult,
            'Newer dates should sort before older dates');
    }

    @IsTest
    static void testCaseTimeline_directConstructorCoverage() {
        Case c = [
            SELECT Id, CreatedDate, ClosedDate, SuppliedEmail
            FROM Case
            WHERE Subject = 'Closed Support Ticket'
            LIMIT 1
        ];

        List<EmailMessage> emails = [
            SELECT Id, FromName, CreatedDate, HtmlBody, TextBody, IsExternallyVisible,
                   FromAddress, ToAddress, CcAddress
            FROM EmailMessage
            WHERE ParentId = :c.Id
            ORDER BY CreatedDate DESC
        ];

        List<CaseComment> comments = [
            SELECT Id, ParentId, CommentBody, CreatedDate, CreatedBy.Name, IsPublished
            FROM CaseComment
            WHERE ParentId = :c.Id
            ORDER BY CreatedDate DESC
        ];

        CommunitySupportTickets.CaseTimeline timeline =
            new CommunitySupportTickets.CaseTimeline(
                c.CreatedDate,
                c.ClosedDate,
                emails,
                comments,
                c.SuppliedEmail,
                'tester@example.com'
            );

        System.assertNotEquals(null, timeline.outputData, 'Output data should be initialized');
        System.assert(timeline.outputData.size() > 0,
            'Direct constructor call should populate timeline rows');
    }

    @IsTest
    static void testGetCases_returnsListForAdminAndNonAdminPaths() {
        User standardUser = createStandardUser();

        Test.startTest();

        System.runAs(standardUser) {
            List<Case> standardUserCases = CommunitySupportTickets.getCases('Open');
            System.assertNotEquals(null, standardUserCases,
                'Method should return a list for non-admin users');
        }

        List<Case> adminCases = CommunitySupportTickets.getCases('Closed');
        System.assertNotEquals(null, adminCases,
            'Method should return a list for admin users as well');

        Test.stopTest();
    }

    private static User createStandardUser() {
        Profile p = [
            SELECT Id, Name
            FROM Profile
            WHERE UserType = 'Standard'
            AND Name != 'System Administrator'
            LIMIT 1
        ];

        String uniqueValue = String.valueOf(DateTime.now().getTime());

        User u = new User(
            FirstName = 'Std',
            LastName = 'User',
            Alias = ('su' + uniqueValue).substring(0, 8),
            Email = 'standarduser' + uniqueValue + '@example.com',
            Username = 'standarduser' + uniqueValue + '@example.com',
            TimeZoneSidKey = 'America/New_York',
            LocaleSidKey = 'en_US',
            EmailEncodingKey = 'UTF-8',
            LanguageLocaleKey = 'en_US',
            ProfileId = p.Id
        );
        insert u;
        return u;
    }
}