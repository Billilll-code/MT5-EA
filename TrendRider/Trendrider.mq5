/*
EA properties
*/
#property copyright "Copyright 2025, ... Ltd."
#property link      "https://www.mql5.com"
#property version   "1.00"

// import libraries
#include <Trade\Trade.mqh>  // This imports the trading library
CTrade trade;               // Creates a trade object

// change these values to change how far back the ea looks
int numberOfCandlesWanted = 50;
int largesEmaUsed = 200;

//define variables and data structures
struct CandlePoints {
   double opens[];
   double closes[];
   double highs[];
   double lows[];
   };

struct FractalPoints {
   // define the arrays that will hole where the fractals are located
   bool maxFractal[];
   bool minFractal[];
   };

/*
Here are the functions used to calculate the indicators
*/
CandlePoints import_candles(int numberOfCandles) {
   /*
   This function collects the candle stick price points into an array.
   This function requires the candle points struct.
   struct CandlePoints {
   double opens[];
   double closes[];
   double highs[];
   double lows[];
   };

   Inputs:
   None

   Outputs:
   Arrays of candle stick price values that follows the CandlePoints struct
  
   */

   // turn the arrays into one output
   CandlePoints candles;
   
   // resize the array to store prices
   ArrayResize(candles.opens, numberOfCandles);
   ArrayResize(candles.closes, numberOfCandles);
   ArrayResize(candles.highs, numberOfCandles);
   ArrayResize(candles.lows, numberOfCandles);
   
   // Use _Symbol for the current chart symbol and Period() for the current timeframe
   CopyClose(_Symbol, Period(), 0, numberOfCandles, candles.closes);
   ArrayReverse(candles.closes, 0, WHOLE_ARRAY); // The array is flipped because originally it started with the first candle, not the last
   
   CopyOpen(_Symbol, Period(), 0, numberOfCandles, candles.opens);
   ArrayReverse(candles.opens, 0, WHOLE_ARRAY);
   
   CopyHigh(_Symbol, Period(), 0, numberOfCandles, candles.highs);
   ArrayReverse(candles.highs, 0, WHOLE_ARRAY);
   
   CopyLow(_Symbol, Period(), 0, numberOfCandles, candles.lows);
   ArrayReverse(candles.lows, 0, WHOLE_ARRAY);
   
   
   // Return the arrays of prices
   return candles;
   }

double rsi_value(double const &openPoints[], double const &closePoints[], int rsiRange) {
   // define the variables / arrays
   double rsiValue = 100;
   double bodySizes[];
   ArrayResize(bodySizes, rsiRange); // resize the array
   double absSum = 0;
   double regSum = 0;
   
   // calculate the difference between the close and the open prices for each candle
   for (int i = 0; i < rsiRange; i++) {
      bodySizes[i] = closePoints[i] - openPoints[i];
      }
   
   // calculate the rsi for the current candle
   for (int i=0; i < rsiRange; i++) {
      absSum += MathAbs(bodySizes[i]);
      regSum += bodySizes[i];
      }
   // make sure that RS is not = 0
   if (absSum - regSum != 0) {
      rsiValue = 100 - (100 / (1 + (((absSum - ((absSum - regSum) / 2)) / rsiRange) / ((absSum - regSum) / (2 * rsiRange)))));
      }
   
   return rsiValue;
   }

double ema(double const &closePoints[], int emaRange) {
   double multiplier = 2.0 / (emaRange + 1);
   double emaValue = closePoints[emaRange - 1];  // Start with oldest price as initial EMA
   
   // Calculate EMA from oldest to newest (backwards through array since array is reversed)
   for (int i = emaRange - 2; i >= 0; i--) {
      emaValue = (closePoints[i] * multiplier) + (emaValue * (1 - multiplier));
   }
   
   return emaValue;
}

bool ringedFinder (double const &highPoints[], double const &lowPoints[]) {
   
   // find if the candle is part of a ringed setup
   if (highPoints[0] < highPoints[1] && lowPoints[0] < lowPoints[1]) {
      return true;
      }
   else if (highPoints[0] > highPoints[1] && lowPoints[0] > lowPoints[1]) {
      return true;
      }
   return false;
   }

