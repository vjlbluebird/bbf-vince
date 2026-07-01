public without sharing class CommunityServiceController {
    private static final Id TEST_ACCOUNT_ID = '001cv00000l6CgLAAU';//Ace Communications (Acentek)

    private static Id getPortalAccountId() {
        User currentUser = [
            SELECT Id, Contact.AccountId, Profile.Name
            FROM User
            WHERE Id = :UserInfo.getUserId()
            LIMIT 1
        ];

        if (currentUser.Profile.Name == 'System Administrator') {
            return TEST_ACCOUNT_ID;
        }

        return currentUser.Contact != null ? currentUser.Contact.AccountId : null;
    }

    private static String getBaseUrl() {
        String url = Network.getLoginUrl('0DBcv0000001SyLGAU');
        return url.replace('/login', '/s');
    }

    @AuraEnabled(cacheable=true)
    public static List<ServiceRow> getServiceStatusList() {
        Id accountId = getPortalAccountId();
        if (accountId == null) {
            return new List<ServiceRow>();
        }

        List<Service__c> services = [
            SELECT
                Id,
                Name,
                Status__c,
                Circuit_Code__c,
            	A_Location__c,
            	A_Location__r.Name,
            	Z_Location__c,
            	Z_Location__r.Name,
                PO__c,
                Latest_End_Date__c,
                Account__r.Owner.Name,
            	Account__r.Name,
                Page_Label__c
            FROM Service__c
            WHERE Account__c = :accountId
              AND Status__c != null
            ORDER BY Latest_End_Date__c ASC, CreatedDate DESC
        ];

        String baseUrl = getBaseUrl();
        List<ServiceRow> rows = new List<ServiceRow>();

        for (Service__c svc : services) {
            rows.add(new ServiceRow(svc, baseUrl));
        }

        return rows;
    }

    @AuraEnabled(cacheable=true)
    public static List<ServiceRow> getActiveServices() {
        Id accountId = getPortalAccountId();
        if (accountId == null) {
            return new List<ServiceRow>();
        }

        List<Service__c> services = [
            SELECT
                Id,
                Name,
                Status__c,
                Circuit_Code__c,
                A_Location__c,
            	A_Location__r.Name,
            	Z_Location__c,
            	Z_Location__r.Name,
                PO__c,
                Latest_End_Date__c,
                Account__r.Owner.Name,
            	Account__r.Name,
                Page_Label__c
            FROM Service__c
            WHERE Account__c = :accountId
              AND Status__c = 'Active With Charges'
            ORDER BY Latest_End_Date__c ASC, CreatedDate DESC
        ];

        String baseUrl = getBaseUrl();
        List<ServiceRow> rows = new List<ServiceRow>();

        for (Service__c svc : services) {
            rows.add(new ServiceRow(svc, baseUrl));
        }

        return rows;
    }
    @AuraEnabled(cacheable=true)
    public static ServiceRow getServiceDetail(Id recordId) {
        if (recordId == null) {
            return null;
        }
    
        List<Service__c> services = [
            SELECT
                Id,
                Name,
                Status__c,
                Circuit_Code__c,
				A_Location__c,
            	A_Location__r.Name,
            	Z_Location__c,
            	Z_Location__r.Name,
                PO__c,
                Latest_End_Date__c,
                Account__r.Owner.Name,
            	Account__r.Name,
                Page_Label__c
            FROM Service__c
            WHERE Id = :recordId
            LIMIT 1
        ];
    
        if (services.isEmpty()) {
            return null;
        }
    
        return new ServiceRow(services[0], getBaseUrl());
	}

    public class ServiceRow {
        @AuraEnabled public Id id { get; set; }
        @AuraEnabled public String name { get; set; }
        @AuraEnabled public String status { get; set; }
        @AuraEnabled public String circuitCode { get; set; }
        @AuraEnabled public String Aaddress { get; set; }
        @AuraEnabled public String Zaddress { get; set; }
        @AuraEnabled public String poNumber { get; set; }
        @AuraEnabled public Date dueDate { get; set; }
        @AuraEnabled public String dueDateString { get; set; }
        @AuraEnabled public String accountManager { get; set; }
        @AuraEnabled public String accountName { get; set; }
        @AuraEnabled public String pageLabel { get; set; }
        @AuraEnabled public String recordUrl { get; set; }

        public ServiceRow() {}

        public ServiceRow(Service__c svc, String baseUrl) {
            id = svc.Id;
            name = svc.Name;
            status = svc.Status__c;
            circuitCode = svc.Circuit_Code__c;
            Aaddress =svc.A_Location__r != null
    				? svc.A_Location__r.Name
    				: null;
			Zaddress = svc.Z_Location__r != null
    				? svc.Z_Location__r.Name
    				: null;
            poNumber = svc.PO__c;
            dueDate = svc.Latest_End_Date__c;
            accountManager = svc.Account__r.Owner.Name;
            accountName = svc.Account__r.Name;
            pageLabel = svc.Page_Label__c;
            recordUrl = baseUrl + '/service/' + svc.Id;

            dueDateString = svc.Latest_End_Date__c != null
                ? DateTime.newInstance(svc.Latest_End_Date__c, Time.newInstance(0, 0, 0, 0)).format('MMM dd, yyyy')
                : 'Not Yet Assigned';

            if (String.isBlank(accountManager)) {
                accountManager = 'In Queue';
            }
        }
    }
}