global with sharing class AddProduct{
    @AuraEnabled(cacheable = true)
    global static Wrapper fetchInitailDetails(){
        Wrapper wr = new Wrapper();
        try{
            Axolt__Employees__c currEmp;
            for (Axolt__Employees__c record : [Select Id, Name, Axolt__Employee_User__c,Axolt__Company__c
                                        from Axolt__Employees__c
                                        where Axolt__Employee_User__c = :Userinfo.getUserId() AND Axolt__Active__c = true
                                        
                                        order by CreatedDate Asc
                                        Limit 1])
                currEmp = record;
            if (currEmp == null) wr.error.add('Employee not found for current user, please select Employee');
            else
                wr.currEmp = currEmp;
            Schema.DescribeFieldResult fieldResultOrdStatus = Order.Status.getDescribe();
            List<Schema.PicklistEntry> ordStatus = fieldResultOrdStatus.getPicklistValues();
            for (Schema.PicklistEntry f : ordStatus)
                wr.ordStatus.add(new SelectOptions(f.getValue(), f.getLabel()));
            Schema.DescribeFieldResult fieldResultShipmentType = Order.Axolt__Shipment_Type__c.getDescribe();
            List<Schema.PicklistEntry> ordShipType = fieldResultShipmentType.getPicklistValues();
            for (Schema.PicklistEntry f : ordShipType)
                wr.ShipmentType.add(new SelectOptions(f.getValue(), f.getLabel()));
        } catch (Exception e){ wr.error.add(e.getMessage() + '   Line:' + e.getLineNumber()); }
        return wr;
    }

    @AuraEnabled(cacheable = true)
    global static Wrapper fetchAccDetails(String accId){
        Wrapper wr = new Wrapper();
        try{
            system.debug('AZ fetchAccDetails accId' + accId);
            Contact con;
            Axolt__Address__c billToAdd;
            Axolt__Address__c shipToAdd;
            Axolt__Profiling__c custProfile;
            for (Account record : [Select Id, Name, Axolt__Account_Profile__c, Axolt__Account_Profile__r.Name, Axolt__Order_Profile__c, Axolt__Order_Profile__r.Name, Axolt__Order_Profile__r.Axolt__Channel__c, Axolt__Order_Profile__r.Axolt__Price_Book__c, Axolt__Order_Profile__r.Axolt__Account_Profile__c, Axolt__Order_Profile__r.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c, AccountNumber, Axolt__Company__c,Axolt__Company__r.Name, Axolt__Organisation_Business_Unit__c, Axolt__Available_Credit_Balance__c, Website, Phone, Fax, Axolt__VAT_registration_number__c
                                   from Account
                                   where Id = :accId
                                   
                                   Limit 1]){
                wr.acc = record;
            }

            for (Contact record : [Select Id, Name, MobilePhone, Email, Phone, Title
                                   from Contact
                                   where AccountId = :accId                                   
                                   order by Axolt__Primary__c DESC, CreatedDate ASC
                                   Limit 1]){
                con = record;
            }
            if (con == null) wr.error.add('Contact Not Found');
            else
                wr.con = con;
            for (Axolt__Address__c record : [Select id, Name, Axolt__Address_Line1__c, Axolt__Address_Line2__c, Axolt__Address_Line3__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                      from Axolt__Address__c
                                      Where Axolt__Customer__c = :accId AND Axolt__Active__c = true AND Axolt__Is_Billing_Address__c = true
                                      
                                      order by Axolt__Primary__c DESC, CreatedDate ASC
                                      Limit 1]){
                billToAdd = record;
            }
            if (billToAdd == null) wr.error.add('Bill To Address Not Found');
            else
                wr.billToAdd = billToAdd;
            for (Axolt__Address__c record : [Select id, Name, Axolt__Address_Line1__c, Axolt__Address_Line2__c, Axolt__Address_Line3__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                      from Axolt__Address__c
                                      Where Axolt__Customer__c = :accId AND Axolt__Active__c = true AND Axolt__Is_Shipping_Address__c = true
                                      
                                      order by Axolt__Primary__c DESC, CreatedDate ASC
                                      Limit 1]){
                shipToAdd = record;
            }
            if (shipToAdd == null) wr.error.add('Ship To Address Not Found');
            else
                wr.shipToAdd = shipToAdd;
            for (Axolt__Profiling__c record : [Select Id, Name, Axolt__Channel__c, Axolt__Price_Book__c, Axolt__Account_Profile__c, Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c
                                        from Axolt__Profiling__c
                                        where Id = :wr.acc.Axolt__Order_Profile__c AND Axolt__Active__c = True
                                        
                                        order by Axolt__Default__c DESC
                                        Limit 1]){
                custProfile = record;
            }
            if (custProfile != null)
                wr.custProfile = custProfile;
            wr.isMultiCurrency = Schema.getGlobalDescribe().containsKey('CurrencyType');
            if (wr.isMultiCurrency) wr.orderCurrency = (String) Database.Query('select CurrencyIsoCode from Account where Id=:accId  Limit 1')[0].get('CurrencyIsoCode');
            wr.allCurrencies.add(new SelectOptions(wr.orderCurrency, wr.orderCurrency));
            // if (wr.isMultiCurrency) wr.allCurrencies = AddProduct.getCurrenyList('Account', 'CurrencyIsoCode');
        } catch (Exception e){ wr.error.add(e.getMessage() + '   Line:' + e.getLineNumber()); }
        return wr;
    }

    


    // global static List<SelectOptions> getCurrenyList(String Object_Name1, String Field_name){
    //     List<SelectOptions> allCurrencies = new List<SelectOptions>();
    //     //String Field_name='CurrencyIsoCode';
    //     Schema.SObjectType targetObject = Schema.getGlobalDescribe().get(Object_Name1);//From the Object Api name retrieving the SObject
    //     Sobject Object_name = targetObject.newSObject();
    //     Schema.sObjectType sobject_type = Object_name.getSObjectType(); //grab the sobject that was passed
    //     Schema.DescribeSObjectResult sobject_describe = sobject_type.getDescribe(); //describe the sobject
    //     Map<String, Schema.SObjectField> field_map = sobject_describe.fields.getMap(); //get a map of fields for the passed sobject
    //     List<Schema.PicklistEntry> pick_list_values = field_map.get(Field_name).getDescribe().getPickListValues(); //grab the list of picklist values for the passed field on the sobject
    //     for (Schema.PicklistEntry a : pick_list_values){
    //          //for all values in the picklist list
    //         allCurrencies.add(new SelectOptions(a.getValue(), a.getLabel()));
    //     }
    //     return allCurrencies;
    // }

    global class Wrapper{
        @AuraEnabled
        global List<String> error{ get; set; }

        @AuraEnabled
        global Account acc{ get; set; }

        @AuraEnabled
        global Contact con{ get; set; }

        @AuraEnabled
        global Axolt__Address__c billToAdd{ get; set; }

        @AuraEnabled
        global Axolt__Address__c shipToAdd{ get; set; }

        @AuraEnabled
        global Axolt__Employees__c currEmp{ get; set; }

        @AuraEnabled
        global Date todayDate{ get; set; }

        @AuraEnabled
        global List<SelectOptions> ordStatus{ get; set; }

        @AuraEnabled
        global List<SelectOptions> ShipmentType{ get; set; }

        @AuraEnabled
        global Axolt__Profiling__c custProfile{ get; set; }

        @AuraEnabled
        global String orderCurrency{ get; set; }

        @AuraEnabled
        global List<SelectOptions> allCurrencies{ get; set; }

        @AuraEnabled
        global boolean isMultiCurrency{ get; set; }

        global Wrapper(){
            error = new List<String>();
            acc = new Account();
            con = new Contact();
            billToAdd = new Axolt__Address__c();
            shipToAdd = new Axolt__Address__c();
            currEmp = new Axolt__Employees__c();
            todayDate = date.today();
            ordStatus = new List<SelectOptions>();
            ShipmentType = new List<SelectOptions>();
            custProfile = new Axolt__Profiling__c();
            orderCurrency = UserInfo.getDefaultCurrency();
            allCurrencies = new List<SelectOptions>();
            isMultiCurrency = false;
        }

    }

    global class SelectOptions{
        @AuraEnabled
        global String value{ get; set; }

        @AuraEnabled
        global String label{ get; set; }

        global SelectOptions(String value, String label){
            this.value = value;
            this.label = label;
        }

    }

    // @AuraEnabled(cacheable = true)
    // global static Contact fetchContactDetails(String contId){
    //     return [Select Id, Name, MobilePhone, Email, Phone, Title
    //             from Contact
    //             where Id = :contId
    //             
    //             Limit 1];
    // }
   

    // global static String readXMLResponse(XmlStreamReader reader, String sxmltag){
    //     string retValue;
    //     while (reader.hasNext()){
    //         if (reader.getEventType() == XmlTag.START_ELEMENT){
    //             if (reader.getLocalName() == sxmltag){
    //                 reader.next();
    //                 if (reader.getEventType() == XmlTag.characters){
    //                     retValue = reader.getText();
    //                 }
    //             }
    //         }
    //         reader.next();
    //     }
    //     return retValue;
    // }

   

    // @AuraEnabled(cacheable = true)
    // global static Axolt__Profiling__c OrderProfile(String ordProfileId){
    //     try{
    //         return [Select Id, Name, Axolt__Channel__c, Axolt__Price_Book__c, Axolt__Account_Profile__c, Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c
    //                 from Axolt__Profiling__c
    //                 where Id = :ordProfileId AND Axolt__Active__c = true
                    
    //                 Limit 1];
    //     } catch (Exception e){ }return null;
    // }

    // @AuraEnabled(cacheable = true)
    // global static Axolt__Employees__c currentEmp(String empId){
    //     try{
    //         return [Select Id, Name, Axolt__Employee_User__c
    //                 from Axolt__Employees__c
    //                 where Id = :empId
                    
    //                 Limit 1];
    //     } catch (Exception e){
    //     } return null;
    // }

 
    
    
    //
    
public class ProductOrderHistorySorter implements Comparator<ProductWrapper> {
    public Integer compare(ProductWrapper a, ProductWrapper b) {

        // 1️⃣ Ordered-before products first
        if (a.orderedBefore != b.orderedBefore) {
            return a.orderedBefore ? -1 : 1;
        }

        // 2️⃣ Both ordered before → sort by most recent
        if (a.orderedBefore && b.orderedBefore) {
            if (a.lastOrderedDate == null && b.lastOrderedDate == null) return 0;
            if (a.lastOrderedDate == null) return 1;
            if (b.lastOrderedDate == null) return -1;

            Long diff = b.lastOrderedDate.getTime() - a.lastOrderedDate.getTime();
            if (diff > 0) return 1;
            if (diff < 0) return -1;
            return 0;
        }

        // 3️⃣ Everything else → keep existing order
        return 0;
    }
}


 	@AuraEnabled(cacheable = true)//Changed  // abu
    public static List<ProductWrapper> initialProductsV2(String currProfile, String billToAddId, String shipToAddId, String searchItem ,String category, String subCategory, Id customerAccountId, Id orderId, String shipmentType){
        //new param added 'customerAccountId'
        List<ProductWrapper> prodWrap = new List<ProductWrapper>();
          Boolean doSortByPastOrders = true;
        try{
            
            Axolt__Profiling__c profile = (Axolt__Profiling__c)JSON.deserialize(currProfile, Axolt__Profiling__c.class);
             Map<Id, Datetime> productLastOrderedDate = new Map<Id, Datetime>();
            if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == null) profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c = 'Destination';
            Set<Id> siteIds = new Set<Id>();
            Axolt__Address__c TaxAddress = new Axolt__Address__c();
            Id TaxAddressId;
            List<Axolt__Distribution_Channel__c> DistributionChannels = [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Primary__c, Axolt__Site__r.Axolt__Address__c
                                                                  from Axolt__Distribution_Channel__c
                                                                  where Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                                                  
                                                                  limit 100];
            Order ord;
            Boolean dcFound=false;
            if(orderId!=null){
                ord=[select Id, Name,Axolt__Distribution_Channel__c from Order where id=:orderId];
            }
            if(ord!=null && ord.Axolt__Distribution_Channel__c!=null){
                for (Axolt__Distribution_Channel__c DC : DistributionChannels){
                   // siteIds.add(DC.Axolt__Site__c);
                   // System.debug('Dc site here: '+siteIds);
                    if(DC.Id == ord.Axolt__Distribution_Channel__c){TaxAddressId=DC.Axolt__Site__r.Axolt__Address__c;dcFound=true;break;}
                    System.debug('tax address id here: '+TaxAddressId);
                }
            }
            if (DistributionChannels.size() > 0){
                for (Axolt__Distribution_Channel__c DC : DistributionChannels){
                    siteIds.add(DC.Axolt__Site__c);
                    System.debug('Dc site here: '+siteIds);
                    if(!dcFound && DC.Axolt__Primary__c == true)TaxAddressId=DC.Axolt__Site__r.Axolt__Address__c;
                    System.debug('tax address id here: '+TaxAddressId);
                }
            }
            Map<String, Axolt__State_Tax_Rule__c> rules=new Map<String, Axolt__State_Tax_Rule__c>();
            for(Axolt__State_Tax_Rule__c  rule:Axolt__State_Tax_Rule__c.getAll().values()){
                rules.put(rule.Name.toLowerCase(), rule);//rule.Has_Nexus__c(true/false), rule.Sourcing_Rule__c (Origin/Destination)
            }
            System.debug('siteIds->'+siteIds);
            Boolean isTaxCheck=false;
            Boolean isOrigin = false;Boolean isPickup=false;
            Axolt__Functionality_Control__c FC = new Axolt__Functionality_Control__c();
            FC = Axolt__Functionality_Control__c.getValues(userInfo.getuserid());
            if(FC == null){ FC = Axolt__Functionality_Control__c.getValues(userInfo.getProfileId());   
                           if(FC==null) FC = Axolt__Functionality_Control__c.getInstance();  }
            if(FC != null){
                isTaxCheck =FC.Axolt__Tax_Apply_on_Epos__c; //CHANGE
            }
            String sellerState='';
            if(shipmentType != null && shipmentType.equalsIgnoreCase('Pickup')) {
                isPickup = true;
            }
            if(isTaxCheck == true && TaxAddressId!=null){
                System.debug('TaxAddressId here: '+TaxAddressId);
                TaxAddress=[Select Id, Name , Axolt__Postal_Code__c, Axolt__City__c, Axolt__State__c, Axolt__Country__c from Axolt__Address__c where Id=:TaxAddressId] ;
                if (TaxAddress != null && String.isNotBlank(TaxAddress.Axolt__State__c)) {
                    // 2. Normalize the state string to handle "TX", "Texas", "texas", etc.
                    sellerState = TaxAddress.Axolt__State__c.trim();
                    
                    // 3. Match against both the full name and the ISO code
                    //if (sellerState.equalsIgnoreCase('Texas') || sellerState.equalsIgnoreCase('TX')) {
                    //    isOrigin = true;
                   // }
                    if(rules.containsKey(sellerState.toLowerCase()) && rules.get(sellerState.toLowerCase()).Axolt__Sourcing_Rule__c=='Origin'){
                        isOrigin=true;
                    }
                }
            }
            //including this code to ensure f the user is taxable or not
            List<Account> custAcc=new List<Account>();

            System.debug('customerAccountId '+ customerAccountId);
            if (customerAccountId != null) {
                custAcc = [
                    SELECT Id, Axolt__Tax_on_Sales__c
                    FROM Account
                    WHERE Id = :customerAccountId
                    LIMIT 1
                ];
            }
            Boolean isCustTaxable=true;
            if(custAcc!=null && !custAcc.IsEmpty()){
                isCustTaxable = custAcc[0].Axolt__Tax_on_Sales__c;
            }
            System.debug('isCustTaxable: '+isCustTaxable);
            //new code end
                          if (doSortByPastOrders && customerAccountId != null) {
                            System.debug('doSortByPatOrders is true ans customerAccountId is not null');
                for (OrderItem oi : [
                        SELECT Product2Id, Order.CreatedDate
                        FROM OrderItem
                        WHERE Order.AccountId = :customerAccountId
                        AND Product2Id != null
                        ORDER BY Order.CreatedDate DESC
                        LIMIT 2000
                    ]) {
                        if (!productLastOrderedDate.containsKey(oi.Product2Id)) {
                            productLastOrderedDate.put(oi.Product2Id, oi.Order.CreatedDate);
                        }
                    }

            }
            System.debug('productLastOrderedDate '+productLastOrderedDate);              
                String searchProductBy = '%' + searchItem + '%';
                List<Product2> searchProdList = new List<Product2>();

                // --- STEP 1: Build Dynamic Query for Product2 ---
                String prodQuery = 'SELECT Id, Name FROM Product2 WHERE IsActive = TRUE';

                // If search text is provided, filter by Name/Code
                if (String.isNotBlank(searchItem)) {
                    prodQuery += ' AND (Name LIKE :searchProductBy OR ProductCode LIKE :searchProductBy)';
                }

                // If filters are selected, add them to the query
                if (String.isNotBlank(category)) {
                    prodQuery += ' AND Axolt__Category__c = :category';
                }
                if (String.isNotBlank(subCategory)) {
                    prodQuery += ' AND Axolt__Sub_Category__c = :subCategory';
                }

                prodQuery += '  ORDER BY Name LIMIT 100';

                // Execute the dynamic query
                searchProdList = Database.query(prodQuery);

                // --- STEP 2: Collect IDs ---
                Set<Id> searchProdIds = new Set<Id>();
                for (Product2 pr : searchProdList) {
                    searchProdIds.add(pr.Id);
                }

                // --- STEP 3: Fetch PricebookEntries ---
                List<PricebookEntry> pbe = new List<PricebookEntry>();

                // Logic: If we have specific search IDs OR if search is empty but filters are applied
                if (searchProdIds.size() > 0) {
                    pbe = [SELECT UnitPrice, Axolt__Purchase_Price__c, Product2.Id, Product2.Name, Product2.ProductCode,Product2.StockKeepingUnit,
                                Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, 
                                Product2.Axolt__Is_Kit__c, Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, 
                                Product2.QuantityUnitOfMeasure, Product2.Axolt__Is_Subscribe__c,
                                Product2.Axolt__Category__c, Product2.Axolt__Sub_Category__c, Product2.Axolt__Track_Inventory__c
                        FROM PricebookEntry
                        WHERE Pricebook2Id = :profile.Axolt__Price_Book__c 
                        AND Product2Id IN :searchProdIds 
                        AND IsActive = TRUE
                         
                        ORDER BY CreatedDate DESC 
                        LIMIT 12];
                } 
                // Default state: If everything is null/empty, show default recent products
                else if (String.isBlank(searchItem) && String.isBlank(category) && String.isBlank(subCategory)) {
                    pbe = [SELECT UnitPrice, Axolt__Purchase_Price__c, Product2.Id, Product2.Name, Product2.ProductCode,Product2.StockKeepingUnit, 
                                Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, 
                                Product2.Axolt__Is_Kit__c, Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, 
                                Product2.QuantityUnitOfMeasure, Product2.Axolt__Is_Subscribe__c,Product2.Axolt__Track_Inventory__c,
                                Product2.Axolt__Category__c, Product2.Axolt__Sub_Category__c 
                        FROM PricebookEntry
                        WHERE Pricebook2Id = :profile.Axolt__Price_Book__c 
                        AND IsActive = TRUE
                         
                        ORDER BY CreatedDate DESC 
                        LIMIT 12];
                }

                // --- STEP 4: Define productIds for Inventory/Tax/Discount logic ---
                Set<Id> productIds = new Set<Id>();
                for (PricebookEntry pb1 : pbe) {
                    productIds.add(pb1.Product2.Id);
                }
                            
            List<Axolt__Inventory_Stock__c> WarehouseItemInventoryStocks = new List<Axolt__Inventory_Stock__c>();
            
            if (productIds.size() > 0){
                WarehouseItemInventoryStocks = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__Warehouse__c, Axolt__product__c, Axolt__Number_of_Item_In_Stock__c, Axolt__BOM__c
                                                From Axolt__Inventory_Stock__c
                                                Where Axolt__product__c In:productIds And Axolt__Active__c = true And Axolt__Warehouse__c In:siteIds And Axolt__Number_of_Item_In_Stock__c > 0
                                                
                                                limit 1000];
            }
            
            System.debug('WarehouseItemInventoryStocks->'+WarehouseItemInventoryStocks);
            Map<String, Decimal> stockView = new Map<String, Decimal>();
            
            for (Id prId : productIds){
                Decimal stock = 0;
                for (Axolt__Inventory_Stock__c inven : WarehouseItemInventoryStocks){ if (prId == inven.Axolt__product__c){ stock += inven.Axolt__Number_of_Item_In_Stock__c;
                                                                                                            }
                                                                             }
                stockView.put(prId, stock);
            }
            System.debug('stockView ->'+stockView);
            
            //=========Discount Plan==============
            Integer currentQuantity = 1;
            List<Axolt__Tier_Discount_Allocation__c> TDAS = new List<Axolt__Tier_Discount_Allocation__c>();
            TDAS = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__product__c, Axolt__Tier__c, Axolt__Tier__r.Axolt__Ceiling_Unit__c, Axolt__Tier__r.Axolt__Floor_Unit__c, Axolt__Tier__r.Axolt__Active__c, Axolt__Discount_Plan__c, Axolt__Discount_Plan__r.Name, Axolt__Discount_Plan__r.Axolt__Active__c, Axolt__Default__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Value__c
                    From Axolt__Tier_Discount_Allocation__c
                    Where Axolt__Order_Profile__c = :profile.Id And Axolt__Price_Book__c = :profile.Axolt__Price_Book__c AND Axolt__product__c In:productIds And Axolt__Tier__r.Axolt__Floor_Unit__c <= :currentQuantity And Axolt__Tier__r.Axolt__Ceiling_Unit__c >= :currentQuantity And Axolt__Tier__r.Axolt__Active__c = true And Axolt__Discount_Plan__r.Axolt__Active__c = true And Axolt__Active__c = true
                    
                    limit 100];
            
            List<Id> discountPlanIds = new List<Id>();
            for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){ if (TDA.Axolt__Discount_Plan__c != Null) discountPlanIds.add(TDA.Axolt__Discount_Plan__c);
                                                        }
            List<Axolt__Discount_Plan__c> discounts = new List<Axolt__Discount_Plan__c>();
            discounts = [Select id, Name, Axolt__Active__c, Axolt__Ceiling_Discount_Percentage__c, Axolt__Default_Discount_Percentage__c, Axolt__Description__c, Axolt__Floor_Discount_Percentage__c, Axolt__Status__c, Axolt__Default_Discount_Value__c, Axolt__Ceiling_Discount_Value__c, Axolt__Floor_Discount_Value__c
                         From Axolt__Discount_Plan__c
                         Where Id In:discountPlanIds And Axolt__Active__c = True
                         
                         limit 100];
            
            Map<Id, Axolt__Discount_Plan__c> discountMap = new Map<Id, Axolt__Discount_Plan__c>();
            for (Axolt__Discount_Plan__c dis : discounts){ discountMap.put(dis.id, dis);
                                                  }
            
            Map<Id, List<Axolt__Discount_Plan__c>> discountPlans = new Map<Id, List<Axolt__Discount_Plan__c>>();
            Map<Id, List<Axolt__Tier_Discount_Allocation__c>> tierDiscAllocation = new Map<Id, List<Axolt__Tier_Discount_Allocation__c>>();
            for (PricebookEntry pbPro : pbe){
                List<Axolt__Discount_Plan__c> myDiscountPlans = new List<Axolt__Discount_Plan__c>();
                List<Axolt__Tier_Discount_Allocation__c> myTierDiscAlc = new List<Axolt__Tier_Discount_Allocation__c>();
                for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){ if (pbPro.Product2.Id == TDA.Axolt__product__c && TDA.Axolt__Discount_Plan__c != Null){ myDiscountPlans.add(discountMap.get(TDA.Axolt__Discount_Plan__c));myTierDiscAlc.add(TDA);
                                                                                                                                      }
                                                            }
                discountPlans.put(pbPro.Product2.Id, myDiscountPlans);
                tierDiscAllocation.put(pbPro.Product2.Id, myTierDiscAlc);
            }
            
            //==============/Discount Plan===========================
            
            //=============Taxex Calculation start=====================
            Date todayDate = system.today();
            List<Axolt__Tax__c> profileTax = new List<Axolt__Tax__c>();
            List<Axolt__Tax__c> baseprofileTax = new List<Axolt__Tax__c>();
            /* profileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
            from Axolt__Tax__c
            where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c = Null AND Axolt__Active__c = true
            
            order by Axolt__Province__c DESC
            limit 100];*/
            
            
            List<Axolt__Tax__c> productprofileTax = new List<Axolt__Tax__c>();
            productprofileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
                                 from Axolt__Tax__c
                                 where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c != Null AND Axolt__Product__c In:productIds AND Axolt__Active__c = true
                                 
                                 order by Axolt__Province__c DESC
                                 limit 100];
            
            Axolt__Address__c ordBillToAdd;
            Axolt__Address__c ordShipToAdd;
            if (billToAddId != '' && billToAddId != null)
                ordBillToAdd = [Select Id, Name, Axolt__Active__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                from Axolt__Address__c
                                where Id = :billToAddId AND Axolt__Active__c = true
                                
                                Limit 1];
            if (shipToAddId != '' && shipToAddId != null)
                ordShipToAdd = [Select Id, Name, Axolt__Active__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                from Axolt__Address__c
                                where Id = :shipToAddId AND Axolt__Active__c = true
                                
                                Limit 1];
            String TaxPostalCode = '';
            String TaxCity = '';
            String TaxProvince = '';
            String TaxCountry = '';
            if (ordBillToAdd != Null){
                if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == 'Origin'){
                    if (ordBillToAdd.Axolt__Postal_Code__c != Null && ordBillToAdd.Axolt__Postal_Code__c != '') TaxPostalCode = ordBillToAdd.Axolt__Postal_Code__c;
                    if (ordBillToAdd.Axolt__City__c != Null && ordBillToAdd.Axolt__City__c != '')
                        TaxCity = ordBillToAdd.Axolt__City__c;
                    if (ordBillToAdd.Axolt__State__c != Null && ordBillToAdd.Axolt__State__c != '') TaxProvince = ordBillToAdd.Axolt__State__c;
                    if (ordBillToAdd.Axolt__Country__c != Null && ordBillToAdd.Axolt__Country__c != '')
                        TaxCountry = ordBillToAdd.Axolt__Country__c;
                }
            }
            
            if (ordShipToAdd != Null){
                if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == 'Destination'){
                    if (ordShipToAdd.Axolt__Postal_Code__c != Null && ordShipToAdd.Axolt__Postal_Code__c != '') TaxPostalCode = ordShipToAdd.Axolt__Postal_Code__c;               
                    if (ordShipToAdd.Axolt__City__c != Null && ordShipToAdd.Axolt__City__c != '')//code from - added by Asra 12/12/25
                        TaxCity = ordShipToAdd.Axolt__City__c;
                    if (ordShipToAdd.Axolt__State__c != Null && ordShipToAdd.Axolt__State__c != '') TaxProvince = ordShipToAdd.Axolt__State__c;
                    if (ordShipToAdd.Axolt__Country__c != Null && ordShipToAdd.Axolt__Country__c != '')
                        TaxCountry = ordShipToAdd.Axolt__Country__c;//to here was missing - added by Asra 12/12/25
                }
            }
            
            
            Id profId=profile.Id;
            String baseQuery =
                'SELECT Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, ' +
                'Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Postal_Code__c, Axolt__Province__c, Axolt__Tax_Sourcing_Rule__c, ' +
                'Axolt__Tax_Rate__c, Axolt__Type__c ' +
                'FROM Axolt__Tax__c ' +
                'WHERE Axolt__Account_Profile__c = :profId ' +
                'AND Axolt__Effective_Date__c <= :todayDate ' +
                'AND Axolt__Expiry_Date__c >= :todayDate ' +
                'AND Axolt__Type__c = \'Sales Tax\' ' +
                'AND Axolt__Tax_Rate__c != NULL ' +
                'AND Axolt__Product__c = NULL ' +
                'AND Axolt__Active__c = true ';
            
            // if (!String.isBlank(TaxCountry)) {
            //     baseQuery += ' AND Axolt__Country__c = :TaxCountry';
            // }
            // if (!String.isBlank(TaxProvince)) {
            //     baseQuery += ' AND Axolt__Province__c = :TaxProvince';
            // }
            // if (!String.isBlank(TaxCity)) {
            //     baseQuery += ' AND Axolt__City__c = :TaxCity';
            // }
            // if (!String.isBlank(TaxPostalCode)) {
            //     baseQuery += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
            // }

            //new code below
            String effectiveProvince = TaxProvince;
            if (!String.isBlank(TaxCountry) && TaxCountry.equalsIgnoreCase('Canada') && !String.isBlank(TaxProvince)) {
                String stateLower = TaxProvince.toLowerCase().trim();
                if (PROVINCE_MAP.containsKey(stateLower)) {
                    effectiveProvince = PROVINCE_MAP.get(stateLower); // Converts "Ontario" to "ON"
                }
            }

            if (!String.isBlank(TaxCountry)) {
                baseQuery += ' AND Axolt__Country__c = :TaxCountry';

                // 1. USA Logic: Include everything available
                if (TaxCountry.equalsIgnoreCase('US') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('United States')) {
                    if (!String.isBlank(TaxProvince)) {
                        baseQuery += ' AND Axolt__Province__c = :TaxProvince';
                    }
                    if (!String.isBlank(TaxPostalCode)) {
                        baseQuery += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                    }
                    // TaxCity remains commented out as per your requirement
                } 
                // 2. CANADA Logic: Include only Province
                else if (TaxCountry.equalsIgnoreCase('Canada')) {
                    if (!String.isBlank(TaxProvince)) {
                        baseQuery += ' AND Axolt__Province__c = :effectiveProvince';
                    }
                    // City and Postal Code are intentionally excluded for Canada
                }
                // 3. INTERNATIONAL Logic: (Other than US/Canada)
                else {
                    // Only Country__c is included (already added at the start of the block)
                }
            }
            //new code end
            
            baseQuery += ' ORDER BY Axolt__Province__c DESC LIMIT 100';
            baseprofileTax = Database.query(baseQuery);            
            System.debug('raq baseprofileTax-> '+baseprofileTax);
            //profileTax = Database.query(baseQuery);
            Boolean isNexus=false;Boolean nonUS=false;
            if(ordShipToAdd!=null && ordShipToAdd.Axolt__State__c!=null){
                if((rules.containsKey(ordShipToAdd.Axolt__State__c.toLowerCase()) && rules.get(ordShipToAdd.Axolt__State__c.toLowerCase()).Axolt__Has_Nexus__c) ){
                    isNexus=true;
                }
            }
            if(isPickup==true && sellerState!=null && rules.containsKey(sellerState.toLowerCase()) && rules.get(sellerState.toLowerCase()).Axolt__Has_Nexus__c){
                isNexus=true;
            }
            if(ordShipToAdd!=null && ordShipToAdd.Axolt__Country__c!=null && ordShipToAdd.Axolt__Country__c!='United States' && ordShipToAdd.Axolt__Country__c!='US' && ordShipToAdd.Axolt__Country__c!='USA'){
                    nonUS=true;
                }
            
            if (isCustTaxable==true  && isTaxCheck == true && baseprofileTax.size()>0){ //&& isNexus==true
                if ((isOrigin==true && isNexus==true && ordShipToAdd!=null && ordShipToAdd.Axolt__State__c!=null && ordShipToAdd.Axolt__State__c.toLowerCase()==sellerState.toLowerCase()) || (isNexus==true && isPickup==true)){//baseprofileTax[0].Axolt__Tax_Sourcing_Rule__c == 'Origin' && TaxAddress !=null  ordShipToAdd.Axolt__State__c=='Texas'
                    if (TaxAddress.Axolt__Postal_Code__c != Null && TaxAddress.Axolt__Postal_Code__c != '') TaxPostalCode = TaxAddress.Axolt__Postal_Code__c;               
                    if (TaxAddress.Axolt__City__c != Null && TaxAddress.Axolt__City__c != '')//code from - added by Asra 12/12/25
                        TaxCity = TaxAddress.Axolt__City__c;
                    if (TaxAddress.Axolt__State__c != Null && TaxAddress.Axolt__State__c != '') TaxProvince = TaxAddress.Axolt__State__c;
                    if (TaxAddress.Axolt__Country__c != Null && TaxAddress.Axolt__Country__c != '')
                        TaxCountry = TaxAddress.Axolt__Country__c;//to here was missing - added by Asra 12/12/25

                    //new code below to handle different region tax
                        String effectiveProvince2 = TaxProvince;
                        if (!String.isBlank(TaxCountry) && TaxCountry.equalsIgnoreCase('Canada') && !String.isBlank(TaxProvince)) {
                            String stateLower = TaxProvince.toLowerCase().trim();
                            if (PROVINCE_MAP.containsKey(stateLower)) {
                                effectiveProvince2 = PROVINCE_MAP.get(stateLower); // Normalizes "Ontario" to "ON"
                            }
                        }

                        //new code end
                    
                    String baseQuery2 =
                        'SELECT Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, ' +
                        'Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Postal_Code__c, Axolt__Province__c, Axolt__Tax_Sourcing_Rule__c, ' +
                        'Axolt__Tax_Rate__c, Axolt__Type__c ' +
                        'FROM Axolt__Tax__c ' +
                        'WHERE Axolt__Account_Profile__c = :profId ' +
                        'AND Axolt__Effective_Date__c <= :todayDate ' +
                        'AND Axolt__Expiry_Date__c >= :todayDate ' +
                        'AND Axolt__Type__c = \'Sales Tax\' ' +
                        'AND Axolt__Tax_Rate__c != NULL ' +
                        'AND Axolt__Product__c = NULL ' +
                        'AND Axolt__Active__c = true ';
                    
                    // if (!String.isBlank(TaxCountry)) {
                    //     baseQuery2 += ' AND Axolt__Country__c = :TaxCountry';
                    // }
                    // if (!String.isBlank(TaxProvince)) {
                    //     baseQuery2 += ' AND Axolt__Province__c = :TaxProvince';
                    // }
                    // if (!String.isBlank(TaxCity)) {
                    //     baseQuery2 += ' AND Axolt__City__c = :TaxCity';
                    // }
                    // if (!String.isBlank(TaxPostalCode)) {
                    //     baseQuery2 += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                    // }

                    if (!String.isBlank(TaxCountry)) {
                        baseQuery2 += ' AND Axolt__Country__c = :TaxCountry';
                        System.debug('tax country '+TaxCountry);
                        // SCENARIO A: USA - Include State and Postal Code
                        if (TaxCountry.equalsIgnoreCase('US') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('United States')) {
                            if (!String.isBlank(effectiveProvince2)) {
                                baseQuery2 += ' AND Axolt__Province__c = :effectiveProvince2';
                                System.debug('effectiveProvince2 US '+effectiveProvince2);
                            }
                            if (!String.isBlank(TaxPostalCode)) {
                                baseQuery2 += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                                System.debug('TaxPostalCode '+TaxPostalCode);
                            }
                        } 
                        // SCENARIO B: CANADA - Include only Province (Normalized)
                        else if (TaxCountry.equalsIgnoreCase('Canada')) {
                            if (!String.isBlank(effectiveProvince2)) {
                                baseQuery2 += ' AND Axolt__Province__c = :effectiveProvince2';
                                System.debug('effectiveProvince2 CA '+effectiveProvince2);
                            }
                            // Per requirement: Postal Code and City are skipped for Canada
                        }
                        // SCENARIO C: INTERNATIONAL - Only Country filter is applied (done above)
                    }
                    System.debug('profId '+profId);
                    
                    baseQuery2 += ' ORDER BY Axolt__Province__c DESC LIMIT 100';
                    
                    profileTax = Database.query(baseQuery2);
                    
                }else if(isNexus==true){
                    profileTax = Database.query(baseQuery);
                }else if(nonUS){
                    profileTax = Database.query(baseQuery);
                }
            }else if (isCustTaxable==true && isNexus==true && isTaxCheck == false){
        //     profileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
        // from Axolt__Tax__c
        // where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c = Null AND Axolt__Active__c = true
        
        // order by Axolt__Province__c DESC
        // limit 100];
                      profileTax = Database.query(baseQuery);       
            }
            
            //=============Taxex Calculation end=====================
            
            //fetch subscription plans
            List<Axolt__Subscription_Plan__c> subPlans = new List<Axolt__Subscription_Plan__c>();
            subPlans = [Select Id, Name, Axolt__Active__c, Axolt__Duration_label__c, Axolt__Duration_Unit__c, Axolt__Description__c,
                        Axolt__Order_Delivery_Frequency__c, Axolt__Billing_Period__c
                        from Axolt__Subscription_Plan__c
                        where Axolt__Active__c = true
                        
                        limit 100];
            
            
            for (PricebookEntry pb : pbe){
                
                List<SelectOptions> options = new List<SelectOptions>();
                options.add(new SelectOptions('', '--None--'));
                if (discountPlans.get(pb.Product2.Id) != null){
                    for (Axolt__Discount_Plan__c dis : discountPlans.get(pb.Product2.Id)){ options.add(new SelectOptions(dis.Id, dis.Name));
                                                                                  }
                }
                
                //=============taxes start==================
                Axolt__Tax__c tax;//=new Axolt__Tax__c();
                Boolean taxFound = false;
                Decimal vatAmount = 0;
                Decimal anotherTax = 0;
                String taxId = '';
                
                //Product Taxes
                if (isCustTaxable==true && productprofileTax.size() > 0){
                    for (Axolt__Tax__c ProductTax : productprofileTax){
                        if (pb.Product2.Id == ProductTax.Axolt__Product__c){
                            if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == TaxPostalCode && ProductTax.Axolt__Province__c == TaxProvince && ProductTax.Axolt__Country__c == TaxCountry)){
                                tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                            }
                            if (!taxFound){
                                if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__Province__c == TaxProvince && ProductTax.Axolt__Country__c == TaxCountry)){
                                    tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){
                                if ((TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__City__c == Null && ProductTax.Axolt__Province__c == Null && ProductTax.Axolt__Country__c == TaxCountry)){
                                    tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){
                                if (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__City__c == Null && ProductTax.Axolt__Province__c == Null && ProductTax.Axolt__Country__c == Null){ tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                                                                                                                                                       }
                            }
                        }
                    }
                }
                //Profile Taxes
                if (!taxFound && isCustTaxable==true){
                    if (profileTax.size() > 0){
                        // for (Axolt__Tax__c profileTax1 : profileTax){ if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == TaxPostalCode && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                                                                                    }
                        //                                       if (!taxFound){  if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                                           }
                        //                                                     }
                        //                                       if (!taxFound){ if ((TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__City__c == Null && profileTax1.Axolt__Province__c == Null && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                      }
                        //                                                     }
                        //                                       if (!taxFound){ if (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__City__c == Null && profileTax1.Axolt__Province__c == Null && profileTax1.Axolt__Country__c == Null){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                  }
                        //                                                     }
                        //                                      }
                        String effectiveProvince3 = TaxProvince;
                        if (TaxCountry != null && TaxCountry.equalsIgnoreCase('Canada') && String.isNotBlank(TaxProvince)) {
                            String stateLower = TaxProvince.toLowerCase().trim();
                            if (PROVINCE_MAP.containsKey(stateLower)) {
                                effectiveProvince3 = PROVINCE_MAP.get(stateLower);
                            }
                        }
                        for (Axolt__Tax__c profileTax1 : profileTax) {
                            if (taxFound) break; 
                            System.debug('TaxCountry '+ TaxCountry);
                            System.debug('TaxProvince '+TaxProvince);
                            System.debug('TaxPostalCode '+TaxPostalCode);
                            // --- CASE A: USA (Prioritize Postal Code, then State) ---
                            if (TaxCountry != null && (TaxCountry.equalsIgnoreCase('United States') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('US'))) {
                                // Priority 1: Exact Match (Zip Code)
                                if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Postal_Code__c == TaxPostalCode) {
                                 //   assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                } 
                                // Priority 2: State Match (Postal Code on record is null)
                                else if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == TaxProvince && String.isBlank(profileTax1.Axolt__Postal_Code__c)) {
                                  //  assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                            // --- CASE B: CANADA (Match only on Province/Code) ---
                            else if (TaxCountry != null && TaxCountry.equalsIgnoreCase('Canada')) {
                                // Only check Province (using normalized code) - Ignore Postal Code/City
                                if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == effectiveProvince3) {
                                   // assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                            // --- CASE C: INTERNATIONAL (Match only on Country) ---
                            else if (String.isNotBlank(TaxCountry)&& 
                                !TaxCountry.equalsIgnoreCase('US') && 
                                !TaxCountry.equalsIgnoreCase('USA') && 
                                !TaxCountry.equalsIgnoreCase('United States') && 
                                !TaxCountry.equalsIgnoreCase('Canada')) {
                                // Exact Country match where Province and Postal are null on the Tax record
                                if (profileTax1.Axolt__Country__c!=null && profileTax1.Axolt__Country__c.equalsIgnoreCase(TaxCountry) ) {
                                   // assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                        }
                    }
                }
                //=============taxes end==================
                
                ProductWrapper pw = new ProductWrapper();
                pw.pbe = pb;
                if(pb.Product2.Axolt__Is_Subscribe__c){ pw.subPlans = subPlans;}
                if (pb.Product2.Axolt__BOM__c != null){ pw.version = pb.Product2.Axolt__BOM__c;}
                pw.CurrentDiscounts = options;
                pw.stock = stockView.get(pb.Product2.Id) != null ? stockView.get(pb.Product2.Id) : 0.00;
                pw.disPlans = discountPlans.get(pb.Product2.Id) != null ? discountPlans.get(pb.Product2.Id) : new List<Axolt__Discount_Plan__c>();
                pw.tierDists = tierDiscAllocation.get(pb.Product2.Id) != null ? tierDiscAllocation.get(pb.Product2.Id) : new List<Axolt__Tier_Discount_Allocation__c>();
                pw.tax = tax != null ? tax : new Axolt__Tax__c();
                pw.vatAmount = vatAmount;
                pw.otherTax = anotherTax;
                pw.totalTaxAmount = vatAmount + anotherTax;
                pw.orderedBefore = doSortByPastOrders && productLastOrderedDate.containsKey(pb.Product2.Id);
                pw.lastOrderedDate = productLastOrderedDate.get(pb.Product2.Id);
                prodWrap.add(pw);
                
            }
        } catch (Exception e){
            System.debug('error -> '+e.getMessage()+', Line:'+e.getLineNumber());
        }
        System.debug('prodWrap ->'+prodWrap);
        if (doSortByPastOrders) {
            prodWrap.sort(new ProductOrderHistorySorter());
        }
        return prodWrap;
    }
    
    private static final List<String> US_STATES = new List<String>{
        'Alabama', 'Arizona', 'California', 'Colorado', 'Connecticut', 'Florida', 
        'Georgia', 'Illinois', 'Indiana', 'Iowa', 'Kansas', 'Kentucky', 
        'Louisiana', 'Maryland', 'Massachusetts', 'Michigan', 'Minnesota', 
        'Mississippi', 'Missouri', 'Nevada', 'New Jersey', 'New Mexico', 
        'New York', 'North Carolina', 'North Dakota', 'Ohio', 'Oklahoma', 
        'Pennsylvania', 'South Carolina', 'Tennessee', 'Texas', 'Utah', 
        'Vermont', 'Virginia', 'Washington', 'West Virginia', 'Wisconsin'
    };
    
    private static final Map<String, String> PROVINCE_MAP = new Map<String, String>{
        'alberta' => 'AB',
        'british columbia' => 'BC',
        'manitoba' => 'MB',
        'new brunswick' => 'NB',
        'newfoundland and labrador' => 'NL',
        'northwest territories' => 'NT',
        'nova scotia' => 'NS',
        'nunavut' => 'NU',
        'ontario' => 'ON',
        'prince edward island' => 'PE',
        'quebec' => 'QC',
        'saskatchewan' => 'SK',
        'yukon' => 'YT'
    };


    // methord added by Abubakar
    @AuraEnabled(cacheable = true)
    global static List<ProductWrapper> initialProductsByDC(String currProfile, String billToAddId, String shipToAddId, String searchItem, String dcId, String productId, String customerAccountId, String distributionChannelId){
        List<ProductWrapper> prodWrap = new List<ProductWrapper>();
        Boolean isDcIdFound = true;
        if(dcId == null || dcId == ''){
            System.debug('Distribution channel not foud');
            isDcIdFound = false;
            // return prodWrap;
        }else{
            System.debug('Distribution channel found');
            isDcIdFound = true;
        }
        try{
			System.debug('order Dist channel Id '+distributionChannelId);
            Axolt__Profiling__c profile = (Axolt__Profiling__c)JSON.deserialize(currProfile, Axolt__Profiling__c.class);

            if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == null) profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c = 'Destination';
            Set<Id> siteIds = new Set<Id>();

            List<Axolt__Distribution_Channel__c> DistributionChannels = new List<Axolt__Distribution_Channel__c>();

            if(isDcIdFound){
                DistributionChannels = [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Site__r.Axolt__Address__c, Axolt__Primary__c
                                            from Axolt__Distribution_Channel__c
                                            where id=:dcId AND Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                            
                                            limit 100];
            }else{
                DistributionChannels = [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Site__r.Axolt__Address__c, Axolt__Primary__c
                                            from Axolt__Distribution_Channel__c
                                            where Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                            
                                            limit 100];
            }
            
            if (DistributionChannels.size() > 0){
                for (Axolt__Distribution_Channel__c DC : DistributionChannels){
                    siteIds.add(DC.Axolt__Site__c);
                }
            }else{
                System.debug('No Distribution channel found for DC id = ' + dcId);
                return prodWrap;
            }
            System.debug('siteIds->'+siteIds);

            String searchProductBy = '%' + searchItem + '%';
            List<Product2> searchProdList = new List<Product2>();

            if(productId == null || productId == ''){
                searchProdList = [Select Id, Name
                                             from Product2
                                             where (Name like:searchProductBy OR ProductCode like:searchProductBy)
                                             
                                             Limit 50];
            }else{
                searchProdList = [Select Id, Name
                                             from Product2
                                             where Id =:productId AND (Name like:searchProductBy OR ProductCode like:searchProductBy)
                                             
                                             Limit 50];
            }
            system.debug('searchProdList -> '+searchProdList);
            Set<Id> searchProdIds = new Set<Id>();
            for (Product2 pr : searchProdList)
                searchProdIds.add(pr.Id);

                system.debug('searchProdIds -> '+searchProdIds);
                List<PricebookEntry> pbe = new List<PricebookEntry>();

            if (searchProdIds.size() > 0)
                pbe = [Select UnitPrice, Axolt__Purchase_Price__c, Product2.Id, Product2.Name, Product2.ProductCode, Product2.StockKeepingUnit, Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, Product2.Axolt__Is_Kit__c, Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, Product2.QuantityUnitOfMeasure, Product2.Axolt__Is_Subscribe__c
                       from PricebookEntry
                       where Pricebook2Id = :profile.Axolt__Price_Book__c AND Product2Id IN (Select Id
                                                                                      From Product2
                                                                                      where IsActive = TRUE AND Id In:searchProdIds) AND IsActive = TRUE
                        ORDER BY CreatedDate DESC
                       Limit 12 ];
            if (searchItem == '')
                pbe = [Select UnitPrice, Axolt__Purchase_Price__c, Product2.Id, Product2.Name, Product2.ProductCode, Product2.StockKeepingUnit, Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, Product2.Axolt__Is_Kit__c,Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, Product2.QuantityUnitOfMeasure, Product2.Axolt__Is_Subscribe__c
                       from PricebookEntry
                       where Pricebook2Id = :profile.Axolt__Price_Book__c AND Product2Id IN (Select Id
                                                                                      From Product2
                                                                                      where IsActive = TRUE) AND IsActive = TRUE
                        ORDER BY CreatedDate DESC
                       Limit 12];

            System.debug('pbe ->'+pbe);
                       Set<Id> productIds = new Set<Id>();
            for (PricebookEntry pb1 : pbe){        productIds.add(pb1.Product2.Id); }System.debug('productIds ->'+productIds);



                           List<Axolt__Inventory_Stock__c> WarehouseItemInventoryStocks = new List<Axolt__Inventory_Stock__c>();

            if (productIds.size() > 0){
                WarehouseItemInventoryStocks = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__Warehouse__c, Axolt__product__c, Axolt__Number_of_Item_In_Stock__c, Axolt__BOM__c
                                                From Axolt__Inventory_Stock__c
                                                Where Axolt__product__c In:productIds And Axolt__Active__c = true And Axolt__Warehouse__c In:siteIds And Axolt__Number_of_Item_In_Stock__c > 0
                                                
                                                limit 1000];
            }

            System.debug('WarehouseItemInventoryStocks->'+WarehouseItemInventoryStocks);
            Map<String, Decimal> stockView = new Map<String, Decimal>();

            for (Id prId : productIds){
                Decimal stock = 0;
                for (Axolt__Inventory_Stock__c inven : WarehouseItemInventoryStocks){ if (prId == inven.Axolt__product__c){ stock += inven.Axolt__Number_of_Item_In_Stock__c;
                    }
                }
                stockView.put(prId, stock);
            }
            System.debug('stockView ->'+stockView);

            //=========Discount Plan==============
            Integer currentQuantity = 1;
            List<Axolt__Tier_Discount_Allocation__c> TDAS = new List<Axolt__Tier_Discount_Allocation__c>();
            TDAS = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__product__c, Axolt__Tier__c, Axolt__Tier__r.Axolt__Ceiling_Unit__c, Axolt__Tier__r.Axolt__Floor_Unit__c, Axolt__Tier__r.Axolt__Active__c, Axolt__Discount_Plan__c, Axolt__Discount_Plan__r.Name, Axolt__Discount_Plan__r.Axolt__Active__c, Axolt__Default__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Value__c
                    From Axolt__Tier_Discount_Allocation__c
                    Where Axolt__Order_Profile__c = :profile.Id And Axolt__Price_Book__c = :profile.Axolt__Price_Book__c AND Axolt__product__c In:productIds And Axolt__Tier__r.Axolt__Floor_Unit__c <= :currentQuantity And Axolt__Tier__r.Axolt__Ceiling_Unit__c >= :currentQuantity And Axolt__Tier__r.Axolt__Active__c = true And Axolt__Discount_Plan__r.Axolt__Active__c = true And Axolt__Active__c = true
                    
                    limit 100];

            List<Id> discountPlanIds = new List<Id>();
            for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){ if (TDA.Axolt__Discount_Plan__c != Null) discountPlanIds.add(TDA.Axolt__Discount_Plan__c);
            }
            List<Axolt__Discount_Plan__c> discounts = new List<Axolt__Discount_Plan__c>();
            discounts = [Select id, Name, Axolt__Active__c, Axolt__Ceiling_Discount_Percentage__c, Axolt__Default_Discount_Percentage__c, Axolt__Description__c, Axolt__Floor_Discount_Percentage__c, Axolt__Status__c, Axolt__Default_Discount_Value__c, Axolt__Ceiling_Discount_Value__c, Axolt__Floor_Discount_Value__c
                         From Axolt__Discount_Plan__c
                         Where Id In:discountPlanIds And Axolt__Active__c = True
                         
                         limit 100];

            Map<Id, Axolt__Discount_Plan__c> discountMap = new Map<Id, Axolt__Discount_Plan__c>();
            for (Axolt__Discount_Plan__c dis : discounts){ discountMap.put(dis.id, dis);
            }

            Map<Id, List<Axolt__Discount_Plan__c>> discountPlans = new Map<Id, List<Axolt__Discount_Plan__c>>();
            Map<Id, List<Axolt__Tier_Discount_Allocation__c>> tierDiscAllocation = new Map<Id, List<Axolt__Tier_Discount_Allocation__c>>();
            for (PricebookEntry pbPro : pbe){
                List<Axolt__Discount_Plan__c> myDiscountPlans = new List<Axolt__Discount_Plan__c>();
                List<Axolt__Tier_Discount_Allocation__c> myTierDiscAlc = new List<Axolt__Tier_Discount_Allocation__c>();
                for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){ if (pbPro.Product2.Id == TDA.Axolt__product__c && TDA.Axolt__Discount_Plan__c != Null){ myDiscountPlans.add(discountMap.get(TDA.Axolt__Discount_Plan__c));myTierDiscAlc.add(TDA);
                    }
                }
                discountPlans.put(pbPro.Product2.Id, myDiscountPlans);
                tierDiscAllocation.put(pbPro.Product2.Id, myTierDiscAlc);
            }

            //==============/Discount Plan===========================

            //=============Taxex Calculation start=====================
            if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == null) profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c = 'Destination';
            Axolt__Address__c TaxAddress = new Axolt__Address__c();
            Id TaxAddressId;
            if (DistributionChannels.size() > 0){
                if(distributionChannelId!=null && distributionChannelId!=''){
                    List<Axolt__Distribution_Channel__c> DistributionChannelsV2 =
                        [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Site__r.Axolt__Address__c
                                            from Axolt__Distribution_Channel__c
                                            where id=:distributionChannelId AND Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                            
                                            limit 100];
                    for (Axolt__Distribution_Channel__c DC : DistributionChannelsV2){
                        if(DC.Id == distributionChannelId){
                            TaxAddressId=DC.Axolt__Site__r.Axolt__Address__c;
                            System.debug('tax address id here: '+TaxAddressId);
                            break;
                        }
                    }
                }
                if(TaxAddressId==null){
                    for (Axolt__Distribution_Channel__c DC : DistributionChannels){
                        if(DC.Axolt__Primary__c == true){
                            TaxAddressId=DC.Axolt__Site__r.Axolt__Address__c;
                            System.debug('tax address id here: '+TaxAddressId);
                            break;
                        }
                    }
                }
            }
            Boolean isTaxCheck=false;
            Axolt__Functionality_Control__c FC = new Axolt__Functionality_Control__c();
            FC = Axolt__Functionality_Control__c.getValues(userInfo.getuserid());
            if(FC == null){ FC = Axolt__Functionality_Control__c.getValues(userInfo.getProfileId());   
                           if(FC==null) FC = Axolt__Functionality_Control__c.getInstance();  }
            if(FC != null){
                isTaxCheck =FC.Axolt__Tax_Apply_on_Epos__c; //CHANGE
            }
            Map<String, Axolt__State_Tax_Rule__c> rules=new Map<String, Axolt__State_Tax_Rule__c>();
            for(Axolt__State_Tax_Rule__c  rule:Axolt__State_Tax_Rule__c.getAll().values()){
                rules.put(rule.Name.toLowerCase(), rule);//rule.Has_Nexus__c(true/false), rule.Sourcing_Rule__c (Origin/Destination)
            }
            Boolean isOrigin=false;String sellerState='';
            if(isTaxCheck == true && TaxAddressId!=null){
                System.debug('TaxAddressId here: '+TaxAddressId);
                TaxAddress=[Select Id, Name , Axolt__Postal_Code__c, Axolt__City__c, Axolt__State__c, Axolt__Country__c from Axolt__Address__c where Id=:TaxAddressId] ;
                if (TaxAddress != null && String.isNotBlank(TaxAddress.Axolt__State__c)) {
                    // 2. Normalize the state string to handle "TX", "Texas", "texas", etc.
                    sellerState = TaxAddress.Axolt__State__c.trim();
                    
                    // 3. Match against both the full name and the ISO code
                    // if (sellerState.equalsIgnoreCase('Texas') || sellerState.equalsIgnoreCase('TX')) {
                    //     isOrigin = true;
                    // }
                    if(rules.containsKey(sellerState.toLowerCase()) && rules.get(sellerState.toLowerCase()).Axolt__Sourcing_Rule__c=='Origin'){
                        isOrigin=true;
                    }
                }
            }
            List<Account> custAcc=new List<Account>();

            System.debug('customerAccountId '+ customerAccountId);

            if(customerAccountId!=null && customerAccountId!=''){
                custAcc=[Select Id, Axolt__Tax_on_Sales__c from Account where Id=:customerAccountId];
            }
            Boolean isCustTaxable=true;
            if(custAcc!=null && !custAcc.IsEmpty()){
                isCustTaxable = custAcc[0].Axolt__Tax_on_Sales__c;
            }
            System.debug('isCustTaxable: '+isCustTaxable);
            
            Date todayDate = system.today();
            List<Axolt__Tax__c> profileTax = new List<Axolt__Tax__c>();
            List<Axolt__Tax__c> baseprofileTax = new List<Axolt__Tax__c>();
           /* profileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
                          from Axolt__Tax__c
                          where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c = Null AND Axolt__Active__c = true
                          
                          order by Axolt__Province__c DESC
                          limit 100];*/

            List<Axolt__Tax__c> productprofileTax = new List<Axolt__Tax__c>();
            productprofileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
                                 from Axolt__Tax__c
                                 where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c != Null AND Axolt__Product__c In:productIds AND Axolt__Active__c = true
                                 
                                 order by Axolt__Province__c DESC
                                 limit 100];

            Axolt__Address__c ordBillToAdd;
            Axolt__Address__c ordShipToAdd;
            if (billToAddId != '' && billToAddId != null)
                ordBillToAdd = [Select Id, Name, Axolt__Active__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                from Axolt__Address__c
                                where Id = :billToAddId AND Axolt__Active__c = true
                                
                                Limit 1];
            if (shipToAddId != '' && shipToAddId != null)
                ordShipToAdd = [Select Id, Name, Axolt__Active__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                from Axolt__Address__c
                                where Id = :shipToAddId AND Axolt__Active__c = true
                                
                                Limit 1];
            String TaxPostalCode = '';
            String TaxCity = '';
            String TaxProvince = '';
            String TaxCountry = '';
            if (ordBillToAdd != Null){
                if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == 'Origin'){
                    if (ordBillToAdd.Axolt__Postal_Code__c != Null && ordBillToAdd.Axolt__Postal_Code__c != '') TaxPostalCode = ordBillToAdd.Axolt__Postal_Code__c;
                    if (ordBillToAdd.Axolt__City__c != Null && ordBillToAdd.Axolt__City__c != '')
                        TaxCity = ordBillToAdd.Axolt__City__c;
                    if (ordBillToAdd.Axolt__State__c != Null && ordBillToAdd.Axolt__State__c != '') TaxProvince = ordBillToAdd.Axolt__State__c;
                    if (ordBillToAdd.Axolt__Country__c != Null && ordBillToAdd.Axolt__Country__c != '')
                        TaxCountry = ordBillToAdd.Axolt__Country__c;
                }
            }

            if (ordShipToAdd != Null){
                if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == 'Destination'){
                    if (ordShipToAdd.Axolt__Postal_Code__c != Null && ordShipToAdd.Axolt__Postal_Code__c != '') TaxPostalCode = ordShipToAdd.Axolt__Postal_Code__c;                }
                    if (ordShipToAdd.Axolt__City__c != Null && ordShipToAdd.Axolt__City__c != '')//code from - added by Asra 12/12/25
                            TaxCity = ordShipToAdd.Axolt__City__c;
                    if (ordShipToAdd.Axolt__State__c != Null && ordShipToAdd.Axolt__State__c != '') TaxProvince = ordShipToAdd.Axolt__State__c;
                    if (ordShipToAdd.Axolt__Country__c != Null && ordShipToAdd.Axolt__Country__c != '')
                            TaxCountry = ordShipToAdd.Axolt__Country__c;//to here was missing - added by Asra 12/12/25
            }
            
            Id profId=profile.Id;
            String baseQuery =
                'SELECT Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, ' +
                'Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Postal_Code__c, Axolt__Province__c, Axolt__Tax_Sourcing_Rule__c, ' +
                'Axolt__Tax_Rate__c, Axolt__Type__c ' +
                'FROM Axolt__Tax__c ' +
                'WHERE Axolt__Account_Profile__c = :profId ' +
                'AND Axolt__Effective_Date__c <= :todayDate ' +
                'AND Axolt__Expiry_Date__c >= :todayDate ' +
                'AND Axolt__Type__c = \'Sales Tax\' ' +
                'AND Axolt__Tax_Rate__c != NULL ' +
                'AND Axolt__Product__c = NULL ' +
                'AND Axolt__Active__c = true ';

            String effectiveProvince = TaxProvince;
            if (!String.isBlank(TaxCountry) && TaxCountry.equalsIgnoreCase('Canada') && !String.isBlank(TaxProvince)) {
                String stateLower = TaxProvince.toLowerCase().trim();
                if (PROVINCE_MAP.containsKey(stateLower)) {
                    effectiveProvince = PROVINCE_MAP.get(stateLower); // Converts "Ontario" to "ON"
                }
            }

            if (!String.isBlank(TaxCountry)) {
                baseQuery += ' AND Axolt__Country__c = :TaxCountry';

                // 1. USA Logic: Include everything available
                if (TaxCountry.equalsIgnoreCase('US') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('United States')) {
                    if (!String.isBlank(TaxProvince)) {
                        baseQuery += ' AND Axolt__Province__c = :TaxProvince';
                    }
                    if (!String.isBlank(TaxPostalCode)) {
                        baseQuery += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                    }
                    // TaxCity remains commented out as per your requirement
                } 
                // 2. CANADA Logic: Include only Province
                else if (TaxCountry.equalsIgnoreCase('Canada')) {
                    if (!String.isBlank(TaxProvince)) {
                        baseQuery += ' AND Axolt__Province__c = :effectiveProvince';
                      //  TaxProvince = effectiveProvince;
                    }
                    // City and Postal Code are intentionally excluded for Canada
                }
                // 3. INTERNATIONAL Logic: (Other than US/Canada)
                else {
                    // Only Country__c is included (already added at the start of the block)
                }
            }
            
            baseQuery += ' ORDER BY Axolt__Province__c DESC LIMIT 100';
            baseprofileTax = Database.query(baseQuery);            
            System.debug('raq baseprofileTax-> '+baseprofileTax);
            //profileTax = Database.query(baseQuery);
            Boolean isNexus=false;Boolean nonUS=false;
            if(ordShipToAdd.Axolt__State__c!=null){
                // for(String st:US_STATES){
                //     if (st.equalsIgnoreCase(ordShipToAdd.State__c.trim())) {
                //         isNexus = true;
                //         break;
                //     }
                // }
                if((rules.containsKey(ordShipToAdd.Axolt__State__c.toLowerCase()) && rules.get(ordShipToAdd.Axolt__State__c.toLowerCase()).Axolt__Has_Nexus__c) ){//  || (ordShipToAdd.Country__c!='Unied States' && ordShipToAdd.Country__c!='US')
                    isNexus=true;
                }
                // if(ordShipToAdd.Country__c!='United States' && ordShipToAdd.Country__c!='US' && ordShipToAdd.Country__c!='USA'){
                //     nonUS=true;
                // }
            }
            if(ordShipToAdd.Axolt__Country__c!=null && ordShipToAdd.Axolt__Country__c!='United States' && ordShipToAdd.Axolt__Country__c!='US' && ordShipToAdd.Axolt__Country__c!='USA'){
                    nonUS=true;
                }
            
            if (isCustTaxable==true && isTaxCheck == true && baseprofileTax.size()>0){
                if (isOrigin==true && isNexus==true && ordShipToAdd.Axolt__State__c.toLowerCase()==sellerState.toLowerCase() ){//baseprofileTax[0].Tax_Sourcing_Rule__c == 'Origin' && TaxAddress !=null ordShipToAdd.State__c=='Texas'
                    if (TaxAddress.Axolt__Postal_Code__c != Null && TaxAddress.Axolt__Postal_Code__c != '') TaxPostalCode = TaxAddress.Axolt__Postal_Code__c;               
                    if (TaxAddress.Axolt__City__c != Null && TaxAddress.Axolt__City__c != '')//code from - added by Asra 12/12/25
                        TaxCity = TaxAddress.Axolt__City__c;
                    if (TaxAddress.Axolt__State__c != Null && TaxAddress.Axolt__State__c != '') TaxProvince = TaxAddress.Axolt__State__c;
                    if (TaxAddress.Axolt__Country__c != Null && TaxAddress.Axolt__Country__c != '')
                        TaxCountry = TaxAddress.Axolt__Country__c;//to here was missing - added by Asra 12/12/25

                        //new code below to handle different region tax
                        String effectiveProvince2 = TaxProvince;
                        if (!String.isBlank(TaxCountry) && TaxCountry.equalsIgnoreCase('Canada') && !String.isBlank(TaxProvince)) {
                            String stateLower = TaxProvince.toLowerCase().trim();
                            if (PROVINCE_MAP.containsKey(stateLower)) {
                                effectiveProvince2 = PROVINCE_MAP.get(stateLower); // Normalizes "Ontario" to "ON"
                               // TaxProvince=effectiveProvince2;
                            }
                        }

                        //new code end
                    
                    String baseQuery2 =
                        'SELECT Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, ' +
                        'Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Postal_Code__c, Axolt__Province__c, Axolt__Tax_Sourcing_Rule__c, ' +
                        'Axolt__Tax_Rate__c, Axolt__Type__c ' +
                        'FROM Axolt__Tax__c ' +
                        'WHERE Axolt__Account_Profile__c = :profId ' +
                        'AND Axolt__Effective_Date__c <= :todayDate ' +
                        'AND Axolt__Expiry_Date__c >= :todayDate ' +
                        'AND Axolt__Type__c = \'Sales Tax\' ' +
                        'AND Axolt__Tax_Rate__c != NULL ' +
                        'AND Axolt__Product__c = NULL ' +
                        'AND Axolt__Active__c = true ';
                    
                    if (!String.isBlank(TaxCountry)) {
                        baseQuery2 += ' AND Axolt__Country__c = :TaxCountry';

                        // SCENARIO A: USA - Include State and Postal Code
                        if (TaxCountry.equalsIgnoreCase('US') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('United States')) {
                            if (!String.isBlank(effectiveProvince2)) {
                                baseQuery2 += ' AND Axolt__Province__c = :effectiveProvince2';
                            }
                            if (!String.isBlank(TaxPostalCode)) {
                                baseQuery2 += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                            }
                        } 
                        // SCENARIO B: CANADA - Include only Province (Normalized)
                        else if (TaxCountry.equalsIgnoreCase('Canada')) {
                            if (!String.isBlank(effectiveProvince2)) {
                                baseQuery2 += ' AND Axolt__Province__c = :effectiveProvince2';
                               // TaxProvince = effectiveProvince2;
                            }
                            // Per requirement: Postal Code and City are skipped for Canada
                        }
                        // SCENARIO C: INTERNATIONAL - Only Country filter is applied (done above)
                    }
                    
                    baseQuery2 += ' ORDER BY Axolt__Province__c DESC LIMIT 100';
                    
                    profileTax = Database.query(baseQuery2);
                    
                }else if(isNexus==true){
                    profileTax = Database.query(baseQuery);
                }else if(nonUS){
                    profileTax = Database.query(baseQuery);
                }
            }else if (isCustTaxable==true && isTaxCheck == false){
                profileTax = Database.query(baseQuery);    
            }
            

            //=============Taxex Calculation end=====================

            //fetch subscription plans
            List<Axolt__Subscription_Plan__c> subPlans = new List<Axolt__Subscription_Plan__c>();
            subPlans = [Select Id, Name, Axolt__Active__c, Axolt__Duration_label__c, Axolt__Duration_Unit__c, Axolt__Description__c,
                        Axolt__Order_Delivery_Frequency__c, Axolt__Billing_Period__c
                        from Axolt__Subscription_Plan__c
                        where Axolt__Active__c = true
                        
                        limit 100];


            for (PricebookEntry pb : pbe){

                List<SelectOptions> options = new List<SelectOptions>();
                options.add(new SelectOptions('', '--None--'));
                if (discountPlans.get(pb.Product2.Id) != null){
                    for (Axolt__Discount_Plan__c dis : discountPlans.get(pb.Product2.Id)){ options.add(new SelectOptions(dis.Id, dis.Name));
                    }
                }

                //=============taxes start==================
                Axolt__Tax__c tax;//=new Axolt__Tax__c();
                Boolean taxFound = false;
                Decimal vatAmount = 0;
                Decimal anotherTax = 0;
                String taxId = '';

                //Product Taxes
                if (productprofileTax.size() > 0){
                    for (Axolt__Tax__c ProductTax : productprofileTax){
                        if (pb.Product2.Id == ProductTax.Axolt__Product__c){
                            if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == TaxPostalCode && ProductTax.Axolt__Province__c == TaxProvince && ProductTax.Axolt__Country__c == TaxCountry)){
                                tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                            }
                            if (!taxFound){
                                if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__Province__c == TaxProvince && ProductTax.Axolt__Country__c == TaxCountry)){
                                    tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){
                                if ((TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__City__c == Null && ProductTax.Axolt__Province__c == Null && ProductTax.Axolt__Country__c == TaxCountry)){
                                    tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){
                                if (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__City__c == Null && ProductTax.Axolt__Province__c == Null && ProductTax.Axolt__Country__c == Null){ tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                        }
                    }
                }
                //Profile Taxes
               /* if (!taxFound){
                    if (profileTax.size() > 0){
                        for (Axolt__Tax__c profileTax1 : profileTax){ if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == TaxPostalCode && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                            }
                            if (!taxFound){  if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){ if ((TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__City__c == Null && profileTax1.Axolt__Province__c == Null && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){ if (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__City__c == Null && profileTax1.Axolt__Province__c == Null && profileTax1.Axolt__Country__c == Null){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                                }
                            }
                        }
                    }
                }*/
                if (!taxFound && isCustTaxable==true){
                    if (profileTax.size() > 0){
                        // for (Tax__c profileTax1 : profileTax){ if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Postal_Code__c == TaxPostalCode && profileTax1.Province__c == TaxProvince && profileTax1.Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                                                                                    }
                        //                                       if (!taxFound){  if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Postal_Code__c == Null && profileTax1.Province__c == TaxProvince && profileTax1.Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                                           }
                        //                                                     }
                        //                                       if (!taxFound){ if ((TaxCountry != Null && TaxCountry != '') && (profileTax1.Postal_Code__c == Null && profileTax1.City__c == Null && profileTax1.Province__c == Null && profileTax1.Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                      }
                        //                                                     }
                        //                                       if (!taxFound){ if (profileTax1.Postal_Code__c == Null && profileTax1.City__c == Null && profileTax1.Province__c == Null && profileTax1.Country__c == Null){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                  }
                        //                                                     }
                        //                                      }
                        String effectiveProvince3 = TaxProvince;
                        if (TaxCountry != null && TaxCountry.equalsIgnoreCase('Canada') && String.isNotBlank(TaxProvince)) {
                            String stateLower = TaxProvince.toLowerCase().trim();
                            if (PROVINCE_MAP.containsKey(stateLower)) {
                                effectiveProvince3 = PROVINCE_MAP.get(stateLower);
                            }
                        }
                        for (Axolt__Tax__c profileTax1 : profileTax) {
                            if (taxFound) break; 
                            System.debug('TaxCountry '+ TaxCountry);
                            System.debug('TaxProvince '+TaxProvince);
                            System.debug('TaxPostalCode '+TaxPostalCode);
                            // --- CASE A: USA (Prioritize Postal Code, then State) ---
                            if (TaxCountry != null && (TaxCountry.equalsIgnoreCase('United States') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('US'))) {
                                // Priority 1: Exact Match (Zip Code)
                                if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Postal_Code__c == TaxPostalCode) {
                                 //   assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                } 
                                // Priority 2: State Match (Postal Code on record is null)
                                else if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == TaxProvince && String.isBlank(profileTax1.Axolt__Postal_Code__c)) {
                                  //  assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                            // --- CASE B: CANADA (Match only on Province/Code) ---
                            else if (TaxCountry != null && TaxCountry.equalsIgnoreCase('Canada')) {
                                // Only check Province (using normalized code) - Ignore Postal Code/City
                                if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == effectiveProvince3) {
                                   // assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                            // --- CASE C: INTERNATIONAL (Match only on Country) ---
                            else if (String.isNotBlank(TaxCountry)&& 
                                !TaxCountry.equalsIgnoreCase('US') && 
                                !TaxCountry.equalsIgnoreCase('USA') && 
                                !TaxCountry.equalsIgnoreCase('United States') && 
                                !TaxCountry.equalsIgnoreCase('Canada')) {
                                // Exact Country match where Province and Postal are null on the Tax record
                                if (profileTax1.Axolt__Country__c!=null && profileTax1.Axolt__Country__c.equalsIgnoreCase(TaxCountry) ) {
                                   // assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                        }
                    }
                }
                //=============taxes end==================

                ProductWrapper pw = new ProductWrapper();
                pw.pbe = pb;
                if(pb.Product2.Axolt__Is_Subscribe__c){ pw.subPlans = subPlans;}
                if (pb.Product2.Axolt__BOM__c != null){ pw.version = pb.Product2.Axolt__BOM__c;}
                pw.CurrentDiscounts = options;
                pw.stock = stockView.get(pb.Product2.Id) != null ? stockView.get(pb.Product2.Id) : 0.00;
                pw.disPlans = discountPlans.get(pb.Product2.Id) != null ? discountPlans.get(pb.Product2.Id) : new List<Axolt__Discount_Plan__c>();
                pw.tierDists = tierDiscAllocation.get(pb.Product2.Id) != null ? tierDiscAllocation.get(pb.Product2.Id) : new List<Axolt__Tier_Discount_Allocation__c>();
                pw.tax = tax != null ? tax : new Axolt__Tax__c();
                pw.vatAmount = vatAmount;
                pw.otherTax = anotherTax;
                pw.totalTaxAmount = vatAmount + anotherTax;
                prodWrap.add(pw);

            }
        } catch (Exception e){
            system.debug('error -> '+e.getMessage()+', Line:'+e.getLineNumber());
        }
        System.debug('prodWrap ->'+prodWrap);
        return prodWrap;
    }

    @AuraEnabled(cacheable = true)
    public static List<ProductWrapper> initialProductsByDCV2(String currProfile, String billToAddId, String shipToAddId, String searchItem, String dcId, String productId, String customerAccountId, String distributionChannelId, String shipmentType){
        List<ProductWrapper> prodWrap = new List<ProductWrapper>();
        Boolean isDcIdFound = true;
        if(dcId == null || dcId == ''){
            System.debug('Distribution channel not foud');
            isDcIdFound = false;
            // return prodWrap;
        }else{
            System.debug('Distribution channel found');
            isDcIdFound = true;
        }
        try{
			System.debug('order Dist channel Id '+distributionChannelId);
            Axolt__Profiling__c profile = (Axolt__Profiling__c)JSON.deserialize(currProfile, Axolt__Profiling__c.class);

            if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == null) profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c = 'Destination';
            Set<Id> siteIds = new Set<Id>();

            List<Axolt__Distribution_Channel__c> DistributionChannels = new List<Axolt__Distribution_Channel__c>();

            if(isDcIdFound){
                DistributionChannels = [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Site__r.Axolt__Address__c, Axolt__Primary__c
                                            from Axolt__Distribution_Channel__c
                                            where id=:dcId AND Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                            
                                            limit 100];
            }else{
                DistributionChannels = [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Site__r.Axolt__Address__c, Axolt__Primary__c
                                            from Axolt__Distribution_Channel__c
                                            where Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                            
                                            limit 100];
            }
            
            if (DistributionChannels.size() > 0){
                for (Axolt__Distribution_Channel__c DC : DistributionChannels){
                    siteIds.add(DC.Axolt__Site__c);
                }
            }else{
                System.debug('No Distribution channel found for DC id = ' + dcId);
                return prodWrap;
            }
            System.debug('siteIds->'+siteIds);

            String searchProductBy = '%' + searchItem + '%';
            List<Product2> searchProdList = new List<Product2>();

            if(productId == null || productId == ''){
                searchProdList = [Select Id, Name
                                             from Product2
                                             where (Name like:searchProductBy OR ProductCode like:searchProductBy)
                                             
                                             Limit 50];
            }else{
                searchProdList = [Select Id, Name
                                             from Product2
                                             where Id =:productId AND (Name like:searchProductBy OR ProductCode like:searchProductBy)
                                             
                                             Limit 50];
            }
            system.debug('searchProdList -> '+searchProdList);
            Set<Id> searchProdIds = new Set<Id>();
            for (Product2 pr : searchProdList)
                searchProdIds.add(pr.Id);

                system.debug('searchProdIds -> '+searchProdIds);
                List<PricebookEntry> pbe = new List<PricebookEntry>();

            if (searchProdIds.size() > 0)
                pbe = [Select UnitPrice, Axolt__Purchase_Price__c, Product2.Id, Product2.Name, Product2.ProductCode, Product2.StockKeepingUnit, Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, Product2.Axolt__Is_Kit__c, Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, Product2.QuantityUnitOfMeasure, Product2.Axolt__Is_Subscribe__c
                       from PricebookEntry
                       where Pricebook2Id = :profile.Axolt__Price_Book__c AND Product2Id IN (Select Id
                                                                                      From Product2
                                                                                      where IsActive = TRUE AND Id In:searchProdIds) AND IsActive = TRUE
                        ORDER BY CreatedDate DESC
                       Limit 12 ];
            if (searchItem == '')
                pbe = [Select UnitPrice, Axolt__Purchase_Price__c, Product2.Id, Product2.Name, Product2.ProductCode, Product2.StockKeepingUnit, Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, Product2.Axolt__Is_Kit__c,Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, Product2.QuantityUnitOfMeasure, Product2.Axolt__Is_Subscribe__c
                       from PricebookEntry
                       where Pricebook2Id = :profile.Axolt__Price_Book__c AND Product2Id IN (Select Id
                                                                                      From Product2
                                                                                      where IsActive = TRUE) AND IsActive = TRUE
                        ORDER BY CreatedDate DESC
                       Limit 12];

            System.debug('pbe ->'+pbe);
                       Set<Id> productIds = new Set<Id>();
            for (PricebookEntry pb1 : pbe){        productIds.add(pb1.Product2.Id); }System.debug('productIds ->'+productIds);



                           List<Axolt__Inventory_Stock__c> WarehouseItemInventoryStocks = new List<Axolt__Inventory_Stock__c>();

            if (productIds.size() > 0){
                WarehouseItemInventoryStocks = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__Warehouse__c, Axolt__product__c, Axolt__Number_of_Item_In_Stock__c, Axolt__BOM__c
                                                From Axolt__Inventory_Stock__c
                                                Where Axolt__product__c In:productIds And Axolt__Active__c = true And Axolt__Warehouse__c In:siteIds And Axolt__Number_of_Item_In_Stock__c > 0
                                                
                                                limit 1000];
            }

            System.debug('WarehouseItemInventoryStocks->'+WarehouseItemInventoryStocks);
            Map<String, Decimal> stockView = new Map<String, Decimal>();

            for (Id prId : productIds){
                Decimal stock = 0;
                for (Axolt__Inventory_Stock__c inven : WarehouseItemInventoryStocks){ if (prId == inven.Axolt__product__c){ stock += inven.Axolt__Number_of_Item_In_Stock__c;
                    }
                }
                stockView.put(prId, stock);
            }
            System.debug('stockView ->'+stockView);

            //=========Discount Plan==============
            Integer currentQuantity = 1;
            List<Axolt__Tier_Discount_Allocation__c> TDAS = new List<Axolt__Tier_Discount_Allocation__c>();
            TDAS = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__product__c, Axolt__Tier__c, Axolt__Tier__r.Axolt__Ceiling_Unit__c, Axolt__Tier__r.Axolt__Floor_Unit__c, Axolt__Tier__r.Axolt__Active__c, Axolt__Discount_Plan__c, Axolt__Discount_Plan__r.Name, Axolt__Discount_Plan__r.Axolt__Active__c, Axolt__Default__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Value__c
                    From Axolt__Tier_Discount_Allocation__c
                    Where Axolt__Order_Profile__c = :profile.Id And Axolt__Price_Book__c = :profile.Axolt__Price_Book__c AND Axolt__product__c In:productIds And Axolt__Tier__r.Axolt__Floor_Unit__c <= :currentQuantity And Axolt__Tier__r.Axolt__Ceiling_Unit__c >= :currentQuantity And Axolt__Tier__r.Axolt__Active__c = true And Axolt__Discount_Plan__r.Axolt__Active__c = true And Axolt__Active__c = true
                    
                    limit 100];

            List<Id> discountPlanIds = new List<Id>();
            for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){ if (TDA.Axolt__Discount_Plan__c != Null) discountPlanIds.add(TDA.Axolt__Discount_Plan__c);
            }
            List<Axolt__Discount_Plan__c> discounts = new List<Axolt__Discount_Plan__c>();
            discounts = [Select id, Name, Axolt__Active__c, Axolt__Ceiling_Discount_Percentage__c, Axolt__Default_Discount_Percentage__c, Axolt__Description__c, Axolt__Floor_Discount_Percentage__c, Axolt__Status__c, Axolt__Default_Discount_Value__c, Axolt__Ceiling_Discount_Value__c, Axolt__Floor_Discount_Value__c
                         From Axolt__Discount_Plan__c
                         Where Id In:discountPlanIds And Axolt__Active__c = True
                         
                         limit 100];

            Map<Id, Axolt__Discount_Plan__c> discountMap = new Map<Id, Axolt__Discount_Plan__c>();
            for (Axolt__Discount_Plan__c dis : discounts){ discountMap.put(dis.id, dis);
            }

            Map<Id, List<Axolt__Discount_Plan__c>> discountPlans = new Map<Id, List<Axolt__Discount_Plan__c>>();
            Map<Id, List<Axolt__Tier_Discount_Allocation__c>> tierDiscAllocation = new Map<Id, List<Axolt__Tier_Discount_Allocation__c>>();
            for (PricebookEntry pbPro : pbe){
                List<Axolt__Discount_Plan__c> myDiscountPlans = new List<Axolt__Discount_Plan__c>();
                List<Axolt__Tier_Discount_Allocation__c> myTierDiscAlc = new List<Axolt__Tier_Discount_Allocation__c>();
                for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){ if (pbPro.Product2.Id == TDA.Axolt__product__c && TDA.Axolt__Discount_Plan__c != Null){ myDiscountPlans.add(discountMap.get(TDA.Axolt__Discount_Plan__c));myTierDiscAlc.add(TDA);
                    }
                }
                discountPlans.put(pbPro.Product2.Id, myDiscountPlans);
                tierDiscAllocation.put(pbPro.Product2.Id, myTierDiscAlc);
            }

            //==============/Discount Plan===========================

            //=============Taxex Calculation start=====================
            if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == null) profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c = 'Destination';
            Axolt__Address__c TaxAddress = new Axolt__Address__c();
            Id TaxAddressId;
            if (DistributionChannels.size() > 0){
                if(distributionChannelId!=null && distributionChannelId!=''){
                    List<Axolt__Distribution_Channel__c> DistributionChannelsV2 =
                        [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c, Axolt__Site__r.Axolt__Address__c
                                            from Axolt__Distribution_Channel__c
                                            where id=:distributionChannelId AND Axolt__Channel__c = :profile.Axolt__Channel__c and Axolt__Active__c = true
                                            
                                            limit 100];
                    for (Axolt__Distribution_Channel__c DC : DistributionChannelsV2){
                        if(DC.Id == distributionChannelId){
                            TaxAddressId=DC.Axolt__Site__r.Axolt__Address__c;
                            System.debug('tax address id here: '+TaxAddressId);
                            break;
                        }
                    }
                }
                if(TaxAddressId==null){
                    for (Axolt__Distribution_Channel__c DC : DistributionChannels){
                        if(DC.Axolt__Primary__c == true){
                            TaxAddressId=DC.Axolt__Site__r.Axolt__Address__c;
                            System.debug('tax address id here: '+TaxAddressId);
                            break;
                        }
                    }
                }
            }
            Boolean isTaxCheck=false;
            Axolt__Functionality_Control__c FC = new Axolt__Functionality_Control__c();
            FC = Axolt__Functionality_Control__c.getValues(userInfo.getuserid());
            if(FC == null){ FC = Axolt__Functionality_Control__c.getValues(userInfo.getProfileId());   
                           if(FC==null) FC = Axolt__Functionality_Control__c.getInstance();  }
            if(FC != null){
                isTaxCheck =FC.Axolt__Tax_Apply_on_Epos__c; //CHANGE
            }
            Map<String, Axolt__State_Tax_Rule__c> rules=new Map<String, Axolt__State_Tax_Rule__c>();
            for(Axolt__State_Tax_Rule__c  rule:Axolt__State_Tax_Rule__c.getAll().values()){
                rules.put(rule.Name.toLowerCase(), rule);//rule.Has_Nexus__c(true/false), rule.Sourcing_Rule__c (Origin/Destination)
            }
            Boolean isOrigin=false;String sellerState='';Boolean isPickup=false;
            if(shipmentType != null && shipmentType.equalsIgnoreCase('Pickup')) {
                isPickup = true;
            }
            if(isTaxCheck == true && TaxAddressId!=null){
                System.debug('TaxAddressId here: '+TaxAddressId);
                TaxAddress=[Select Id, Name , Axolt__Postal_Code__c, Axolt__City__c, Axolt__State__c, Axolt__Country__c from Axolt__Address__c where Id=:TaxAddressId] ;
                if (TaxAddress != null && String.isNotBlank(TaxAddress.Axolt__State__c)) {
                    // 2. Normalize the state string to handle "TX", "Texas", "texas", etc.
                    sellerState = TaxAddress.Axolt__State__c.trim();
                    
                    // 3. Match against both the full name and the ISO code
                    // if (sellerState.equalsIgnoreCase('Texas') || sellerState.equalsIgnoreCase('TX')) {
                    //     isOrigin = true;
                    // }
                    if(rules.containsKey(sellerState.toLowerCase()) && rules.get(sellerState.toLowerCase()).Axolt__Sourcing_Rule__c=='Origin'){
                        isOrigin=true;
                    }
                }
            }
            List<Account> custAcc=new List<Account>();

            System.debug('customerAccountId '+ customerAccountId);

            if(customerAccountId!=null && customerAccountId!=''){
                custAcc=[Select Id, Axolt__Tax_on_Sales__c from Account where Id=:customerAccountId];
            }
            Boolean isCustTaxable=true;
            if(custAcc!=null && !custAcc.IsEmpty()){
                isCustTaxable = custAcc[0].Axolt__Tax_on_Sales__c;
            }
            System.debug('isCustTaxable: '+isCustTaxable);
            
            Date todayDate = system.today();
            List<Axolt__Tax__c> profileTax = new List<Axolt__Tax__c>();
            List<Axolt__Tax__c> baseprofileTax = new List<Axolt__Tax__c>();
           /* profileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
                          from Axolt__Tax__c
                          where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c = Null AND Axolt__Active__c = true
                          
                          order by Axolt__Province__c DESC
                          limit 100];*/

            List<Axolt__Tax__c> productprofileTax = new List<Axolt__Tax__c>();
            productprofileTax = [Select Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Other_Tax_Rate__c, Axolt__Other_Tax_Type__c, Axolt__Postal_Code__c, Axolt__Product__c, Axolt__Province__c, Axolt__Tax_Rate__c, Axolt__Type__c
                                 from Axolt__Tax__c
                                 where Axolt__Account_Profile__c = :profile.Id AND Axolt__Effective_Date__c <= :todayDate AND Axolt__Expiry_Date__c >= :todayDate AND Axolt__Type__c = :'Sales Tax' AND Axolt__Tax_Rate__c != Null AND Axolt__Product__c != Null AND Axolt__Product__c In:productIds AND Axolt__Active__c = true
                                 
                                 order by Axolt__Province__c DESC
                                 limit 100];

            Axolt__Address__c ordBillToAdd;
            Axolt__Address__c ordShipToAdd;
            if (billToAddId != '' && billToAddId != null)
                ordBillToAdd = [Select Id, Name, Axolt__Active__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                from Axolt__Address__c
                                where Id = :billToAddId AND Axolt__Active__c = true
                                
                                Limit 1];
            if (shipToAddId != '' && shipToAddId != null)
                ordShipToAdd = [Select Id, Name, Axolt__Active__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                                from Axolt__Address__c
                                where Id = :shipToAddId AND Axolt__Active__c = true
                                
                                Limit 1];
            String TaxPostalCode = '';
            String TaxCity = '';
            String TaxProvince = '';
            String TaxCountry = '';
            if (ordBillToAdd != Null){
                if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == 'Origin'){
                    if (ordBillToAdd.Axolt__Postal_Code__c != Null && ordBillToAdd.Axolt__Postal_Code__c != '') TaxPostalCode = ordBillToAdd.Axolt__Postal_Code__c;
                    if (ordBillToAdd.Axolt__City__c != Null && ordBillToAdd.Axolt__City__c != '')
                        TaxCity = ordBillToAdd.Axolt__City__c;
                    if (ordBillToAdd.Axolt__State__c != Null && ordBillToAdd.Axolt__State__c != '') TaxProvince = ordBillToAdd.Axolt__State__c;
                    if (ordBillToAdd.Axolt__Country__c != Null && ordBillToAdd.Axolt__Country__c != '')
                        TaxCountry = ordBillToAdd.Axolt__Country__c;
                }
            }

            if (ordShipToAdd != Null){
                if (profile.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c == 'Destination'){
                    if (ordShipToAdd.Axolt__Postal_Code__c != Null && ordShipToAdd.Axolt__Postal_Code__c != '') TaxPostalCode = ordShipToAdd.Axolt__Postal_Code__c;                }
                    if (ordShipToAdd.Axolt__City__c != Null && ordShipToAdd.Axolt__City__c != '')//code from - added by Asra 12/12/25
                            TaxCity = ordShipToAdd.Axolt__City__c;
                    if (ordShipToAdd.Axolt__State__c != Null && ordShipToAdd.Axolt__State__c != '') TaxProvince = ordShipToAdd.Axolt__State__c;
                    if (ordShipToAdd.Axolt__Country__c != Null && ordShipToAdd.Axolt__Country__c != '')
                            TaxCountry = ordShipToAdd.Axolt__Country__c;//to here was missing - added by Asra 12/12/25
            }
            
            Id profId=profile.Id;
            String baseQuery =
                'SELECT Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, ' +
                'Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Postal_Code__c, Axolt__Province__c, Axolt__Tax_Sourcing_Rule__c, ' +
                'Axolt__Tax_Rate__c, Axolt__Type__c ' +
                'FROM Axolt__Tax__c ' +
                'WHERE Axolt__Account_Profile__c = :profId ' +
                'AND Axolt__Effective_Date__c <= :todayDate ' +
                'AND Axolt__Expiry_Date__c >= :todayDate ' +
                'AND Axolt__Type__c = \'Sales Tax\' ' +
                'AND Axolt__Tax_Rate__c != NULL ' +
                'AND Axolt__Product__c = NULL ' +
                'AND Axolt__Active__c = true ';

            String effectiveProvince = TaxProvince;
            if (!String.isBlank(TaxCountry) && TaxCountry.equalsIgnoreCase('Canada') && !String.isBlank(TaxProvince)) {
                String stateLower = TaxProvince.toLowerCase().trim();
                if (PROVINCE_MAP.containsKey(stateLower)) {
                    effectiveProvince = PROVINCE_MAP.get(stateLower); // Converts "Ontario" to "ON"
                }
            }

            if (!String.isBlank(TaxCountry)) {
                baseQuery += ' AND Axolt__Country__c = :TaxCountry';

                // 1. USA Logic: Include everything available
                if (TaxCountry.equalsIgnoreCase('US') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('United States')) {
                    if (!String.isBlank(TaxProvince)) {
                        baseQuery += ' AND Axolt__Province__c = :TaxProvince';
                    }
                    if (!String.isBlank(TaxPostalCode)) {
                        baseQuery += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                    }
                    // TaxCity remains commented out as per your requirement
                } 
                // 2. CANADA Logic: Include only Province
                else if (TaxCountry.equalsIgnoreCase('Canada')) {
                    if (!String.isBlank(TaxProvince)) {
                        baseQuery += ' AND Axolt__Province__c = :effectiveProvince';
                      //  TaxProvince = effectiveProvince;
                    }
                    // City and Postal Code are intentionally excluded for Canada
                }
                // 3. INTERNATIONAL Logic: (Other than US/Canada)
                else {
                    // Only Country__c is included (already added at the start of the block)
                }
            }
            
            baseQuery += ' ORDER BY Axolt__Province__c DESC LIMIT 100';
            baseprofileTax = Database.query(baseQuery);            
            System.debug('raq baseprofileTax-> '+baseprofileTax);
            //profileTax = Database.query(baseQuery);
            Boolean isNexus=false;Boolean nonUS=false;
            if(ordShipToAdd!=null && ordShipToAdd.Axolt__State__c!=null){
                if((rules.containsKey(ordShipToAdd.Axolt__State__c.toLowerCase()) && rules.get(ordShipToAdd.Axolt__State__c.toLowerCase()).Axolt__Has_Nexus__c) ){//  || (ordShipToAdd.Country__c!='Unied States' && ordShipToAdd.Country__c!='US')
                    isNexus=true;
                }
            }
            if(isPickup==true && sellerState!=null && rules.containsKey(sellerState.toLowerCase()) && rules.get(sellerState.toLowerCase()).Axolt__Has_Nexus__c){
                isNexus=true;
            }
            if(ordShipToAdd!=null && ordShipToAdd.Axolt__Country__c!=null && ordShipToAdd.Axolt__Country__c!='United States' && ordShipToAdd.Axolt__Country__c!='US' && ordShipToAdd.Axolt__Country__c!='USA'){
                    nonUS=true;
                }
            
            if (isCustTaxable==true && isTaxCheck == true && baseprofileTax.size()>0){
                if ((isOrigin==true && isNexus==true && ordShipToAdd!=null && ordShipToAdd.Axolt__State__c.toLowerCase()==sellerState.toLowerCase()) || (isNexus==true && isPickup==true) ){//baseprofileTax[0].Tax_Sourcing_Rule__c == 'Origin' && TaxAddress !=null ordShipToAdd.State__c=='Texas'
                    if (TaxAddress.Axolt__Postal_Code__c != Null && TaxAddress.Axolt__Postal_Code__c != '') TaxPostalCode = TaxAddress.Axolt__Postal_Code__c;               
                    if (TaxAddress.Axolt__City__c != Null && TaxAddress.Axolt__City__c != '')//code from - added by Asra 12/12/25
                        TaxCity = TaxAddress.Axolt__City__c;
                    if (TaxAddress.Axolt__State__c != Null && TaxAddress.Axolt__State__c != '') TaxProvince = TaxAddress.Axolt__State__c;
                    if (TaxAddress.Axolt__Country__c != Null && TaxAddress.Axolt__Country__c != '')
                        TaxCountry = TaxAddress.Axolt__Country__c;//to here was missing - added by Asra 12/12/25

                        //new code below to handle different region tax
                        String effectiveProvince2 = TaxProvince;
                        if (!String.isBlank(TaxCountry) && TaxCountry.equalsIgnoreCase('Canada') && !String.isBlank(TaxProvince)) {
                            String stateLower = TaxProvince.toLowerCase().trim();
                            if (PROVINCE_MAP.containsKey(stateLower)) {
                                effectiveProvince2 = PROVINCE_MAP.get(stateLower); // Normalizes "Ontario" to "ON"
                               // TaxProvince=effectiveProvince2;
                            }
                        }

                        //new code end
                    
                    String baseQuery2 =
                        'SELECT Id, Name, Axolt__Active__c, Axolt__Apply_Tax_On__c, Axolt__City__c, Axolt__Country__c, ' +
                        'Axolt__Effective_Date__c, Axolt__Expiry_Date__c, Axolt__Postal_Code__c, Axolt__Province__c, Axolt__Tax_Sourcing_Rule__c, ' +
                        'Axolt__Tax_Rate__c, Axolt__Type__c ' +
                        'FROM Axolt__Tax__c ' +
                        'WHERE Axolt__Account_Profile__c = :profId ' +
                        'AND Axolt__Effective_Date__c <= :todayDate ' +
                        'AND Axolt__Expiry_Date__c >= :todayDate ' +
                        'AND Axolt__Type__c = \'Sales Tax\' ' +
                        'AND Axolt__Tax_Rate__c != NULL ' +
                        'AND Axolt__Product__c = NULL ' +
                        'AND Axolt__Active__c = true ';
                    
                    if (!String.isBlank(TaxCountry)) {
                        baseQuery2 += ' AND Axolt__Country__c = :TaxCountry';

                        // SCENARIO A: USA - Include State and Postal Code
                        if (TaxCountry.equalsIgnoreCase('US') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('United States')) {
                            if (!String.isBlank(effectiveProvince2)) {
                                baseQuery2 += ' AND Axolt__Province__c = :effectiveProvince2';
                            }
                            if (!String.isBlank(TaxPostalCode)) {
                                baseQuery2 += ' AND Axolt__Postal_Code__c = :TaxPostalCode';
                            }
                        } 
                        // SCENARIO B: CANADA - Include only Province (Normalized)
                        else if (TaxCountry.equalsIgnoreCase('Canada')) {
                            if (!String.isBlank(effectiveProvince2)) {
                                baseQuery2 += ' AND Axolt__Province__c = :effectiveProvince2';
                               // TaxProvince = effectiveProvince2;
                            }
                            // Per requirement: Postal Code and City are skipped for Canada
                        }
                        // SCENARIO C: INTERNATIONAL - Only Country filter is applied (done above)
                    }
                    
                    baseQuery2 += ' ORDER BY Axolt__Province__c DESC LIMIT 100';
                    
                    profileTax = Database.query(baseQuery2);
                    
                }else if(isNexus==true){
                    profileTax = Database.query(baseQuery);
                }else if(nonUS){
                    profileTax = Database.query(baseQuery);
                }
            }else if (isCustTaxable==true && isTaxCheck == false){
                profileTax = Database.query(baseQuery);    
            }
            

            //=============Taxex Calculation end=====================

            //fetch subscription plans
            List<Axolt__Subscription_Plan__c> subPlans = new List<Axolt__Subscription_Plan__c>();
            subPlans = [Select Id, Name, Axolt__Active__c, Axolt__Duration_label__c, Axolt__Duration_Unit__c, Axolt__Description__c,
                        Axolt__Order_Delivery_Frequency__c, Axolt__Billing_Period__c
                        from Axolt__Subscription_Plan__c
                        where Axolt__Active__c = true
                        
                        limit 100];


            for (PricebookEntry pb : pbe){

                List<SelectOptions> options = new List<SelectOptions>();
                options.add(new SelectOptions('', '--None--'));
                if (discountPlans.get(pb.Product2.Id) != null){
                    for (Axolt__Discount_Plan__c dis : discountPlans.get(pb.Product2.Id)){ options.add(new SelectOptions(dis.Id, dis.Name));
                    }
                }

                //=============taxes start==================
                Axolt__Tax__c tax;//=new Axolt__Tax__c();
                Boolean taxFound = false;
                Decimal vatAmount = 0;
                Decimal anotherTax = 0;
                String taxId = '';

                //Product Taxes
                if (productprofileTax.size() > 0){
                    for (Axolt__Tax__c ProductTax : productprofileTax){
                        if (pb.Product2.Id == ProductTax.Axolt__Product__c){
                            if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == TaxPostalCode && ProductTax.Axolt__Province__c == TaxProvince && ProductTax.Axolt__Country__c == TaxCountry)){
                                tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                            }
                            if (!taxFound){
                                if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__Province__c == TaxProvince && ProductTax.Axolt__Country__c == TaxCountry)){
                                    tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){
                                if ((TaxCountry != Null && TaxCountry != '') && (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__City__c == Null && ProductTax.Axolt__Province__c == Null && ProductTax.Axolt__Country__c == TaxCountry)){
                                    tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){
                                if (ProductTax.Axolt__Postal_Code__c == Null && ProductTax.Axolt__City__c == Null && ProductTax.Axolt__Province__c == Null && ProductTax.Axolt__Country__c == Null){ tax = ProductTax;taxId = ProductTax.Id;taxFound = true;break;
                                }
                            }
                        }
                    }
                }
                //Profile Taxes
               /* if (!taxFound){
                    if (profileTax.size() > 0){
                        for (Axolt__Tax__c profileTax1 : profileTax){ if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == TaxPostalCode && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                            }
                            if (!taxFound){  if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){ if ((TaxCountry != Null && TaxCountry != '') && (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__City__c == Null && profileTax1.Axolt__Province__c == Null && profileTax1.Axolt__Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                                }
                            }
                            if (!taxFound){ if (profileTax1.Axolt__Postal_Code__c == Null && profileTax1.Axolt__City__c == Null && profileTax1.Axolt__Province__c == Null && profileTax1.Axolt__Country__c == Null){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                                }
                            }
                        }
                    }
                }*/
                if (!taxFound && isCustTaxable==true){
                    if (profileTax.size() > 0){
                        // for (Tax__c profileTax1 : profileTax){ if ((TaxPostalCode != Null && TaxPostalCode != '' && TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Postal_Code__c == TaxPostalCode && profileTax1.Province__c == TaxProvince && profileTax1.Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                                                                                    }
                        //                                       if (!taxFound){  if ((TaxProvince != Null && TaxProvince != '' && TaxCountry != Null && TaxCountry != '') && (profileTax1.Postal_Code__c == Null && profileTax1.Province__c == TaxProvince && profileTax1.Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                                           }
                        //                                                     }
                        //                                       if (!taxFound){ if ((TaxCountry != Null && TaxCountry != '') && (profileTax1.Postal_Code__c == Null && profileTax1.City__c == Null && profileTax1.Province__c == Null && profileTax1.Country__c == TaxCountry)){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                                                                      }
                        //                                                     }
                        //                                       if (!taxFound){ if (profileTax1.Postal_Code__c == Null && profileTax1.City__c == Null && profileTax1.Province__c == Null && profileTax1.Country__c == Null){ tax = profileTax1;taxId = profileTax1.Id;taxFound = true;break;
                        //                                                                                                                                                                                                  }
                        //                                                     }
                        //                                      }
                        String effectiveProvince3 = TaxProvince;
                        if (TaxCountry != null && TaxCountry.equalsIgnoreCase('Canada') && String.isNotBlank(TaxProvince)) {
                            String stateLower = TaxProvince.toLowerCase().trim();
                            if (PROVINCE_MAP.containsKey(stateLower)) {
                                effectiveProvince3 = PROVINCE_MAP.get(stateLower);
                            }
                        }
                        for (Axolt__Tax__c profileTax1 : profileTax) {
                            if (taxFound) break; 
                            System.debug('TaxCountry '+ TaxCountry);
                            System.debug('TaxProvince '+TaxProvince);
                            System.debug('TaxPostalCode '+TaxPostalCode);
                            // --- CASE A: USA (Prioritize Postal Code, then State) ---
                            if (TaxCountry != null && (TaxCountry.equalsIgnoreCase('United States') || TaxCountry.equalsIgnoreCase('USA') || TaxCountry.equalsIgnoreCase('US'))) {
                                // Priority 1: Exact Match (Zip Code)
                                if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == TaxProvince && profileTax1.Axolt__Postal_Code__c == TaxPostalCode) {
                                 //   assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                } 
                                // Priority 2: State Match (Postal Code on record is null)
                                else if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == TaxProvince && String.isBlank(profileTax1.Axolt__Postal_Code__c)) {
                                  //  assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                            // --- CASE B: CANADA (Match only on Province/Code) ---
                            else if (TaxCountry != null && TaxCountry.equalsIgnoreCase('Canada')) {
                                // Only check Province (using normalized code) - Ignore Postal Code/City
                                if (profileTax1.Axolt__Country__c == TaxCountry && profileTax1.Axolt__Province__c == effectiveProvince3) {
                                   // assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                            // --- CASE C: INTERNATIONAL (Match only on Country) ---
                            else if (String.isNotBlank(TaxCountry)&& 
                                !TaxCountry.equalsIgnoreCase('US') && 
                                !TaxCountry.equalsIgnoreCase('USA') && 
                                !TaxCountry.equalsIgnoreCase('United States') && 
                                !TaxCountry.equalsIgnoreCase('Canada')) {
                                // Exact Country match where Province and Postal are null on the Tax record
                                if (profileTax1.Axolt__Country__c!=null && profileTax1.Axolt__Country__c.equalsIgnoreCase(TaxCountry) ) {
                                   // assignTax(profileTax1);
                                    tax = profileTax1;
                                    taxId = profileTax1.Id;
                                    taxFound = true;
                                }
                            }

                        }
                    }
                }
                //=============taxes end==================

                ProductWrapper pw = new ProductWrapper();
                pw.pbe = pb;
                if(pb.Product2.Axolt__Is_Subscribe__c){ pw.subPlans = subPlans;}
                if (pb.Product2.Axolt__BOM__c != null){ pw.version = pb.Product2.Axolt__BOM__c;}
                pw.CurrentDiscounts = options;
                pw.stock = stockView.get(pb.Product2.Id) != null ? stockView.get(pb.Product2.Id) : 0.00;
                pw.disPlans = discountPlans.get(pb.Product2.Id) != null ? discountPlans.get(pb.Product2.Id) : new List<Axolt__Discount_Plan__c>();
                pw.tierDists = tierDiscAllocation.get(pb.Product2.Id) != null ? tierDiscAllocation.get(pb.Product2.Id) : new List<Axolt__Tier_Discount_Allocation__c>();
                pw.tax = tax != null ? tax : new Axolt__Tax__c();
                pw.vatAmount = vatAmount;
                pw.otherTax = anotherTax;
                pw.totalTaxAmount = vatAmount + anotherTax;
                prodWrap.add(pw);

            }
        } catch (Exception e){
            system.debug('error -> '+e.getMessage()+', Line:'+e.getLineNumber());
        }
        System.debug('prodWrap ->'+prodWrap);
        return prodWrap;
    }

    // methord added by Abubakar
    @AuraEnabled(cacheable = true)
    public static List<DCInfo> getDistributionChannels(Id channelId) {
        
        // Initialize the custom list to return
        List<DCInfo> customList = new List<DCInfo>();

        // Safety check
        if (channelId == null) {
            return customList;
        }

        // 2. Query the database
        List<Axolt__Distribution_Channel__c> dcRecords = [
            SELECT Id, Name 
            FROM Axolt__Distribution_Channel__c 
            WHERE Axolt__Channel__c = :channelId 
            AND Axolt__Active__c = TRUE 
             
            LIMIT 100
        ];

        // 3. Loop through records and map them to your Custom Object (Wrapper)
        for (Axolt__Distribution_Channel__c record : dcRecords) {
            // Create new custom object instance
            DCInfo info = new DCInfo(record.Id, record.Name);
            
            // Add to the list
            customList.add(info);
        }

        return customList;
    }

    // @AuraEnabled
    // global static List<ProductWrapper> getDiscountPlan(String profileId, String prodId, Integer quantity){
    //     return null;
    // }
    // @AuraEnabled
    // global static List<ProductWrapper> getDiscountPlanupdated(String profileId, String prodId, Decimal quantity){ List<ProductWrapper> prWrapperList = new List<ProductWrapper>(); try{ Set<Id> productIds = new Set<Id>();productIds.add(prodId);List<Axolt__Tier_Discount_Allocation__c> TDAS = new List<Axolt__Tier_Discount_Allocation__c>();TDAS = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__product__c, Axolt__Tier__c, Axolt__Tier__r.Axolt__Ceiling_Unit__c, Axolt__Tier__r.Axolt__Floor_Unit__c, Axolt__Tier__r.Axolt__Active__c, Axolt__Discount_Plan__c, Axolt__Discount_Plan__r.Name, Axolt__Discount_Plan__r.Axolt__Active__c, Axolt__Default__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Value__c From Axolt__Tier_Discount_Allocation__c Where Axolt__Order_Profile__c = :profileId And Axolt__product__c In:productIds And Axolt__Tier__r.Axolt__Floor_Unit__c <= :quantity And Axolt__Tier__r.Axolt__Ceiling_Unit__c >= :quantity And Axolt__Tier__r.Axolt__Active__c = true And Axolt__Discount_Plan__r.Axolt__Active__c = true And Axolt__Active__c = true  limit 100]; List<Id> discountPlanIds = new List<Id>();for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){if (TDA.Axolt__Discount_Plan__c != Null) discountPlanIds.add(TDA.Axolt__Discount_Plan__c); } List<Axolt__Discount_Plan__c> discounts = new List<Axolt__Discount_Plan__c>();discounts = [Select id, Name, Axolt__Active__c, Axolt__Ceiling_Discount_Percentage__c, Axolt__Default_Discount_Percentage__c, Axolt__Description__c, Axolt__Floor_Discount_Percentage__c, Axolt__Status__c, Axolt__Default_Discount_Value__c, Axolt__Ceiling_Discount_Value__c, Axolt__Floor_Discount_Value__c From Axolt__Discount_Plan__c Where Id In:discountPlanIds And Axolt__Active__c = True  limit 100]; Map<Id, Axolt__Discount_Plan__c> discountMap = new Map<Id, Axolt__Discount_Plan__c>();for (Axolt__Discount_Plan__c dis : discounts){  discountMap.put(dis.id, dis); } Map<Id, List<Axolt__Discount_Plan__c>> discountPlans = new Map<Id, List<Axolt__Discount_Plan__c>>();Map<Id, List<Axolt__Tier_Discount_Allocation__c>> tierDiscAllocation = new Map<Id, List<Axolt__Tier_Discount_Allocation__c>>();List<Axolt__Discount_Plan__c> myDiscountPlans = new List<Axolt__Discount_Plan__c>();List<Axolt__Tier_Discount_Allocation__c> myTierDiscAlc = new List<Axolt__Tier_Discount_Allocation__c>();for (Axolt__Tier_Discount_Allocation__c TDA : TDAS){if (prodId == TDA.Axolt__product__c && TDA.Axolt__Discount_Plan__c != Null){ myDiscountPlans.add(discountMap.get(TDA.Axolt__Discount_Plan__c)); myTierDiscAlc.add(TDA); } } discountPlans.put(prodId, myDiscountPlans);tierDiscAllocation.put(prodId, myTierDiscAlc); /*for(PricebookEntry pb : pbe){*/ List<SelectOptions> options = new List<SelectOptions>();options.add(new SelectOptions('', '--None--'));if (discountPlans.get(prodId) != null){for (Axolt__Discount_Plan__c dis : discountPlans.get(prodId)){  options.add(new SelectOptions(dis.Id, dis.Name)); } } ProductWrapper prWrapper = new ProductWrapper();prWrapper.CurrentDiscounts = options;prWrapper.disPlans = (discountPlans.get(prodId) != null) ? discountPlans.get(prodId) : new List<Axolt__Discount_Plan__c>();prWrapper.tierDists = (tierDiscAllocation.get(prodId) != null) ? tierDiscAllocation.get(prodId) : new List<Axolt__Tier_Discount_Allocation__c>(); prWrapperList.add(prWrapper);} catch (Exception e){}return prWrapperList;
    // }

    public class DCInfo {
        @AuraEnabled public String dcId;
        @AuraEnabled public String dcName;

        // Constructor to easily create the object
        public DCInfo(String id, String name) {
            this.dcId = id;
            this.dcName = name;
        }
    }

    global class ProductWrapper{
        @AuraEnabled
        global PricebookEntry pbe{ get; set; }


        @AuraEnabled
        global String version{ get; set; }

        @AuraEnabled
        global List<SelectOptions> CurrentDiscounts{ get; set; }

        @AuraEnabled
        global Decimal stock{ get; set; }

        @AuraEnabled
        global List<Axolt__Discount_Plan__c> disPlans{ get; set; }

        @AuraEnabled
        global List<Axolt__Tier_Discount_Allocation__c> tierDists{ get; set; }

        @AuraEnabled
        global Axolt__Tax__c tax{ get; set; }

        //@AuraEnabled global String taxId                              { get; set; }
        @AuraEnabled
        global Decimal vatAmount{ get; set; }

        @AuraEnabled
        global Decimal otherTax{ get; set; }

        @AuraEnabled
        global Decimal totalTaxAmount{ get; set; }

        @AuraEnabled
        global Decimal quantity{ get; set; }

        @AuraEnabled
        global Decimal minDiscount{ get; set; }

        @AuraEnabled
        global Decimal maxDiscount{ get; set; }

        @AuraEnabled
        global Decimal discountPercent{ get; set; }

        @AuraEnabled
        global Decimal totalDiscount{ get; set; }

        @AuraEnabled
        global Boolean isPercent{ get; set; }

        @AuraEnabled
        global String discountPlan{ get; set; }

        @AuraEnabled
        global List<Axolt__Subscription_Plan__c> subPlans{ get; set; }
         @AuraEnabled
        global Boolean orderedBefore { get; set; } //new 

        @AuraEnabled
        global Datetime lastOrderedDate; //new 

        global ProductWrapper(){
            pbe = new PricebookEntry();
            version = '';
            quantity = 1;
            minDiscount = 0;
            maxDiscount = 0;
            stock = 0;
            CurrentDiscounts = new List<SelectOptions>();
            discountPercent = 0;
            totalDiscount = 0;
            disPlans = new List<Axolt__Discount_Plan__c>();
            tierDists = new List<Axolt__Tier_Discount_Allocation__c>();
            tax = new Axolt__Tax__c();
            //taxId='';
            vatAmount = 0;
            otherTax = 0;
            totalTaxAmount = 0;
            isPercent = true;
            discountPlan = '';
            subPlans = new List<Axolt__Subscription_Plan__c>();
             orderedBefore = false;
        }
    }

    // @AuraEnabled
    // global static Decimal latestStock(String channelId, String prodId){
    //     Decimal stock = 0;
    //     try{
    //         Set<Id> siteIds = new Set<Id>();
    //         List<Axolt__Distribution_Channel__c> DistributionChannels = [Select Id, Name, Axolt__Channel__c, Axolt__Site__c, Axolt__Priority__c
    //                                                               from Axolt__Distribution_Channel__c
    //                                                               where Axolt__Channel__c = :channelId and Axolt__Active__c = true
                                                                  
    //                                                               limit 100];
    //         if (DistributionChannels.size() > 0){
    //             for (Axolt__Distribution_Channel__c DC : DistributionChannels){ siteIds.add(DC.Axolt__Site__c);
    //             }
    //         }
    //         List<Axolt__Inventory_Stock__c> WarehouseItemInventoryStocks = new List<Axolt__Inventory_Stock__c>();
    //         WarehouseItemInventoryStocks = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__Warehouse__c, Axolt__product__c, Axolt__Number_of_Item_In_Stock__c, Axolt__BOM__c
    //                                         From Axolt__Inventory_Stock__c
    //                                         Where Axolt__product__c = :prodId And Axolt__Active__c = true And Axolt__Warehouse__c In:siteIds And Axolt__Number_of_Item_In_Stock__c > 0
                                            
    //                                         limit 100];

    //         for (Axolt__Inventory_Stock__c inven : WarehouseItemInventoryStocks){  stock += inven.Axolt__Number_of_Item_In_Stock__c;
    //         }
    //     } catch (Exception e){
    //     }
    //     return stock;
    // }


    // @AuraEnabled
    // global static OrderAndLinesWrapper saveOrderAndLines(String ord, String ordItems,String prodList, List<String> itemsToDel){
    //     system.debug('ord value'+ord);
    //     OrderAndLinesWrapper wr=new OrderAndLinesWrapper();
    //     return wr;
    // }

        @AuraEnabled
    public static OrderAndLinesWrapper saveOrderAndLines1(String ord, String ordItems,String prodList, List<String> itemsToDel, String subAllocations){
        system.debug('ord value'+ord);
        OrderAndLinesWrapper wr=new OrderAndLinesWrapper();
        try{
            Set<String> itemsToDel1= new Set<String>();
            itemsToDel1.addAll(itemsToDel);
            List<OrderItem> ordItemToDel=[Select Id from OrderItem where Id In:itemsToDel1];

            //DML Operation
            if(ordItemToDel.size() > 0 && OrderItem.sObjectType.getDescribe().isDeletable()) delete ordItemToDel;


            Order order2Upsert= (Order) JSON.deserialize(ord, Order.class);

            //DML Operation

            if (Schema.sObjectType.Order.isUpdateable() && Schema.sObjectType.Order.isCreateable()) {
                //if(order2Upsert.Axolt__Shipment_Type__c == null || order2Upsert.Axolt__Shipment_Type__c == '' || order2Upsert.Axolt__Shipment_Type__c == '--None--') { order2Upsert.Axolt__Shipment_Type__c = '--None--'; order2Upsert.Axolt__Shipment_Preference_Speed__c = '--None--';}
                System.debug('Oder Details to Upsert~>'+order2Upsert);
                upsert order2Upsert;

            }

            List<OrderItem> orderItem2Upsert= (List<OrderItem>) JSON.deserialize(ordItems, List<OrderItem>.class);

            Set<Id> prodIds= (Set<Id>) JSON.deserialize(prodList, Set<Id>.class);

            List<PricebookEntry> pbeList=[Select Id,Name,Product2Id from PricebookEntry where Pricebook2Id =: order2Upsert.Pricebook2Id AND Product2Id =:prodIds];
            Map<Id,Id> proPbeMap=new Map<Id,Id>();
            for(PricebookEntry pb:pbeList) proPbeMap.put(pb.Product2Id,pb.Id);

            for(OrderItem ordItem:orderItem2Upsert){
                if(ordItem.Axolt__Name__c!=null && ordItem.Axolt__Name__c.length()>50) ordItem.Axolt__Name__c.subString(0,50);
                if(ordItem.Id == null && Schema.sObjectType.OrderItem.fields.OrderId.isCreateable()) ordItem.OrderId=order2Upsert.Id; else system.debug('no access to order in orditem~> updateable~>'+Schema.sObjectType.OrderItem.fields.OrderId.isUpdateable()+' createable~~>'+Schema.sObjectType.OrderItem.fields.OrderId.isCreateable());
                if(ordItem.Id == null && Schema.sObjectType.OrderItem.fields.PricebookEntryId.isCreateable()) ordItem.PricebookEntryId=proPbeMap.get(ordItem.Product2Id);
            }

            if (String.isNotBlank(subAllocations)) { List<Axolt__Product_Subscription_Plan_Allocation__c> subAllocList = (List<Axolt__Product_Subscription_Plan_Allocation__c>) JSON.deserialize(subAllocations, List<Axolt__Product_Subscription_Plan_Allocation__c>.class); if (!subAllocList.isEmpty()) { /* Prepare allocations for insert*/ List<Axolt__Product_Subscription_Plan_Allocation__c> subAllocToInsert = new List<Axolt__Product_Subscription_Plan_Allocation__c>(); List<Axolt__Product_Subscription_Plan_Allocation__c> subAllocToUpdate = new List<Axolt__Product_Subscription_Plan_Allocation__c>(); for (Axolt__Product_Subscription_Plan_Allocation__c alloc : subAllocList) { alloc.Axolt__Active__c = true; /* Default start date*/ if (alloc.Axolt__Start_Date__c == null) { alloc.Axolt__Start_Date__c = Date.today(); } /* Default name if missing*/ if (String.isBlank(alloc.Name)) { alloc.Name = alloc.Axolt__Product__c+ ' Subscription Plan Allocation'; } if (alloc.Id == null) { subAllocToInsert.add(alloc); } else { subAllocToUpdate.add(alloc); } } if (!subAllocToInsert.isEmpty() && Schema.sObjectType.Axolt__Product_Subscription_Plan_Allocation__c.isCreateable()) { insert subAllocToInsert; } if (!subAllocToUpdate.isEmpty() && Schema.sObjectType.Axolt__Product_Subscription_Plan_Allocation__c.isUpdateable()) { update subAllocToUpdate; } /* ⚡ Now relate allocations back to OrderItems // We'll map by Axolt__Product__c (assuming one allocation per product)*/ Map<Id, Id> prodToAllocMap = new Map<Id, Id>(); /* for (Axolt__Product_Subscription_Plan_Allocation__c alloc : subAllocList) { prodToAllocMap.put(alloc.Axolt__Product__c, alloc.Id); }*/ for (Axolt__Product_Subscription_Plan_Allocation__c alloc : subAllocToInsert) { prodToAllocMap.put(alloc.Axolt__Product__c, alloc.Id); } for (Axolt__Product_Subscription_Plan_Allocation__c alloc : subAllocToUpdate) { /* prodToAllocMap.put(alloc.Axolt__Product__c, alloc.Id);*/ } /* Update OrderItems with the new allocation lookup*/ for (OrderItem oi : orderItem2Upsert) { if (prodToAllocMap.containsKey(oi.Product2Id)) { oi.Axolt__Product_Subscription_Plan_Allocation__c = prodToAllocMap.get(oi.Product2Id);
                        }
                    }

                  //  if (!orderItem2Upsert.isEmpty() && Schema.sObjectType.OrderItem.fields.Axolt__Product_Subscription_Plan_Allocation__c.isUpdateable()) {
                  //      update orderItem2Upsert;
                  //  }
                }
            }


            //DML Operation
            if(orderItem2Upsert.size() > 0 && Schema.sObjectType.OrderItem.isUpdateable() && Schema.sObjectType.OrderItem.isCreateable())
                upsert orderItem2Upsert;   wr.ord=order2Upsert;

        }catch(Exception e){wr.error.add(e.getMessage()+'   Line:'+e.getLineNumber());}
        return wr;
    }

    @AuraEnabled
    global static OrderAndLinesWrapper fetchOrderDetails(String OrderId){
        OrderAndLinesWrapper wr = new OrderAndLinesWrapper();
        try{
            if (String.isNotEmpty(OrderId)){

                wr.ord = [Select Id, Name, Axolt__Active__c, Axolt__Distribution_Channel__c, Pricebook2Id, EffectiveDate, Axolt__Payments_Status__c, OrderReferenceNumber, Axolt__Expected_Date__c, Axolt__Shipment_Type__c, Status, Description, Axolt__Is_Back_Order__c, Axolt__Is_Pre_Order__c, Axolt__Issue_Invoice__c, Axolt__Is_Closed__c, AccountId, Account.Name, Account.Axolt__Account_Profile__c, Account.Axolt__Account_Profile__r.Name, Account.Axolt__Order_Profile__c, Account.Axolt__Order_Profile__r.Name, Account.Axolt__Order_Profile__r.Axolt__Channel__c, Account.Axolt__Order_Profile__r.Axolt__Price_Book__c, Account.Axolt__Order_Profile__r.Axolt__Account_Profile__c, Account.Axolt__Order_Profile__r.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c, Account.AccountNumber, Account.Axolt__Company__c, Account.Axolt__Organisation_Business_Unit__c, Account.Axolt__Available_Credit_Balance__c, Account.Website, Account.Phone, Account.Fax, Account.Axolt__VAT_registration_number__c, Axolt__Employee__c, Axolt__Employee__r.Name, Axolt__Employee__r.Axolt__Employee_User__c, Axolt__Contact__c, Axolt__Contact__r.Name, Axolt__contact__r.FirstName, Axolt__Contact__r.LastName, Axolt__Contact__r.MobilePhone, Axolt__Contact__r.Email,Axolt__Contact__r.Title, Axolt__Contact__r.Phone, Axolt__Bill_To_Address__c, Axolt__Bill_To_Address__r.Name, Axolt__Bill_To_Address__r.Axolt__Address_Line1__c, Axolt__Bill_To_Address__r.Axolt__Address_Line2__c, Axolt__Bill_To_Address__r.Axolt__Address_Line3__c, Axolt__Bill_To_Address__r.Axolt__City__c, Axolt__Bill_To_Address__r.Axolt__Country__c, Axolt__Bill_To_Address__r.Axolt__State__c, Axolt__Bill_To_Address__r.Axolt__Postal_Code__c, Axolt__Ship_To_Address__c, Axolt__Ship_To_Address__r.Name, Axolt__Ship_To_Address__r.Axolt__Address_Line1__c, Axolt__Ship_To_Address__r.Axolt__Address_Line2__c, Axolt__Ship_To_Address__r.Axolt__Address_Line3__c, Axolt__Ship_To_Address__r.Axolt__City__c, Axolt__Ship_To_Address__r.Axolt__Country__c, Axolt__Ship_To_Address__r.Axolt__State__c, Axolt__Ship_To_Address__r.Axolt__Postal_Code__c, Axolt__Order_Profile__c, Axolt__Order_Profile__r.Name, Axolt__Order_Profile__r.Axolt__Channel__c, Axolt__Order_Profile__r.Axolt__Price_Book__c, Axolt__Order_Profile__r.Axolt__Account_Profile__c, Axolt__Order_Profile__r.Axolt__Account_Profile__r.Axolt__Tax_Sourcing_Rules__c, Axolt__Project__c, Axolt__Project__r.Name, Axolt__Order_Discount__c, Axolt__Order_Discount_Description__c, Axolt__Order_Amount__c, Axolt__Amount_Paid__c, Axolt__Due_Amount__c, Axolt__Company__c, Axolt__Company__r.Name, Axolt__Organisation_Business_Unit__c, Axolt__Total_Quantity__c, Axolt__Picked_Quantity__c, Axolt__Packed_Quantity__c, Axolt__Shipped_Quantity__c, Axolt__UPS_Service__c, Axolt__Estimated_Delivery_Date__c, Axolt__Tracking_Number__c, Axolt__Estimated_Shipping_Amount__c, Axolt__Shipping_VAT__c, Axolt__Total_Shipping_Amount__c, Axolt__Total_Tax_Amount__c, Axolt__TotalDiscount__c, Axolt__Shipping_Discount__c, Axolt__Sub_Total__c, TotalAmount
                          from Order
                          where Id = :OrderId
                          
                          limit 100];

                wr.ordItems = [Select Id, Product2Id, UnitPrice, Product2.QuantityUnitOfMeasure, Product2.Name, Product2.ProductCode, Product2.StockKeepingUnit, Product2.Description, Product2.Axolt__BOM__c, Product2.Axolt__Configure__c, Product2.Axolt__Allow_Back_Orders__c, Product2.Axolt__Picture__c, Product2.Axolt__Serialise__c, Axolt__BOM__c, Quantity, Axolt__Discount_Plan__c, Axolt__Discount_Plan__r.Name, Axolt__Discount_Plan__r.Axolt__Active__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Percentage__c, Product2.Axolt__Is_Kit__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Value__c, Axolt__VAT_Amount__c, Axolt__Other_Tax__c, Axolt__Tax__c, Axolt__Tax__r.Name, Axolt__Tax__r.Axolt__Active__c, Axolt__Tax__r.Axolt__Apply_Tax_On__c, Axolt__Tax__r.Axolt__City__c, Axolt__Tax__r.Axolt__Country__c, Axolt__Tax__r.Axolt__Effective_Date__c, Axolt__Tax__r.Axolt__Expiry_Date__c, Axolt__Tax__r.Axolt__Other_Tax_Rate__c, Axolt__Tax__r.Axolt__Other_Tax_Type__c, Axolt__Tax__r.Axolt__Postal_Code__c, Axolt__Tax__r.Axolt__Product__c, Axolt__Tax__r.Axolt__Province__c, Axolt__Tax__r.Axolt__Tax_Rate__c, Axolt__Tax__r.Axolt__Type__c, Axolt__Discount_Amount__c, Axolt__Discount_Percent__c,
                                    Axolt__Product_Subscription_Plan_Allocation__c, Axolt__Product_Subscription_Plan_Allocation__r.Name, Axolt__Product_Subscription_Plan_Allocation__r.Axolt__Subscription_Plan__c, Axolt__Product_Subscription_Plan_Allocation__r.Axolt__Subscription_Plan__r.Name, Axolt__Product_Subscription_Plan_Allocation__r.Axolt__Start_Date__c, Axolt__Month_Duration__c, EndDate, ServiceDate
                               from OrderItem
                               where OrderId = :OrderId
                               
                               order by Axolt__Sort_Order__c
                               limit 100];

                set<Id> subscriptionAllocationIds=new set<Id>();
                for(OrderItem oi:wr.ordItems){ if(oi.Axolt__Product_Subscription_Plan_Allocation__c!=null){subscriptionAllocationIds.add(oi.Axolt__Product_Subscription_Plan_Allocation__c);}
                }
                wr.subscriptionAllocations=[select Id, Name, Axolt__Product__c, Axolt__Product__r.Name, Axolt__Subscription_Plan__c, Axolt__Subscription_Plan__r.Name, Axolt__Start_Date__c, Axolt__Active__c
                                            from Axolt__Product_Subscription_Plan_Allocation__c
                                            where Id IN :subscriptionAllocationIds
                                            
                                            limit 100];

                wr.subPlans=[select Id, Name, Axolt__Duration_label__c, Axolt__Duration_Unit__c, Axolt__Active__c
                              from Axolt__Subscription_Plan__c
                              where Axolt__Active__c = true
                              
                              limit 100];

                wr.invoiceList = [Select Id, Name, RecordTypeId, RecordType.Name,RecordType.DeveloperName, Axolt__Invoice_Amount__c, Axolt__Invoice_Date__c, Axolt__Total_Due__c, Axolt__Final_Due_Amount__c, Axolt__Posted__c, Axolt__Posted_Date__c, Axolt__Amount_Paid__c, Axolt__Paid_Amount__c, Axolt__Paid__c, Axolt__Contact__c, Axolt__Credit_Note__c, Axolt__Credit_Note_Issued__c, Axolt__Order_S__c, Axolt__Account__c
                                  from Axolt__Invoice__c
                                  where Axolt__Order_S__c = :OrderId
                                  
                                  order by CreatedDate Desc
                                  limit 100];

                wr.paymentList = [Select Id, Name, Axolt__Payment_Type__c, Axolt__Payment_Date__c, Axolt__Total_Amount__c
                                  from Axolt__Payment__c
                                  where Axolt__Order__c = :OrderId
                                  
                                  order by CreatedDate Desc
                                  limit 100];

                Boolean isMultiCurrency = Schema.getGlobalDescribe().containsKey('CurrencyType');
                if (isMultiCurrency) wr.orderCurrency = (String) Database.Query('select CurrencyIsoCode from Order where Id=:OrderId   Limit 1')[0].get('CurrencyIsoCode');
                wr.allCurrencies.add(new SelectOptions(wr.orderCurrency, wr.orderCurrency));
                // if (wr.isMultiCurrency) wr.allCurrencies = AddProduct.getCurrenyList('Order', 'CurrencyIsoCode');
                //Object and picklist_Field

                wr.CRList = [Select Id, Name, Axolt__Coupon__c, Axolt__Coupon__r.Name, Axolt__Redemption_Date__c, Axolt__Coupon_Issued__c, Axolt__Coupon_Issued__r.Name, Axolt__Value__c
                             from Axolt__Coupon_Redemption__c
                             where Axolt__Order__c = :OrderId
                             
                             limit 100];

                wr.shipments = [Select Id, Name, RecordTypeId, RecordType.Name, RecordType.DeveloperName, Axolt__Tracking_Number__c, Axolt__Shipment_Delivery_Date__c, Axolt__Status__c
                                from Axolt__Shipment__c
                                where Axolt__Order__c = :OrderId
                                
                                limit 100];
            }
        } catch (Exception e){
        }
        return wr;
    }

    global class OrderAndLinesWrapper{
        @AuraEnabled
        global List<String> error{ get; set; }

        @AuraEnabled
        global Order ord{ get; set; }

        @AuraEnabled
        global List<OrderItem> ordItems{ get; set; }

        @AuraEnabled
        global List<Axolt__Invoice__c> invoiceList{ get; set; }

        @AuraEnabled
        global List<Axolt__Payment__c> paymentList{ get; set; }

        @AuraEnabled
        global String orderCurrency{ get; set; }

        @AuraEnabled
        global List<SelectOptions> allCurrencies{ get; set; }

        @AuraEnabled
        global boolean isMultiCurrency{ get; set; }

        @AuraEnabled
        global List<Axolt__Coupon_Redemption__c> CRList{ get; set; }

        @AuraEnabled
        global List<Axolt__Shipment__c> shipments{ get; set; }

        @AuraEnabled
        global List<Axolt__Product_Subscription_Plan_Allocation__c> subscriptionAllocations{ get; set; }

        @AuraEnabled
        global List<Axolt__Subscription_Plan__c> subPlans{ get; set; }

        global OrderAndLinesWrapper(){
            error = new List<String>();
            ord = new Order();
            ordItems = new List<OrderItem>();
            invoiceList = new List<Axolt__Invoice__c>();
            paymentList = new List<Axolt__Payment__c>();
            orderCurrency = UserInfo.getDefaultCurrency();
            allCurrencies = new List<SelectOptions>();
            isMultiCurrency = false;
            CRList = new List<Axolt__Coupon_Redemption__c>();
            shipments = new List<Axolt__Shipment__c>();
            subscriptionAllocations = new List<Axolt__Product_Subscription_Plan_Allocation__c>();
            subPlans = new List<Axolt__Subscription_Plan__c>();
        }

    }

    
    @AuraEnabled(cacheable = true)
    global static Axolt__Address__c billToAddress(String addId){
        try{
            return [Select id, Name, Axolt__Address_Line1__c, Axolt__Address_Line2__c, Axolt__Address_Line3__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                    from Axolt__Address__c
                    Where Id = :addId AND Axolt__Active__c = true AND Axolt__Is_Billing_Address__c = true
                    
                    Limit 1];
        } catch (Exception e){ } return null;
    }

    @AuraEnabled(cacheable = true)
    global static Axolt__Address__c shipToAddress(String addId){
        try{
            return [Select id, Name, Axolt__Address_Line1__c, Axolt__Address_Line2__c, Axolt__Address_Line3__c, Axolt__City__c, Axolt__Country__c, Axolt__State__c, Axolt__Postal_Code__c
                    from Axolt__Address__c
                    Where Id = :addId AND Axolt__Active__c = true AND Axolt__Is_Shipping_Address__c = true
                    
                    Limit 1];
        } catch (Exception e){ } return null;
    }
