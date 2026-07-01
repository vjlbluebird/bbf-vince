/**
 * @description       : 
 * @author            : murat.kosten@bluebirdfiber.com
 * @group             : 
 * @last modified on  : 3/19/2026
 * @last modified by  : murat.kosten@bluebirdfiber.com
**/
public without sharing class CommunitySalesRepInfo {
    private static Id testAccountId = '001cv00000l6CgLAAU';//Ace Communications (Acentek)
    
    @AuraEnabled(cacheable=true)
    public static List<User> getReps(Id recordId) {
        Id accountId = NULL;
        User[] u = [SELECT Name, AccountId, Profile.Name FROM User WHERE Id = :UserInfo.getUserId()];
        System.debug('u=' + u);
        
        if (!u.isEmpty()) {
            accountId = u[0].AccountId;
            
            if (u[0].Profile.Name.equals('System Administrator')) {//set test account if is admin
                accountId = testAccountId;
            }
            
            if (u[0].Profile.Name != 'Bluebird Customer User') {
                System.debug('recordId='+recordId);
                if (recordId != NULL) {
                    Contact[] c = [SELECT ID, AccountId FROM Contact WHERE Id = :recordId];
                    
                    if (!c.isEmpty() && c.size() > 0 && c[0].accountId != NULL) {
                        accountId = c[0].accountId;
                    }
                }
            }
        }
        
        List<User> reps = new List<User>();
        
        if (accountId != NULL) {
            Account[] act = [Select Id, OwnerId, Owner.ManagerId from Account where id = :accountId];
            System.debug('act='+act);
            
            if (act != NULL && act.size() > 0) {
                if (act[0].OwnerId != NULL) {//get the active account owner
                    User[] actOwner = [SELECT ID, Title, Name, Phone, Email, FullPhotoUrl FROM User WHERE Id = :act[0].OwnerId AND IsActive = TRUE];
                    
                    System.debug('actOwner='+actOwner);
                    if (actOwner != NULL && actOwner.size() > 0) {
                        reps.add(actOwner[0]);
                    }
                }
                
                /*if (act[0].CRM_AM__c != NULL) {//get the active CRM/AM
                    User[] crm = [SELECT ID, Title, Name, Phone, Email, FullPhotoUrl FROM User WHERE Id = :act[0].CRM_AM__c AND IsActive = TRUE];
                    
                    System.debug('crm='+crm);
                    if (crm != NULL && crm.size() > 0) {
                        reps.add(crm[0]);
                    }
                }*/ // Since we do not have CRM_AM__c field in current org comment out this section.
                
                if (act[0].Owner.ManagerId != NULL) {
                    User[] sdm = [SELECT ID, Title, Name, Phone, Email, FullPhotoUrl FROM User WHERE Id = :act[0].Owner.ManagerId AND IsActive = TRUE];
                    
                    System.debug('sdm='+sdm);
                    if (sdm != NULL && sdm.size() > 0) {
                        sdm[0].Title = 'Service Delivery Specialist';
                        reps.add(sdm[0]);
                    }
                }
            }
        }
        
        return reps;
    }
}