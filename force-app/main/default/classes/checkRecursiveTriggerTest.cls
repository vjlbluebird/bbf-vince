@isTest
public class checkRecursiveTriggerTest {
    @isTest static void test() {
        Test.startTest();
        
        checkRecursiveTrigger.setRunTimes();
        System.assert(checkRecursiveTrigger.getRunTimes() == 1);
        
        Set<Id> ids = checkRecursiveTrigger.setOfObjectIds;
        checkRecursiveTrigger.insertIds(ids);
        
        List<Id> listIds = new List<Id>(ids);
        checkRecursiveTrigger.insertIds(listIds);
        
        Set<String> strids = checkRecursiveTrigger.setOfObjectIdStrings;
        checkRecursiveTrigger.insertStringIds(strids);
        
        List<String> listStringIds = new List<String>(strids);
        checkRecursiveTrigger.insertStringIds(listStringIds);
        
        checkRecursiveTrigger.resetIds();
        
        Test.stopTest();
    }
}