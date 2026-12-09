public with sharing class ProductStockController {

    @AuraEnabled(cacheable=true)
    public static List<Map<String, String>> getProductWarehouses(Id productId) {
        List<Map<String, String>> options = new List<Map<String, String>>();
        try{
            options.add(new Map<String, String>{'label' => 'All Warehouses', 'value' => 'All'});
            List<AggregateResult> results = [
                SELECT Axolt__Warehouse__c, Axolt__Warehouse__r.Name 
                FROM Axolt__Inventory_Stock__c 
                WHERE Axolt__Product__c = :productId 
                AND Axolt__Warehouse__c != null
                GROUP BY Axolt__Warehouse__c, Axolt__Warehouse__r.Name
                ORDER BY Axolt__Warehouse__r.Name ASC
            ];

            for (AggregateResult ar : results) {
                options.add(new Map<String, String>{
                    'label' => (String)ar.get('Name'),
                    'value' => (String)ar.get('Axolt__Warehouse__c')
                });
            }
            return options;
        }catch(Exception ex){
            System.debug('Error in getProductWarehouses: ' + ex.getMessage());
            throw new AuraHandledException('An error occurred while fetching warehouses. Please try again later.');
        }
    }
    
    public class OutwardWrapper {
        @AuraEnabled public List<Map<String, Object>> data;
        @AuraEnabled public Integer totalRecords;
        @AuraEnabled public Decimal totalQty;
        public OutwardWrapper() {
            data = new List<Map<String, Object>>();
            totalRecords = 0;
            totalQty = 0;
        }
    }

    @AuraEnabled(cacheable=true)
    public static OutwardWrapper getCategorizedOutwards(Id productId,Integer pageSize, Integer pageNumber, String typeFilter, Date startDate, Date endDate, String searchTerm, String warehouseId) {

        OutwardWrapper wrapper = new OutwardWrapper();
        try{
            Integer offset = (pageNumber - 1) * pageSize;
            String searchKey = '%' + searchTerm + '%';
            String whereClause = 'WHERE Axolt__Site_Product_Service_Inventory_Stock__r.Axolt__Product__c = :productId ';

            if(typeFilter != 'All') {
                if(typeFilter == 'Order') whereClause += 'AND Axolt__Order__c != null ';
                else if(typeFilter == 'Transfer') whereClause += 'AND Axolt__Transfer_Order__c != null ';
                else if(typeFilter == 'Stock Take') whereClause += 'AND Axolt__Stock_Take_Line_Item__c != null ';
            }
            if(startDate != null) whereClause += 'AND CreatedDate >= :startDate ';
            if(endDate != null) whereClause += 'AND CreatedDate <= :endDate ';
            if(String.isNotBlank(searchTerm)) {
                whereClause += 'AND (Axolt__Order__r.OrderNumber LIKE :searchKey OR Axolt__Site_Product_Service_Inventory_Stock__r.Axolt__Warehouse__r.Name LIKE :searchKey) ';
            }
            if(String.isNotBlank(warehouseId) && warehouseId != 'All') {
                whereClause += 'AND Axolt__Site_Product_Service_Inventory_Stock__r.Axolt__Warehouse__c = :warehouseId ';
            }

            AggregateResult agg = Database.query('SELECT COUNT(Id) cnt, SUM(Axolt__Quantity__c) qty FROM Axolt__Stock_Outward_Line_Item__c ' + whereClause);
            wrapper.totalRecords = (Integer)agg.get('cnt');
            wrapper.totalQty = (Decimal)agg.get('qty');

            // 2. Get Paged Records
            String query = 'SELECT Id, Name, CreatedDate, Axolt__Quantity__c, ' +
                        'Axolt__Site_Product_Service_Inventory_Stock__c, Axolt__Site_Product_Service_Inventory_Stock__r.Name, ' +
                        'Axolt__Site_Product_Service_Inventory_Stock__r.Axolt__Warehouse__r.Name, ' +
                        'Axolt__Logistic_Line_Item__c, Axolt__Logistic_Line_Item__r.Name, ' +
                        'Axolt__Order__c, Axolt__Order__r.OrderNumber, Axolt__Order__r.Axolt__Contact__c,'+
                		'Axolt__Order__r.Axolt__Contact__r.Name, Axolt__Order__r.Axolt__Contact__r.Email, ' +
                		'Axolt__Order__r.Axolt__Ship_To_Address__c, Axolt__Order__r.Axolt__Ship_To_Address__r.Name, '+
                        'Axolt__Stock_Take_Line_Item__r.Axolt__Stock_Take__r.Name, ' +
                        'Axolt__Transfer_Order__c, Axolt__Transfer_Order__r.Name ' +
                        'FROM Axolt__Stock_Outward_Line_Item__c ' + whereClause + 
                        'ORDER BY CreatedDate DESC LIMIT :pageSize OFFSET :offset';
            
            List<Axolt__Stock_Outward_Line_Item__c> records = Database.query(query);

            List<Map<String, Object>> dataList = new List<Map<String, Object>>();
            for(Axolt__Stock_Outward_Line_Item__c item : records) {
                Map<String, Object> row = new Map<String, Object>();
                row.put('Id', item.Id);
                row.put('StockOutwardId', '/' + item.Id);
                row.put('Name', item.Name);
                row.put('Date', item.CreatedDate);
                row.put('StockOutwardName', item.Name); 
                row.put('Qty', item.Axolt__Quantity__c != null ? item.Axolt__Quantity__c : 0);
                row.put('Warehouse', (item.Axolt__Site_Product_Service_Inventory_Stock__r != null && 
                                item.Axolt__Site_Product_Service_Inventory_Stock__r.Axolt__Warehouse__r != null) 
                                ? item.Axolt__Site_Product_Service_Inventory_Stock__r.Axolt__Warehouse__r.Name : 'Unknown');
                row.put('StockName', item.Axolt__Site_Product_Service_Inventory_Stock__r != null ? item.Axolt__Site_Product_Service_Inventory_Stock__r.Name : 'Link');
                row.put('StockId', item.Axolt__Site_Product_Service_Inventory_Stock__c != null ? '/' + item.Axolt__Site_Product_Service_Inventory_Stock__c : null);
                
                // Logic to determine Movement Category and Reference Link
                if (item.Axolt__Order__c != null) {
                    row.put('Type', 'Order');
                    row.put('RefName', item.Axolt__Order__r.OrderNumber);
                    row.put('RefId', '/' + item.Axolt__Order__c);
                    if (item.Axolt__Order__r.Axolt__Contact__c != null) {
                        row.put('CustomerName', item.Axolt__Order__r.Axolt__Contact__r.Name);
                        row.put('CustomerEmail', item.Axolt__Order__r.Axolt__Contact__r.Email);
                        row.put('CustomerId', '/' + item.Axolt__Order__r.Axolt__Contact__c);
                    } else {
                        row.put('CustomerName', '');
                    }
                    if (item.Axolt__Order__r.Axolt__Ship_To_Address__c != null) {
                        row.put('ShipToName', item.Axolt__Order__r.Axolt__Ship_To_Address__r.Name);
                        row.put('ShipToId', '/' + item.Axolt__Order__r.Axolt__Ship_To_Address__c);
                    } else {
                        row.put('ShipToName', '');
                    }
                } else if (item.Axolt__Transfer_Order__c != null && item.Axolt__Transfer_Order__r != null) {
                    row.put('Type', 'Transfer');
                    row.put('RefName', item.Axolt__Transfer_Order__r.Name);
                    row.put('RefId', '/' + item.Axolt__Transfer_Order__c);
                } else if (item.Axolt__Stock_Take_Line_Item__c != null) {
                    row.put('Type', 'Stock Take');
                    row.put('RefName', item.Axolt__Stock_Take_Line_Item__r.Axolt__Stock_Take__r.Name);
                    row.put('RefId', '/' + item.Axolt__Stock_Take_Line_Item__r.Axolt__Stock_Take__c);
                } else {
                    row.put('Type', 'Other');
                }

                // Logistic Info (Available for Orders/Transfers)
                row.put('LogName', item.Axolt__Logistic_Line_Item__c!=null && item.Axolt__Logistic_Line_Item__r!=null ? item.Axolt__Logistic_Line_Item__r.Name : 'N/A');
                row.put('LogId', item.Axolt__Logistic_Line_Item__c!=null ? '/' + item.Axolt__Logistic_Line_Item__c : null);
                
                dataList.add(row);
            }
            wrapper.data = dataList;
            return wrapper;
        }catch(Exception ex){
            System.debug('Error in getCategorizedOutwards: ' + ex.getMessage());
            throw new AuraHandledException('An error occurred while fetching data. Please try again later.');
        }
    }
}