@isTest(seeAllData=TRUE)
public class CommunityGenericMethodsTest {
    testMethod static void getAccountName() {
        Contact c = new Contact(Id = '003ao00000nBq0iAAC');
        update c;
        
        CommunityGenericMethods.getAccountName();
    }
    
    testMethod static void getAccountNameError() {
        try{CommunityGenericMethods.testUserId = NULL;
        CommunityGenericMethods.getAccountName();}
        catch (Exception e) {
    	System.assert(e instanceof AuraHandledException);
    }
    }
    
    testMethod static void getCommunityBaseURLTest() {
        CommunityGenericMethods.getCommunityBaseURL('test.net');
        CommunityGenericMethods.getCommunityBaseURL('test.com');
    }
    
    testMethod static void isRunningInSandbox() {
        CommunityGenericMethods.isRunningInSandbox();
    }
    
}