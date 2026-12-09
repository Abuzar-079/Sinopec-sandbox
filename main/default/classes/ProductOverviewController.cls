public with sharing class ProductOverviewController {

    @AuraEnabled(cacheable=true)
    public static ProductOverviewWrapper getProductOverview(Id productId) {

        if (productId == null) {
            throw new AuraHandledException('Product Id is required.');
        }

        ProductOverviewWrapper response = new ProductOverviewWrapper();

        Product2 product = [
            SELECT Id,
                   Name,
                   ProductCode,
                   StockKeepingUnit,
                   Average_Cost__c,
                   IsActive,
                   Axolt__Preview_Image__c
            FROM Product2
            WHERE Id = :productId
            LIMIT 1
        ];

        response.product = new ProductWrapper();
        response.product.id = product.Id;
        response.product.name = product.Name;
        response.product.productCode = product.ProductCode;
        response.product.sku = product.StockKeepingUnit;
        response.product.averageCost = product.Average_Cost__c;
        response.product.isActive = product.IsActive;
        response.product.previewImage = product.Axolt__Preview_Image__c;

        response.warehouseStocks = getWarehouseStocks(productId);

        // -----------------------------------------------------
        // PURCHASE ORDERS
        // -----------------------------------------------------

        response.openPurchaseOrders = getOpenPurchaseOrders(productId);

        return response;
    }


    // =========================================================
    // INVENTORY BY WAREHOUSE
    // =========================================================

    private static List<WarehouseStockWrapper> getWarehouseStocks(
        Id productId
    ) {

        List<WarehouseStockWrapper> result =
            new List<WarehouseStockWrapper>();

        List<Axolt__Inventory_Stock__c> inventoryStocks = [
            SELECT Id,
                   Axolt__Product__c,

                   Axolt__Warehouse__c,
                   Axolt__Warehouse__r.Name,

                   Axolt__Number_of_Item_In_Stock__c,
                   Axolt__No_of_Items_Reserved__c

            FROM Axolt__Inventory_Stock__c

            WHERE Axolt__Product__c = :productId
            AND Axolt__Active__c = true AND Name!= 'Serial Stock Holder' AND Name!= 'Awaiting Stock' AND Axolt__Warehouse__c != null AND Axolt__Number_of_Item_In_Stock__c != null AND Axolt__Number_of_Item_In_Stock__c > 0

            ORDER BY Axolt__Warehouse__r.Name
        ];

        Map<Id, WarehouseStockWrapper> warehouseMap =
            new Map<Id, WarehouseStockWrapper>();


        for (Axolt__Inventory_Stock__c inventory : inventoryStocks) {

            Id warehouseId = inventory.Axolt__Warehouse__c;


            if (!warehouseMap.containsKey(warehouseId)) {

                WarehouseStockWrapper warehouse =
                    new WarehouseStockWrapper();

                warehouse.warehouseId = warehouseId;

                warehouse.warehouseName =
                    inventory.Axolt__Warehouse__r.Name;

                warehouse.totalStock = 0;
                warehouse.reservedStock = 0;
                warehouse.availableStock = 0;

                warehouseMap.put(warehouseId, warehouse);
            }


            WarehouseStockWrapper warehouse =
                warehouseMap.get(warehouseId);


            Decimal stock = defaultToZero(inventory.Axolt__Number_of_Item_In_Stock__c);

            Decimal reserved = defaultToZero(inventory.Axolt__No_of_Items_Reserved__c);

            warehouse.availableStock += stock;

            warehouse.reservedStock += reserved;
        }


        result.addAll(warehouseMap.values());

        return result;
    }private static List<PurchaseOrderGroupWrapper> getOpenPurchaseOrders(
    Id productId
) {

    List<PurchaseOrderGroupWrapper> result =
        new List<PurchaseOrderGroupWrapper>();


    // =========================================================
    // GET OPEN PURCHASE ORDER LINES
    // =========================================================

    List<Axolt__Purchase_Line_Items__c> poLines = [

        SELECT Id,

               Axolt__Product__c,

               Axolt__Purchase_Orders__c,
               Axolt__Purchase_Orders__r.Name,

               Axolt__Quantity__c,
               Axolt__Quantity_Received__c,
               Axolt__Remaining_Quantity__c,

               Axolt__Purchase_Orders__r.Axolt__Vendor__c,
               Axolt__Purchase_Orders__r.Axolt__Vendor__r.Name,

               Axolt__Purchase_Orders__r.Axolt__Expected_Date__c,
               Axolt__Purchase_Orders__r.Axolt__Status__c,

               Axolt__Purchase_Orders__r.Axolt__Distribution_Channel__c,

               Axolt__Purchase_Orders__r.Axolt__Distribution_Channel__r.Axolt__Site__r.Name

        FROM Axolt__Purchase_Line_Items__c

        WHERE Axolt__Product__c = :productId
        AND Axolt__Purchase_Orders__c != null
        AND Axolt__Remaining_Quantity__c > 0

        ORDER BY Axolt__Purchase_Orders__r.Axolt__Distribution_Channel__c ASC,
                 Axolt__Purchase_Orders__r.Axolt__Expected_Date__c ASC
    ];


    // =========================================================
    // GROUP BY DISTRIBUTION CHANNEL
    // =========================================================

    Map<Id, PurchaseOrderGroupWrapper> groupMap =
        new Map<Id, PurchaseOrderGroupWrapper>();


    // =========================================================
    // PROCESS PO LINES
    // =========================================================

    for (
        Axolt__Purchase_Line_Items__c line :
        poLines
    ) {

        // -----------------------------------------------------
        // Distribution Channel Id
        // -----------------------------------------------------

        Id distributionChannelId =
            line.Axolt__Purchase_Orders__r
                .Axolt__Distribution_Channel__c;


        // -----------------------------------------------------
        // Get Warehouse Name
        //
        // Distribution Channel
        //       ↓
        // Site
        //       ↓
        // Name
        // -----------------------------------------------------

        String warehouseName;


        if (
            line.Axolt__Purchase_Orders__r.Axolt__Distribution_Channel__r != null
            &&
            line.Axolt__Purchase_Orders__r.Axolt__Distribution_Channel__r.Axolt__Site__r != null
        ) {

            warehouseName =
                line.Axolt__Purchase_Orders__r
                    .Axolt__Distribution_Channel__r
                    .Axolt__Site__r
                    .Name;
        }


        if (String.isBlank(warehouseName)) {
            warehouseName = 'Unassigned';
        }


        // =====================================================
        // CREATE WAREHOUSE GROUP
        // =====================================================

        if (!groupMap.containsKey(distributionChannelId)) {

            PurchaseOrderGroupWrapper poGroup =
                new PurchaseOrderGroupWrapper();

            poGroup.warehouseName =
                warehouseName;

            poGroup.totalPendingQuantity =
                0;

            poGroup.purchaseOrders =
                new List<PurchaseOrderWrapper>();


            groupMap.put(
                distributionChannelId,
                poGroup
            );
        }


        // =====================================================
        // GET EXISTING GROUP
        // =====================================================

        PurchaseOrderGroupWrapper poGroup =
            groupMap.get(distributionChannelId);


        // =====================================================
        // REMAINING QUANTITY
        // =====================================================

        Decimal remainingQuantity = defaultToZero(line.Axolt__Remaining_Quantity__c);


        // =====================================================
        // ADD REMAINING QUANTITY TO WAREHOUSE TOTAL
        // =====================================================

        poGroup.totalPendingQuantity +=
            remainingQuantity;


        // =====================================================
        // CREATE PURCHASE ORDER WRAPPER
        // =====================================================

        PurchaseOrderWrapper po =
            new PurchaseOrderWrapper();


        // -----------------------------------------------------
        // PO ID
        // -----------------------------------------------------

        po.id =
            line.Axolt__Purchase_Orders__c;


        // -----------------------------------------------------
        // PO NUMBER
        // -----------------------------------------------------

        po.poNumber =
            line.Axolt__Purchase_Orders__r.Name;


        // -----------------------------------------------------
        // ORDERED QUANTITY
        // -----------------------------------------------------

        po.orderedQuantity = defaultToZero(line.Axolt__Quantity__c);


        // -----------------------------------------------------
        // RECEIVED QUANTITY
        // -----------------------------------------------------

        po.receivedQuantity = defaultToZero(line.Axolt__Quantity_Received__c);


        // -----------------------------------------------------
        // REMAINING QUANTITY
        //
        // Taken directly from Axolt field
        // -----------------------------------------------------

        po.remainingQuantity =
            remainingQuantity;


        // -----------------------------------------------------
        // VENDOR
        // -----------------------------------------------------

        if (
            line.Axolt__Purchase_Orders__r.Axolt__Vendor__r != null
        ) {

            po.supplierName =
                line.Axolt__Purchase_Orders__r
                    .Axolt__Vendor__r
                    .Name;
        }


        // -----------------------------------------------------
        // EXPECTED DATE
        // -----------------------------------------------------

        po.expectedDate =
            line.Axolt__Purchase_Orders__r
                .Axolt__Expected_Date__c;


        // -----------------------------------------------------
        // STATUS
        // -----------------------------------------------------

        po.status =
            line.Axolt__Purchase_Orders__r
                .Axolt__Status__c;


        // =====================================================
        // ADD PO TO WAREHOUSE GROUP
        // =====================================================

        poGroup.purchaseOrders.add(po);
    }


    // =========================================================
    // CONVERT MAP TO LIST
    // =========================================================

    result.addAll(groupMap.values());


    return result;
}
    @TestVisible
    private static Decimal defaultToZero(Decimal value) {
        return value == null ? 0 : value;
    }

    // =========================================================
    // PRODUCT WRAPPER
    // =========================================================

    public class ProductWrapper {

        @AuraEnabled public Id id;
        @AuraEnabled public String name;
        @AuraEnabled public String productCode;
        @AuraEnabled public String sku;
        @AuraEnabled public Decimal averageCost;
        @AuraEnabled public Boolean isActive;
        @AuraEnabled public String previewImage;

    }


    // =========================================================
    // WAREHOUSE STOCK WRAPPER
    // =========================================================

    public class WarehouseStockWrapper {

        @AuraEnabled public Id warehouseId;
        @AuraEnabled public String warehouseName;

        @AuraEnabled public Decimal totalStock;
        @AuraEnabled public Decimal reservedStock;
        @AuraEnabled public Decimal availableStock;

    }


    // =========================================================
    // PURCHASE ORDER WRAPPER
    // =========================================================
        public class PurchaseOrderGroupWrapper {

            @AuraEnabled
            public String warehouseName;

            @AuraEnabled
            public Decimal totalPendingQuantity;

            @AuraEnabled
            public List<PurchaseOrderWrapper> purchaseOrders;
        }
    public class PurchaseOrderWrapper {

    @AuraEnabled
    public Id id;

    @AuraEnabled
    public String poNumber;

    @AuraEnabled
    public String supplierName;

    @AuraEnabled
    public Decimal orderedQuantity;

    @AuraEnabled
    public Decimal receivedQuantity;

    @AuraEnabled
    public Decimal remainingQuantity;

    @AuraEnabled
    public Date expectedDate;

    @AuraEnabled
    public String status;
}


    // =========================================================
    // MAIN RESPONSE WRAPPER
    // =========================================================

    public class ProductOverviewWrapper {

        @AuraEnabled public ProductWrapper product;

        @AuraEnabled
        public List<WarehouseStockWrapper> warehouseStocks;
        @AuraEnabled
        public List<PurchaseOrderGroupWrapper> openPurchaseOrders;

    }
}