@isTest
private class AddProductTest {

    // Helper method to create standard pricebook entries (Best Practice)
    // UPDATE: Modified to check if PBEs already exist to prevent duplicates if the Flow creates them.
    private static void createStandardPricebookEntries(List<Product2> products) {
        Id pricebookId = Test.getStandardPricebookId();
        
        // Check which products already have a standard PBE (created by the Flow)
        Set<Id> productIds = new Set<Id>();
        for(Product2 p : products) {
            productIds.add(p.Id);
        }
        
        List<PricebookEntry> existingPBEs = [SELECT Product2Id FROM PricebookEntry 
                                             WHERE Pricebook2Id = :pricebookId 
                                             AND Product2Id IN :productIds];
        Set<Id> productsWithPBE = new Set<Id>();
        for(PricebookEntry pbe : existingPBEs) {
            productsWithPBE.add(pbe.Product2Id);
        }

        List<PricebookEntry> entries = new List<PricebookEntry>();
        for (Product2 prod : products) {
            // Only create PBE if one doesn't exist yet
            if(!productsWithPBE.contains(prod.Id)){
                entries.add(new PricebookEntry(
                    Pricebook2Id = pricebookId, 
                    Product2Id = prod.Id, 
                    UnitPrice = 100, 
                    IsActive = true
                ));
            }
        }
        
        if(!entries.isEmpty()){
            insert entries;
        }
    }

