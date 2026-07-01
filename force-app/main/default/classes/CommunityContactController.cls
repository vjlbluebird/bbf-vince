/**
 * @description       : 
 * @author            : murat.kosten@bluebirdfiber.com
 * @group             : 
 * @last modified on  : 04-01-2026
 * @last modified by  : murat.kosten@bluebirdfiber.com
**/
public without sharing class CommunityContactController {
    private static Id testAccountId = '001cv00000l6CgLAAU';
    public static String contactName {get;set;}
    public static String accountName {get;set;}
    public static String baseURL {get;set;}
    public static Boolean canEditUsers {get;set;}
    @TestVisible private static Boolean testCanCreateContact;
	@TestVisible private static Id testRunningAccountId;
    
    @AuraEnabled(cacheable=false)
    public static List<ContactWrapper> getContacts(String statusRequested) {
        baseURL = Network.getLoginUrl('0DBcv0000001SyLGAU');
        baseURL = baseURL.replace('/login', '/s');
        
        System.debug('statusRequested='+statusRequested);
        Id accountId = NULL;
        List<Contact> contacts = new List<Contact>();
        List<ContactWrapper> contactWrappers = new List<ContactWrapper>();
        User[] u = [SELECT Name, Contact.Account.Name, Profile.Name FROM User WHERE Id = :UserInfo.getUserId()];
        System.debug('u=' + u);
        
        if (!u.isEmpty()) {
            if (u[0].Contact != NULL && u[0].Contact.Account != NULL && u[0].Contact.Account.Name != NULL) {
                accountId = u[0].Contact.AccountId;
            }
            
            if (u[0].Profile.Name.equals('System Administrator')) {//set test account if is admin
                accountId = testAccountId;
                System.debug('Setting account to test value because user is admin.');
            }
            
            if (accountId != NULL) {
                String isInactive = 'Active';
                if (statusRequested != NULL && statusRequested.equalsIgnoreCase('Inactive')) {
                    isInactive = 'Inactive';
                }
                
                contacts = [SELECT Id, Name, FirstName, LastName, Contact_Type__c, Email, Phone, MobilePhone, 
                            Can_Maintain_Contacts_and_Portal_User__c, Community_User__c,Contact_Status__c
                            FROM Contact 
                            WHERE AccountId = :accountId 
                            AND Contact_Status__c = :isInactive];
                
                for (Contact c : contacts) {
                    contactWrappers.add(new ContactWrapper(c));
                }
            }
        }
        
        return contactWrappers;
    }
    
       @AuraEnabled
    public static String getAccountId() {
        if (Test.isRunningTest() && testRunningAccountId != null) {
            return testRunningAccountId;
        }
    
        String accountId = NULL;
        User[] u = [
            SELECT Name, Contact.Account.Name, Profile.Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];
    
        if (!u.isEmpty()) {
            if (u[0].Contact != NULL && u[0].Contact.Account != NULL && u[0].Contact.Account.Name != NULL) {
                accountId = u[0].Contact.AccountId;
            }
    
            if (u[0].Profile.Name.equals('System Administrator')) {
                accountId = testAccountId;
            }
        }
    
        return accountId;
    }
    
    @AuraEnabled
    public static Boolean getPermissions() {
    
        if (Test.isRunningTest() && testCanCreateContact != null) {
            return testCanCreateContact;
        }
    
        User[] u = [
            SELECT Name,
                   Profile.Name,
                   Contact.Can_Maintain_Contacts_and_Portal_User__c
            FROM User
            WHERE Id = :UserInfo.getUserId()
        ];
    
        if (!u.isEmpty()) {
    
            // ADMIN ALWAYS HAS ACCESS
            if (u[0].Profile.Name == 'System Administrator') {
                return true;
            }
    
            // PORTAL USER ACCESS
            if (u[0].Contact != null) {
                return u[0].Contact.Can_Maintain_Contacts_and_Portal_User__c;
            }
        }
    
        return false;
    }

    @AuraEnabled
    public static Boolean initRecordDetail(){
        return getPermissions();
    }
    
        @AuraEnabled
    public static Id createCommunityContact(Contact newContact) {
        if (getPermissions() != true) {
            throw new AuraHandledException('You do not have permission to create contacts.');
        }
    
        Id accountId = getAccountId();
    
        if (accountId == null) {
            throw new AuraHandledException('Unable to determine your Account.');
        }
    
        Account acc = [
            SELECT Id, OwnerId
            FROM Account
            WHERE Id = :accountId
            LIMIT 1
        ];
    
        Contact c = new Contact();
        c.AccountId = acc.Id;
        c.OwnerId = acc.OwnerId;
    
        c.FirstName = newContact.FirstName;
        c.LastName = newContact.LastName;
        c.Email = newContact.Email;
        c.Phone = newContact.Phone;
        c.MobilePhone = newContact.MobilePhone;
        c.Contact_Type__c = newContact.Contact_Type__c;
        c.Can_Maintain_Contacts_and_Portal_User__c =
            newContact.Can_Maintain_Contacts_and_Portal_User__c;
        c.Contact_Status__c = newContact.Contact_Status__c;
    
        insert c;
        return c.Id;
    }
    
    public class ContactWrapper {
        @AuraEnabled public String id {get;set;}
        @AuraEnabled public String name {get;set;}
        @AuraEnabled public String contactType {get;set;}
        @AuraEnabled public String email {get;set;}
        @AuraEnabled public String emailURL {get;set;}
        @AuraEnabled public String phone {get;set;}
        @AuraEnabled public String mobilePhone {get;set;}
        @AuraEnabled public String contactURL {get;set;}
        @AuraEnabled public Boolean canMaintainUsers {get;set;}
        @AuraEnabled public String canAccessBilling {get;set;}
        @AuraEnabled public Boolean activePortalUser {get;set;}
        
        public ContactWrapper(Contact cntIn) {
            id = cntIn.Id;
            name = cntIn.Name;
            contactType = cntIn.Contact_Type__c;
            email = cntIn.Email;
            phone = cntIn.Phone;
            mobilePhone = cntIn.MobilePhone;
            canMaintainUsers = cntIn.Can_Maintain_Contacts_and_Portal_User__c;
            canAccessBilling = cntIn.Contact_Type__c;
            activePortalUser = cntIn.Community_User__c;
            
            contactURL = baseURL + '/contact/' + cntIn.Id;
            
            if (contactType != NULL && contactType.length() > 0) {
                contactType = contactType.replaceAll(';', ', ');
            }
            
            if (email != NULL) {
                emailURL = 'mailto:' + email;
            }
        }
    }
}