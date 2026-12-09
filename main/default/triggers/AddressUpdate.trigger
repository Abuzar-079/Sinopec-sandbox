trigger AddressUpdate on Axolt__Address__c (before insert, before update) {    
    Map<String, String> stateCodeToName = new Map<String, String>();
    for (State_Codes__c sc : [SELECT State_Code__c, Country_Code__c, State_Name__c FROM State_Codes__c]) {
        stateCodeToName.put(sc.Country_Code__c + ':' + sc.State_Code__c, sc.State_Name__c);
    }

    Map<String, String> countryCodeToName = new Map<String, String>();
    for (Axolt__Country_Codes__c cc : [SELECT Axolt__Code__c, Axolt__Country__c FROM Axolt__Country_Codes__c]) {
        countryCodeToName.put(cc.Axolt__Code__c, cc.Axolt__Country__c);
    }
    
    for (Axolt__Address__c addr : Trigger.new) {
        
        // Standard Field Mapping
        if (addr.Address_Map__City__s != null) addr.Axolt__City__c = addr.Address_Map__City__s;
        if (addr.Address_Map__PostalCode__s != null) addr.Axolt__Postal_Code__c = addr.Address_Map__PostalCode__s;
        if (addr.Address_Map__Street__s != null) addr.Axolt__Address_Line1__c = addr.Address_Map__Street__s;       
        
        // Country Mapping
        if (addr.Address_Map__CountryCode__s != null) {
            String countryName = countryCodeToName.get(addr.Address_Map__CountryCode__s);
            if (countryName != null) {
                addr.Axolt__Country__c = countryName;
            }
        }        
        if (addr.Address_Map__CountryCode__s != null && addr.Address_Map__StateCode__s != null) {
            String stateKey = addr.Address_Map__CountryCode__s + ':' + addr.Address_Map__StateCode__s;
            String stateName = stateCodeToName.get(stateKey);
            if (stateName != null) {
                addr.Axolt__State__c = stateName;
            }
        }

        // 3. Insert Default Values
        if (Trigger.isInsert) {
            addr.Axolt__Active__c = true;            
            if (String.isBlank(addr.Axolt__Notes__c)) {
                addr.Axolt__Notes__c = '*STANDARD DELIVERY - ANY ADDITIONAL ACCESSORIALS ARE NOT PERMITTED BY CARRIER AND CAN NOT BE ENFORCED*';
            }
            if (addr.Axolt__Opens_At__c == null) {
                addr.Axolt__Opens_At__c = Time.newInstance(8, 0, 0, 0);
            }

            if (addr.Axolt__closes_at__c == null) {
                addr.Axolt__closes_at__c = Time.newInstance(15, 0, 0, 0);
            }
            
        }
    }
}