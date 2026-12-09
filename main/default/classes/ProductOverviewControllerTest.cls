@IsTest
private class ProductOverviewControllerTest {
    @IsTest
    static void defaultsOnlyNullQuantitiesToZero() {
        System.assertEquals(0, ProductOverviewController.defaultToZero(null));
        System.assertEquals(0, ProductOverviewController.defaultToZero(0));
        System.assertEquals(12.75, ProductOverviewController.defaultToZero(12.75));
        System.assertEquals(-2, ProductOverviewController.defaultToZero(-2));
    }

    @IsTest
    static void rejectsMissingProductId() {
        Boolean rejected = false;

        Test.startTest();
        try {
            ProductOverviewController.getProductOverview(null);
        } catch (AuraHandledException expected) {
            rejected = true;
        }
        Test.stopTest();

        System.assert(rejected, 'A missing product Id must be rejected.');
    }

    @IsTest
    static void returnsProductDetailsWithoutInventoryOrOrders() {
        Product2 product = createProduct('Overview product', 125.50);
        product = [
            SELECT Id, Name, ProductCode, StockKeepingUnit, Average_Cost__c,
                   IsActive, Axolt__Preview_Image__c
            FROM Product2 WHERE Id = :product.Id
        ];

        Test.startTest();
        ProductOverviewController.ProductOverviewWrapper result =
            ProductOverviewController.getProductOverview(product.Id);
        Test.stopTest();

        System.assertEquals(product.Id, result.product.id);
        System.assertEquals(product.Name, result.product.name);
        System.assertEquals(product.ProductCode, result.product.productCode);
        System.assertEquals(product.StockKeepingUnit, result.product.sku);
        System.assertEquals(125.50, result.product.averageCost, 'Average Cost must be returned.');
        System.assertEquals(product.IsActive, result.product.isActive);
        System.assertEquals(product.Axolt__Preview_Image__c, result.product.previewImage);
        System.assertEquals(0, result.warehouseStocks.size());
        System.assertEquals(0, result.openPurchaseOrders.size());
    }

    @IsTest
    static void returnsInactiveProductWithBlankOptionalFields() {
        Product2 product = new Product2(Name = 'Inactive product', IsActive = false);
        insert product;

        Test.startTest();
        ProductOverviewController.ProductOverviewWrapper result =
            ProductOverviewController.getProductOverview(product.Id);
        Test.stopTest();

        System.assertEquals(false, result.product.isActive);
        System.assertEquals(null, result.product.productCode);
        System.assertEquals(null, result.product.sku);
        System.assertEquals(null, result.product.averageCost);
        System.assertEquals(0, result.warehouseStocks.size());
        System.assertEquals(0, result.openPurchaseOrders.size());
    }

