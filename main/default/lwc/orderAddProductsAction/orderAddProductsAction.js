import { LightningElement,track,api   } from 'lwc';
import { CloseActionScreenEvent } from 'lightning/actions';
import { NavigationMixin } from 'lightning/navigation';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';


import getInitialProducts from '@salesforce/apex/AddProduct.initialProductsV2';
import initialProductsByDC from '@salesforce/apex/AddProduct.initialProductsByDCV2'; //initialProductsByDC
import getDistributionChannels from '@salesforce/apex/AddProduct.getDistributionChannels';
import getInitialData from '@salesforce/apex/AddProduct.fetchInitailDetails';
import getAccountDetails from '@salesforce/apex/AddProduct.fetchAccDetails';
import fetchOrderDetails from '@salesforce/apex/AddProduct.fetchOrderDetails';
import getShipToAddress from '@salesforce/apex/AddProduct.shipToAddress';
import getBillToAddress from '@salesforce/apex/AddProduct.billToAddress';
import saveOrderAndLines1 from '@salesforce/apex/AddProduct.saveOrderAndLines1';

// Also ensure you have the standard Toast and Navigation imports

export default class OrderQuickActionModalTest extends NavigationMixin(LightningElement) {
   @track showAddProductsModal = false;
@track modalSpinner = false;
@track searchItem = '';
@track listOfProducts = [];         // Items visible in the current search
@track listOfCheckedProucts = [];  // Items checked across all searches (The "Cart")
@track dcOptions = [];
@track errorList = [];
@track selectedProducts = [];      // The main list on your screen

@track order = {
    Axolt__Order_Profile__c: '', // You need to populate this based on your record data
    Axolt__Channel__c: '',
    Axolt__Bill_To_Address__c: '',
    Axolt__Ship_To_Address__c: ''
};
@api recordId;
    @track order = {}; // This will hold the wr.ord data

    @api pricebookId; // You should have the PricebookId available
    @track itemsToDelete = [];

connectedCallback() {
    this.showAddProductsModal = true; 
    console.log('AZ calling showAddProductsPage ');
    
    this.showAddProductsPage();
    console.log('AZ calling LoadInitialdata');
    
    this.loadInitialData();
    console.log('AZ Calling loadOrderData  ');
    
    this.loadOrderData();

    
}

loadOrderData() {
    console.log('AZ in loadOrderData ');
    
            this.modalSpinner = true;
        fetchOrderDetails({ OrderId: this.recordId })
            .then(result => {
                console.log('AZ fetchOrderDetails result:', result);
                console.log('AZ fetchOrderDetails result:', JSON.stringify(result));
                
                if (result && result.ord) {
                    // 1. Set the order context (Profiles, Addresses, etc.)
                    this.order = result.ord;
                    this.order.AccountId = result.ord.AccountId;
                    this.order.Pricebook2Id = result.ord.Pricebook2Id;
                    console.log('AZ: Order loaded successfully', this.order.Axolt__Order_Profile__c);
                    // 2. Map existing order items to your table structure if needed
                    if (result.ordItems) {
                        this.selectedProducts = result.ordItems.map(item => {
                            return {
                                ...item,
                                quantity: item.Quantity,
                                pbe: { 
                                    UnitPrice: item.UnitPrice,
                                    Product2: item.Product2 
                                }
                            };
                        });
                    }
                    
                    // 3. Now open the modal and fetch searchable products
                    this.showAddProductsPage();
                }
                this.modalSpinner = false;
            })
            .catch(error => {
                console.error('Error loading order details', error);
                this.modalSpinner = false;
            });
    }


 // ===== data loading =====
    loadInitialData() {
        console.log('AZ in loadInitialData from Connected call back');
        
        this.spinner = true;
        getInitialData()
            .then(result => {
                console.log('Initial data:', result);
                console.log('AZ Initial Data', JSON.stringify(result));
                
                this.errorList = result.error || [];

                this.order.EffectiveDate = result.todayDate; // default effective date = today
                this.ordStatusData = result.ordStatus;

                if (this.order.Id) {
                    this.ordStatus = this.ordStatusData;
                } else {
                    this.ordStatus = [
                        {
                            label: this.ordStatusData[0].label,
                            value: this.ordStatusData[0].value
                        }
                    ];
                }

                this.shipmentType = result.ShipmentType;
                 if (!this.order.Id && this.shipmentType?.length) {
                        this.order.Axolt__Shipment_Type__c = this.shipmentType[0].value;
                    }
                // default employee from initial data
                this.order.Axolt__Employee__c = result.currEmp?.Id;
                this.order.Axolt__Employee__r = result.currEmp;
                if (result.currEmp) {
                    this.employeeSelected = true;
                    this.employeeUrl = `/lightning/r/Axolt__Employees__c/${result.currEmp.Id}/view`;
                }

                if (this.recordId) {

                    this.contactFilter =
                        " AND AccountId='" + this.order.AccountId + "'";
                    this.billToFilter =
                        " AND Axolt__Customer__c='" +
                        this.order.AccountId +
                        "' AND Axolt__Is_Billing_Address__c=true AND Axolt__Active__c=true ";
                    this.shipToFilter =
                        " AND Axolt__Customer__c='" +
                        this.order.AccountId +
                        "' AND Axolt__Is_Shipping_Address__c=true AND Axolt__Active__c=true ";

                    this.loadAccountDetails();
                    // this.fetchProducts();
                }
            })
            .catch(error => {
                console.error('Error in getInitialData:', error);
                this.pushError(error);
            })
            .finally(() => {
                this.spinner = false;
            });
    }