@AuraEnabled
  global static List < ProductWrapper > getDiscountPlanupdated(String profileId, String prodId, Decimal quantity) {
    System.debug('profileId '+profileId + 'prodId '+prodId+'quantity '+quantity);
      List < ProductWrapper > prWrapperList = new List < ProductWrapper > ();
      try {
          Set < Id > productIds = new Set < Id > ();
          productIds.add(prodId);
          List < Axolt__Tier_Discount_Allocation__c > TDAS = new List < Axolt__Tier_Discount_Allocation__c > ();
          TDAS = [Select Id, Name, Axolt__Active__c, Axolt__Company__c, Axolt__Organisation_Business_Unit__c, Axolt__product__c, Axolt__Tier__c, Axolt__Tier__r.Axolt__Ceiling_Unit__c, Axolt__Tier__r.Axolt__Floor_Unit__c, Axolt__Tier__r.Axolt__Active__c, Axolt__Discount_Plan__c, Axolt__Discount_Plan__r.Name, Axolt__Discount_Plan__r.Axolt__Active__c, Axolt__Default__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Percentage__c, Axolt__Discount_Plan__r.Axolt__Default_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Floor_Discount_Value__c, Axolt__Discount_Plan__r.Axolt__Ceiling_Discount_Value__c From Axolt__Tier_Discount_Allocation__c Where Axolt__Order_Profile__c =: profileId And Axolt__product__c In: productIds And Axolt__Tier__r.Axolt__Floor_Unit__c <=: quantity And Axolt__Tier__r.Axolt__Ceiling_Unit__c >=: quantity And Axolt__Tier__r.Axolt__Active__c = true And Axolt__Discount_Plan__r.Axolt__Active__c = true And Axolt__Active__c = true WITH SECURITY_ENFORCED limit 100];
          List < Id > discountPlanIds = new List < Id > ();
          for (Axolt__Tier_Discount_Allocation__c TDA: TDAS) {
              if (TDA.Axolt__Discount_Plan__c != Null) discountPlanIds.add(TDA.Axolt__Discount_Plan__c);
          }
          List < Axolt__Discount_Plan__c > discounts = new List < Axolt__Discount_Plan__c > ();
          discounts = [Select id, Name, Axolt__Active__c, Axolt__Ceiling_Discount_Percentage__c, Axolt__Default_Discount_Percentage__c, Axolt__Description__c, Axolt__Floor_Discount_Percentage__c, Axolt__Status__c, Axolt__Default_Discount_Value__c, Axolt__Ceiling_Discount_Value__c, Axolt__Floor_Discount_Value__c From Axolt__Discount_Plan__c Where Id In: discountPlanIds And Axolt__Active__c = True WITH SECURITY_ENFORCED limit 100];
          Map < Id, Axolt__Discount_Plan__c > discountMap = new Map < Id, Axolt__Discount_Plan__c > ();
          for (Axolt__Discount_Plan__c dis: discounts) {
              discountMap.put(dis.id, dis);
          }
          Map < Id, List < Axolt__Discount_Plan__c >> discountPlans = new Map < Id, List < Axolt__Discount_Plan__c >> ();
          Map < Id, List < Axolt__Tier_Discount_Allocation__c >> tierDiscAllocation = new Map < Id, List < Axolt__Tier_Discount_Allocation__c >> ();
          List < Axolt__Discount_Plan__c > myDiscountPlans = new List < Axolt__Discount_Plan__c > ();
          List < Axolt__Tier_Discount_Allocation__c > myTierDiscAlc = new List < Axolt__Tier_Discount_Allocation__c > ();
          for (Axolt__Tier_Discount_Allocation__c TDA: TDAS) {
              if (prodId == TDA.Axolt__product__c && TDA.Axolt__Discount_Plan__c != Null) {
                  myDiscountPlans.add(discountMap.get(TDA.Axolt__Discount_Plan__c));
                  myTierDiscAlc.add(TDA);
              }
          }
          discountPlans.put(prodId, myDiscountPlans);
          tierDiscAllocation.put(prodId, myTierDiscAlc); /*for(PricebookEntry pb : pbe){*/
          List < SelectOptions > options = new List < SelectOptions > ();
          options.add(new SelectOptions('', '--None--'));
          if (discountPlans.get(prodId) != null) {
              for (Axolt__Discount_Plan__c dis: discountPlans.get(prodId)) {
                  options.add(new SelectOptions(dis.Id, dis.Name));
              }
          }
          ProductWrapper prWrapper = new ProductWrapper();
          prWrapper.CurrentDiscounts = options;
          prWrapper.disPlans = (discountPlans.get(prodId) != null) ? discountPlans.get(prodId) : new List < Axolt__Discount_Plan__c > ();
          prWrapper.tierDists = (tierDiscAllocation.get(prodId) != null) ? tierDiscAllocation.get(prodId) : new List < Axolt__Tier_Discount_Allocation__c > ();
          System.debug('disPlans' + prWrapper.disPlans);
          System.debug('tierDists' + prWrapper.tierDists);
          prWrapperList.add(prWrapper);
      } catch (Exception e) {}
      System.debug('prWrapperList' + prWrapperList);
      return prWrapperList;
  }
  
}