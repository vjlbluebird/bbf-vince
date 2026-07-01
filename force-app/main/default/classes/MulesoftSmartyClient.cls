public without sharing class MulesoftSmartyClient {
    
    public static List<MulesoftSmartyModels.Candidate> validate(List<MulesoftSmartyModels.AddressRequest> addresses) {
        HttpRequest req = new HttpRequest();
        req.setMethod('POST');
        req.setEndpoint('callout:Mulesoft_Smarty_Streets/api/address');

        req.setHeader('Content-Type', 'application/json');
        req.setTimeout(20000);
        req.setBody(JSON.serialize(addresses));

        Http http = new Http();
        HttpResponse res = http.send(req);
		String body = res.getBody();
        Object parsed = JSON.deserializeUntyped(body);
        if (res.getStatusCode() < 200 || res.getStatusCode() >= 300) {
            throw new CalloutException('MuleSoft error: HTTP ' + res.getStatusCode() + ' body=' + res.getBody());    
        }
		
        // Response is an array of candidate objects
        return (List<MulesoftSmartyModels.Candidate>)
            JSON.deserialize(res.getBody(), List<MulesoftSmartyModels.Candidate>.class);
    }
        public class ValidationResult {
        public Boolean isValid;
        public String message;
        public MulesoftSmartyModels.Candidate candidate;
        public String uniqueKey;
        public String rawResponseJson;
    }

    public static ValidationResult validateSingle(SObject loc) {
        MulesoftSmartyModels.AddressRequest ar = new MulesoftSmartyModels.AddressRequest();
        ar.street  = (String)loc.get('Address__Street__s');
        ar.city    = (String)loc.get('Address__City__s');
        ar.state   = (String)loc.get('Address__StateCode__s');
        ar.zipCode = (String)loc.get('Address__PostalCode__s');
    
        List<MulesoftSmartyModels.Candidate> candidates = MulesoftSmartyClient.validate(new List<MulesoftSmartyModels.AddressRequest>{ ar });
    
        ValidationResult vr = new ValidationResult();
        vr.rawResponseJson = JSON.serialize(candidates);    
        // VALID vs INVALID rule:
        if (candidates == null || candidates.isEmpty()) {
            vr.isValid = false;
            vr.message = 'Address could not be validated. Please correct Street/City/State/Zip.';
            return vr;
        }
    
        vr.isValid = true;
        vr.candidate = candidates[0];
        
        // Build Unique_Key__c as SHA1 hash of standardized address
        String canonical = buildCanonicalAddress(
            vr.candidate.delivery_line_1,
            vr.candidate.components.city_name,
            vr.candidate.components.state_abbreviation,
            vr.candidate.components.zipcode
        );
        vr.uniqueKey = generateAddressHash(canonical);
        
        return vr;

    }
    
    private static String expandStreetSuffix(String suffix) {
    if (String.isBlank(suffix)) return null;

    String key = suffix.replace('.', '').trim().toUpperCase();

    Map<String,String> m = new Map<String,String>{
        'ST' => 'Street',
        'AVE' => 'Avenue',
        'BLVD' => 'Boulevard',
        'RD' => 'Road',
        'DR' => 'Drive',
        'LN' => 'Lane',
        'CT' => 'Court',
        'PL' => 'Place',
        'PKWY' => 'Parkway',
        'HWY' => 'Highway',
        'TRL' => 'Trail',
        'TER' => 'Terrace',
        'CIR' => 'Circle',
        'WAY' => 'Way'
    };

    return m.containsKey(key) ? m.get(key) : suffix;
	}

    private static String buildExpandedStreet(MulesoftSmartyModels.Candidate c) {
    if (c == null || c.components == null) return c == null ? null : c.delivery_line_1;
    if (String.isBlank(c.components.primary_number) || String.isBlank(c.components.street_name)) return c.delivery_line_1;

    String suffixFull = expandStreetSuffix(c.components.street_suffix);
    List<String> parts = new List<String>{ c.components.primary_number, c.components.street_name, suffixFull };

    List<String> nonBlank = new List<String>();
    for (String p : parts) if (!String.isBlank(p)) nonBlank.add(p.trim());
    return nonBlank.isEmpty() ? c.delivery_line_1 : String.join(nonBlank, ' ');
	}

	public static String generateAddressHash(String fullAddress){
    String addressHash;

    if (String.isNotBlank(fullAddress)){
        Blob targetBlob = Blob.valueOf(fullAddress);
        Blob hashSHA1 = Crypto.generateDigest('SHA1', targetBlob);
        addressHash = EncodingUtil.base64Encode(hashSHA1);
    }

    return addressHash;
	}

    private static String buildCanonicalAddress(String street, String city, String state, String zip) {
        
        return norm(street) + '|' + norm(city) + '|' + norm(state) + '|' + norm(zip);
    }

    private static String norm(String s) {
        if (String.isBlank(s)) return '';
        return s.trim().toUpperCase().replaceAll('\\s+', ' ');
    }
    
    public static void applyStandardized(sObject loc, ValidationResult vr) {
        // Overwrite standardized fields.
        String expanded = buildExpandedStreet(vr.candidate);
		loc.put('Address__Street__s', String.isBlank(expanded) ? vr.candidate.delivery_line_1 : expanded);
        loc.put('Address__City__s', vr.candidate.components.city_name);
        loc.put('Address__StateCode__s', vr.candidate.components.state_abbreviation);
        loc.put('Address__PostalCode__s', vr.candidate.components.zipcode);
        loc.put('County__c', (vr.candidate.metadata != null) ? vr.candidate.metadata.county_name : null);
        loc.put('Unique_Key__c', vr.uniqueKey);
        loc.put('Address_Validated_By__c', 'SmartyStreets');
        loc.put('Address_Validated_By_User__c', UserInfo.getUserId());
        
    }

    public static String buildResponseLog(String status, String operation, String message) {
        Map<String, Object> payload = new Map<String, Object>{
            'status' => status,           
            'operation' => operation,        
            'message' => message,
            'validatedAt' => String.valueOf(System.now())
            //'raw' => rawJson
        };
        return JSON.serialize(payload);
    }
}