    loadAccountDetails() {
        if (!this.order.AccountId) return;

        this.spinner = true;
        getAccountDetails({ accId: this.order.AccountId })
            .then(result => {
                console.log('Account details:', result);


// --- NEW: Error Filtering Logic ---
            if (result.error && result.error.length > 0) {
                const excludedErrors = [
                    "Contact Not Found",
                    "Bill To Address Not Found",
                    "Ship To Address Not Found"
                ];

                // Filter out the system warnings you don't want to show
                this.errorList = result.error.filter(err => !excludedErrors.includes(err));
            } else {
                this.errorList = [];
            }
            // ----------------------------------
                this.allCurrencies = result.allCurrencies;
                this.isMultiCurrency = result.isMultiCurrency;
                this.order.CurrencyIsoCode = result.orderCurrency;
                this.order.Account = JSON.parse(JSON.stringify(result.acc));
                console.log('Account details:', this.order.Account);
                

                // Order Profile & filter
                if (this.order.Account.Axolt__Account_Profile__c) {
                    this.orderProfileFilter =
                        " AND Axolt__Account_Profile__c = '" +
                        this.order.Account.Axolt__Account_Profile__c +
                        "' and Axolt__Active__c = true";
                } else {
                    this.orderProfileFilter =
                        " AND Axolt__Channel__c != null and Axolt__Price_Book__c != null and RecordType.DeveloperName='Order_Profile' and Axolt__Active__c = true";
                }
                // default Order Profile
                console.log('Order Profile', this.orderProfileFilter);
                

                if (result.custProfile) {
                    this.order.Axolt__Order_Profile__c = result.custProfile.Id;
                    this.order.Axolt__Order_Profile__r = result.custProfile;

                    this.orderProfileSelected = true;
                    this.orderProfileUrl = `/lightning/r/Axolt__Profiling__c/${result.custProfile.Id}/view`;
                }

                // default Contact
                if (result.con) {
                    this.order.Axolt__Contact__c = result.con.Id;
                    this.order.Axolt__Contact__r = result.con;
                    this.contactSelected = true;
                    this.contactUrl = `/lightning/r/Contact/${result.con.Id}/view`;
                }

                // Bill To
                if (result.billToAdd) {
                    this.order.Axolt__Bill_To_Address__c = result.billToAdd.Id;
                    this.order.Axolt__Bill_To_Address__r = result.billToAdd;
                    this.billToAddFull = this.addressGenerator(result.billToAdd);

                    this.billToSelected = true;
                    this.billToUrl = `/lightning/r/Axolt__Address__c/${result.billToAdd.Id}/view`;
                }

                // Ship To
                // if (result.shipToAdd) {
                //     this.order.Axolt__Ship_To_Address__c = result.shipToAdd.Id;
                //     this.order.Axolt__Ship_To_Address__r = result.shipToAdd;
                //     this.shipToAddFull = this.addressGenerator(result.shipToAdd);

                //     this.shipToSelected = true;
                //     this.shipToUrl = `/lightning/r/Axolt__Address__c/${result.shipToAdd.Id}/view`;
                // }
                if (result.shipToAdd && !this.isTerminalShipTo) {
                    this.applyShipToAddress(result.shipToAdd.Id);
                }
            })
            .catch(error => {
                console.error('Error in getAccountDetails:', error);
                this.pushError(error);
            })
            .finally(() => {
                this.spinner = false;
            });
    }
showAddProductsPage() {
    try {
        console.log('AZ: Full Order Object:', JSON.stringify(this.order));
        this.errorList = [];

        // FIX: Change != to ==. We only want to STOP if the profile is MISSING.
        if (this.order.Axolt__Order_Profile__c != null && this.order.Axolt__Order_Profile__c === '') {
            console.log('AZ: Order Profile is MISSING');
            this.errorList = ['Select Order Profile first'];
            // We show the modal so the user sees the error message
            this.showAddProductsModal = true; 
            return;
        }

        console.log('AZ: Order Profile found, opening modal:', this.order.Axolt__Order_Profile__c);
        this.showAddProductsModal = true;

        // Fetch Distribution Channels...
        let channelId = this.order.Axolt__Channel__c || 
                        (this.order.Axolt__Order_Profile__r ? this.order.Axolt__Order_Profile__r.Axolt__Channel__c : null);

        if (channelId) {
            getDistributionChannels({ channelId: channelId })
                .then(result => {
                    let options = [{ label: 'All', value: 'All' }];
                    if (result) {
                        result.forEach(dc => {
                            options.push({ label: dc.dcName || dc.Name, value: dc.dcId || dc.Id });
                        });
                    }
                    this.dcOptions = options;
                });
        }

        // Trigger default products (empty search)
        this.fetchProducts(); 
    } catch (e) {
        console.error('showAddProductsPage error:', e);
    }
}

// showAddProductsPage() {
//     this.errorList = [];
//     // Temporarily comment this out to see if the table loads
//     /*
//     if (!this.order.Axolt__Order_Profile__c) {
//         this.errorList = [...this.errorList, 'Select Order Profile first'];
//         return;
//     }
//     */
//     this.showAddProductsModal = true;
//     this.fetchProducts({ currentTarget: { value: '' } });
// }