    @IsTest
    static void aggregatesStockAndExcludesIneligibleInventory() {
        Product2 product = createProduct('Inventory product', 0);
        Product2 otherProduct = createProduct('Other inventory product', 10);
        Axolt__Site__c firstWarehouse = new Axolt__Site__c(Name = 'Overview warehouse A');
        Axolt__Site__c secondWarehouse = new Axolt__Site__c(Name = 'Overview warehouse B');
        insert new List<Axolt__Site__c>{ firstWarehouse, secondWarehouse };

        insert new List<Axolt__Inventory_Stock__c>{
            stock(product.Id, firstWarehouse.Id, 'Available lot A', 12, true),
            stock(product.Id, firstWarehouse.Id, 'Available lot B', 8, true),
            stock(product.Id, secondWarehouse.Id, 'Available lot C', 5, true),
            stock(product.Id, firstWarehouse.Id, 'Inactive lot', 100, false),
            stock(product.Id, firstWarehouse.Id, 'Empty lot', 0, true),
            stock(product.Id, firstWarehouse.Id, 'Serial Stock Holder', 100, true),
            stock(product.Id, firstWarehouse.Id, 'Awaiting Stock', 100, true),
            stock(otherProduct.Id, firstWarehouse.Id, 'Other product lot', 100, true)
        };

        Test.startTest();
        ProductOverviewController.ProductOverviewWrapper result =
            ProductOverviewController.getProductOverview(product.Id);
        Test.stopTest();

        System.assertEquals(0, result.product.averageCost, 'A zero cost must be preserved.');
        System.assertEquals(2, result.warehouseStocks.size());
        Map<Id, ProductOverviewController.WarehouseStockWrapper> byWarehouse =
            new Map<Id, ProductOverviewController.WarehouseStockWrapper>();
        for (ProductOverviewController.WarehouseStockWrapper warehouse : result.warehouseStocks) {
            byWarehouse.put(warehouse.warehouseId, warehouse);
        }
        System.assertEquals(firstWarehouse.Name, byWarehouse.get(firstWarehouse.Id).warehouseName);
        System.assertEquals(20, byWarehouse.get(firstWarehouse.Id).availableStock,
            'Only eligible lots for this product should be summed.');
        System.assertEquals(5, byWarehouse.get(secondWarehouse.Id).availableStock);
        System.assertEquals(0, byWarehouse.get(firstWarehouse.Id).reservedStock);
        System.assertEquals(0, byWarehouse.get(secondWarehouse.Id).reservedStock);
        System.assertEquals(0, byWarehouse.get(firstWarehouse.Id).totalStock);
        System.assertEquals(0, byWarehouse.get(secondWarehouse.Id).totalStock);
    }

    @IsTest
    static void groupsOpenOrdersAndReturnsSupplierDetails() {
        Product2 product = createProduct('Purchase order product', 50);
        Product2 otherProduct = createProduct('Other order product', 75);
        Account vendor = new Account(Name = 'Overview supplier');
        insert vendor;
        Axolt__Site__c warehouse = new Axolt__Site__c(Name = 'Order warehouse');
        insert warehouse;
        Axolt__Distribution_Channel__c channel = new Axolt__Distribution_Channel__c(
            Name = 'Overview channel', Axolt__Site__c = warehouse.Id
        );
        Axolt__Distribution_Channel__c channelWithoutSite =
            new Axolt__Distribution_Channel__c(Name = 'Overview channel without site');
        insert new List<Axolt__Distribution_Channel__c>{ channel, channelWithoutSite };

        Date earlyDate = Date.today().addDays(5);
        Axolt__PO__c earlyOrder = purchaseOrder(channel.Id, vendor.Id, earlyDate);
        Axolt__PO__c laterOrder = purchaseOrder(channel.Id, vendor.Id, earlyDate.addDays(10));
        Axolt__PO__c unassignedOrder = purchaseOrder(null, null, null);
        Axolt__PO__c orderWithoutSite = purchaseOrder(channelWithoutSite.Id, null, null);
        insert new List<Axolt__PO__c>{ earlyOrder, laterOrder, unassignedOrder, orderWithoutSite };

        insert new List<Axolt__Purchase_Line_Items__c>{
            orderLine(product.Id, earlyOrder.Id, 10, 3),
            orderLine(product.Id, earlyOrder.Id, 4, 1),
            orderLine(product.Id, laterOrder.Id, 6, 2),
            orderLine(product.Id, unassignedOrder.Id, 5, null),
            orderLine(product.Id, orderWithoutSite.Id, 3, 1),
            orderLine(product.Id, earlyOrder.Id, 4, 4),
            orderLine(product.Id, earlyOrder.Id, 0, 0),
            orderLine(otherProduct.Id, earlyOrder.Id, 100, 0)
        };

        Test.startTest();
        ProductOverviewController.ProductOverviewWrapper result =
            ProductOverviewController.getProductOverview(product.Id);
        Test.stopTest();

        System.assertEquals(3, result.openPurchaseOrders.size(),
            'Group by channel, including a null channel and a channel without a site.');
        Integer namedGroups = 0;
        Integer unassignedGroups = 0;
        Integer returnedLines = 0;
        Decimal pendingTotal = 0;
        Map<Id, Axolt__PO__c> orders = new Map<Id, Axolt__PO__c>([
            SELECT Id, Name, Axolt__Expected_Date__c, Axolt__Status__c
            FROM Axolt__PO__c
        ]);

        for (ProductOverviewController.PurchaseOrderGroupWrapper poGroup : result.openPurchaseOrders) {
            pendingTotal += poGroup.totalPendingQuantity;
            returnedLines += poGroup.purchaseOrders.size();
            if (poGroup.warehouseName == warehouse.Name) {
                namedGroups++;
                System.assertEquals(14, poGroup.totalPendingQuantity);
                System.assertEquals(3, poGroup.purchaseOrders.size());
                System.assertEquals(earlyOrder.Id, poGroup.purchaseOrders[0].id,
                    'Earlier expected dates must be returned first.');
                System.assertEquals(laterOrder.Id, poGroup.purchaseOrders[2].id);
                for (ProductOverviewController.PurchaseOrderWrapper po : poGroup.purchaseOrders) {
                    System.assertEquals(vendor.Name, po.supplierName);
                    System.assertEquals(orders.get(po.id).Name, po.poNumber);
                    System.assertEquals(orders.get(po.id).Axolt__Expected_Date__c, po.expectedDate);
                    System.assertEquals(orders.get(po.id).Axolt__Status__c, po.status);
                    System.assertEquals(po.orderedQuantity - po.receivedQuantity, po.remainingQuantity);
                }
            } else {
                unassignedGroups++;
                System.assertEquals('Unassigned', poGroup.warehouseName);
                System.assertEquals(1, poGroup.purchaseOrders.size());
                ProductOverviewController.PurchaseOrderWrapper po = poGroup.purchaseOrders[0];
                System.assertEquals(null, po.supplierName);
                System.assertEquals(null, po.expectedDate);
                if (po.id == unassignedOrder.Id) {
                    System.assertEquals(5, poGroup.totalPendingQuantity);
                    System.assertEquals(5, po.orderedQuantity);
                    System.assertEquals(0, po.receivedQuantity, 'Blank received quantities default to zero.');
                } else {
                    System.assertEquals(orderWithoutSite.Id, po.id);
                    System.assertEquals(2, poGroup.totalPendingQuantity);
                }
            }
        }
        System.assertEquals(1, namedGroups);
        System.assertEquals(2, unassignedGroups);
        System.assertEquals(5, returnedLines, 'Fulfilled lines and other products must be excluded.');
        System.assertEquals(21, pendingTotal);
    }

