/******************************************************************************
// File Name:       ServiceOrderActions
// Summary:         Flow support for Generate Verify Report
// Test Class:      ServiceOrderActionsTest
*******************************************************************************/

public with sharing class ServiceOrderActions {
    // BBDev maps the legacy verify-report fields to Z_Location__c and Contract_Term__c.
    private static final String METHOD_GENERATE_VERIFY_REPORT = 'GenerateServiceOrderVerifyReport';
    private static final String MESSAGE_EMPTY_INPUT = 'Empty input';
    private static final String MESSAGE_UNKNOWN_METHOD = 'Unknown method';
    private static final String MESSAGE_NO_LINES = 'No Service Order Lines.';
    private static final String MESSAGE_LINES_NOT_FOUND = 'Service Order Lines was not found.';
    private static final String MESSAGE_SERVICE_ORDER_NOT_FOUND = 'Service Order was not found.';
    private static final String MESSAGE_NO_VALID_FIELDS = 'No valid verify report fields configured.';
    private static final String MESSAGE_INSUFFICIENT_ACCESS = 'Insufficient access to generate the verify report.';
    private static final String MESSAGE_SUCCESS = 'The report was successfully generated.';
    private static final String DEFAULT_VERIFY_REPORT_FIELDS =
        'CreatedDate,Name,PON__c,Z_Location__c,Expedite__c,Contract_Term__c,Service_Type__c,MRC__c,NRC__c';
    private static Map<String, Map<String, Schema.SObjectField>> fieldMapCacheByTypeName =
        new Map<String, Map<String, Schema.SObjectField>>();

    // The generate-report flow still calls a single invocable action and identifies the method by name.
    @InvocableMethod(Label='Run apex method')
    public static List<ResultToFlow> runApex(List<FlowInputs> inputs) {
        try {
            if (inputs == null || inputs.isEmpty()) {
                return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_EMPTY_INPUT) };
            }

            FlowInputs input = inputs.get(0);
            if (input.methodName == METHOD_GENERATE_VERIFY_REPORT) {
                return generateServiceOrderVerifyReport(input);
            }

            return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_UNKNOWN_METHOD) };
        } catch (Exception ex) {
            return new List<ResultToFlow>{ new ResultToFlow(false, ex.getMessage()) };
        }
    }

    // Matches the input contract expected by the flow Apex action element.
    public class FlowInputs {
        @InvocableVariable public String methodName;
        @InvocableVariable public List<String> parameters;
    }

    // Keeps the same output shape so the existing flow action metadata stays compatible.
    public class ResultToFlow {
        @InvocableVariable(Label='Success')
        public Boolean success;

        @InvocableVariable(Label='Summary')
        public String summary;

        @InvocableVariable(Label='Result Objects')
        public List<String> objects;

        @InvocableVariable(Label='Result Objects 2')
        public List<String> objects2;

        @InvocableVariable(Label='Result Objects 3')
        public List<String> objects3;

        @InvocableVariable(Label='Property 1')
        public String property1;

        @InvocableVariable(Label='Property 2')
        public String property2;

        @InvocableVariable(Label='Property 3')
        public String property3;

        @InvocableVariable(Label='Property 4')
        public String property4;

        public ResultToFlow() {}

        public ResultToFlow(Boolean success, String summary) {
            this.success = success;
            this.summary = summary;
        }
    }

    // Generates the CSV verify report file and links it back to the parent Service Order.
    private static List<ResultToFlow> generateServiceOrderVerifyReport(FlowInputs input) {
        if (!hasGenerateVerifyReportAccess()) {
            return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_INSUFFICIENT_ACCESS) };
        }

        Set<Id> serviceOrderLineIds = parseServiceOrderLineIds(input == null ? null : input.parameters);
        if (serviceOrderLineIds.isEmpty()) {
            return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_NO_LINES) };
        }

        List<String> fields = getValidVerifyReportFields(getVerifyReportFields());
        if (fields.isEmpty()) {
            return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_NO_VALID_FIELDS) };
        }

        List<Service_Order_Line__c> serviceOrderLines = Database.query(
            'SELECT ' + String.join(fields, ',') + ' FROM Service_Order_Line__c WHERE Id IN :serviceOrderLineIds'
        );
        if (serviceOrderLines.isEmpty()) {
            return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_LINES_NOT_FOUND) };
        }

        Id serviceOrderId = getParentServiceOrderId(serviceOrderLines.get(0).Id);
        if (serviceOrderId == null) {
            return new List<ResultToFlow>{ new ResultToFlow(false, MESSAGE_SERVICE_ORDER_NOT_FOUND) };
        }

        String csv = generateCsv(fields, serviceOrderLines);
        ContentVersion contentVersion = createFile(
            csv,
            'Verify Report (' + Datetime.now().format('yyyy-MM-dd hh:mm:ss') + ').csv'
        );
        Id contentDocumentId = [
            SELECT ContentDocumentId
            FROM ContentVersion
            WHERE Id = :contentVersion.Id
        ].ContentDocumentId;

        insert new ContentDocumentLink(
            LinkedEntityId = serviceOrderId,
            ContentDocumentId = contentDocumentId,
            ShareType = 'V'
        );

        return new List<ResultToFlow>{ new ResultToFlow(true, MESSAGE_SUCCESS) };
    }

    // Ignores blank or malformed values so one bad row id does not block the rest of the request.
    private static Set<Id> parseServiceOrderLineIds(List<String> parameters) {
        Set<Id> serviceOrderLineIds = new Set<Id>();
        if (parameters == null) {
            return serviceOrderLineIds;
        }

        for (String parameterValue : parameters) {
            if (String.isBlank(parameterValue)) {
                continue;
            }

            try {
                serviceOrderLineIds.add((Id) parameterValue.trim());
            } catch (Exception ex) {
                // Ignore malformed ids so the flow can continue with valid selected rows.
            }
        }
        return serviceOrderLineIds;
    }

    // Uses custom metadata when present, but falls back to the BBDev-safe default field list.
    private static String getVerifyReportFields() {
        try {
            List<SObject> settings = Database.query(
                'SELECT Fields__c FROM Service_Order_Verify_Report_Settings__mdt WHERE DeveloperName = \'Default\' LIMIT 1'
            );
            if (!settings.isEmpty()) {
                String configuredFields = (String) settings.get(0).get('Fields__c');
                if (!String.isBlank(configuredFields)) {
                    return configuredFields;
                }
            }
        } catch (Exception ex) {
            // Use the default field list if the metadata type or record is unavailable.
        }
        return DEFAULT_VERIFY_REPORT_FIELDS;
    }

    // Filters the configured field list down to valid Service Order Line field paths so stale metadata
    // does not cause the verify-report query to fail at runtime.
    private static List<String> getValidVerifyReportFields(String fieldsString) {
        List<String> validFields = new List<String>();
        Set<String> seenFields = new Set<String>();
        if (String.isBlank(fieldsString)) {
            return validFields;
        }

        for (String fieldPath : fieldsString.split(',')) {
            String trimmedFieldPath = fieldPath == null ? null : fieldPath.trim();
            if (String.isBlank(trimmedFieldPath)) {
                continue;
            }

            String normalizedFieldPath = trimmedFieldPath.toLowerCase();
            if (seenFields.contains(normalizedFieldPath)) {
                continue;
            }

            if (isValidFieldPath(Service_Order_Line__c.SObjectType, trimmedFieldPath)) {
                validFields.add(trimmedFieldPath);
                seenFields.add(normalizedFieldPath);
            }
        }
        return validFields;
    }

    // Validates relationship paths like Z_Location__r.Full_Address__c before they are used in SOQL.
    private static Boolean isValidFieldPath(Schema.SObjectType rootType, String fieldPath) {
        if (!rootType.getDescribe().isAccessible()) {
            return false;
        }

        Schema.SObjectType currentType = rootType;
        List<String> fieldSegments = new List<String>(fieldPath.split('\\.'));

        for (Integer i = 0; i < fieldSegments.size(); i++) {
            String fieldSegment = fieldSegments.get(i).trim();
            if (String.isBlank(fieldSegment)) {
                return false;
            }

            Map<String, Schema.SObjectField> fieldMap = getFieldMap(currentType);
            if (!fieldMap.containsKey(fieldSegment)) {
                return false;
            }

            Schema.DescribeFieldResult fieldDescribe = fieldMap.get(fieldSegment).getDescribe();
            if (!fieldDescribe.isAccessible()) {
                return false;
            }

            if (i == fieldSegments.size() - 1) {
                return true;
            }

            List<Schema.SObjectType> referenceTypes = fieldDescribe.getReferenceTo();
            if (referenceTypes.isEmpty()) {
                return false;
            }
            currentType = referenceTypes.get(0);
            if (!currentType.getDescribe().isAccessible()) {
                return false;
            }
        }

        return false;
    }

    private static Boolean hasGenerateVerifyReportAccess() {
        return Service_Order_Line__c.SObjectType.getDescribe().isAccessible()
            && getFieldMap(Service_Order_Line__c.SObjectType).containsKey('Service_Order__c')
            && getFieldMap(Service_Order_Line__c.SObjectType).get('Service_Order__c').getDescribe().isAccessible()
            && ContentVersion.SObjectType.getDescribe().isCreateable()
            && ContentDocumentLink.SObjectType.getDescribe().isCreateable();
    }

    // Describe results are reused heavily during validation and CSV generation, so cache them per type.
    private static Map<String, Schema.SObjectField> getFieldMap(Schema.SObjectType objectType) {
        String typeName = objectType.getDescribe().getName();
        if (!fieldMapCacheByTypeName.containsKey(typeName)) {
            fieldMapCacheByTypeName.put(typeName, objectType.getDescribe().fields.getMap());
        }
        return fieldMapCacheByTypeName.get(typeName);
    }

    // Finds the parent Service Order once so the generated file can be linked back to it.
    private static Id getParentServiceOrderId(Id serviceOrderLineId) {
        List<Service_Order_Line__c> lines = [
            SELECT Service_Order__c
            FROM Service_Order_Line__c
            WHERE Id = :serviceOrderLineId
            LIMIT 1
        ];
        return lines.isEmpty() ? null : lines.get(0).Service_Order__c;
    }

    // Builds a CSV with field labels on the first row and selected Service Order Line values after that.
    private static String generateCsv(List<String> fields, List<Service_Order_Line__c> serviceOrderLines) {
        List<String> csvRows = new List<String>();
        String headerRow = buildCsvHeader(fields, serviceOrderLines.get(0));

        for (Service_Order_Line__c line : serviceOrderLines) {
            List<String> csvLine = new List<String>();
            for (String field : fields) {
                csvLine.add(escapeCsvValue(resolveCsvValue(line, field)));
            }
            csvRows.add(String.join(csvLine, ','));
        }

        return headerRow + '\r\n' + String.join(csvRows, '\r\n') + '\r\n';
    }

    private static String buildCsvHeader(List<String> fields, Service_Order_Line__c sampleLine) {
        List<String> csvLabelLine = new List<String>();
        for (String field : fields) {
            csvLabelLine.add(resolveCsvHeader(sampleLine, field));
        }
        return String.join(csvLabelLine, ',');
    }

    private static String resolveCsvHeader(SObject rootRecord, String fieldPath) {
        List<String> path = new List<String>(fieldPath.split('\\.'));
        SObject currentRecord = rootRecord;
        Schema.SObjectType currentType = rootRecord.getSObjectType();
        String fieldLabelPrefix = '';

        while (path.size() > 1) {
            String relationshipSegment = path.remove(0);
            currentRecord = currentRecord == null ? null : currentRecord.getSObject(relationshipSegment);
            Schema.SObjectField relationshipField = getFieldMap(currentType).get(relationshipSegment);
            if (relationshipField == null) {
                return fieldPath;
            }

            List<Schema.SObjectType> referenceTypes = relationshipField.getDescribe().getReferenceTo();
            if (referenceTypes.isEmpty()) {
                return fieldPath;
            }

            currentType = referenceTypes.get(0);
            if (currentRecord != null) {
                fieldLabelPrefix += currentType.getDescribe().getLabel() + ':';
            }
        }

        Schema.SObjectField leafField = getFieldMap(currentType).get(path.get(0));
        if (leafField == null) {
            return fieldPath;
        }

        String fieldLabel = leafField.getDescribe().getLabel();
        if (fieldLabel == 'Created Date') {
            fieldLabel = 'Date';
        }
        return fieldLabelPrefix + fieldLabel;
    }

    private static String resolveCsvValue(SObject rootRecord, String fieldPath) {
        List<String> path = new List<String>(fieldPath.split('\\.'));
        SObject currentRecord = rootRecord;

        while (path.size() > 1 && currentRecord != null) {
            currentRecord = currentRecord.getSObject(path.remove(0));
        }

        if (currentRecord == null) {
            return '';
        }

        Object rawValue = currentRecord.get(path.get(0));
        if (rawValue == null) {
            return '';
        }

        if (fieldPath.toLowerCase() == 'createddate' && rawValue instanceof Datetime) {
            return ((Datetime) rawValue).format('yyyy-MM-dd');
        }

        return String.valueOf(rawValue);
    }

    private static String escapeCsvValue(String value) {
        if (value == null) {
            return '';
        }

        if (value.contains('"')) {
            value = value.replaceAll('"', '""');
        }
        if (value.contains(',') || value.contains('"')) {
            return '"' + value + '"';
        }
        return value;
    }

    // Stores generated CSV output as a Salesforce File.
    private static ContentVersion createFile(String versionData, String title) {
        ContentVersion contentVersion = new ContentVersion();
        contentVersion.ContentLocation = 'S';
        contentVersion.Title = title;
        contentVersion.PathOnClient = title;
        contentVersion.VersionData = Blob.valueOf(versionData);
        insert contentVersion;
        return contentVersion;
    }
}