    //  fetchProducts(event) {
    //     try {
    //         this.modalSpinner = true;
    //         this.searchItem = event.currentTarget.value;
    //         console.log('searchItem:', this.searchItem);
    //         console.log('--- SEARCH DEBUG ---');
    // console.log('Profile Sent:', JSON.stringify(this.order.Axolt__Order_Profile__r));
    // console.log('Bill To Sent:', this.order.Axolt__Bill_To_Address__c);

    //         if (!this.listOfCheckedProucts) {
    //             this.listOfCheckedProucts = [];
    //         }

    //         // getInitialProducts({
    //         //     currProfile: JSON.stringify(this.order.Axolt__Order_Profile__r),
    //         //     billToAddId: this.order.Axolt__Bill_To_Address__c,
    //         //     shipToAddId: this.order.Axolt__Ship_To_Address__c,
    //         //     searchItem: this.searchItem,
    //         //      category:  '',
    //         //      subCategory: ''

    //         // })
    //                 getInitialProducts({
    //                     currProfile: JSON.stringify(this.order.Axolt__Order_Profile__r),
    //                     billToAddId: this.order.Axolt__Bill_To_Address__c || '',
    //                     shipToAddId: this.order.Axolt__Ship_To_Address__c || '',
    //                     searchItem: this.searchItem || '', // Ensure this is never null/undefined
    //                     category: '',
    //                     subCategory: ''
    //                 })
    //             .then(result => {
    //                 let res = JSON.parse(JSON.stringify(result));
    //                 console.log('AZ getInitialProducts ',res);
                    

    //                 if (res.length > 0) {
    //                     console.log('AZ result length',res.length);
                        
    //                     for (let i in res) {
    //                         if (res[i].stock == 0 && res[i].pbe.Product2.Axolt__Allow_Back_Orders__c)
    //                             res[i].stock = 'Back Order';

    //                         if (res[i].pbe.Product2.Axolt__Is_Kit__c)
    //                             res[i].stock = 'Kit';

    //                         const alreadySelected = this.listOfCheckedProucts.find(
    //                             prod => prod.pbe.Product2.Id === res[i].pbe.Product2.Id
    //                         );

    //                         if (alreadySelected) {
    //                             res[i].checkSelected = true;

    //                             // --- NEW: Restore User Inputs ---
    //                             res[i].quantity = alreadySelected.quantity;             // Restore Quantity
    //                             res[i].discountPercent = alreadySelected.discountPercent; // Restore Discount
    //                             res[i].description = alreadySelected.description;       // Restore Description

    //                             // Optional: Restore selected DC if you want that persisted too
    //                             if (alreadySelected.selectedDC) {
    //                                 res[i].selectedDC = 'All';
    //                             }
    //                         } else {
    //                             res[i].checkSelected = false;
    //                             // Ensure default DC is set if not selected
    //                             if (!res[i].selectedDC) res[i].selectedDC = 'All';
    //                         }
    //                     }

    //                     // 🔥 decorate with stockClass + numeric stock
    //                     this.handleProductsResponse(res);

    //                 } else {
    //                     this.listOfProducts = undefined;
    //                     console.log('No products found for search:', this.searchItem);
    //                 }


    //                 this.modalSpinner = false;
    //             })
    //             .catch(error => {
    //                 this.modalSpinner = false;
    //                 this.pushError(error);
    //             });
    //     } catch (e) {
    //         console.log('Error:', e);
    //         this.modalSpinner = false;
    //     }
    // }

fetchProducts(event) {
    try {
        this.modalSpinner = true;

        // Handle search term: if called from UI event, get value. If called manually, use empty string.
        let searchTerm = '';
        if (event && event.currentTarget && event.currentTarget.value !== undefined) {
            searchTerm = event.currentTarget.value;
        } else if (event && event.target && event.target.value !== undefined) {
            searchTerm = event.target.value;
        }
        
        this.searchItem = searchTerm;
        console.log('AZ Logic: Executing search for:', this.searchItem);

        // Double check data before Apex call
        if (!this.order && !this.order.Axolt__Order_Profile__r) {
            console.error('AZ Error: Order Profile missing. Search aborted.');
            
            this.modalSpinner = false;
            return;
        }
        else {
            console.log('AZ !this.order.Axolt__Order_Profile__r ==>',JSON.stringify(this.order.Axolt__Order_Profile__r));
            
        }
        console.log('orderId ' + JSON.stringify(this.order));
        getInitialProducts({
            currProfile: JSON.stringify(this.order.Axolt__Order_Profile__r),
            billToAddId: this.order.Axolt__Bill_To_Address__c || '',
            shipToAddId: this.order.Axolt__Ship_To_Address__c || '',
            searchItem: this.searchItem, // Apex handles empty string as "Show All"
            category: '',
            subCategory: '',
            customerAccountId: this.order.AccountId,
            orderId: this.order.Id,
            shipmentType: this.order.Axolt__Shipment_Type__c//new param added
        })
        .then(result => {
            console.log('AZ Apex returned items:', result ? result.length : 0);
            
            if (result && result.length > 0) {
                let res = JSON.parse(JSON.stringify(result));
                
                // Map and Restore Logic
                this.listOfProducts = res.map(item => {
                    let updatedItem = { ...item };
                    
                    // Stock formatting
                    if (updatedItem.stock == 0 && updatedItem.pbe?.Product2?.Axolt__Allow_Back_Orders__c) {
                        updatedItem.stock = 'Back Order';
                    }
                    if (updatedItem.pbe?.Product2?.Axolt__Is_Kit__c) {
                        updatedItem.stock = 'Kit';
                    }

                    // Restore Selection from Cart
                    const alreadyInCart = (this.listOfCheckedProucts || []).find(
                        cartItem => cartItem.pbe?.Product2?.Id === updatedItem.pbe?.Product2?.Id
                    );

                    updatedItem.checkSelected = !!alreadyInCart;
                    if (alreadyInCart) {
                        updatedItem.quantity = alreadyInCart.quantity;
                        updatedItem.discountPercent = alreadyInCart.discountPercent;
                        updatedItem.description = alreadyInCart.description;
                        updatedItem.selectedDC = alreadyInCart.selectedDC;
                    } else {
                        updatedItem.selectedDC = 'All';
                    }
                    return updatedItem;
                });

                this.handleProductsResponse(this.listOfProducts);
            } else {
                this.listOfProducts = undefined;
                console.log('AZ: No products found for this search.');
            }
        })
        .catch(error => {
            console.error('AZ Apex Error:', error);
            this.pushError(error);
        })
        .finally(() => {
            this.modalSpinner = false;
        });

    } catch (e) {
        console.error('AZ JS Crash in fetchProducts:', e.message);
        this.modalSpinner = false;
    }
}

