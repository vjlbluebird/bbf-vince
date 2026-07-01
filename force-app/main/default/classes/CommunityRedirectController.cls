public class CommunityRedirectController {
    @AuraEnabled
    public static User getLoggedInUser() {
        String userId = UserInfo.getUserId();
        if (UserInfo.getProfileId() == '00eao000009h6HtAAI') {
            userId = '005cv000007DCaPAAW';
        }
        return [SELECT Id, Contact.AccountId FROM User WHERE Id = :userId LIMIT 1];
    }
}