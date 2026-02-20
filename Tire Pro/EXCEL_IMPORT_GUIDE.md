# Excel Import Guide for Tire Pro

## How to Import Tires from Excel

### Step 1: Prepare Your Excel File

Create an Excel spreadsheet with the following columns (in this order):

| Column Name | Required | Description | Example |
|------------|----------|-------------|---------|
| Size | Yes | Tire size | 205/55R16 |
| Brand | Yes | Tire brand | Michelin |
| Type | Yes | Tire type | All Season |
| Cost | No | Cost per tire | 120.00 |
| ProfitOverride | No | Custom profit (leave empty for default) | 25.00 |
| TireLevy | No | Environmental levy | 6.50 |
| ShopSupplies | No | Shop supplies fee | 2.00 |
| ApplyGST | No | Apply GST tax | true |
| ApplyPST | No | Apply PST tax | true |

### Step 2: Format Guidelines

- **Tire Type** can be: "All Season", "All Weather", "Winter", or abbreviations like "AS", "AW", "W"
- **Prices** should be decimal numbers: 120.00 or 120
- **Tax Flags** can be: true/false, yes/no, y/n, or 1/0
- **ProfitOverride**: Leave empty to use the default profit from settings

### Step 3: Export as CSV

1. In Excel, click **File → Save As**
2. Choose **CSV UTF-8 (Comma delimited) (*.csv)** as the file type
3. Save the file
4. Transfer to your iPhone/iPad (via AirDrop, iCloud, Files app, etc.)

### Step 4: Import in the App

1. Open Tire Pro app
2. Tap the **download icon** (↓) in the top right corner
3. Tap **Choose CSV File**
4. Navigate to your saved CSV file and select it
5. Review the preview of imported tires
6. Tap **Import All** to add them to your inventory

## Sample Data

Here's a sample you can copy into Excel:

```
Size,Brand,Type,Cost,ProfitOverride,TireLevy,ShopSupplies,ApplyGST,ApplyPST
205/55R16,Michelin,All Season,120.00,25.00,6.50,2.00,true,true
225/45R17,Bridgestone,Winter,150.00,,6.50,2.50,true,true
235/60R18,Goodyear,All Weather,180.00,30.00,6.50,3.00,true,false
195/65R15,Continental,All Season,100.00,20.00,6.50,1.50,true,true
```

## Tips

- You can download a sample template from within the app
- The first row can be a header (will be auto-detected and skipped)
- Invalid rows will be skipped with a warning in the console
- Minimum required columns are: Size, Brand, Type
- All other fields will use defaults if not provided

## Troubleshooting

**"Empty file" error**: Make sure your CSV file has data rows, not just headers

**"No valid data" error**: Check that your columns match the expected format

**Some tires missing**: Check the Xcode console for parsing errors on specific lines

**Wrong tire type**: Make sure Type column uses: All Season, All Weather, or Winter