    handleProductsResponse(data) {
        this.listOfProducts = data.map(prod => {
            const rawStock = prod.stock; // could be number or 'Back Order' or 'Kit'
            let displayStock = rawStock;
            let levelClass = 'stock-pill--ok';  // default
            let numericStock = null;

            // Special text cases first
            if (rawStock === 'Back Order') {
                levelClass = 'stock-pill--backorder';
            } else if (rawStock === 'Kit') {
                levelClass = 'stock-pill--kit';
            } else {
                // Normal numeric stock
                numericStock = Number(rawStock);
                displayStock = numericStock; // what we show in {prod.stock}

                if (numericStock === 0) {
                    levelClass = 'stock-pill--none';
                } else if (numericStock > 0 && numericStock <= 10) {
                    levelClass = 'stock-pill--low';
                } else if (numericStock > 10 && numericStock <= 50) {
                    levelClass = 'stock-pill--medium';
                } // else keep --ok
            }

            const stockClass = `stock-pill ${levelClass}`;

            console.log(
                'Product:',
                prod.pbe?.Product2?.Name,
                '| rawStock:',
                rawStock,
                '| displayStock:',
                displayStock,
                '| class:',
                stockClass
            );

            return {
                ...prod,
                stock: displayStock, // this is what {prod.stock} shows
                stockClass,
                selectedDC: prod.selectedDC || 'All'
            };
        });
    }

    handleCheckbox(event) {
        const index = event.target.dataset.index;
        const checked = event.target.checked;

        const products = [...this.listOfProducts];
        products[index].checkSelected = checked;
        this.listOfProducts = products;

        if (checked) {
            const existing = this.listOfCheckedProucts.find(
                p => p.pbe.Product2.Id === products[index].pbe.Product2.Id
            );
            if (!existing) {
                this.listOfCheckedProucts = [...this.listOfCheckedProucts, products[index]];
            }
        } else {
            this.listOfCheckedProucts = this.listOfCheckedProucts.filter(
                p => p.pbe.Product2.Id !== products[index].pbe.Product2.Id
            );
        }
    }
    handleCheckbox(event) {
        const index = event.target.dataset.index;
        const checked = event.target.checked;

        const products = [...this.listOfProducts];
        products[index].checkSelected = checked;
        this.listOfProducts = products;

        if (checked) {
            const existing = this.listOfCheckedProucts.find(
                p => p.pbe.Product2.Id === products[index].pbe.Product2.Id
            );
            if (!existing) {
                this.listOfCheckedProucts = [...this.listOfCheckedProucts, products[index]];
            }
        } else {
            this.listOfCheckedProucts = this.listOfCheckedProucts.filter(
                p => p.pbe.Product2.Id !== products[index].pbe.Product2.Id
            );
        }
    }