bool hasOpenPositions() {
   /*
   This function checks if there is already a trade open, and returns a boolean value.
   */
   for(int i = PositionsTotal() - 1; i >= 0; i--) {
      ulong ticket = PositionGetTicket(i);
      if(PositionSelectByTicket(ticket)) {
         if(PositionGetString(POSITION_SYMBOL) == _Symbol) {
            return true;
         }
      }
   }
   return false;
}


void buyTrade(double lotSize = 0.1, double rr = 1.1, double spread = 0) {
   // Get current ask price
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   
   // Calculate stop loss 0.003 below ask
   double stopLoss = ask - 0.003;
   
   // Calculate take profit
   double takeProfit = ask + spread + (rr * (ask - stopLoss));
   
   // Normalize prices to correct decimal places
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   stopLoss = NormalizeDouble(stopLoss, digits);
   takeProfit = NormalizeDouble(takeProfit, digits);
   
   // Place market buy order
   bool result = trade.Buy(lotSize, _Symbol, ask, stopLoss, takeProfit, "Market Buy");
   
   // Error checking
   if(!result) {
      Print("Buy order failed. Error: ", trade.ResultRetcode(), " - ", trade.ResultRetcodeDescription());
   }
   else {
      Print("Buy order placed at ", ask, " | SL: ", stopLoss, " | TP: ", takeProfit);
   }
}

void sellTrade(double lotSize = 0.1, double rr = 1.1, double spread = 0) {
   // Get current bid price
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   
   // Calculate stop loss 0.003 above bid
   double stopLoss = bid + 0.003;
   
   // Calculate take profit
   double takeProfit = bid - spread - (rr * (stopLoss - bid));
   
   // Normalize prices to correct decimal places
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   stopLoss = NormalizeDouble(stopLoss, digits);
   takeProfit = NormalizeDouble(takeProfit, digits);
   
   // Place market sell order
   bool result = trade.Sell(lotSize, _Symbol, bid, stopLoss, takeProfit, "Market Sell");
   
   // Error checking
   if(!result) {
      Print("Sell order failed. Error: ", trade.ResultRetcode(), " - ", trade.ResultRetcodeDescription());
   }
   else {
      Print("Sell order placed at ", bid, " | SL: ", stopLoss, " | TP: ", takeProfit);
   }
}

//+------------------------------------------------------------------+
//| Expert initialization function                                   |
//+------------------------------------------------------------------+
int OnInit(){ // This block runs when the EA is initialised
   Print("Initialising Trend rider: 1% ... 27% ... 48% ... 67% ... 99% ... 100%");
   
   return(INIT_SUCCEEDED);
  }
//+------------------------------------------------------------------+
//| Expert tick function                                             |
//+------------------------------------------------------------------+
void OnTick(){
   // check if the tick is at the biginning of the candle
   datetime barOpenTime = iTime(_Symbol, Period(), 0);
   static datetime lastSavedTime = 0;
   bool isTrendOpen = hasOpenPositions();
   if (barOpenTime != lastSavedTime) {
      lastSavedTime = barOpenTime;

      // import the candles using the import_candles function
      CandlePoints candles;
      candles = import_candles(numberOfCandlesWanted + largesEmaUsed);
      
      // calculate emas
      double ema8 = ema(candles.closes, 8);
      double ema20 = ema(candles.closes, 20);
      double ema100 = ema(candles.closes, 100);
      double ema200 = ema(candles.closes, 200);
      
      // calculate rsi
      double rsiValue = rsi_value(candles.opens, candles.closes, 14);
      
      // check if the candle is in the ringed setup
      bool ringed = ringedFinder(candles.highs, candles.lows);
      
      // check for a trend
      if (ema8 > ema20
         && candles.closes[0] < ema8
         && candles.closes[0] > ema200
         //&& rsiValue < 50
         //&& ringed == true
         && isTrendOpen == false) {
         buyTrade(0.1, 1.5, 0);
         }
      else if (ema8 < ema20
         && candles.closes[0] > ema8
         && candles.closes[0] < ema200
         //&& rsiValue > 50
         //&& ringed == true
         && isTrendOpen == false) {
         sellTrade(0.1, 1.5, 0);
         }
      else {
         }

      }
   
  }
//+------------------------------------------------------------------+*/