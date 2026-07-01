public class checkRecursiveTrigger {
    public static Set<Id> setOfObjectIds = new Set<Id>();
    public static Set<String> setOfObjectIdStrings = new Set<String>();
    public static Map<Id, Case> mapOfCaseObjects = new Map<Id, Case>();
    public static integer runTimes = 0;
    
    public static void resetCaseMap() {
        mapOfCaseObjects.clear();
    }

    public static void resetIds() {
        setOfObjectIds = new Set<Id>();
        setOfObjectIdStrings = new Set<String>();
    }
    
    public static integer getRunTimes(){
        return runTimes;
    }
    
    public static void setRunTimes(){
        runTimes++;
    }
    
    @InvocableMethod(label='Disable CPQ Triggers for IDs' description='This will add the supplied IDs to the checkRecursiveTrigger set.')
    public static void insertIds(List<Id> ids) {
        if (ids != null) {
            setOfObjectIds.addAll(ids);
        }
    }
    
    public static void insertIds(Set<Id> ids) {
        if (ids != null) {
            setOfObjectIds.addAll(ids);
        }
    }
    
    public static void insertStringIds(List<String> ids) {
        if (ids != null) {
            setOfObjectIdStrings.addAll(ids);
        }
    }
    
    public static void insertStringIds(Set<String> ids) {
        if (ids != null) {
            setOfObjectIdStrings.addAll(ids);
        }
    }
    
    public static void insertCaseMap(Map<Id, Case> cases) {
        if (cases != null) {
            mapOfCaseObjects.putAll(cases);
        }
    }

}