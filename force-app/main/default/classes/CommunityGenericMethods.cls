/**
 * @description       : 
 * @author            : murat.kosten@bluebirdfiber.com
 * @group             : 
 * @last modified on  : 3-23-2026
 * @last modified by  : murat.kosten@bluebirdfiber.com
**/
public without sharing class CommunityGenericMethods {
    public static Id testUserId = '005cv000007DCaPAAW';
    public static Boolean runningInASandbox = NULL;

    @AuraEnabled
    public static String getAccountName() {
        Boolean accountAccessError = FALSE;
        String accountName = NULL;
        Id userId = UserInfo.getUserId();
        Boolean updateContactRecord = false;

        try {
            if (Test.isRunningTest()) {
                userId = testUserId;
                
                User testUsr = new User(Id = testUserId, CompanyName = NULL);
                update testUsr;
            }
            checkRecursiveTrigger.setOfObjectIds.add(userId);
            User[] u = [SELECT Id, Name, ContactId, Profile.Name, CompanyName, Email FROM User WHERE Id = :userId];
            System.debug('u=' + u);
            
            if (!u.isEmpty()) {
                checkRecursiveTrigger.setOfObjectIds.add(u[0].ContactId);
                Contact[] userContact = [SELECT Id, AccountId FROM Contact WHERE Id = :u[0].ContactId];
                System.debug('userContact='+userContact);
                
                if (!userContact.isEmpty()) {
                    checkRecursiveTrigger.setOfObjectIds.add(userContact[0].AccountId);
                    if (userContact[0].AccountId != NULL) {
                        Account[] act = [SELECT ID, Name,IsCustomerPortal, Type FROM Account WHERE Id = :userContact[0].AccountId];
                        System.debug('act='+act);
                        
                        if (!act.isEmpty()) {
                            accountName = act[0].Name;
                            
                            if (u[0].CompanyName == NULL && accountName != NULL) {
                                User usrUpdates = new User(Id = u[0].Id, CompanyName = accountName);
                                update usrUpdates;
                            }
                            
                            if (!act[0].IsCustomerPortal && act[0].Type != NULL && act[0].Type != 'Vendor') {
                                try {
                                    act[0].IsCustomerPortal = TRUE;
                                    update act[0];
                                } catch (Exception exc) {
                                  throw new AuraHandledException('Error retrieving account: ' + exc.getMessage());
                                }
                            }
                        }
                    } else {
                        accountAccessError = TRUE;
                    }
                } else {
                    if (u[0].Email != NULL && u[0].Email.contains('bluebirdfiber.com')) {
                    	accountAccessError = FALSE;
                    } else {
                        accountAccessError = TRUE;
                    }
                }
                
                if (u[0].Profile.Name.equals('System Administrator')) {//set test account if is admin
                    accountName = 'Bluebirdfiber Test';	accountAccessError = FALSE;
                    System.debug('Setting account to test value because user is admin.');
                }
            } else {
                accountAccessError = TRUE;
            }
        } catch (Exception exc) {
            accountName = '';
            throw new AuraHandledException('Error retrieving account: ' + exc.getMessage());
        }
        
        if (accountAccessError) {
         	throw new AuraHandledException('Cannot retrieve portal user account info!');
        }
        
        System.debug('accountName='+accountName);
        
        return accountName;
    }
    
    public static String getCommunityBaseURL(String input) {
        String baseURL = Network.getLoginUrl('0DBcv0000001SyLGAU');
        
        if (Test.isRunningTest()) {
            baseURL = input;
        }
        
        String net = '.net';
        String com = '.com';
        
        if (baseURL != NULL && baseURL.contains(net)) {
            baseURL = baseURL.substringBefore(net);
            baseURL = baseURL + net;
        } else if (baseURL != NULL && baseURL.contains(com)) {
            baseURL = baseURL.substringBefore(com);
            baseURL = baseURL + com;
        }
        
        System.debug(baseURL);
        return baseURL;
    }
    
    public static Boolean isRunningInSandbox() {
        if (runningInASandbox == null) {
            runningInASandbox = [SELECT IsSandbox FROM Organization LIMIT 1].IsSandbox;
        }
        return runningInASandbox;
    }
    
}