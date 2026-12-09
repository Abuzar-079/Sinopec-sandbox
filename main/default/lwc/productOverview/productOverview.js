import { LightningElement, api, wire } from 'lwc';

import getProductOverview
    from '@salesforce/apex/ProductOverviewController.getProductOverview';

import { NavigationMixin } from 'lightning/navigation';

export default class ProductOverview extends NavigationMixin(
    LightningElement
) {

    @api recordId;

    product;
    warehouseStocks = [];
    openPurchaseOrders = [];

    isLoading = true;
    error;


    // =========================================================
    // GET PRODUCT OVERVIEW
    // =========================================================

    @wire(getProductOverview, {
        productId: '$recordId'
    })
    wiredProductOverview({ data, error }) {

        this.isLoading = false;

        if (data) {

            this.product = data.product || {};

            this.warehouseStocks = (data.warehouseStocks || []).map(
                (warehouse) => ({
                    ...warehouse,
                    inHandStock:
                        (warehouse.availableStock || 0) +
                        (warehouse.reservedStock || 0)
                })
            );

            this.openPurchaseOrders =
                data.openPurchaseOrders || [];

            this.error = undefined;

        } else if (error) {

            this.error = this.getErrorMessage(error);

            this.product = undefined;
            this.warehouseStocks = [];
            this.openPurchaseOrders = [];
        }
    }


    // =========================================================
    // ERROR
    // =========================================================

    getErrorMessage(error) {

        if (
            error &&
            error.body &&
            error.body.message
        ) {
            return error.body.message;
        }

        return 'Unable to load product information.';
    }


    // =========================================================
    // PRODUCT
    // =========================================================

    get hasProduct() {
        return !!this.product;
    }


    get statusClass() {

        return this.product?.isActive
            ? 'status-active'
            : 'status-inactive';
    }


    get statusLabel() {

        return this.product?.isActive
            ? 'Active'
            : 'Inactive';
    }


    // =========================================================
    // INVENTORY
    // =========================================================

    get hasWarehouseStock() {
        return this.warehouseStocks.length > 0;
    }


    get totalInHandStock() {

        return this.warehouseStocks.reduce(
            (total, warehouse) =>
                total + warehouse.inHandStock,
            0
        );
    }


    get totalAvailableStock() {

        return this.warehouseStocks.reduce(
            (total, warehouse) =>
                total + (warehouse.availableStock || 0),
            0
        );
    }


    get totalReservedStock() {

        return this.warehouseStocks.reduce(
            (total, warehouse) =>
                total + (warehouse.reservedStock || 0),
            0
        );
    }


    // =========================================================
    // PURCHASE ORDERS
    // =========================================================

    get hasPurchaseOrders() {

        return this.openPurchaseOrders.length > 0;
    }


    get totalIncomingStock() {

        return this.openPurchaseOrders.reduce(
            (total, group) =>
                total + (group.totalPendingQuantity || 0),
            0
        );
    }


    get totalPurchaseOrderGroups() {

        return this.openPurchaseOrders.length;
    }


    // =========================================================
    // NAVIGATION
    // =========================================================

    navigateToRecord(recordId) {

        if (!recordId) {
            return;
        }

        this[NavigationMixin.Navigate]({

            type: 'standard__recordPage',

            attributes: {
                recordId: recordId,
                actionName: 'view'
            }

        });
    }


    handleWarehouseClick(event) {

        const warehouseId =
            event.currentTarget.dataset.id;

        this.navigateToRecord(warehouseId);
    }


    handlePurchaseOrderClick(event) {

        const poId =
            event.currentTarget.dataset.id;

        this.navigateToRecord(poId);
    }
    
get statusClass() {
    return this.product?.isActive ? 'status-active' : 'status-inactive';
}

get statusLabel() {
    return this.product?.isActive ? 'Active' : 'Inactive';
}

get previewImageUrl() {
    if (!this.product?.previewImage) {
        return null;
    }
    // Extracts the clean src="..." URL from the rich text string
    const match = this.product.previewImage.match(/src=["']([^"']+)["']/i);
    return match ? match[1] : null;
}
}