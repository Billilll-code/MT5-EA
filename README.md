# Trend Rider EA
 
An MQL5 Expert Advisor for MetaTrader 5 that trades EMA-crossover trend setups, with an RSI calculation and a "ringed" candle pattern filter available but currently disabled.
 
> ⚠️ **Disclaimer:** This project is still in development and has not been through rigorous backtesting or forward testing. Do **not** trade this EA with real money. Run it on a demo account only, and verify its behavior yourself before relying on it. Nothing here is financial advice.
 
## Features
 
- Trend detection using a stack of EMAs (8 / 20 / 100 / 200)
- Custom RSI calculation derived from candle body sizes
- Custom "ringed" candle (inside/outside bar) detector
- Fixed stop-loss distance with a configurable risk:reward take-profit
- One-position-per-symbol guard, so it won't stack trades
- Only evaluates on new candles, not every tick
## How It Works
 
On each new candle, the EA:
 
1. Pulls the last `numberOfCandlesWanted + largesEmaUsed` candles' open/close/high/low via `import_candles()`
2. Calculates four EMAs (8, 20, 100, 200) from the close prices
3. Calculates an RSI value from candle body sizes (currently unused in the entry logic)
4. Checks whether the current candle is part of a "ringed" pattern — where the current candle's high and low both sit inside, or both sit outside, the previous candle's range (currently unused in the entry logic)
5. Opens a trade if the trend conditions are met and there's no open position on the symbol
**Buy condition:**
```
ema8 > ema20  AND  close < ema8  AND  close > ema200  AND  no open position
```
 
**Sell condition:**
```
ema8 < ema20  AND  close > ema8  AND  close < ema200  AND  no open position
```
 
**EMA formula** used in `ema()`:
```
multiplier = 2 / (period + 1)
EMA = (close * multiplier) + (previous_EMA * (1 - multiplier))
```
 
**Stop loss / take profit**, set in `buyTrade()` / `sellTrade()`:
- Stop loss is a fixed 0.003 price distance from entry
- Take profit is `entry ± (rr * stop_distance)`, where `rr` is the risk:reward ratio passed into the function
> The 0.003 SL distance is a raw price offset, not measured in pips or points, so its effect will vary a lot by symbol and its digit count. Worth revisiting before using this on anything other than what it was tuned on.
 
## Inputs
 
| Input | Default | Description |
|---|---|---|
| `numberOfCandlesWanted` | 50 | Recent candles used for pattern/indicator lookback |
| `largesEmaUsed` | 200 | Largest EMA period, used to size the historical data pull |
 
> Lot size and risk:reward are currently hardcoded inside `OnTick()` (0.1 lots, 1.5 RR) rather than exposed as `input` parameters — see [Roadmap](#roadmap).
 
## Project Structure
 
```
.
├── README.md
├── LICENSE
└── src/
    └── trend_rider/
        └── TrendRider.mq5
```
 
This mirrors the layout MetaTrader expects under `MQL5/Experts/` — copy `TrendRider.mq5` into that folder in your terminal's data directory (or symlink it) to use it directly.
 
## Software
 
### Dependencies
 
- MetaTrader 5
- `<Trade\Trade.mqh>` (included with the standard MQL5 install)
### Installation
 
1. Download or clone this repository
2. Copy `src/trend_rider/TrendRider.mq5` into your MT5 data folder, under `MQL5/Experts/`
   (In MT5: **File → Open Data Folder → MQL5 → Experts**)
3. Open the file in MetaEditor and compile (**F7**)
4. Drag the compiled EA from the Navigator panel onto a chart
### Usage
 
Once attached to a chart, the EA evaluates conditions on each new candle close and will open a buy or sell position automatically when its entry conditions are met. It will not open a second position on the same symbol while one is already open.
 
## Roadmap
 
- [ ] Expose lot size, RR, and SL distance as `input` parameters
- [ ] Re-enable and tune the RSI and "ringed" candle filters (currently commented out)
- [ ] Position sizing based on account risk %, instead of a fixed lot size
- [ ] Strategy tester / backtesting results
- [ ] Better handling for multiple concurrent symbols or charts
## License
 
Add a license of your choice here (e.g. MIT) before publishing.