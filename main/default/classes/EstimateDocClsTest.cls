@isTest
private class EstimateDocClsTest {

    // ----------------------------------------------------
    // TEST SETUP
    // ----------------------------------------------------
    @testSetup
    static void setupData() {
        // 1. Create Non-Setup Objects (Account, Contact, Order, etc.)
        Account acc = new Account(Name = 'Test Account');
        insert acc;

        Contact mainContact = new Contact(
            FirstName = 'Main',
            LastName = 'Recipient',
            Email = 'main@test.com',
            AccountId = acc.Id
        );
        insert mainContact;

        Contact ccContact = new Contact(
            FirstName = 'CC',
            LastName = 'Recipient',
            Email = 'cc@test.com',
            AccountId = acc.Id
        );
        insert ccContact;

        // Custom Addresses
        Axolt__Address__c billTo = new Axolt__Address__c(
            Axolt__Customer__c = acc.Id,
            Axolt__City__c = 'New York',
            Axolt__State__c = 'NY',
            Axolt__Postal_Code__c = '10001'
            //Axolt__Country__c = 'USA'
        );
        insert billTo;

        Axolt__Address__c shipTo = new Axolt__Address__c(
            Axolt__Customer__c = acc.Id,
            Axolt__City__c = 'Boston',
            Axolt__State__c = 'MA',
            Axolt__Postal_Code__c = '02108'
            //Axolt__Country__c = 'USA'
        );
        insert shipTo;

        // Order
        Order ord = new Order(
            AccountId = acc.Id,
            EffectiveDate = Date.today(),
            Status = 'Draft',
            Axolt__Bill_To_Address__c = billTo.Id,
            Axolt__Ship_To_Address__c = shipTo.Id,
            Axolt__Contact__c = mainContact.Id
        );
        insert ord;

        // Document (For Logo)
        Id folderId = UserInfo.getUserId(); 
        Document doc = new Document(
            Name = 'Test Logo',
            DeveloperName = 'Invoice',
            Body = Blob.valueOf('Test Image'),
            FolderId = folderId,
            IsPublic = true,
            Type = 'png'
        );
        insert doc;

        // Custom Setting
        Axolt__SetEmailTemplates__c setting = new Axolt__SetEmailTemplates__c(
            Name = 'Order_Documents',
            Axolt__Template_Unique_Name__c = 'Estimate_Document',
            Axolt__OrgWideEmailAddress__c = 'test@orgwide.com',
            Axolt__Html_Body__c = true,
            Axolt__TemplateAsAttachment__c = true
        );
        insert setting;

        // 2. Create Setup Objects (EmailTemplate)
        // FIX: Wrap this in System.runAs to avoid MIXED_DML_OPERATION
        System.runAs(new User(Id = UserInfo.getUserId())) {
            EmailTemplate validTemplate = new EmailTemplate(
                isActive = true,
                Name = 'Estimate Document',
                DeveloperName = 'Estimate_Document',
                TemplateType = 'custom',
                FolderId = folderId,
                Subject = 'Estimate for Order {!Order.Name}',
                HtmlValue = '<html><body>Hello {!Contact.FirstName}, here is your order.</body></html>',
                Body = 'Hello {!Contact.FirstName}, here is your order.'
            );
            insert validTemplate;
        }
    }

    // ----------------------------------------------------
    // TEST METHODS
    // ----------------------------------------------------

    @isTest
    static void testConstructorAndLoad() {
        Order ord = [SELECT Id FROM Order LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE Email = 'main@test.com' LIMIT 1];

        Test.setCurrentPage(Page.EstimateDocPdf); // Use a valid page reference or default
        ApexPages.currentPage().getParameters().put('Id', ord.Id);
        ApexPages.currentPage().getParameters().put('custId', con.Id);

        Test.startTest();
        EstimateDocCls controller = new EstimateDocCls();
        Test.stopTest();

        System.assertEquals(ord.Id, controller.SO.Id, 'Order should be loaded');
        System.assertEquals(con.Id, controller.currentContact.Id, 'Contact should be loaded');
        System.assertNotEquals(null, controller.imageURl, 'Image URL should be generated');
        System.assertNotEquals(null, controller.MailselectedTemplate, 'Email Template should be loaded');
    }

    @isTest
    static void testCCLogic() {
        Order ord = [SELECT Id FROM Order LIMIT 1];
        Contact mainCon = [SELECT Id FROM Contact WHERE Email = 'main@test.com' LIMIT 1];
        Contact ccCon = [SELECT Id FROM Contact WHERE Email = 'cc@test.com' LIMIT 1];

        Test.setCurrentPage(Page.EstimateDocPdf);
        ApexPages.currentPage().getParameters().put('Id', ord.Id);
        ApexPages.currentPage().getParameters().put('custId', mainCon.Id);

        EstimateDocCls controller = new EstimateDocCls();

        controller.EmailsCC = 'manual@test.com';
        controller.assignCC();
        
        // Pass CC Contact ID to simulate selection
        controller.contactids = ccCon.Id; 
        
        Test.startTest();
        controller.buildCcEmail();
        Test.stopTest();

        System.assert(controller.ccEmails.contains('cc@test.com'), 'CC List should contain the contacts email');
    }

    @isTest
    static void testEmailDetailsAndSend() {
        Order ord = [SELECT Id, Name FROM Order LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE Email = 'main@test.com' LIMIT 1];

        Test.setCurrentPage(Page.EstimateDocPdf);
        ApexPages.currentPage().getParameters().put('Id', ord.Id);
        ApexPages.currentPage().getParameters().put('custId', con.Id);

        EstimateDocCls controller = new EstimateDocCls();
        
        // Ensure template is loaded before rendering
        System.assertNotEquals(null, controller.MailselectedTemplate, 'Template must be loaded for this test');

        controller.Email_Details();
        
        controller.toEmail_id = 'recipient@test.com';
        controller.EmailsCC = 'cc@test.com';

        Test.startTest();
        controller.sendSO();
        Test.stopTest();

        System.assertEquals(true, controller.MailSent, 'MailSent flag should be true');
    }
    
    @isTest
    static void testSendEmailFailure() {
        EstimateDocCls controller = new EstimateDocCls();
        controller.toEmail_id = null;
        
        Test.startTest();
        controller.sendSO();
        Test.stopTest();
        
        Boolean errorFound = false;
        for(ApexPages.Message msg : ApexPages.getMessages()){
            if(msg.getSummary().contains('To Email Address is required')){
                errorFound = true;
            }
        }
        System.assert(errorFound, 'Should display error if To Email is missing');
    }

    @isTest
    static void testPDFAndNavigation() {
        Order ord = [SELECT Id, Name FROM Order LIMIT 1];
        Contact con = [SELECT Id FROM Contact WHERE Email = 'main@test.com' LIMIT 1];

        Test.setCurrentPage(Page.EstimateDocPdf);
        ApexPages.currentPage().getParameters().put('Id', ord.Id);
        ApexPages.currentPage().getParameters().put('custId', con.Id);

        EstimateDocCls controller = new EstimateDocCls();

        Test.startTest();
        PageReference pdfRef = controller.createPDF();
        System.assertNotEquals(null, pdfRef);
        
        PageReference backRef = controller.Back2SO();
        System.assertEquals('/' + ord.Id, backRef.getUrl());
        Test.stopTest();
    }
    
    @isTest
    static void testExceptionLogging() {
        EstimateDocCls controller = new EstimateDocCls();
        controller.exceptionMethod(new NullPointerException(), 'Test');
        System.assert(controller.exceptionMsg.contains('NullPointerException'));
    }
}