    private static Product2 createProduct(String name, Decimal averageCost) {
        Product2 product = new Product2(
            Name = name, ProductCode = 'OVERVIEW-' + name, StockKeepingUnit = 'OV-' + name,
            IsActive = true, Average_Cost__c = averageCost
        );
        insert product;
        return product;
    }

    private static Axolt__Inventory_Stock__c stock(
        Id productId, Id warehouseId, String name, Decimal quantity, Boolean active
    ) {
        // Available stock is a formula; this writable input supplies stock without receipt records.
        return new Axolt__Inventory_Stock__c(
            Name = name, Axolt__Product__c = productId, Axolt__Warehouse__c = warehouseId,
            Axolt__Active__c = active, Axolt__Number_of_Items_to_Resell__c = quantity
        );
    }

    private static Axolt__PO__c purchaseOrder(Id channelId, Id vendorId, Date expectedDate) {
        return new Axolt__PO__c(
            Axolt__Distribution_Channel__c = channelId, Axolt__Vendor__c = vendorId,
            Axolt__Expected_Date__c = expectedDate, Axolt__Status__c = 'Draft'
        );
    }

    private static Axolt__Purchase_Line_Items__c orderLine(
        Id productId, Id orderId, Decimal ordered, Decimal received
    ) {
        return new Axolt__Purchase_Line_Items__c(
            Axolt__Product__c = productId, Axolt__Purchase_Orders__c = orderId,
            Axolt__Quantity__c = ordered, Axolt__Quantity_Received__c = received
        );
    }
}