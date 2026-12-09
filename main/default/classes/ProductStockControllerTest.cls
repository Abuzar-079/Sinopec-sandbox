@isTest
private class ProductStockControllerTest {

    @testSetup
    static void setupData() {
        Id stdPricebookId = Test.getStandardPricebookId();
        update new Pricebook2(Id = stdPricebookId, IsActive = true);

        Product2 prod = new Product2(
            Name = 'PS Product',
            ProductCode = 'PS-001',
            StockKeepingUnit = 'PS-SKU-001',
            IsActive = true
        );
        insert prod;

        List<PricebookEntry> existingPbes = [
            SELECT Id, Product2Id
            FROM PricebookEntry
            WHERE Pricebook2Id = :stdPricebookId
            AND Product2Id IN :new Set<Id>{ prod.Id }
        ];
        if (existingPbes.isEmpty()) {
            insert new PricebookEntry(
                Pricebook2Id = stdPricebookId,
                Product2Id = prod.Id,
                UnitPrice = 100,
                IsActive = true
            );
        }

        Axolt__Site__c wh1 = new Axolt__Site__c(Name = 'Alpha Warehouse');
        Axolt__Site__c wh2 = new Axolt__Site__c(Name = 'Beta Warehouse');
        insert new List<Axolt__Site__c>{ wh1, wh2 };

        Axolt__Inventory_Stock__c stock1 = new Axolt__Inventory_Stock__c(
            Axolt__Product__c = prod.Id,
            Axolt__Warehouse__c = wh1.Id
        );
        Axolt__Inventory_Stock__c stock2 = new Axolt__Inventory_Stock__c(
            Axolt__Product__c = prod.Id,
            Axolt__Warehouse__c = wh2.Id
        );
        insert new List<Axolt__Inventory_Stock__c>{ stock1, stock2 };

        Account acc = new Account(Name = 'PS Account');
        insert acc;

        Contact con = new Contact(
            LastName = 'PS Contact',
            AccountId = acc.Id,
            Email = 'ps-contact@example.com'
        );
        insert con;

        Axolt__Address__c shipTo = new Axolt__Address__c(
            Name = 'PS Ship To',
            Axolt__Customer__c = acc.Id,
            Axolt__Address_Line1__c = '123 Test St',
            Axolt__City__c = 'Test City',
            Axolt__State__c = 'NY',
            Axolt__Postal_Code__c = '10001',
            Axolt__Active__c = true,
            Axolt__Is_Shipping_Address__c = true
        );
        insert shipTo;

        Order ordWithDetails = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Axolt__Contact__c = con.Id,
            Axolt__Ship_To_Address__c = shipTo.Id
        );
        Order ordWithoutDetails = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft'
        );
        insert new List<Order>{ ordWithDetails, ordWithoutDetails };

        Axolt__Transfer_Order__c transferOrder = new Axolt__Transfer_Order__c(Name = 'PS Transfer');
        insert transferOrder;

        Axolt__Stock_Take__c stockTake = new Axolt__Stock_Take__c(Name = 'PS Stock Take');
        insert stockTake;

        Axolt__Stock_Take_Line_Item__c stockTakeLine = new Axolt__Stock_Take_Line_Item__c(
            Axolt__Stock_Take__c = stockTake.Id,
            Axolt__Inventory_Stock__c = stock2.Id
        );
        insert stockTakeLine;

        Axolt__Logistic__c logistic = new Axolt__Logistic__c(Name = 'PS Logistic Header');
        insert logistic;

        Axolt__Logistic_Line_Item__c logLine = new Axolt__Logistic_Line_Item__c(
            Name = 'PS Logistic',
            Axolt__Logistic__c = logistic.Id
        );
        insert logLine;

        Axolt__Stock_Outward_Line_Item__c out1 = new Axolt__Stock_Outward_Line_Item__c(
            Axolt__Site_Product_Service_Inventory_Stock__c = stock1.Id,
            Axolt__Quantity__c = 5
        );
        Axolt__Stock_Outward_Line_Item__c out2 = new Axolt__Stock_Outward_Line_Item__c(
            Axolt__Site_Product_Service_Inventory_Stock__c = stock2.Id,
            Axolt__Quantity__c = 3
        );
        Axolt__Stock_Outward_Line_Item__c outOrderFull = new Axolt__Stock_Outward_Line_Item__c(
            Axolt__Site_Product_Service_Inventory_Stock__c = stock1.Id,
            Axolt__Quantity__c = 4,
            Axolt__Order__c = ordWithDetails.Id,
            Axolt__Logistic_Line_Item__c = logLine.Id
        );
        Axolt__Stock_Outward_Line_Item__c outOrderNoDetails = new Axolt__Stock_Outward_Line_Item__c(
            Axolt__Site_Product_Service_Inventory_Stock__c = stock1.Id,
            Axolt__Quantity__c = 2,
            Axolt__Order__c = ordWithoutDetails.Id
        );
        Axolt__Stock_Outward_Line_Item__c outTransfer = new Axolt__Stock_Outward_Line_Item__c(
            Axolt__Site_Product_Service_Inventory_Stock__c = stock2.Id,
            Axolt__Quantity__c = 6,
            Axolt__Transfer_Order__c = transferOrder.Id
        );
        Axolt__Stock_Outward_Line_Item__c outStockTake = new Axolt__Stock_Outward_Line_Item__c(
            Axolt__Site_Product_Service_Inventory_Stock__c = stock2.Id,
            Axolt__Quantity__c = 7,
            Axolt__Stock_Take_Line_Item__c = stockTakeLine.Id
        );
        insert new List<Axolt__Stock_Outward_Line_Item__c>{
            out1, out2, outOrderFull, outOrderNoDetails, outTransfer, outStockTake
        };
    }

    @isTest
    static void testGetProductWarehouses() {
        Product2 prod = [SELECT Id FROM Product2 WHERE ProductCode = 'PS-001' LIMIT 1];

        Test.startTest();
        List<Map<String, String>> options = ProductStockController.getProductWarehouses(prod.Id);
        Test.stopTest();

        System.assertNotEquals(null, options, 'Warehouse options should be returned');
        System.assert(options.size() >= 3, 'Expected default option + 2 warehouses');
        System.assertEquals('All Warehouses', options[0].get('label'), 'First option should be default');
        System.assertEquals('All', options[0].get('value'), 'Default value should be All');

        Set<String> labels = new Set<String>();
        for (Map<String, String> opt : options) {
            labels.add(opt.get('label'));
        }
        System.assert(labels.contains('Alpha Warehouse'), 'Alpha warehouse should be present');
        System.assert(labels.contains('Beta Warehouse'), 'Beta warehouse should be present');
    }

    @isTest
    static void testGetCategorizedOutwardsAll() {
        Product2 prod = [SELECT Id FROM Product2 WHERE ProductCode = 'PS-001' LIMIT 1];

        Test.startTest();
        ProductStockController.OutwardWrapper result = ProductStockController.getCategorizedOutwards(
            prod.Id,
            20,
            1,
            'All',
            Date.today().addDays(-1),
            Date.today().addDays(1),
            '',
            'All'
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Wrapper should be returned');
        System.assertEquals(6, result.totalRecords, 'Expected all outward records');
        System.assertEquals(27, result.totalQty, 'Expected sum of quantities across all records');
        System.assertEquals(6, result.data.size(), 'Expected all rows in page result');

        Set<String> typesFound = new Set<String>();
        Boolean sawOrderWithContact = false;
        Boolean sawOrderWithoutContact = false;
        Boolean sawOrderWithShipTo = false;
        Boolean sawOrderWithoutShipTo = false;
        Boolean sawLogPresent = false;
        Boolean sawLogAbsent = false;

        for (Map<String, Object> row : result.data) {
            String typeValue = (String)row.get('Type');
            typesFound.add(typeValue);
            System.assertNotEquals(null, row.get('StockId'), 'Stock link should be present');
            System.assertNotEquals(null, row.get('Warehouse'), 'Warehouse name should be populated');

            if ((String)row.get('LogName') == 'N/A') {
                sawLogAbsent = true;
                System.assertEquals(null, row.get('LogId'), 'LogId should be null when no logistic line');
            } else {
                sawLogPresent = true;
                System.assertNotEquals(null, row.get('LogId'), 'LogId should be present when logistic line exists');
            }

            if (typeValue == 'Order') {
                if (String.isNotBlank((String)row.get('CustomerName'))) {
                    sawOrderWithContact = true;
                    System.assertNotEquals(null, row.get('CustomerId'), 'Customer link should be available');
                    System.assertNotEquals(null, row.get('CustomerEmail'), 'Customer email should be populated');
                } else {
                    sawOrderWithoutContact = true;
                }
                if (String.isNotBlank((String)row.get('ShipToName'))) {
                    sawOrderWithShipTo = true;
                    System.assertNotEquals(null, row.get('ShipToId'), 'Ship-to link should be available');
                } else {
                    sawOrderWithoutShipTo = true;
                }
            }
        }

        System.assert(typesFound.contains('Order'), 'Order branch should be covered');
        System.assert(typesFound.contains('Transfer'), 'Transfer branch should be covered');
        System.assert(typesFound.contains('Stock Take'), 'Stock Take branch should be covered');
        System.assert(typesFound.contains('Other'), 'Other branch should be covered');
        System.assertEquals(true, sawOrderWithContact, 'Order with contact branch should be covered');
        System.assertEquals(true, sawOrderWithoutContact, 'Order without contact branch should be covered');
        System.assertEquals(true, sawOrderWithShipTo, 'Order with ship-to branch should be covered');
        System.assertEquals(true, sawOrderWithoutShipTo, 'Order without ship-to branch should be covered');
        System.assertEquals(true, sawLogPresent, 'Logistic present branch should be covered');
        System.assertEquals(true, sawLogAbsent, 'Logistic absent branch should be covered');
    }

    @isTest
    static void testGetCategorizedOutwardsWarehouseSearchAndTypeNoMatch() {
        Product2 prod = [SELECT Id FROM Product2 WHERE ProductCode = 'PS-001' LIMIT 1];
        Axolt__Site__c alphaWh = [SELECT Id FROM Axolt__Site__c WHERE Name = 'Alpha Warehouse' LIMIT 1];

        Test.startTest();
        ProductStockController.OutwardWrapper alphaOnly = ProductStockController.getCategorizedOutwards(
            prod.Id,
            20,
            1,
            'All',
            null,
            null,
            'Alpha',
            alphaWh.Id
        );
        ProductStockController.OutwardWrapper orderOnly = ProductStockController.getCategorizedOutwards(
            prod.Id,
            20,
            1,
            'Order',
            null,
            null,
            '',
            'All'
        );
        ProductStockController.OutwardWrapper transferOnly = ProductStockController.getCategorizedOutwards(
            prod.Id,
            20,
            1,
            'Transfer',
            null,
            null,
            '',
            'All'
        );
        ProductStockController.OutwardWrapper stockTakeOnly = ProductStockController.getCategorizedOutwards(
            prod.Id,
            20,
            1,
            'Stock Take',
            null,
            null,
            '',
            'All'
        );
        Test.stopTest();


    }
}
