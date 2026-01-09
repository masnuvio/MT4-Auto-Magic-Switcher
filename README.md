# MT4 Automatic Magic Number Switcher

This repository contains a system to automate the "Reset" of a trading strategy across two MT4 accounts. It detects a loss threshold in Account 1 and automatically restarts the trading EA in Account 2 with a new Magic Number.

## Features
- **Automated Trigger**: Detects floating loss in Account 1.
- **Instant Reset**: Automatically switches the Magic Number in Account 2.
- **Date-Based Magic Numbers**: Generates sequential Magic Numbers based on the date (e.g., `31122501`).
- **Pause Feature**: Easily pause the system from the chart.
- **Multi-Account Support**: Run multiple pairs of accounts simultaneously.

## Components
1.  **`autocut.mq4` (Sender)**: Runs on Account 1. Monitors loss and sends the signal.
2.  **`SignalListener.mq4` (Receiver)**: Runs on Account 2. Listens for the signal and updates the trading EA.

## Installation & Setup

### Part 1: Prepare Account 2 (The Receiver)

#### Step 1: Save your "Base" Template
1.  Open **MT4 for Account 2**.
2.  Open a chart and attach your Trading EA (e.g., Yarukami Mnukakashi).
3.  Set the inputs you want.
4.  Right-click the chart -> `Template` -> `Save Template...`
5.  Name it exactly: **`Base`** (it will save as `Base.tpl`).

#### Step 2: Move the Template to the Correct Folder
**CRITICAL STEP**:
1.  In MT4, go to `File` -> `Open Data Folder`.
2.  Go into `templates`. Copy `Base.tpl`.
3.  Go back. Go into `MQL4` -> `Files`.
4.  **Paste** `Base.tpl` here.

#### Step 3: Install the SignalListener EA
1.  Copy `SignalListener.mq4` to `MQL4\Experts`.
2.  Refresh/Restart MT4.

### Part 2: Prepare Account 1 (The Sender)
1.  Copy `autocut.mq4` to `MQL4\Experts` in Account 1.
2.  Open a chart and attach `autocut`.
3.  Configure the `LossTrigger` (e.g., -3000).

### Part 3: Running the System (The 2-Chart Setup)

You need **TWO charts** open in Account 2 for this to work fully automatically.

1.  **Chart 1 (The Watcher)**:
    - Open any chart (e.g., EURUSD).
    - Drag **`SignalListener`** onto it.
    - Leave this chart alone. It will watch for signals forever.

2.  **Chart 2 (The Trader)**:
    - Open another chart (e.g., GBPUSD).
    - This is where your EA will run.
    - The Listener will automatically apply the template to *this* chart when a signal comes.

## Advanced Usage

### Running Multiple Pairs
To run multiple pairs (e.g., Acc1->Acc2 AND Acc3->Acc4), change the `SignalFileName` input in both EAs to match for each pair (e.g., `signal_A.txt` and `signal_B.txt`).

### Pausing the System
To pause the listener:
1.  Go to the `SignalListener` chart.
# MT4 Automatic Magic Number Switcher

This repository contains a system to automate the "Reset" of a trading strategy across two MT4 accounts. It detects a loss threshold in Account 1 and automatically restarts the trading EA in Account 2 with a new Magic Number.

## Features
- **Automated Trigger**: Detects floating loss in Account 1.
- **Instant Reset**: Automatically switches the Magic Number in Account 2.
- **Date-Based Magic Numbers**: Generates sequential Magic Numbers based on the date (e.g., `31122501`).
- **Pause Feature**: Easily pause the system from the chart.
- **Multi-Account Support**: Run multiple pairs of accounts simultaneously.

## Components
1.  **`autocut.mq4` (Sender)**: Runs on Account 1. Monitors loss and sends the signal.
2.  **`SignalListener.mq4` (Receiver)**: Runs on Account 2. Listens for the signal and updates the trading EA.

## Installation & Setup

### Part 1: Prepare Account 2 (The Receiver)

#### Step 1: Save your "Base" Template
1.  Open **MT4 for Account 2**.
2.  Open a chart and attach your Trading EA (e.g., Yarukami Mnukakashi).
3.  Set the inputs you want.
4.  Right-click the chart -> `Template` -> `Save Template...`
5.  Name it exactly: **`Base`** (it will save as `Base.tpl`).

#### Step 2: Move the Template to the Correct Folder
**CRITICAL STEP**:
1.  In MT4, go to `File` -> `Open Data Folder`.
2.  Go into `templates`. Copy `Base.tpl`.
3.  Go back. Go into `MQL4` -> `Files`.
4.  **Paste** `Base.tpl` here.

#### Step 3: Install the SignalListener EA
1.  Copy `SignalListener.mq4` to `MQL4\Experts`.
2.  Refresh/Restart MT4.

### Part 2: Prepare Account 1 (The Sender)
1.  Copy `autocut.mq4` to `MQL4\Experts` in Account 1.
2.  Open a chart and attach `autocut`.
3.  Configure the `LossTrigger` (e.g., -3000).

### Part 3: Running the System (The 2-Chart Setup)

You need **TWO charts** open in Account 2 for this to work fully automatically.

1.  **Chart 1 (The Watcher)**:
    - Open any chart (e.g., EURUSD).
    - Drag **`SignalListener`** onto it.
    - **Optional**: Set `TargetChartID` if you have multiple charts of the same symbol (use `ShowChartID` to find it).
    - Leave this chart alone. It will watch for signals forever.

2.  **Chart 2 (The Trader)**:
    - Open another chart (e.g., GBPUSD).
    - This is where your EA will run.
    - The Listener will automatically apply the template to *this* chart when a signal comes.

## Advanced Usage

### Running Multiple Pairs
To run multiple pairs (e.g., Acc1->Acc2 AND Acc3->Acc4), change the `SignalFileName` input in both EAs to match for each pair (e.g., `signal_A.txt` and `signal_B.txt`).

### Pausing the System
To pause the listener:
1.  Go to the `SignalListener` chart.
2.  Press **F7** (Inputs).
3.  Set **`SystemEnabled`** to **`false`**.

## Troubleshooting
- **Error 5020**: Template corrupted. The EA now uses Binary Mode to prevent this.
- **"Could not read Base.tpl"**: Ensure `Base.tpl` is in `MQL4\Files`.
- **"No other chart found"**: Ensure you have a second chart open in Account 2.

## Hourly Magic Switcher (New)

This repository now includes **`HourlyMagicSwitcher.mq4`**, which automatically changes the Magic Number of your trading EA **every hour** (e.g., at 1:00, 2:00, 3:00).

### Setup for Hourly Switcher

1.  **Prepare the Base Template**:
    - Open your trading chart with the EA and settings you want.
    - Save the template as **`HourlyBase.tpl`**.
    - Move `HourlyBase.tpl` to `MQL4\Files`.

2.  **Identify Target Chart (Crucial for Multiple Charts)**:
    - Open the specific chart you want to update (e.g., your XAUUSD Trading Chart).
    - Drag the **`ShowChartID`** script onto it.
    - An alert will pop up with a number (e.g., `123456789`). **Copy this number.**

3.  **Run the Switcher**:
    - Open a separate chart (e.g., EURUSD or another XAUUSD).
    - Attach **`HourlyMagicSwitcher`**.
    - In the Inputs, paste the number into **`TargetChartID`**.
    - Ensure `BaseTemplateName` is `HourlyBase.tpl`.

4.  **How it Works**:
    - It checks the clock every second.
    - When the hour changes, it updates ONLY the chart with the ID you specified.