    handleDCChange(event) {
        const index = event.target.dataset.index;
        const newDcId = event.detail.value;
        const products = [...this.listOfProducts];
        const selectedRow = products[index];

        // 1. Update the UI selection immediately
        selectedRow.selectedDC = newDcId;

        // 2. Prepare params for Apex
        // Note: passing 'All' as dcId if selected, Apex should handle 'All' or empty string logic if needed
        const prodName = selectedRow.pbe.Product2.Name;
        const prodId = selectedRow.pbe.Product2.Id;
        const passedDcId = (newDcId === 'All') ? '' : newDcId; // Pass empty if All, or adjust based on Apex requirement

        this.modalSpinner = true;

        initialProductsByDC({
            currProfile: JSON.stringify(this.order.Axolt__Order_Profile__r),
            billToAddId: this.order.Axolt__Bill_To_Address__c,
            shipToAddId: this.order.Axolt__Ship_To_Address__c,
            searchItem: prodName, // Exact Name
            dcId: passedDcId,
            productId: prodId,
            customerAccountId:this.order.AccountId,
            distributionChannelId: this.order.Axolt__Distribution_Channel__c,
            shipmentType: this.order.Axolt__Shipment_Type__c
        })
            .then(result => {
                let res = JSON.parse(JSON.stringify(result));
                console.log('AZ Parsed dc id',passedDcId);
                
                console.log('AZ DC CHANGE RESPONSE', JSON.stringify(result));
                

                if (res && res.length > 0) {
                    // We expect one record back for the specific product
                    let updatedProd = res[0];

                    // Re-apply stock logic formatting locally since we aren't calling the bulk helper
                    // (Or extract stock logic to a pure utility function to avoid code duplication)
                    if (updatedProd.stock == 0 && updatedProd.pbe.Product2.Axolt__Allow_Back_Orders__c)
                        updatedProd.stock = 'Back Order';
                    if (updatedProd.pbe.Product2.Axolt__Is_Kit__c)
                        updatedProd.stock = 'Kit';

                    let rawStock = updatedProd.stock;
                    let displayStock = rawStock;
                    let levelClass = 'stock-pill--ok';
                    let numericStock = Number(rawStock);

                    if (rawStock === 'Back Order') levelClass = 'stock-pill--backorder';
                    else if (rawStock === 'Kit') levelClass = 'stock-pill--kit';
                    else {
                        displayStock = numericStock;
                        if (numericStock === 0) levelClass = 'stock-pill--none';
                        else if (numericStock <= 10) levelClass = 'stock-pill--low';
                        else if (numericStock <= 50) levelClass = 'stock-pill--medium';
                    }

                    // MERGE the new data into the existing row
                    // We preserve 'checkSelected' and 'quantity' from the user's current session if desired,
                    // OR overwrite them if the DC change implies a fresh start. Usually, we keep user input qty.

                    selectedRow.stock = displayStock;
                    selectedRow.stockClass = `stock-pill ${levelClass}`;
                    selectedRow.pbe = updatedProd.pbe; // Updates Price (UnitPrice)
                    selectedRow.tax = updatedProd.tax; // Updates Tax info

                    // If you want to overwrite quantity/description from DB:
                    // selectedRow.quantity = updatedProd.quantity; 

                    // Force reactivity
                    this.listOfProducts = products;

                    // *** NEW: Sync changes to Checked Products List ***
                    this.syncProductToCart(selectedRow);
                }
            })
            .catch(error => {
                console.error('Error fetching product by DC:', error);
                this.pushError(error);
            })
            .finally(() => {
                this.modalSpinner = false;
            });
    }

    // handleUnitPrice(event) {
    //     const index = event.target.dataset.index;
    //     const value = event.target.value;

    //     const products = [...this.listOfProducts];
    //     products[index].pbe.UnitPrice = value;
    //     this.listOfProducts = products;

    //     this.syncProductToCart(products[index]);
    // }

    handleUnitPrice(event) {
        const index = event.target.dataset.index;
        const value = parseFloat(event.target.value) || 0;

        const products = [...this.listOfProducts];
        products[index].pbe.UnitPrice = value;

        // Recalculate the Discount Per Unit if the Unit Price changes 
        // (Assuming the Discount % stays static)
        if (products[index].discountPercent) {
            const discPercent = parseFloat(products[index].discountPercent);
            products[index].discountPerUnit = ((value * discPercent) / 100).toFixed(2);
        }

        this.listOfProducts = products;
        this.syncProductToCart(products[index]);
    }


    // handleQuantity(event) {
    //     const index = event.target.dataset.index;
    //     const value = event.target.value;
    //     const products = [...this.listOfProducts];
    //     products[index].quantity = value;
    //     this.listOfProducts = products;

    //     // Sync change to checked list
    //     this.syncProductToCart(products[index]);
    // }

    handleQuantity(event) {
    const index = event.target.dataset.index;
    let value = parseFloat(event.target.value); // Convert to number for comparison
    const products = [...this.listOfProducts];

    // --- Validation Logic ---
    if (value < 0) {
        // Option 1: Show a toast warning
        this.dispatchEvent(new ShowToastEvent({
            title: 'Invalid Quantity',
            message: 'Quantity cannot be negative. Resetting to 0.',
            variant: 'warning'
        }));

        // Option 2: Reset the value to 0 or 1
        value = 1; 
        
        // Force the UI input field to show the reset value
        event.target.value = 0;
    }
    // -------------------------

    products[index].quantity = value;
    this.listOfProducts = products;

    // Sync change to checked list (Cart)
    this.syncProductToCart(products[index]);
}

   // handleDiscount(event) {
    //     const index = event.target.dataset.index;
    //     const value = event.target.value;
    //     const products = [...this.listOfProducts];
    //     products[index].discountPercent = value;
    //     this.listOfProducts = products;

    //     // Sync change to checked list
    //     this.syncProductToCart(products[index]);
    // }

    handleDiscount(event) {
        const index = event.target.dataset.index;
        const discountPercentVal = parseFloat(event.target.value) || 0;
        
        const products = [...this.listOfProducts];
        products[index].discountPercent = discountPercentVal;
        
        // Math: (UnitPrice * Discount%) / 100
        const unitPrice = parseFloat(products[index].pbe.UnitPrice) || 0;
        if (unitPrice > 0) {
            products[index].discountPerUnit = ((unitPrice * discountPercentVal) / 100).toFixed(4);
        } else {
            products[index].discountPerUnit = 0;
        }

        this.listOfProducts = products;
        this.syncProductToCart(products[index]);
    }