    @testSetup
    static void setupData() {
        // --- FIX STARTS HERE ---
        // 1. Initialize and Activate the Standard Pricebook FIRST.
        // This ensures the Flow "Create PricebookEntryId For Products" can find the Standard Pricebook.
        Id pricebookId = Test.getStandardPricebookId();
        Pricebook2 standardPricebook = new Pricebook2(
            Id = pricebookId,
            IsActive = true
        );
        update standardPricebook;
        // --- FIX ENDS HERE ---

        // 2. Create Account and Address
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Axolt__Address__c billAddr = new Axolt__Address__c(
            Axolt__Customer__c = acc.Id,
            Axolt__Address_Line1__c = '123 Test St',
            Axolt__City__c = 'Test City',
            Axolt__State__c = 'New York',
            Axolt__Postal_Code__c = '10001',
            Axolt__Country__c='United States',
            Axolt__Active__c = true,
            Axolt__Is_Billing_Address__c = true,
            Axolt__Primary__c = true 
        );
        insert billAddr;

        Axolt__Address__c shipAddr = new Axolt__Address__c(
            Axolt__Customer__c = acc.Id,
            Axolt__Address_Line1__c = '456 Ship St',
            Axolt__City__c = 'Test City',
            Axolt__State__c = 'New York',
            Axolt__Postal_Code__c = '10001',
            Axolt__Active__c = true,
            Axolt__Country__c='United States',
            Axolt__Is_Shipping_Address__c = true,
            Axolt__Primary__c = true
        );
        insert shipAddr;

        Contact con = new Contact(LastName = 'Test Contact', AccountId = acc.Id, Axolt__Primary__c = true);
        insert con;

        // 3. Create User and Employee
        Axolt__Employees__c emp = new Axolt__Employees__c(
            Name = 'Test Employee',
            Axolt__Employee_User__c = UserInfo.getUserId(),
            Axolt__Active__c = true
        );
        insert emp;

        // 4. Create Profiling & Channel Data
        Pricebook2 customPb = new Pricebook2(Name = 'Custom PB', IsActive = true);
        insert customPb;

        // Account Profile (Parent)
        Axolt__Profiling__c accProfile = new Axolt__Profiling__c(
            Name = 'Account Profile',
            Axolt__Tax_Sourcing_Rules__c = 'Destination',
            Axolt__Active__c = true
        );
        insert accProfile;
        
        // Order Profile (Child/Linked)
        Axolt__Profiling__c ordProfile = new Axolt__Profiling__c(
            Name = 'Order Profile',
            Axolt__Account_Profile__c = accProfile.Id,
            Axolt__Price_Book__c = customPb.Id,
            Axolt__Active__c = true,
            Axolt__Default__c = true
        );
        insert ordProfile;

        // Link Order Profile to Account
        acc.Axolt__Order_Profile__c = ordProfile.Id;
        acc.Axolt__Account_Profile__c = accProfile.Id;
        update acc;

        // 5. Create Products & Pricebook Entries
        Product2 prod = new Product2(
            Name = 'Test Product', 
            ProductCode = 'TP-001', 
            IsActive = true,
            Axolt__Is_Subscribe__c = true
        );
        insert prod; // This will now succeed because Standard Pricebook is active
        
        // Helper handles creating Standard PBE if the Flow didn't do it
        createStandardPricebookEntries(new List<Product2>{prod});

        PricebookEntry pbe = new PricebookEntry(
            Pricebook2Id = customPb.Id,
            Product2Id = prod.Id,
            UnitPrice = 200,
            IsActive = true,
            UseStandardPrice = false
        );
        insert pbe;

        // 6. Create Distribution Channel & Site (Warehouse)
        Axolt__Site__c site = new Axolt__Site__c(
            Name = 'Test Site',
            Axolt__Address__c = billAddr.Id 
        );
        insert site;

        Axolt__Distribution_Channel__c dc = new Axolt__Distribution_Channel__c(
            Name = 'Test DC',
            Axolt__Site__c = site.Id,
            Axolt__Active__c = true,
            Axolt__Primary__c = true,
            Axolt__Channel__c = ordProfile.Axolt__Channel__c 
        );
        insert dc;

        // 7. Inventory
        Axolt__Inventory_Stock__c stock = new Axolt__Inventory_Stock__c(
            Axolt__product__c = prod.Id,
            Axolt__Warehouse__c = site.Id,
            Axolt__Active__c = true
        );
        insert stock;

        // 8. Taxes
        Axolt__Tax__c tax = new Axolt__Tax__c(
            Axolt__Account_Profile__c = ordProfile.Id,
            Axolt__Type__c = 'Sales Tax',
            Axolt__Tax_Rate__c = 10,
            Axolt__Active__c = true,
            Axolt__Effective_Date__c = Date.today().addDays(-1),
            Axolt__Expiry_Date__c = Date.today().addDays(365),
            Axolt__Province__c = 'New York',
            Axolt__Postal_Code__c = '10001',
            Axolt__Country__c='United States'
        );
        insert tax;
        
        insert new Axolt__State_Tax_Rule__c(
            Name = 'New York',
            Axolt__Has_Nexus__c = true,
            Axolt__Sourcing_Rule__c = 'Origin'
        );

        insert new Axolt__State_Tax_Rule__c(
            Name = 'Texas',
            Axolt__Has_Nexus__c = true,
            Axolt__Sourcing_Rule__c = 'Destination'
        );
        
        Axolt__Functionality_Control__c cs = new Axolt__Functionality_Control__c(
            SetupOwnerId = UserInfo.getUserId(),
            Axolt__Tax_Apply_on_Epos__c = true
        );
        insert cs;

        // 9. Subscription Plan
        Axolt__Subscription_Plan__c subPlan = new Axolt__Subscription_Plan__c(
            Name = 'Monthly',
            Axolt__Active__c = true,
            Axolt__Duration_Unit__c = 'Month'
        );
        insert subPlan;

        // 10. Discounts (Basic Setup)
        Axolt__Discount_Plan__c discPlan = new Axolt__Discount_Plan__c(
            Name = 'Test Discount',
            Axolt__Active__c = true,
            Axolt__Default_Discount_Percentage__c = 5
        );
        insert discPlan;
        
        // Tier 
        Axolt__Tier__c tier = new Axolt__Tier__c(
            Axolt__Floor_Unit__c = 0,
            Axolt__Ceiling_Unit__c = 100,
            Axolt__Active__c = true
        );
        insert tier;

        Axolt__Tier_Discount_Allocation__c tda = new Axolt__Tier_Discount_Allocation__c(
            Axolt__Order_Profile__c = ordProfile.Id,
            Axolt__Price_Book__c = customPb.Id,
            Axolt__product__c = prod.Id,
            Axolt__Tier__c = tier.Id,
            Axolt__Discount_Plan__c = discPlan.Id,
            Axolt__Active__c = true
        );
        insert tda;
    }

