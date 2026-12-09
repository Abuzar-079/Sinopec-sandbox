


import { LightningElement, wire, track } from 'lwc';
// Import the new method for the table
import getInventoryData from '@salesforce/apex/InventoryReportController.getInventoryData';
import getCSVContent from '@salesforce/apex/InventoryReportController.getCSVContent';
import sendReportEmail from '@salesforce/apex/InventoryReportController.sendReportEmail';
import { ShowToastEvent } from 'lightning/platformShowToastEvent';

// Define Table Columns
const COLUMNS = [
    { label: 'No.', fieldName: 'rowNumber', type: 'number', initialWidth: 60 }, 
    { label: 'Product Name', fieldName: 'productName', type: 'text' },
    { label: 'SKU', fieldName: 'productSku', type: 'text' },
    { label: 'Warehouse', fieldName: 'warehouseName', type: 'text' },
    { label: 'Stock Qty', fieldName: 'stockQuantity', type: 'number' }
];

export default class InventoryReportManager extends LightningElement {
    emailAddress = '';
    isProcessing = false;
    
    // New variables for Table and Dates
    @track tableData = [];
    columns = COLUMNS;
    startDate = null;
    endDate = null;
     isLoading = true;

    // Automatically fetch data for the table when dates change
   /* @wire(getInventoryData, { startDate: '$startDate', endDate: '$endDate' })
    wiredData({ error, data }) {
        // this.isLoading = false;
        if (data) {
            this.tableData = data;
        } else if (error) {
            this.showToast('Error', 'Error loading table: ' + error.body.message, 'error');
            this.tableData = [];
        }
    }*/

        @wire(getInventoryData, { startDate: '$startDate', endDate: '$endDate' })
    wiredData({ error, data }) {
        this.isLoading = false;
        if (data) {
            // Add serial number (index + 1) to each row
            this.tableData = data.map((row, index) => {
                return { ...row, rowNumber: index + 1 };
            });
        } else if (error) {
            this.showToast('Error', 'Error loading data: ' + error.body.message, 'error');
            this.tableData = [];
        }
    }

    // Handle Date Pickers
    handleDateChange(event) {
        const fieldName = event.target.name;
        if(fieldName === 'start') {
            this.startDate = event.target.value;
        } else {
            this.endDate = event.target.value;
        }
         this.isLoading = true; // Show spinner on table while fetching new data
    }

    handleClearDates() {
        this.startDate = null;
        this.endDate = null;
    }

    handleEmailChange(event) {
        this.emailAddress = event.target.value;
    }

    // 1. Handle Manual Email Sending (Updated to pass dates)
    handleSendEmail() {
        if (!this.emailAddress) {
            this.showToast('warning', 'Please enter an email address', 'warning');
            return;
        }

        this.isProcessing = true;
        // Pass the selected dates to the Apex method
        sendReportEmail({ 
            targetEmail: this.emailAddress,
            startDate: this.startDate,
            endDate: this.endDate
        })
        .then(result => {
            this.showToast('Success', 'Email sent successfully!', 'success');
        })
        .catch(error => {
            this.showToast('Error', error.body.message, 'error');
        })
        .finally(() => {
            this.isProcessing = false;
        });
    }

    // 2. Handle Local Download (Updated to pass dates)
    handleDownload() {
        this.isProcessing = true;
        // Pass the selected dates to the Apex method
        getCSVContent({ 
            startDate: this.startDate, 
            endDate: this.endDate 
        })
        .then(result => {
            let element = document.createElement('a');
            element.setAttribute('href', 'data:text/csv;charset=utf-8,' + encodeURIComponent(result));
            element.setAttribute('download', 'Inventory_Report.csv');

            element.style.display = 'none';
            document.body.appendChild(element);
            element.click();
            document.body.removeChild(element);
            
            this.showToast('Success', 'File downloaded successfully', 'success');
        })
        .catch(error => {
            this.showToast('Error', 'Error generating file: ' + error.body.message, 'error');
        })
        .finally(() => {
            this.isProcessing = false;
        });
    }

    showToast(title, message, variant) {
        this.dispatchEvent(new ShowToastEvent({
            title: title,
            message: message,
            variant: variant
        }));
    }
}