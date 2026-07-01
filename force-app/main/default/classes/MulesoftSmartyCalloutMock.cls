@IsTest
global class MulesoftSmartyCalloutMock implements HttpCalloutMock {

    global HTTPResponse respond(HTTPRequest req) {
        HttpResponse res = new HttpResponse();
        res.setHeader('Content-Type', 'application/json');

        // Simulate error mode if request includes "FORCE_500"
        if (req.getBody() != null && req.getBody().contains('FORCE_500')) {
            res.setStatusCode(500);
            res.setBody('{"error":"server error"}');
            return res;
        }

        // Simulate invalid if street contains "INVALID"
        if (req.getBody() != null && req.getBody().toUpperCase().contains('INVALID')) {
            res.setStatusCode(200);
            res.setBody('[]');
            return res;
        }

        // Default: valid candidate
        res.setStatusCode(200);
        res.setBody(
            '[{' +
                '"input_index":0,' +
                '"delivery_line_1":"415 Mission St",' +
                '"last_line":"San Francisco CA 94105",' +
                '"components":{' +
                    '"primary_number":"415",' +
                    '"street_name":"Mission",' +
                    '"street_suffix":"St",' +
                    '"city_name":"San Francisco",' +
                    '"state_abbreviation":"CA",' +
                    '"zipcode":"94105",' +
                    '"plus4_code":"1234"' +
                '},' +
                '"metadata":{' +
                    '"county_name":"San Francisco",' +
                    '"county_fips":"075"' +
                '},' +
                '"analysis":{' +
                    '"dpv_match_code":"Y"' +
                '}' +
            '}]'
        );

        return res;
    }
}