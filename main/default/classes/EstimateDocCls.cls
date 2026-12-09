public with sharing class EstimateDocCls {
    // ----------------------------------------------------
    // PROPERTIES (Copied from OrderDocument)
    // ----------------------------------------------------
    public Order SO { get; set; }
    public String imageURl { get; set; }
    public String SOFields { get; set; } // Placeholder for dynamic field selection
    public String addressFields { get; set; } // Placeholder for dynamic field selection
    // public Organization orgDetails { get; set; } // Omitted - not directly used in logic, org info not used in Sandbox class
    public String SONumber { get; set; }
    public List<SelectOption> SelectedRecipients { get; set; } // For UI list
    public String selectedEmail { get; set; }
    public Contact currentContact { get; set; }
    public Map<String, String> ccEmails_map { get; set; } // For Contact ID to Email map
    public List<String> ccEmails { get; set; } // List of CC Emails
    public String toEmail_id { get; set; } // Renamed 'toEmail' to 'toEmail_id' for consistency
    public String EmailSubject { get; set; }
    public String TextBody { get; set; }
    public String contactids { get; set; } // For passing multiple contact IDs from client
    public EmailTemplate SelectEmailTemplate { get; set; }
    public List<SelectOption> AvailableRecipients { get; set; } // For UI list
    public EmailTemplate MailselectedTemplate { get; set; }
    public Boolean MailSent { get; set; }
    public String sfdcBaseURL { get; set; }
    public Boolean isHtmlEmail { get; set; }
    // Using a placeholder object for custom template settings
    public List<Axolt__SetEmailTemplates__c> EmailTemplates_uniqueName { get; set; } 
    public String HtmlBody { get; set; }
    
    // Assuming Axolt__Address__c is equivalent to Address__c
    public Axolt__Address__c vendorAddress { get; set; } // Not used in OrderDocument but kept for completeness
    public Axolt__Address__c invoiceAddress { get; set; } 
    public Axolt__Address__c deliveryAddress { get; set; }
    
    public String exceptionMsg { get; set; }
    public String ccEmail_Addresses { get; set; } // Not used in OrderDocument but kept for completeness
    public String pdf { get; set; }
    public String soname { get; set; } // Used for Order ID in URL
    public String cusId { get; set; } // Used for Contact ID in URL
    public String EmailsCC { get; set; } // CC Emails string (comma-separated)


    // ----------------------------------------------------
    // CONSTANTS & PLACEHOLDERS (Replace with your actual values/logic)
    // ----------------------------------------------------
    // NOTE: Replace these with your actual Custom Settings/Labels/Logic
    private final String TEMPLATE_DEV_NAME = 'Estimate_Document';
    private final String DEFAULT_SENDER_NAME = 'Salesforce Admin';
    private final String ADDRESS_FIELDS = 'Id, Axolt__City__c, Axolt__State__c, Axolt__Postal_Code__c, Axolt__Country__c'; // Update with your actual Address fields

    // Placeholder for your Order dynamic fields (OrderDocument uses UtilClass.selectStarFromSObject)
    private final String ORDER_FIELDS = 'Id, Name, OrderNumber, Axolt__Bill_To_Address__c, Axolt__Ship_To_Address__c, Axolt__Contact__c'; // Add all fields you need


    // ----------------------------------------------------
    // Constructor
    // ----------------------------------------------------
    public EstimateDocCls() {
        ccEmails = new List<String>();
        ccEmails_map = new Map<String, String>();
        AvailableRecipients = new List<SelectOption>();
        MailSent = false;
        isHtmlEmail = true; // Default value

        try {
            // 1. Dynamic Base URL Logic (Simplified version of Dev Org logic)
            // The Dev Org logic uses URL.getSalesforceBaseUrl().getHost(), custom labels,
            // and System.Url.getOrgDomainUrl().toExternalForm().substringBetween(...)
            sfdcBaseURL = System.Url.getOrgDomainUrl().toExternalForm().substringBetween('https://', '.my.salesforce.com') + '.file.force.com';
            
            // 2. Load IDs
            String rawSOId = ApexPages.currentPage().getParameters().get('Id');
            String rawCustId = ApexPages.currentPage().getParameters().get('custId');
            
            // Use EncodingUtil.urlEncode like in Dev Org (though usually unnecessary for simple IDs)
            if (rawSOId != null) SONumber = EncodingUtil.urlEncode(rawSOId, 'UTF-8');
            if (rawCustId != null) cusId = EncodingUtil.urlEncode(rawCustId, 'UTF-8');
            
            soname = SONumber;
            
            // 3. Dynamic Field/FLS Check Placeholder (Commented out - you need to implement or remove)
            // SOFields = UtilClass.selectStarFromSObject('Order');
            // utilClass.FLSCheck(SOFields.split(','), 'Order');
            SOFields = ORDER_FIELDS; // Using placeholder
            addressFields = ADDRESS_FIELDS; // Using placeholder
            // utilClass.FLSCheck(addressFields.split(','), 'Address__c');

            // 4. Load Records
            if (SONumber != null) SO = loadOrder(SONumber);
            if (cusId != null) currentContact = loadContact(cusId);

            if (currentContact != null) {
                toEmail_id = currentContact.Email;
                // Load other potential CC contacts from the same Account, similar to Dev Org
                loadAvailableRecipients(currentContact);
            }

            // 5. Load Document for imageURL (Logo)
            // Load Document with DeveloperName = 'Invoice'
            imageURL = loadDocumentURL('Invoice');
            
            // 6. Load Email Template Settings (SetEmailTemplates__c equivalent)
            loadTemplateSettings(); 

            // 7. Load Email Content
            Email_Details();

        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Constructor Error: ' + ex.getMessage()));
        }
    }


    // ----------------------------------------------------
    // HELPER METHODS
    // ----------------------------------------------------

    /**
     * Loads the Order record and related Address records.
     */
    private Order loadOrder(String idVal) {
        if (String.isBlank(idVal)) return null;
        Order orderRecord;
        try {
            // Assuming ORDER_FIELDS are accessible, or implement FLS check similar to Dev Org
            orderRecord = Database.query('SELECT ' + ORDER_FIELDS + ' FROM Order WHERE Id = :idVal LIMIT 1');

            if (orderRecord != null) {
                // Load Bill-To Address
                if (String.isNotBlank(orderRecord.Axolt__Bill_To_Address__c)) {
                    invoiceAddress = loadAddress(orderRecord.Axolt__Bill_To_Address__c);
                }
                // Load Ship-To Address
                if (String.isNotBlank(orderRecord.Axolt__Ship_To_Address__c)) {
                    deliveryAddress = loadAddress(orderRecord.Axolt__Ship_To_Address__c);
                }
            }
        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Load Order Error: ' + ex.getMessage()));
        }
        return orderRecord;
    }

    /**
     * Loads the Contact record.
     */
    private Contact loadContact(String idVal) {
        if (String.isBlank(idVal)) return null;
        try {
            return [
                SELECT Id, Name, FirstName, LastName, Email, Fax, AccountId, Phone, Axolt__Contact_Numer__c, Account.Name
                FROM Contact
                WHERE Id = :idVal
                LIMIT 1
            ];
        } catch (Exception ex) {
             ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Load Contact Error: ' + ex.getMessage()));
            return null;
        }
    }

    /**
     * Loads an Address__c record.
     */
    private Axolt__Address__c loadAddress(String idVal) {
         if (String.isBlank(idVal)) return null;
         try {
            // Use dynamic query like in Dev Org
            return Database.query('SELECT ' + ADDRESS_FIELDS + ' FROM Axolt__Address__c WHERE Id = :idVal LIMIT 1');
        } catch (Exception ex) {
             ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Load Address Error: ' + ex.getMessage()));
            return null;
        }
    }
    
    /**
     * Loads the URL for a Salesforce Document.
     */
    private String loadDocumentURL(String devName) {
        try {
            List<Document> documentList = [
                SELECT Id, Name
                FROM Document
                WHERE DeveloperName = :devName
                LIMIT 1
            ];
            if (!documentList.isEmpty()) {
                return '/servlet/servlet.FileDownload?file=' + documentList[0].Id;
            }
        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Load Document Error: ' + ex.getMessage()));
        }
        return '';
    }

    /**
     * Loads other Contacts in the same account for CC options.
     */
    private void loadAvailableRecipients(Contact primaryContact) {
        if (primaryContact == null || primaryContact.AccountId == null) return;
        
        try {
            List<Contact> allContacts = [
                SELECT Id, Name, Email, AccountId
                FROM Contact
                WHERE Id != :primaryContact.Id AND AccountId = :primaryContact.AccountId
                ORDER BY Name
                LIMIT 1000 // Limit as in Dev Org
            ];

            for (Contact c : allContacts) {
                if (String.isNotBlank(c.Email)) {
                    AvailableRecipients.add(new SelectOption(c.Email, c.Name));
                    ccEmails_map.put(c.Id, c.Email);
                }
            }
        } catch (Exception ex) {
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Load Recipients Error: ' + ex.getMessage()));
        }
    }


    /**
     * Loads the Email Template and custom settings.
     */
    private void loadTemplateSettings() {
        try {
            // Simulating Dev Org logic using SetEmailTemplates__c
            EmailTemplates_uniqueName = [
                SELECT Axolt__Template_Unique_Name__c, Axolt__OrgWideEmailAddress__c, Axolt__Html_Body__c, Axolt__TemplateAsAttachment__c
                FROM Axolt__SetEmailTemplates__c // Assuming a namespaced object
                WHERE Name = 'Order_Documents' // Assuming this is the record name
                LIMIT 1
            ];

            if (EmailTemplates_uniqueName.isEmpty()){
                // Default values if custom setting is not found, similar to Dev Org
                Axolt__SetEmailTemplates__c defaultTemplate = new Axolt__SetEmailTemplates__c(
                    Axolt__Template_Unique_Name__c = TEMPLATE_DEV_NAME, // Use the developer name
                    Axolt__TemplateAsAttachment__c = true,
                    Axolt__Html_Body__c = true
                );
                EmailTemplates_uniqueName.add(defaultTemplate);
            }
            
            String devName = EmailTemplates_uniqueName[0].Axolt__Template_Unique_Name__c;
            if (String.isNotBlank(devName)){
                MailselectedTemplate = [
                    SELECT Id, Subject, HtmlValue, Body
                    FROM EmailTemplate
                    WHERE DeveloperName = :devName AND IsActive = TRUE
                    LIMIT 1
                ];
                isHtmlEmail = EmailTemplates_uniqueName[0].Axolt__Html_Body__c;
            } else {
                 ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.INFO, 'To SetUp Email Template provide Unique Template Name or Contact your Administrator'));
            }

        } catch (Exception ex) {
             ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Load Template Settings Error: ' + ex.getMessage()));
        }
    }


    // ----------------------------------------------------
    // ACTIONS
    // ----------------------------------------------------

    /**
     * Used to assign the CC string from the UI.
     */
    public void assignCC() {
        // The Dev Org logic seems to expect this to be called via a page action,
        // and EmailsCC would be bound to an input field.
        if (EmailsCC == null) EmailsCC = ''; 
        system.debug('EmailsCC : ' + EmailsCC);
    }
    
    /**
     * Builds the ccEmails list from the comma-separated string 'contactids'
     * (This is the original Dev Org logic, but your new buildCcEmail is different)
     */
    public void buildCcEmail() {
        // Dev Org original logic
        if (String.isNotBlank(contactids)) {
            String[] strArray = contactids.split(',');
            ccEmails = strArray; // This seems to just put contact IDs into ccEmails list
        } else {
            ccEmails = new List<String>();
        }
        
        // **NOTE:** Your Dev Org's logic for buildCcEmail seems to be incorrect, 
        // as it assigns CONTACT IDs to the ccEmails list, which should hold emails.
        // The sandbox's implementation in `EstimateDocCls` is closer to what is typically needed.
        // I will keep the sandbox's implementation for better functionality, but rename it
        // and adjust to use the Dev Org's property names.

        // I will use the Dev Org's property `contactids` (instead of `param1` from Sandbox) 
        // for the Contact ID string, but I'll implement the Sandbox's logic to fetch emails.

        String raw = contactids; // Using the Dev Org's property

        if (String.isBlank(raw)) {
            EmailsCC = '';
            ccEmails = new List<String>();
            return;
        }

        ccEmails.clear();

        for (String cid : raw.split(',')) {
            try {
                // Fetch email from Contact ID
                Contact c = [SELECT Email FROM Contact WHERE Id = :cid LIMIT 1];
                if (String.isNotBlank(c.Email)) ccEmails.add(c.Email);
            } catch (Exception ex) {
                // Handle exception
            }
        }
        EmailsCC = String.join(ccEmails, ',');
    }


    /**
     * Loads the Email Content for preview.
     */
    public void Email_Details() {
        if (MailselectedTemplate == null || SO == null || currentContact == null) return;
        
        try {
            // 1. Define the merge context (the records to use for merge fields)
            // targetId is the recipient (Contact, Lead, or User)
            Id targetId = currentContact.Id;
            // whatId is the related record (Order, Account, etc.)
            Id whatId = SO.Id;
    
            // 2. Use the built-in method to render the template
            // This method performs the merge field substitution and returns the result.
            // It does NOT perform DML or send the email.
            Messaging.SingleEmailMessage email = Messaging.renderStoredEmailTemplate(
                MailselectedTemplate.Id,
                targetId,
                whatId
            );
            
            // 3. Extract the merged content
            EmailSubject = email.getSubject();
            // The render method automatically populates both HTML and Plain Text bodies
            TextBody = email.getPlainTextBody();
            HtmlBody = email.getHtmlBody();
    
        } catch (Exception e) {
            // Use your existing exception handling
            ApexPages.addMessage(new ApexPages.Message(
                ApexPages.Severity.ERROR, 
                'Email Details Error: ' + e.getMessage() + ' @ Line Number ' + e.getLineNumber()
            ));
        }
    }

    /**
     * Sends the SO/Estimate via Email with PDF attachment.
     */
    public PageReference sendSO() {
        List<OrgWideEmailAddress> orgaddress = new List<OrgWideEmailAddress>();
        try {
            if (String.isBlank(toEmail_id)) {
                 ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'To Email Address is required.'));
                 return null;
            }

            // 1. Get the base URL for content rendering
            String csfdcBaseURL = System.Url.getOrgDomainUrl().toExternalForm().substringBetween('https://', '.my.salesforce.com') + '.file.force.com';
            
            // 2. Create the PageReference to render the Email Template as a PDF
            PageReference pageRef;
            if (Test.isRunningTest()) {
                 pageRef = new PageReference('/testpage'); // Test mock
            } else {
                 // Use templaterenderer to get the final rendered body for PDF
                 pageRef = new PageReference('https://' + csfdcBaseURL + 
                                             '/email/templaterenderer?id=' + MailselectedTemplate.Id + 
                                             '&recipient_type_id=' + currentContact.Id + 
                                             '&related_to_id=' + SO.Id + 
                                             '&base_href=https://' + csfdcBaseURL + 'salesforce.com' + 
                                             '&preview_frame=previewFrame&render_type=REPLACED_HTML_BODY' + 
                                             '&setupid=CommunicationTemplatesEmail&val=' + ApexPages.currentPage().getParameters().get('val'));
            }

            // 3. Generate the PDF Attachment
            Attachment invoiceAttachment;
            if (Test.isRunningTest()) {
                 invoiceAttachment = new Attachment( 
                    Name = SO.Name + '.pdf', 
                    contentType = 'application/pdf', 
                    body = Blob.valueOf('Dummy PDF content'), 
                    ParentId = SO.Id
                 );
            } else {
                 invoiceAttachment = new Attachment( 
                    Name = SO.Name + '.pdf', 
                    contentType = 'application/pdf', 
                    body = pageRef.getContentAsPdf(), 
                    ParentId = SO.Id
                 );
            }

            // 4. Create Email Message
            Messaging.SingleEmailMessage email = new Messaging.SingleEmailMessage();
            
            // Set Org Wide Email Address or Sender Display Name
            String senderName = DEFAULT_SENDER_NAME; // Using a placeholder for Label.SenderDisplayName
            String orgWideEmailAddress = EmailTemplates_uniqueName[0].Axolt__OrgWideEmailAddress__c;

            if (String.isNotBlank(orgWideEmailAddress)){
                 orgaddress = [SELECT Id FROM OrgWideEmailAddress WHERE Address = :orgWideEmailAddress LIMIT 1];
                 if (!orgaddress.isEmpty()) email.setOrgWideEmailAddressId(orgaddress[0].Id);
            } else {
                 email.setSenderDisplayName(senderName);
            }

            // Set TO addresses
            email.setToAddresses(toEmail_id.split(','));
            
            // Set CC addresses
            if (String.isNotBlank(EmailsCC)){
                email.setCcAddresses(EmailsCC.split(','));
            } else if (!ccEmails.isEmpty()) {
                email.setCcAddresses(ccEmails);
            }

            email.setBccSender(false);
            email.setUseSignature(false);
            email.setTreatBodiesAsTemplate(true);
            email.setSubject(EmailSubject);

            // Set Body (Html or Plain Text wrapped in <pre> tags)
            if (isHtmlEmail) {
                 email.setHtmlBody(TextBody);
            } else { 
                 String HtmlEmailBody = '<pre style="font-size: 14px;font-family: sans-serif;">' + TextBody + '</pre>';
                 email.setHtmlBody(HtmlEmailBody);
            }

            // Attach PDF if configured
            if (EmailTemplates_uniqueName[0].Axolt__TemplateAsAttachment__c) {
                 Messaging.EmailFileAttachment attach = new Messaging.EmailFileAttachment();
                 attach.setFileName('Estimate Order:' + SO.Name + '.pdf');
                 attach.setBody(invoiceAttachment.body); 
                 email.setFileAttachments(new Messaging.EmailFileAttachment[]{ attach });
            }

            // 5. Send Email
            Messaging.SendEmailResult[] Email_Result = Messaging.sendEmail(new Messaging.SingleEmailMessage[]{ email });
            MailSent = Email_Result.get(0).isSuccess();

            if (MailSent){ 
                 ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.CONFIRM, 'Email Sent Successfully'));
            } else {
                 ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, Email_Result.get(0).getErrors()[0].getMessage()));
            }

        } catch (Exception e){
            ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Send SO Error: ' + e.getMessage() + ' @ Line Number ' + e.getLineNumber()));
        }
        return null;
    }


    /**
     * Button: PDF. Opens the same VF page as a PDF.
     */
    public PageReference createPDF() {
         try {
            String csfdcBaseURL = System.Url.getOrgDomainUrl().toExternalForm().substringBetween('https://', '.my.salesforce.com') + '.file.force.com';
            
            // Use templaterenderer to get the final rendered body for PDF, just like Dev Org
            PageReference pageRef = new PageReference('https://' + csfdcBaseURL + 
                                                     '/email/templaterenderer?id=' + MailselectedTemplate.Id + 
                                                     '&recipient_type_id=' + currentContact.Id + 
                                                     '&related_to_id=' + SO.Id + 
                                                     '&base_href=https://' + csfdcBaseURL + 'salesforce.com' + 
                                                     '&preview_frame=previewFrame&render_type=REPLACED_HTML_BODY' + 
                                                     '&setupid=CommunicationTemplatesEmail&val=' + ApexPages.currentPage().getParameters().get('val'));
            
            // The Dev Org redirects to a different VF page (OrderPDF) with parameters.
            // I will simulate that redirection logic.
            String ReceiveURL = '/apex/EstimateDocPdf?Id=' + soname + '&custId=' + cusId; 
            PageReference finalPage = new PageReference(ReceiveURL);
            
            // NOTE: The Dev Org logic in createPDF is contradictory. It builds a templaterenderer
            // URL but then returns a PageReference to a different VF page ('/apex/OrderPDF')
            // which likely handles the final PDF rendering. The sandbox logic was closer to 
            // what is typically needed if your current VF page API name is being passed in 'val'.
            // I'm sticking to the Dev Org's final return logic.
            
            return finalPage;
        } catch (Exception e) {
             ApexPages.addMessage(new ApexPages.Message(ApexPages.Severity.ERROR, 'Create PDF Error: ' + e.getMessage() + ' @ Line Number ' + e.getLineNumber()));
            return null;
        }
    }


    /**
     * Back to SO record.
     */
    public PageReference Back2SO() {
        if (SO == null) return null;
        return new PageReference('/' + SO.Id);
    }
    
    /**
     * Exception logging (from Dev Org).
     */
     public void exceptionMethod(Exception e, String methodName){
         exceptionMsg = 'Inside ' + methodName + ', ' + e.getTypeName() + ', ' + e.getMessage() + ', Line : ' + e.getLineNumber();
     }
}