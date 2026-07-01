/**
 * @description       : 
 * @author            : murat.kosten@bluebirdfiber.com
 * @group             : 
 * @last modified on  : 03-31-2026
 * @last modified by  : murat.kosten@bluebirdfiber.com
**/
public without sharing class CommunitySupportTickets {
    private static Id testAccountId = '001cv00000l6CgLAAU';//Ace Communications (Acentek)	
    
    @AuraEnabled
    public static List<Case> getCases(String statusRequested) {
        System.debug('statusRequested='+statusRequested);
        Id accountId = NULL;
        List<Case> cases = new List<Case>();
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
                Boolean isClosed = false;
                if (statusRequested != NULL && statusRequested.equalsIgnoreCase('Closed')) {
                    isClosed = true;
                }
                
                cases = [SELECT ID, CaseNumber, CreatedDate, Status, Subject, Account.Name 
                         FROM Case  
                         WHERE AccountId = :accountId 
                         AND RecordType.Name IN ('Customer Care') 
                         AND CreatedDate = LAST_N_DAYS:365 
                         AND isClosed = :isClosed
                         AND (NOT Status LIKE '%Spam%')
                         AND (NOT Status LIKE '%Duplicate%')
                         ORDER BY CaseNumber DESC];
            }
        }
        
        return cases;
    }
    
    @AuraEnabled
    public static CaseTimeline getTimeline(String caseId) {
        User[] u = [SELECT Email FROM User WHERE Id = :UserInfo.getUserId()];
        
        List<EmailMessage> emails = [SELECT Id, FromName, CreatedDate, HtmlBody, TextBody, IsExternallyVisible, fromAddress, toAddress, ccAddress FROM EmailMessage WHERE parentId = :caseId ORDER BY CreatedDate DESC];
        List<CaseComment> comments = [SELECT Id, ParentId, CommentBody, CreatedDate, CreatedBy.Name, IsPublished FROM CaseComment WHERE parentId = :caseId ORDER BY CreatedDate DESC];
        Case[] c = [SELECT ID, CreatedDate, ClosedDate, SuppliedEmail FROM Case WHERE ID = :caseId];
        
        return new CaseTimeline(c[0].CreatedDate, c[0].ClosedDate, emails, comments, c[0].SuppliedEmail, u[0].Email);
    }
    
    @AuraEnabled
    public static CaseComment addCaseComment(String caseId, String commentBody,Boolean IsPublished) {
        CaseComment caseComment = new CaseComment(ParentId=caseId, CommentBody=commentBody, IsPublished = IsPublished);
        insert caseComment;
        
        Case c = [SELECT Id, isClosed FROM Case WHERE ID = :caseId LIMIT 1];
        if (c.isClosed) {
            c.Status = 'ReOpened';
        }
        
        update c;
        return caseComment;
    }
    
    public class CaseTimeline {
        @AuraEnabled public Id caseId {get;set;}
        @AuraEnabled public List<GenericOutputFormat> outputData {get;set;}
        
        public CaseTimeline(DateTime caseCreated, DateTime caseClosed, List<EmailMessage> emails, List<CaseComment> comments, String suppliedEmail, String currentUserEmail) {
            outputData = new List<GenericOutputFormat>();
            
            if (caseCreated != NULL) {
                outputData.add(new GenericOutputFormat('Status', null, caseCreated, null, 'Support Ticket Created'));
            }
            
            if (caseClosed != NULL) {
                outputData.add(new GenericOutputFormat('Status', null, caseClosed, null, 'Support Ticket Closed'));
            }
            
            if (emails != NULL && emails.size() > 0) {
                for (EmailMessage e : emails) {
                    if (e.IsExternallyVisible && shouldEmailBePublic(e, suppliedEmail, currentUserEmail)) {
                        outputData.add(new GenericOutputFormat('Email', e.FromName, e.CreatedDate, e.HtmlBody, e.TextBody));
                    } else {
                        //outputData.add(new GenericOutputFormat('Internal Email', null, e.CreatedDate, null, null));
                    }
                    
                }
            }
            
            if (comments != NULL && comments.size() > 0) {
                for (CaseComment c : comments) {
                    if (c.IsPublished) {
                        outputData.add(new GenericOutputFormat('Comment', c.CreatedBy.Name, c.CreatedDate, null, c.CommentBody));
                    } else {
                        //outputData.add(new GenericOutputFormat('Internal Comment', null, c.CreatedDate, null, null));
                    }
                }
            }
            
            outputData.sort();
        }
    }
    
    public class GenericOutputFormat implements Comparable {
        @AuraEnabled public String type {get;set;}
        @AuraEnabled public String createdBy {get;set;}
        @AuraEnabled public DateTime createdDate {get;set;}
        @AuraEnabled public String htmlDetail {get;set;}
        @AuraEnabled public String textDetail {get;set;}
        
        public GenericOutputFormat(String inputType, String inputCreatedBy, DateTime inputCreatedDate, String inputDetailHtml, String inputDetailText) {
            type = inputType;
            createdBy = inputCreatedBy;
            createdDate = inputCreatedDate;
            htmlDetail = inputDetailHtml;
            textDetail = inputDetailText;
            
            if (htmlDetail != NULL && htmlDetail.trim().length() > 0) {
                textDetail = NULL;
            }
        }
        
        public Integer compareTo(Object compareTo) {
            // Cast argument to GenericOutputFormat
            GenericOutputFormat baseCompare = (GenericOutputFormat)compareTo;
            
            // The return value of 0 indicates that both elements are equal.
            Integer returnValue = 0;
            if (createdDate > baseCompare.createdDate) {
                // Set return value to a negative value.
                returnValue = -1;
            } else if (createdDate < baseCompare.createdDate) {
                // Set return value to a positive value.
                returnValue = 1;
            }
            
            return returnValue;
        }
    }
    
    public static Boolean shouldEmailBePublic(EmailMessage em, String suppliedEmail, String currentUserEmail) {
        Boolean isPublic = false;
        Set<String> emails = new Set<String>();
        System.debug('suppliedEmail='+suppliedEmail);
        
        if (Test.isRunningTest() || (suppliedEmail != NULL && suppliedEmail.contains(currentUserEmail.split('@').get(1)))) {
            if (Test.isRunningTest() || !suppliedEmail.contains('bluebirdfiber')) {
                System.debug('from='+em.FromAddress);
                if (em.FromAddress != NULL) {
                    emails.add(em.FromAddress);
                }
                
                System.debug('to='+em.ToAddress);
                if (em.ToAddress != NULL) {
                    for (String t : em.ToAddress.split(';')) {
                        emails.add(t);
                    }
                }
                
                System.debug('cc='+em.CcAddress);
                if (em.CcAddress != NULL) {
                    for (String c : em.CcAddress.split(';')) {
                        emails.add(c);
                    }
                }
            }
        }
        
        System.debug('emails='+emails);
        
        if (emails != NULL) {
            for (String e : emails) {
                if (e.equalsIgnoreCase(suppliedEmail)) {
                    isPublic = true;
                    break;
                }
            }            
        }
        
        return isPublic;
    }
}