public class MulesoftSmartyModels {

    // MuleSoft request item
    public class AddressRequest {
        public String street;
        public String city;
        public String state;
        public String zipCode;
    }

    // MuleSoft response candidate
    public class Candidate {
        public Integer input_index;
        public String delivery_line_1;
        public String last_line;
        public Components components;
        public Metadata metadata;
        public Analysis analysis;
    }

    public class Components {
        public String primary_number;
        public String street_name;
        public String street_suffix;
    
        public String city_name;
        public String state_abbreviation;
        public String zipcode;
        public String plus4_code;
    }



    public class Metadata {
        public String county_name;
        public String county_fips;
    }

    public class Analysis {
        public String dpv_match_code;
    }
}