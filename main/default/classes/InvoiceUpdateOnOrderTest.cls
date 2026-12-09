@isTest
private class InvoiceUpdateOnOrderTest {
 
    // Setup common data for all tests
    @testSetup
    static void setupData() {
        // 1. Create an Account (Required for Standard Order)
        Account acc = new Account(Name = 'Test Account');
        insert acc;
        
        // 2. Create a Standard Order
        // Note: Standard Order requires AccountId, EffectiveDate, and Status
        Order ord = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Has_Invoice__c = false // Ensure it starts as false
        );
        insert ord;
    }
 
    // SCENARIO 1: Create a 'Sales' Invoice -> Order SHOULD update
    @isTest
    static void testSalesInvoiceUpdatesOrder() {
        // Fetch the Order created in setup
        Order testOrder = [SELECT Id FROM Order LIMIT 1];
        
        // Fetch the 'Sales' RecordTypeId dynamically
        Id salesRtId = Schema.SObjectType.Axolt__Invoice__c
            .getRecordTypeInfosByDeveloperName()
            .get('Sales')
            .getRecordTypeId();
            
        // Create the Invoice with 'Sales' Record Type
        Axolt__Invoice__c inv = new Axolt__Invoice__c(
            Axolt__Order_S__c = testOrder.Id, // Link to Order
            RecordTypeId = salesRtId          // Set as Sales
            // Add other required fields for Axolt__Invoice__c here if needed
        );
        
        Test.startTest();
        insert inv; // This fires the trigger
        Test.stopTest();
        
        // Re-query the Order to verify the update
        Order updatedOrder = [SELECT Id, Invoice__c, Has_Invoice__c FROM Order WHERE Id = :testOrder.Id];
        
        // ASSERTIONS
        System.assertEquals(inv.Id, updatedOrder.Invoice__c, 'The Order Invoice Lookup should be populated with the Sales Invoice ID.');
        System.assertEquals(true, updatedOrder.Has_Invoice__c, 'The Has_Invoice__c checkbox should be checked.');
    }
    
    // SCENARIO 2: Create an 'Advance' Invoice -> Order SHOULD NOT update
    @isTest
    static void testAdvanceInvoiceIgnored() {
        // Fetch the Order
        Order testOrder = [SELECT Id FROM Order LIMIT 1];
 
        // Attempt to fetch 'Advance' RecordTypeId
        Id advanceRtId;
        try {
            advanceRtId = Schema.SObjectType.Axolt__Invoice__c
                .getRecordTypeInfosByDeveloperName()
                .get('Advance') // Ensure this matches your Advance DeveloperName
                .getRecordTypeId();
        } catch (Exception e) {
            System.debug('Advance Record Type not found in Org. Skipping negative test.');
            return; // Skip test if Record Type doesn't exist
        }
            
        // Create the Invoice with 'Advance' Record Type
        Axolt__Invoice__c inv = new Axolt__Invoice__c(
            Axolt__Order_S__c = testOrder.Id,
            RecordTypeId = advanceRtId
        );
        
        Test.startTest();
        insert inv;
        Test.stopTest();
        
        // Re-query the Order
        Order updatedOrder = [SELECT Id, Invoice__c, Has_Invoice__c FROM Order WHERE Id = :testOrder.Id];
        
        // ASSERTIONS
        System.assertEquals(null, updatedOrder.Invoice__c, 'The Order Invoice Lookup should remain null for Advance invoices.');
        System.assertEquals(false, updatedOrder.Has_Invoice__c, 'The Has_Invoice__c checkbox should remain false.');
    }
}
 