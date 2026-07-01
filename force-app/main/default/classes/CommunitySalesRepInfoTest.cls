@isTest(seeAllData=true)
public class CommunitySalesRepInfoTest {
    @isTest
    static void run() {
        Test.startTest();
        List<User> reps = CommunitySalesRepInfo.getReps(null);
        Test.stopTest();

        System.assertNotEquals(null, reps, 'Result should not be null');
    }
}