     handleDiscountPerUnit(event) {
        const index = event.target.dataset.index;
        const discountAmountVal = parseFloat(event.target.value) || 0;
        
        const products = [...this.listOfProducts];
        products[index].discountPerUnit = discountAmountVal;
        
        // Math: (DiscountAmount / UnitPrice) * 100
        const unitPrice = parseFloat(products[index].pbe.UnitPrice) || 0;
        if (unitPrice > 0) {
            products[index].discountPercent = ((discountAmountVal / unitPrice) * 100).toFixed(4);
        } else {
            products[index].discountPercent = 0;
        }

        this.listOfProducts = products;
        this.syncProductToCart(products[index]);
    }

    handleDescription(event) {
        const index = event.target.dataset.index;
        const value = event.target.value;
        const products = [...this.listOfProducts];
        products[index].description = value;
        this.listOfProducts = products;

        // Sync change to checked list
        this.syncProductToCart(products[index]);
    }

    pushError(error) {
    console.error(error);
    const message = error.body ? error.body.message : error.message;
    this.errorList = [...this.errorList, message];
}

    // Helper: Syncs a single product row change to the 'Cart' (listOfCheckedProucts)
    syncProductToCart(productRow) {
        try {
            // Only proceed if we have a cart and the item is actually in it
            if (this.listOfCheckedProucts && this.listOfCheckedProucts.length > 0) {

                const index = this.listOfCheckedProucts.findIndex(
                    item => item.pbe.Product2.Id === productRow.pbe.Product2.Id
                );

                if (index !== -1) {
                    // Update the item in the checked list
                    // We use object spread {...} to ensure the new values (Price, DC, etc) are copied
                    this.listOfCheckedProucts[index] = { ...productRow };

                    // console.log('Synced to Cart:', JSON.stringify(this.listOfCheckedProucts[index]));
                }
            }
        } catch (e) {
            console.error('Error syncing to cart:', e);
        }
    }

//    addProducts() {
//     try {
//         console.log('AZ Debug: Starting addProducts process...');
//         this.modalSpinner = true;

//         // 1. Prepare the Order Object
//         const orderObj = {
//             Id: this.recordId,
//             Pricebook2Id: this.order.Pricebook2Id,
//             AccountId: this.order.AccountId,
//             // ✅ added here: Ensure Company is passed
//             Axolt__Company__c: this.order.Axolt__Company__c 
//         };

//         // 2. Validate Cart
//         if (!this.listOfCheckedProucts || this.listOfCheckedProucts.length === 0) {
//             this.showToast('Warning', 'Please select at least one product.', 'warning');
//             this.modalSpinner = false;
//             return;
//         }

//         // 3. Map items to OrderItem structure
//         const orderItems = this.listOfCheckedProucts.map(item => {
//             const unitPrice = parseFloat(item.pbe?.UnitPrice || 0);
//             const qty = parseFloat(item.quantity || 1);
//             const discPercent = parseFloat(item.discountPercent || 0);
//             const calculatedDiscount = ((unitPrice * qty) * discPercent) / 100;

//             // ✅ added here: Inventory Tracking Logic
//             // Sets to true if the Product2 field 'Axolt__Track_Inventory__c' is true
//             const isInventoryTracked = item.pbe?.Product2?.Axolt__Track_Inventory__c === true;
//             const subTotal = unitPrice * qty ;
            

//             return {
//                 Id: item.OrderItemId || null, 
//                 OrderId: this.recordId,
//                 Product2Id: item.pbe?.Product2?.Id, 
//                 Quantity: qty,
//                 UnitPrice: unitPrice,
//                 Axolt__Name__c: item.pbe?.Product2?.Name,
//                 Axolt__Discount_Percent__c: discPercent,
//                 Axolt__Discount_Amount__c: calculatedDiscount,
//                 Axolt__Sub_Total__c: subTotal,

                
//                 // ✅ added here: New Required Fields
//                 Axolt__Company__c: this.order.Axolt__Company__c, // Set from Order header
//                 Axolt__Inventory_Tracked__c: isInventoryTracked, // Dynamic based on product
//                 Axolt__Active__c: true,                          // Always true on save
                
//                 Description: item.description || ''
//             };
//         });

//         // 4. Final Validation & Apex Call
//         if (!orderObj.Pricebook2Id) {
//             this.showToast('Error', 'Pricebook is missing on Order record', 'error');
//             this.modalSpinner = false;
//             return;
//         }

//         saveOrderAndLines1({
//             ord: JSON.stringify(orderObj),
//             ordItems: JSON.stringify(orderItems),
//             prodList: JSON.stringify(this.listOfCheckedProucts.map(i => i.pbe?.Product2?.Id)),
//             itemsToDel: this.itemsToDelete,
//             subAllocations: '' 
//         })
//         .then(result => {
//             if (result.error && result.error.length > 0) {
//                 this.showToast('Error', result.error[0], 'error');
//             } else {
//                 this.showToast('Success', 'Order and Products saved successfully', 'success');
                
//                 // ✅ Close modal and clear state
//                 this.showAddProductsModal = false; 
//                 this.listOfCheckedProucts = [];
                
//                 // ✅ Redirect to record page to avoid empty VF page
//                 if (typeof sforce !== 'undefined' && sforce.one) {
//                     sforce.one.navigateToSObject(this.recordId);
//                 } else {
//                     this[NavigationMixin.Navigate]({
//                         type: 'standard__recordPage',
//                         attributes: { recordId: this.recordId, objectApiName: 'Order', actionName: 'view' }
//                     });
//                     setTimeout(() => { window.top.location.href = '/' + this.recordId; }, 500);
//                 }
//             }
//         })
//         .catch(error => {
//             this.showToast('System Error', error.body?.message || error.message, 'error');
//         })
//         .finally(() => {
//             this.modalSpinner = false;
//         });

//     } catch (e) {
//         console.error('AZ Debug Crash:', e.stack);
//         this.modalSpinner = false;
//     }
// }


addProducts() {
    try {
        console.log('AZ Debug: Starting addProducts process...');
        this.modalSpinner = true;

        // 1. Prepare the Order Object (Header fields)
        const orderObj = {
            Id: this.recordId,
            Pricebook2Id: this.order.Pricebook2Id,
            AccountId: this.order.AccountId,
            Axolt__Company__c: this.order.Axolt__Company__c,
            // Added rollup totals from the calculation logic
            Axolt__Sub_Total__c: this.order.Axolt__Sub_Total__c,
            Axolt__TotalDiscount__c: this.order.Axolt__TotalDiscount__c,
            Axolt__Total_Tax_Amount__c: this.order.Axolt__Total_Tax_Amount__c,
            Axolt__Order_Amount__c: this.order.Axolt__Order_Amount__c,
            Axolt__Due_Amount__c: this.order.Axolt__Due_Amount__c
        };

        // 2. Validate Cart
        if (!this.listOfCheckedProucts || this.listOfCheckedProucts.length === 0) {
            this.showToast('Warning', 'Please select at least one product.', 'warning');
            this.modalSpinner = false;
            return;
        }

        //validation on order items
        // 2.5 Validate Negative Values
        for (const item of this.listOfCheckedProucts) {
            const qty = parseFloat(item.quantity);
            const unitPrice = parseFloat(item.pbe?.UnitPrice);
            const discPercent = parseFloat(item.discountPercent || 0);
            const discPerUnit = parseFloat(item.discountPerUnit || 0); // NEW: Extract discount per unit


            if (qty < 0) {
                this.errorList.push('Quantity cannot be negative.');
                this.modalSpinner = false;
                return;
            }

            if (unitPrice < 0) {
                this.errorList.push('Unit Price cannot be negative.');
                this.modalSpinner = false;
                return;
            }

            if (discPercent < 0 || discPercent > 100) {
                this.errorList.push('Discount must be between 0 and 100%.');
                this.modalSpinner = false;
                return;
            }
            // NEW: Validation for Discount Per Unit
            if (discPerUnit < 0 || discPerUnit > unitPrice) {
                this.errorList.push('Discount Per Unit cannot be negative or greater than the Unit Price.');
                this.modalSpinner = false;
                return;
            }
        }
        //end validation

        // 3. Map items to OrderItem structure (Line Item fields)
        const orderItems = this.listOfCheckedProucts.map(item => {
            const unitPrice = parseFloat(item.pbe?.UnitPrice || 0);
            const qty = parseFloat(item.quantity || 1);
            const discPercent = parseFloat(item.discountPercent || 0);
            const discPerUnit = parseFloat(item.discountPerUnit || 0); // NEW: Extract discount per unit


            // // Re-calculate Logic from your first method
            // let discountAmount = 0;
            // if (discPercent !== 0) {
            //     // Assuming isPercent logic matches your first method
            //     discountAmount = (unitPrice * qty * discPercent) / 100;
            // }

            // Calculate total discount amount for the line item
            let discountAmount = 0;
            if (discPercent !== 0) {
                discountAmount = (unitPrice * qty * discPercent) / 100;
            } else if (discPerUnit !== 0) {
                // Fallback: If percent is 0 but per unit exists, calculate based on per unit
                discountAmount = discPerUnit * qty;
            }

            const netAmount = (unitPrice * qty) - discountAmount;

            // TAX Calculation (reusing logic from method 1)
            let vat = 0;
            let othertax = 0;
            if (item.tax?.Axolt__Tax_Rate__c) {
                
                vat = (item.tax.Axolt__Tax_Rate__c / 100) * netAmount;
            }
            if (item.tax?.Axolt__Other_Tax_Rate__c) {
                othertax = (item.tax.Axolt__Other_Tax_Rate__c / 100) * netAmount;
            }
            //const roundedVat = Math.round((parseFloat(vat) || 0) * 100) / 100;
            const roundedVat = Math.round((parseFloat(vat) || 0) * 1000) / 1000;
            const totalTax = vat + othertax;
            const grossAmount = netAmount + totalTax;
            const isInventoryTracked = item.pbe?.Product2?.Axolt__Track_Inventory__c === true;

            console.log(`AZ Debug: --- Tax Calc for ${item.pbe?.Product2?.Name} ---`);
            console.log(`AZ Debug: Net Amount: ${netAmount}`);
            console.log(`AZ Debug: Raw VAT: ${vat}  =>  Rounded VAT: ${roundedVat}`);

            return {
                Id: item.OrderItemId || null,
                OrderId: this.recordId,
                Product2Id: item.pbe?.Product2?.Id,
                Quantity: qty,
                UnitPrice: unitPrice,
                Description: item.description || '',
                // Required Axolt Fields identified in method 1
                Axolt__Name__c: item.pbe?.Product2?.Name,
                Axolt__Discount_Percent__c: discPercent,
                Axolt__Discount_Per_Unit__c: discPerUnit, // NEW: Mapping the Discount Per Unit 
                Axolt__Discount_Amount__c: discountAmount,
                Axolt__VAT_Amount__c: roundedVat,
                Axolt__Other_Tax__c: othertax,
                Axolt__Tax__c: item.tax?.Id || null,
                Axolt__Net_Amount__c: netAmount, // New: from logic 1
                Axolt__Gross_Amount__c: grossAmount, // New: from logic 1
                Axolt__Sub_Total__c: (unitPrice * qty), // Field from your snippet
                Axolt__Company__c: this.order.Axolt__Company__c,
                Axolt__Inventory_Tracked__c: isInventoryTracked,
                Axolt__Active__c: true
            };
        });
               

        // 4. Save Logic
        if (!orderObj.Pricebook2Id && !this.order.Axolt__Order_Profile__r?.Axolt__Price_Book__c) {
            this.showToast('Error', 'Pricebook is missing on Order record', 'error');
            this.modalSpinner = false;
            return;
        }

        saveOrderAndLines1({
            ord: JSON.stringify(orderObj),
            ordItems: JSON.stringify(orderItems),
            prodList: JSON.stringify(this.listOfCheckedProucts.map(i => i.pbe?.Product2?.Id)),
            itemsToDel: this.itemsToDelete || [],
            subAllocations: ''
        })
        .then(result => {
            if (result.error && result.error.length > 0) {
                this.showToast('Error', result.error[0], 'error');
            } else {
                this.showToast('Success', 'Order and Products saved successfully', 'success');
                this.showAddProductsModal = false;
                
                // Refresh parent page
                if (typeof sforce !== 'undefined' && sforce.one) {
                    sforce.one.navigateToSObject(this.recordId);
                } else {
                    window.top.location.href = '/' + this.recordId;
                }
            }
        })
        .catch(error => {
            this.showToast('System Error', error.body?.message || error.message, 'error');
        })
        .finally(() => {
            this.modalSpinner = false;
        });

    } catch (e) {
        console.error('AZ Debug Crash:', e.stack);
        this.modalSpinner = false;
    }
}





    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({ title, message, variant }));
    }

  closeAddProducts() {
    this.showAddProductsModal = false;

    // Dispatch an event that the Visualforce Page is listening for
    const closeEvent = new CustomEvent('closerecordpage', {
        bubbles: true,
        composed: true
    });
    this.dispatchEvent(closeEvent);

    // Fallback: If for some reason the event isn't caught, force a redirect
    setTimeout(() => {
        window.history.back();
    }, 100);
}
     addressGenerator(address) {
        try {
            let fullAddress = '';
            if (address.Axolt__Address_Line1__c) fullAddress = address.Axolt__Address_Line1__c;
            if (address.Axolt__Address_Line2__c) fullAddress += ', ' + address.Axolt__Address_Line2__c;
            if (address.Axolt__Address_Line3__c) fullAddress += ', ' + address.Axolt__Address_Line3__c;
            if (address.Axolt__City__c) fullAddress += ', ' + address.Axolt__City__c;
            if (address.Axolt__State__c) fullAddress += ', ' + address.Axolt__State__c;
            if (address.Axolt__Postal_Code__c) fullAddress += ', ' + address.Axolt__Postal_Code__c;
            if (address.Axolt__Country__c) fullAddress += ', ' + address.Axolt__Country__c + '.';
            return fullAddress;
        } catch (e) {
            console.log('Error:', e);
        }
    }
    async applyShipToAddress(addressId) {
    this.order.Ship_To_Address__c = addressId;
    this.shipToSelected = true;
    this.shipToUrl = `/lightning/r/Address__c/${addressId}/view`;

    try {
        const result = await getShipToAddress({ addId: addressId });
        if (result) {
            this.order.Ship_To_Address__r = result;
            this.shipToAddFull = this.addressGenerator(result);
        }
    } catch (error) {
        console.error('Error in applyShipToAddress:', error);
        this.pushError(error);
    }
}

  CalculateOrderValues() {
        try {
            let SubTotal = 0;
            let TotalDiscount1 = 0;
            let TotalTaxAmount1 = 0;
            let OrderAmount = 0;

            this.selectedProducts.forEach(p => {
                SubTotal += (p.pbe.UnitPrice * p.quantity);
                TotalDiscount1 += p.totalDiscount;
                TotalTaxAmount1 += p.totalTaxAmount;
                OrderAmount += p.GrossAmount;
            });

            if (!this.order.Amount_Paid__c) this.order.Amount_Paid__c = 0;
            if (!this.order.Total_Shipping_Amount__c) this.order.Total_Shipping_Amount__c = 0;
            if (!this.order.Shipping_Discount__c) this.order.Shipping_Discount__c = 0;

            this.order.Sub_Total__c = SubTotal;
            this.order.TotalDiscount__c = TotalDiscount1;
            this.order.Total_Tax_Amount__c = TotalTaxAmount1;

            this.order.Order_Amount__c =
                OrderAmount +
                this.order.Total_Shipping_Amount__c -
                this.order.Shipping_Discount__c;

            this.order.Due_Amount__c =
                this.order.Order_Amount__c -
                this.order.Amount_Paid__c;

        } catch (e) {
            console.log('CalculateOrderValues error:', e);
        }
    }


}