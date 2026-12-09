

public with sharing class InventoryReportController {

    public class InventoryWrapper {
        @AuraEnabled public String productName;
        @AuraEnabled public String productSku;
        @AuraEnabled public String warehouseName;
        @AuraEnabled public Decimal stockQuantity;
    }

    // 1. Fetch Data (No changes needed here)
    @AuraEnabled(cacheable=true)
    public static List<InventoryWrapper> getInventoryData(Date startDate, Date endDate) {
        String query = 'SELECT Axolt__Product__r.Name pName, Axolt__Product__r.StockKeepingUnit pSku, ' +
                       'Axolt__Warehouse__r.Name wName, SUM(Axolt__Number_of_Item_In_Stock__c) totalStock ' +
                       'FROM Axolt__Inventory_Stock__c ' + 
                       'WHERE Axolt__Product__r.StockKeepingUnit != NULL ';

        if (startDate != null) {
            query += ' AND LastModifiedDate >= :startDate ';
        }
        if (endDate != null) {
            Date endDatePlusOne = endDate.addDays(1);
            query += ' AND LastModifiedDate < :endDatePlusOne ';
        }

        query += ' GROUP BY Axolt__Product__r.Name, Axolt__Product__r.StockKeepingUnit, Axolt__Warehouse__r.Name LIMIT 2000';

        List<AggregateResult> results = Database.query(query);
        List<InventoryWrapper> wrappers = new List<InventoryWrapper>();

        for (AggregateResult ar : results) {
            InventoryWrapper iw = new InventoryWrapper();
            iw.productName = (String)ar.get('pName');
            iw.productSku = (String)ar.get('pSku');
            iw.warehouseName = (String)ar.get('wName');
            iw.stockQuantity = (Decimal)ar.get('totalStock');
            wrappers.add(iw);
        }

        return wrappers;
    }

    // 2. Generate CSV Content (UPDATED for Serial Number)
    @AuraEnabled
    public static String getCSVContent(Date startDate, Date endDate) {
        List<InventoryWrapper> data = getInventoryData(startDate, endDate);
        
        // Update Header to include "S.No"
        String csvHeader = 'S.No, Product Name, SKU, Warehouse, Total Stock Quantity\n';
        String csvBody = '';
        
        // Initialize Counter
        Integer counter = 1;

        for(InventoryWrapper row : data) {
            String line = '"' + counter + '",' + // Add the counter here
                          '"' + (row.productName != null ? row.productName.escapeCsv() : '') + '",' +
                          '"' + (row.productSku != null ? row.productSku.escapeCsv() : '') + '",' +
                          '"' + (row.warehouseName != null ? row.warehouseName.escapeCsv() : '') + '",' +
                          '"' + (row.stockQuantity != null ? row.stockQuantity : 0) + '"\n';
            csvBody += line;
            
            // Increment for next row
            counter++;
        }
        return csvHeader + csvBody;
    }

    // 3. Send Email (No changes needed, it calls getCSVContent internally)
    @AuraEnabled
    public static String sendReportEmail(String targetEmail, Date startDate, Date endDate) {
        try {
            String csvData = getCSVContent(startDate, endDate);
            
            Messaging.EmailFileAttachment csvAttc = new Messaging.EmailFileAttachment();
            blob csvBlob = Blob.valueOf(csvData);
            csvAttc.setFileName('Inventory_Report.csv');
            csvAttc.setBody(csvBlob);

            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            email.setToAddresses(new String[] {targetEmail});
            email.setSubject('Inventory Report');
            email.setPlainTextBody('Please find attached the inventory report.');
            email.setFileAttachments(new Messaging.EmailFileAttachment[]{csvAttc});

            Messaging.sendEmail(new Messaging.SingleEmailMessage[] {email});
            return 'Success';
        } catch (Exception e) {
            throw new AuraHandledException(e.getMessage());
        }
    }
}