// public class invoiceUpdateOnOrder {
    
//     public static void updateParentOrders(List<Axolt__Invoice__c> invoices) {
        
//         // 1. Get the RecordTypeId for 'Sales' on the Invoice Object
//         Id salesInvoiceRtId = Schema.SObjectType.Axolt__Invoice__c
//             .getRecordTypeInfosByDeveloperName()
//             .get('Sales') // Ensure this matches the DeveloperName of the Record Type exactly
//             .getRecordTypeId();

//         // Map to hold Order Id -> Invoice Id
//         Map<Id, Id> orderToInvoiceMap = new Map<Id, Id>();

//         // 2. Loop through Invoices and check if they are 'Sales' Record Type
//         for (Axolt__Invoice__c inv : invoices) {
            
//             // Check 1: Is there a linked Order?
//             // Check 2: Is this Invoice a 'Sales' record type?
//             if (inv.Axolt__Order_S__c != null && inv.RecordTypeId == salesInvoiceRtId) {
//                 orderToInvoiceMap.put(inv.Axolt__Order_S__c, inv.Id);
//             }
//         }

//         // If no valid Sales invoices found, stop here
//         if (orderToInvoiceMap.isEmpty()) return;

//         // 3. Prepare the list of Orders to update
//         // We use the standard 'Order' object here.
//         List<Order> ordersToUpdate = new List<Order>();
        
//         for (Id orderId : orderToInvoiceMap.keySet()) {
//             Order ord = new Order(Id = orderId);
            
//             // Set the fields on the Order
//             ord.Invoice__c = orderToInvoiceMap.get(orderId);
//             ord.Has_Invoice__c = true;
            
//             ordersToUpdate.add(ord);
//         }

//         // 4. Update the database
//         if (!ordersToUpdate.isEmpty()) {
//             update ordersToUpdate;
//         }
//     }
// }

/*public class invoiceUpdateOnOrder {
    public static void updateParentOrders(List<Axolt__Invoice__c> invoices) {
        System.debug('>>> AZ Entering updateParentOrders with ' + invoices.size() + ' invoice(s).');
        
        // 1. Get the RecordTypeId for 'Sales' on the Invoice Object
        Id salesInvoiceRtId = Schema.SObjectType.Axolt__Invoice__c
            .getRecordTypeInfosByDeveloperName()
            .get('Sales') 
            .getRecordTypeId();
            
        System.debug(' AZ Target Sales RecordType ID: ' + salesInvoiceRtId);

        // Map to hold Order Id -> Invoice Id
        Map<Id, Id> orderToInvoiceMap = new Map<Id, Id>();

        // 2. Loop through Invoices and check if they are 'Sales' Record Type
        for (Axolt__Invoice__c inv : invoices) {
            System.debug(' AZ Processing Invoice ID: ' + inv.Id + ' | RecordTypeId: ' + inv.RecordTypeId + ' | Linked Order: ' + inv.Axolt__Order_S__c);
            
            if (inv.Axolt__Order_S__c != null && inv.RecordTypeId == salesInvoiceRtId) {
                orderToInvoiceMap.put(inv.Axolt__Order_S__c, inv.Id);
                System.debug(' AZ Match found! Mapping Order ' + inv.Axolt__Order_S__c + ' to Invoice ' + inv.Id);
            }
        }

        // If no valid Sales invoices found, stop here
        if (orderToInvoiceMap.isEmpty()) {
            System.debug(' AZ No valid Sales invoices with linked orders were found. Exiting.');
            return;
        }

        // 3. Prepare the list of Orders to update
        List<Order> ordersToUpdate = new List<Order>();
        
        for (Id orderId : orderToInvoiceMap.keySet()) {
            Order ord = new Order(Id = orderId);
            ord.Invoice__c = orderToInvoiceMap.get(orderId);
            ord.Has_Invoice__c = true;
            
            ordersToUpdate.add(ord);
        }

        // 4. Update the database
        if (!ordersToUpdate.isEmpty()) {
            System.debug(' AZ Updating ' + ordersToUpdate.size() + ' Order records.');
            try {
                update ordersToUpdate;
                System.debug(' AZ Update successful.');
            } catch (Exception e) {
                System.debug(' AZ Error updating orders: ' + e.getMessage());
            }
        }
    }
}*/

public class invoiceUpdateOnOrder implements Queueable {
    
    private List<Id> invoiceIds;

    // Constructor to pass IDs from the trigger
    public invoiceUpdateOnOrder(List<Id> invoiceIds) {
        this.invoiceIds = invoiceIds;
    }

    public void execute(QueueableContext context) {
        System.debug('>>> AZ Queueable Started: Processing ' + invoiceIds.size() + ' invoices.');

        // Re-query the invoices to get the necessary fields
        List<Axolt__Invoice__c> invoices = [
            SELECT Id, Axolt__Order_S__c, RecordTypeId 
            FROM Axolt__Invoice__c 
            WHERE Id IN :invoiceIds
        ];

        Id salesInvoiceRtId = Schema.SObjectType.Axolt__Invoice__c
            .getRecordTypeInfosByDeveloperName()
            .get('Sales')
            .getRecordTypeId();

        Map<Id, Id> orderToInvoiceMap = new Map<Id, Id>();

        for (Axolt__Invoice__c inv : invoices) {
            if (inv.Axolt__Order_S__c != null && inv.RecordTypeId == salesInvoiceRtId) {
                orderToInvoiceMap.put(inv.Axolt__Order_S__c, inv.Id);
            }
        }

        if (orderToInvoiceMap.isEmpty()) return;
        
       //RD_AxoltInvoiceNetSuiteService.sendInvoiceToNetSuite(invoices);

        List<Order> ordersToUpdate = new List<Order>();
        for (Id orderId : orderToInvoiceMap.keySet()) {
            ordersToUpdate.add(new Order(
                Id = orderId,
                Invoice__c = orderToInvoiceMap.get(orderId),
                Has_Invoice__c = true
            ));
        }

        if (!ordersToUpdate.isEmpty()) {
            // Using "false" allows partial success if one record hits a validation rule
            Database.SaveResult[] results = Database.update(ordersToUpdate, false);
            
            for (Database.SaveResult sr : results) {
                if (sr.isSuccess()) {
                    System.debug(' AZ Successfully updated Order ID: ' + sr.getId());
                } else {
                    for(Database.Error err : sr.getErrors()) {
                        System.debug(' AZ Error on Order: ' + err.getMessage());
                    }
                }
            }
        }
    }
}