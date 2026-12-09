global class InventoryReportScheduler implements Schedulable {
    
    // We need to store the default email somewhere. 
    // In a real scenario, use a Custom Label or Custom Metadata. 
    // For this example, we default to the current user or a specific label.
    
    global void execute(SchedulableContext SC) {
        // Fetch the CSV content
        String csvData = InventoryReportController.getCSVContent();
        
        // Fetch target email from Custom Label (Best Practice) 
        // Create a Custom Label named 'Inventory_Report_Email' in Setup
        String targetEmail = System.Label.Inventory_Report_Email; 
        
        if(String.isBlank(targetEmail)) {
            targetEmail = UserInfo.getUserEmail(); // Fallback to running user
        }

        // Send the email
        InventoryReportController.sendEmailInternal(targetEmail, csvData);
    }
}