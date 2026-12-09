// trigger invoiceUpdateOnOrderTrigger on Axolt__Invoice__c ( after update) { //after insert,
//     if (Trigger.isAfter) {
//         if ( Trigger.isUpdate) { //Trigger.isInsert ||
//             // invoiceUpdateOnOrder.updateParentOrders(Trigger.new);
//             invoiceUpdateOnOrder.updateParentOrdersAsync(Trigger.newMap.keySet());
//         }
//     }
// }

trigger invoiceUpdateOnOrderTrigger on Axolt__Invoice__c (after insert, after update) { 
    if (Trigger.isAfter) {
        // Collect IDs into a list to pass to the Queueable job
        List<Id> invoiceIds = new List<Id>(Trigger.newMap.keySet());
        
        // Only fire if we have records and to prevent infinite loops, 
        // check if we are already in a system context if necessary.
        if (!invoiceIds.isEmpty()) {
            System.enqueueJob(new invoiceUpdateOnOrder(invoiceIds));
        }
    }
}