    // --- EXISTING TEST METHODS REMAIN UNCHANGED ---

    @isTest
    static void testFetchInitailDetails() {
        Test.startTest();
        AddProduct.Wrapper result = AddProduct.fetchInitailDetails();
        Test.stopTest();

        System.assertNotEquals(null, result, 'Wrapper should not be null');
        System.assertNotEquals(null, result.currEmp, 'Employee should be found');
        System.assertEquals(UserInfo.getUserId(), result.currEmp.Axolt__Employee_User__c, 'Employee user should match');
        System.assert(result.ordStatus.size() > 0, 'Order statuses should be populated');
        System.assert(result.ShipmentType.size() > 0, 'Shipment types should be populated');
    }

    @isTest
    static void testFetchAccDetails() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        
        Test.startTest();
        AddProduct.Wrapper result = AddProduct.fetchAccDetails(acc.Id);
        Test.stopTest();

        System.assertEquals(acc.Id, result.acc.Id, 'Account ID should match');
        System.assertNotEquals(null, result.con, 'Contact should be found');
        System.assertNotEquals(null, result.billToAdd, 'Bill To Address should be found');
        System.assertNotEquals(null, result.shipToAdd, 'Ship To Address should be found');
        System.assertNotEquals(null, result.custProfile, 'Profile should be found');
    }

    @isTest
    static void testInitialProductsV2() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Axolt__Address__c billTo = [SELECT Id FROM Axolt__Address__c WHERE Axolt__Is_Billing_Address__c = true LIMIT 1];
        Axolt__Address__c shipTo = [SELECT Id FROM Axolt__Address__c WHERE Axolt__Is_Shipping_Address__c = true LIMIT 1];
        
        Axolt__Profiling__c profile = [SELECT Id, Name, Axolt__Channel__c, Axolt__Price_Book__c, Axolt__Account_Profile__c, 
                                       Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c 
                                       FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        
        String profileJson = JSON.serialize(profile);

        Test.startTest();
        List<AddProduct.ProductWrapper> result = AddProduct.initialProductsV2(
            profileJson, 
            billTo.Id, 
            shipTo.Id, 
            'Test', 
            null, 
            null,
            null,
            null,
            ''
        );
        Test.stopTest();

        System.assert(result.size() > 0, 'Should return product wrappers');
        AddProduct.ProductWrapper pw = result[0];
        System.assertNotEquals(null, pw.pbe, 'PricebookEntry should be populated');
        System.assertEquals('Test Product', pw.pbe.Product2.Name, 'Product Name Check');
        System.assert(pw.disPlans.size() > 0, 'Discount Plans should be found');
    }

    @isTest
    static void testInitialProductsByDC() {
        Account acc = [SELECT Id FROM Account LIMIT 1];
        Axolt__Address__c billTo = [SELECT Id FROM Axolt__Address__c WHERE Axolt__Is_Billing_Address__c = true LIMIT 1];
        Axolt__Address__c shipTo = [SELECT Id FROM Axolt__Address__c WHERE Axolt__Is_Shipping_Address__c = true LIMIT 1];
        Axolt__Distribution_Channel__c dc = [SELECT Id FROM Axolt__Distribution_Channel__c LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];

        Axolt__Profiling__c profile = [SELECT Id, Name, Axolt__Channel__c, Axolt__Price_Book__c, Axolt__Account_Profile__c, 
                                       Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c 
                                       FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        
        String profileJson = JSON.serialize(profile);

        Test.startTest();
        List<AddProduct.ProductWrapper> result = AddProduct.initialProductsByDC(
            profileJson,
            billTo.Id,
            shipTo.Id,
            '', 
            dc.Id,
            prod.Id,
            '',
            ''
        );
        List<AddProduct.ProductWrapper> result2 = AddProduct.initialProductsByDCV2(
            profileJson,
            billTo.Id,
            shipTo.Id,
            '', 
            dc.Id,
            prod.Id,
            '',
            '',
            ''
        );
        Test.stopTest();

        System.assert(result.size() > 0, 'Should return products for DC');
        System.assertEquals(prod.Id, result[0].pbe.Product2.Id);
    }

    @isTest
    static void testSaveOrderAndLines1() {
        Account acc = [SELECT Id, Axolt__Order_Profile__c FROM Account LIMIT 1];
        Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE Name = 'Custom PB' LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        PricebookEntry pbe = [SELECT Id, UnitPrice FROM PricebookEntry WHERE Product2Id = :prod.Id AND Pricebook2Id = :pb.Id LIMIT 1];
        Axolt__Employees__c emp = [SELECT Id FROM Axolt__Employees__c LIMIT 1];
        Axolt__Subscription_Plan__c subPlan = [SELECT Id FROM Axolt__Subscription_Plan__c LIMIT 1];

        Order ord = new Order(
            AccountId = acc.Id,
            Status = 'Draft',
            EffectiveDate = Date.today(),
            Pricebook2Id = pb.Id,
            Axolt__Employee__c = emp.Id,
            Axolt__Order_Profile__c = acc.Axolt__Order_Profile__c
        );
        String ordJson = JSON.serialize(ord);

        OrderItem oi = new OrderItem(
            Product2Id = prod.Id,
            Quantity = 1,
            UnitPrice = pbe.UnitPrice,
            PricebookEntryId = null 
        );
        String oiJson = JSON.serialize(new List<OrderItem>{oi});

        Set<Id> prodIds = new Set<Id>{prod.Id};
        String prodListJson = JSON.serialize(prodIds);

        Axolt__Product_Subscription_Plan_Allocation__c alloc = new Axolt__Product_Subscription_Plan_Allocation__c(
            Axolt__Product__c = prod.Id,
            Axolt__Subscription_Plan__c = subPlan.Id
        );
        String subAllocJson = JSON.serialize(new List<Axolt__Product_Subscription_Plan_Allocation__c>{alloc});

        Test.startTest();
        AddProduct.OrderAndLinesWrapper result = AddProduct.saveOrderAndLines1(
            ordJson, 
            oiJson, 
            prodListJson, 
            new List<String>(), 
            subAllocJson
        );
        Test.stopTest();

        System.assert(result.error.isEmpty(), 'Errors: ' + result.error);
        System.assertNotEquals(null, result.ord.Id, 'Order should have been inserted');
        
        List<OrderItem> lines = [SELECT Id, Axolt__Product_Subscription_Plan_Allocation__c FROM OrderItem WHERE OrderId = :result.ord.Id];
        System.assertEquals(1, lines.size());
        System.assertNotEquals(null, lines[0].Axolt__Product_Subscription_Plan_Allocation__c, 'Subscription allocation should be linked');
    }

    @isTest
    static void testFetchOrderDetails() {
        Account acc = [SELECT Id, Axolt__Order_Profile__c FROM Account LIMIT 1];
        Pricebook2 pb = [SELECT Id FROM Pricebook2 WHERE Name = 'Custom PB' LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        PricebookEntry pbe = [SELECT Id, UnitPrice FROM PricebookEntry WHERE Product2Id = :prod.Id AND Pricebook2Id = :pb.Id LIMIT 1];
        
        Order ord = new Order(
            AccountId = acc.Id,
            Status = 'Draft',
            EffectiveDate = Date.today(),
            Pricebook2Id = pb.Id,
            Axolt__Order_Profile__c = acc.Axolt__Order_Profile__c
        );
        insert ord;

        OrderItem oi = new OrderItem(
            OrderId = ord.Id,
            Product2Id = prod.Id,
            PricebookEntryId = pbe.Id,
            Quantity = 1,
            UnitPrice = 100
        );
        insert oi;

        Axolt__Invoice__c inv = new Axolt__Invoice__c(
            Axolt__Order_S__c = ord.Id,
            Axolt__Invoice_Date__c = Date.today()
        );
        insert inv;

        Axolt__Payment__c pay = new Axolt__Payment__c(
            Axolt__Order__c = ord.Id,
            Axolt__Payment_Date__c = Date.today(),
            Axolt__Total_Amount__c = 100
        );
        insert pay;

        Test.startTest();
        AddProduct.OrderAndLinesWrapper result = AddProduct.fetchOrderDetails(ord.Id);
        Test.stopTest();

        System.assertEquals(ord.Id, result.ord.Id);
        System.assertEquals(1, result.ordItems.size());
        System.assertEquals(1, result.invoiceList.size());
        System.assertEquals(1, result.paymentList.size());
    }

    @isTest
    static void testAddressGetters() {
        Axolt__Address__c billTo = [SELECT Id FROM Axolt__Address__c WHERE Axolt__Is_Billing_Address__c = true LIMIT 1];
        Axolt__Address__c shipTo = [SELECT Id FROM Axolt__Address__c WHERE Axolt__Is_Shipping_Address__c = true LIMIT 1];

        Test.startTest();
        Axolt__Address__c resBill = AddProduct.billToAddress(billTo.Id);
        Axolt__Address__c resShip = AddProduct.shipToAddress(shipTo.Id);
        Test.stopTest();

        System.assertNotEquals(null, resBill);
        System.assertNotEquals(null, resShip);
    }
    
    @isTest
    static void testGetDistributionChannels() {
        Axolt__Distribution_Channel__c dc = [SELECT Id, Axolt__Channel__c FROM Axolt__Distribution_Channel__c LIMIT 1];
        
        Test.startTest();
        List<AddProduct.DCInfo> dcList = AddProduct.getDistributionChannels(dc.Axolt__Channel__c);
        Test.stopTest();
        
        System.assertNotEquals(null, dcList, 'Distribution Channels list should not be null');
    }

    // Tests for getDiscountPlanupdated method
    @isTest
    static void testGetDiscountPlanupdatedWithValidDiscount() {
        Axolt__Profiling__c profile = [SELECT Id FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Test.startTest();
        List<AddProduct.ProductWrapper> result = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            prod.Id, 
            50 // Quantity within tier range (0-100)
        );
        Test.stopTest();

        System.assertNotEquals(null, result, 'Result should not be null');
        System.assertEquals(1, result.size(), 'Should return one ProductWrapper');
        
        AddProduct.ProductWrapper pw = result[0];
        System.assertNotEquals(null, pw.CurrentDiscounts, 'Current discounts should be populated');
        System.assert(pw.CurrentDiscounts.size() > 0, 'Should have at least --None-- option');
        System.assertNotEquals(null, pw.disPlans, 'Discount plans should be populated');
    }

    @isTest
    static void testGetDiscountPlanupdatedWithDifferentQuantities() {
        Axolt__Profiling__c profile = [SELECT Id FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Test.startTest();
        // Test with quantity at floor (0)
        List<AddProduct.ProductWrapper> result1 = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            prod.Id, 
            0
        );
        
        // Test with quantity at ceiling (100)
        List<AddProduct.ProductWrapper> result2 = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            prod.Id, 
            100
        );
        
        // Test with quantity above ceiling (should return empty or no discounts)
        List<AddProduct.ProductWrapper> result3 = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            prod.Id, 
            150
        );
        Test.stopTest();

        System.assertNotEquals(null, result1, 'Result for quantity 0 should not be null');
        System.assertNotEquals(null, result2, 'Result for quantity 100 should not be null');
        System.assertNotEquals(null, result3, 'Result for quantity 150 should not be null');
    }

    @isTest
    static void testGetDiscountPlanupdatedProductWrapper() {
        Axolt__Profiling__c profile = [SELECT Id FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Test.startTest();
        List<AddProduct.ProductWrapper> result = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            prod.Id, 
            50
        );
        Test.stopTest();

        AddProduct.ProductWrapper pw = result[0];
        
        // Verify ProductWrapper has required fields
        System.assertNotEquals(null, pw.CurrentDiscounts, 'CurrentDiscounts should be set');
        System.assertNotEquals(null, pw.disPlans, 'Discount plans list should be initialized');
        System.assertNotEquals(null, pw.tierDists, 'Tier discount allocations should be initialized');
        
        // Verify CurrentDiscounts contains at least the --None-- option
        Boolean hasNoneOption = false;
        for (AddProduct.SelectOptions option : pw.CurrentDiscounts) {
            if (option.value == '' && option.label == '--None--') {
                hasNoneOption = true;
                break;
            }
        }
        System.assert(hasNoneOption, 'CurrentDiscounts should contain --None-- option');
    }

    @isTest
    static void testGetDiscountPlanupdatedWithInvalidProductId() {
        Axolt__Profiling__c profile = [SELECT Id FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        
        Test.startTest();
        List<AddProduct.ProductWrapper> result = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            'InvalidProductId', 
            50
        );
        Test.stopTest();

        // Should handle gracefully without errors
        System.assertNotEquals(null, result, 'Result should not be null even with invalid product');
    }

    @isTest
    static void testGetDiscountPlanupdatedNullQuantity() {
        Axolt__Profiling__c profile = [SELECT Id FROM Axolt__Profiling__c WHERE Name = 'Order Profile' LIMIT 1];
        Product2 prod = [SELECT Id FROM Product2 LIMIT 1];
        
        Test.startTest();
        List<AddProduct.ProductWrapper> result = AddProduct.getDiscountPlanupdated(
            profile.Id, 
            prod.Id, 
            null // null quantity
        );
        Test.stopTest();

        // Should handle null gracefully
        System.assertNotEquals(null, result, 'Result should handle null quantity');
    }

    // Tests for ProductOrderHistorySorter Comparator
    @isTest
    static void testProductOrderHistorySorterOrderedBeforeComparison() {
        AddProduct.ProductOrderHistorySorter sorter = new AddProduct.ProductOrderHistorySorter();
        
        // Create two ProductWrappers - one ordered before, one not
        AddProduct.ProductWrapper prodNotOrdered = new AddProduct.ProductWrapper();
        prodNotOrdered.orderedBefore = false;
        
        AddProduct.ProductWrapper prodOrdered = new AddProduct.ProductWrapper();
        prodOrdered.orderedBefore = true;
        prodOrdered.lastOrderedDate = DateTime.now();
        
        Test.startTest();
        Integer compareResult = sorter.compare(prodOrdered, prodNotOrdered);
        Test.stopTest();

        // Ordered product should come before not ordered product (negative result)
        System.assert(compareResult < 0, 'Ordered product should come before not ordered product');
    }

    @isTest
    static void testProductOrderHistorySorterDateOrdering() {
        AddProduct.ProductOrderHistorySorter sorter = new AddProduct.ProductOrderHistorySorter();
        
        DateTime pastDate = DateTime.now().addDays(-30);
        DateTime recentDate = DateTime.now().addDays(-5);
        
        // Create two ProductWrappers - both ordered, different dates
        AddProduct.ProductWrapper prodOlderOrder = new AddProduct.ProductWrapper();
        prodOlderOrder.orderedBefore = true;
        prodOlderOrder.lastOrderedDate = pastDate;
        
        AddProduct.ProductWrapper prodRecentOrder = new AddProduct.ProductWrapper();
        prodRecentOrder.orderedBefore = true;
        prodRecentOrder.lastOrderedDate = recentDate;
        
        Test.startTest();
        Integer compareResult = sorter.compare(prodRecentOrder, prodOlderOrder);
        Test.stopTest();

        // More recent order should come first (negative result)
        System.assert(compareResult < 0, 'More recently ordered product should come first');
    }

    @isTest
    static void testProductOrderHistorySorterBothNotOrderedBefore() {
        AddProduct.ProductOrderHistorySorter sorter = new AddProduct.ProductOrderHistorySorter();
        
        AddProduct.ProductWrapper prod1 = new AddProduct.ProductWrapper();
        prod1.orderedBefore = false;
        
        AddProduct.ProductWrapper prod2 = new AddProduct.ProductWrapper();
        prod2.orderedBefore = false;
        
        Test.startTest();
        Integer compareResult = sorter.compare(prod1, prod2);
        Test.stopTest();

        // Both not ordered, should maintain existing order (0)
        System.assertEquals(0, compareResult, 'Non-ordered products should maintain relative order');
    }

    @isTest
    static void testProductOrderHistorySorterNullDateHandling() {
        AddProduct.ProductOrderHistorySorter sorter = new AddProduct.ProductOrderHistorySorter();
        
        AddProduct.ProductWrapper prodWithDate = new AddProduct.ProductWrapper();
        prodWithDate.orderedBefore = true;
        prodWithDate.lastOrderedDate = DateTime.now();
        
        AddProduct.ProductWrapper prodWithoutDate = new AddProduct.ProductWrapper();
        prodWithoutDate.orderedBefore = true;
        prodWithoutDate.lastOrderedDate = null;
        
        Test.startTest();
        Integer compareResult = sorter.compare(prodWithDate, prodWithoutDate);
        Test.stopTest();

        // Product with date should come before product without date
        System.assert(compareResult < 0, 'Product with date should come before product without date');
    }

    @isTest
    static void testProductOrderHistorySorterListSorting() {
        AddProduct.ProductOrderHistorySorter sorter = new AddProduct.ProductOrderHistorySorter();
        
        // Create mixed list of products
        List<AddProduct.ProductWrapper> products = new List<AddProduct.ProductWrapper>();
        
        AddProduct.ProductWrapper prod1 = new AddProduct.ProductWrapper();
        prod1.orderedBefore = false;
        products.add(prod1);
        
        AddProduct.ProductWrapper prod2 = new AddProduct.ProductWrapper();
        prod2.orderedBefore = true;
        prod2.lastOrderedDate = DateTime.now().addDays(-10);
        products.add(prod2);
        
        AddProduct.ProductWrapper prod3 = new AddProduct.ProductWrapper();
        prod3.orderedBefore = true;
        prod3.lastOrderedDate = DateTime.now().addDays(-5);
        products.add(prod3);
        
        Test.startTest();
        products.sort(sorter);
        Test.stopTest();

        // Verify sorted order: most recent ordered first, then less recent, then not ordered
        System.assertEquals(true, products[0].orderedBefore, 'First product should be ordered');
        System.assertEquals(true, products[1].orderedBefore, 'Second product should be ordered');
        System.assertEquals(false, products[2].orderedBefore, 'Last product should not be ordered');
        
        // Verify most recent date is first among ordered products
        System.assert(
            products[0].lastOrderedDate >= products[1].lastOrderedDate,
            'Most recent order should be first'
        );
    }

    @isTest
    static void testProductOrderHistorySorterBothDatesNull() {
        AddProduct.ProductOrderHistorySorter sorter = new AddProduct.ProductOrderHistorySorter();
        
        AddProduct.ProductWrapper prod1 = new AddProduct.ProductWrapper();
        prod1.orderedBefore = true;
        prod1.lastOrderedDate = null;
        
        AddProduct.ProductWrapper prod2 = new AddProduct.ProductWrapper();
        prod2.orderedBefore = true;
        prod2.lastOrderedDate = null;
        
        Test.startTest();
        Integer compareResult = sorter.compare(prod1, prod2);
        Test.stopTest();

        // Both dates null, should maintain order (0)
        System.assertEquals(0, compareResult, 'Products with both null dates should maintain relative order');
    }
}