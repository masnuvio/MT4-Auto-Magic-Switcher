#property strict
#property copyright "Bijendra"
#property link      ""
#property version   "1.01"
#property description "Close filtered trades at LossTrigger and write RUN for AHK; auto re-arm on new cycle"

// Jitne floating loss par sab trades close + RUN bhejna hai (e.g. -3000)
input double LossTrigger    = -3000.0;
// Sirf is magic ka loss dekhna (YaruKumi ka Magic Number).
// 0 ka matlab: sab trades count karo.
input int    MagicFilter    = 0;
// Common\Files ke andar banne wali file ka naam
input string SignalFileName = "signal.txt";

// Internal flags
bool     signalSent     = false;   // current cycle mein trigger ho chuka?
datetime lastSignalTime = 0;       // kab last RUN bheja tha

//+------------------------------------------------------------------+
//| Helper: given order matches filter?                              |
//+------------------------------------------------------------------+
bool MatchOrderFilter()
  {
   if(MagicFilter != 0 && OrderMagicNumber() != MagicFilter)
      return(false);

   // Agar symbol bhi filter karna ho to yahan add kar sakte ho:
   // if(OrderSymbol() != Symbol()) return(false);

   return(true);
  }

//+------------------------------------------------------------------+
//| Helper: total floating P/L (profit+swap+commission)              |
//+------------------------------------------------------------------+
double GetFilteredFloatingPL()
  {
   double total = 0.0;

   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;

      if(!MatchOrderFilter())
         continue;

      total += OrderProfit() + OrderSwap() + OrderCommission();
     }

   return(total);
  }

//+------------------------------------------------------------------+
//| Helper: close all filtered trades                                |
//+------------------------------------------------------------------+
void CloseFilteredTrades()
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;

      if(!MatchOrderFilter())
         continue;

      int    ticket   = OrderTicket();
      string sym      = OrderSymbol();
      int    type     = OrderType();
      double lots     = OrderLots();
      double price    = (type == OP_BUY) ? Bid : Ask;
      int    slippage = 50;

      RefreshRates();

      bool closed = OrderClose(ticket, lots, price, slippage, clrRed);
      if(!closed)
         Print("Guardian: Close fail. ticket=", ticket, " err=", GetLastError());
      else
         Print("Guardian: Closed ticket=", ticket, " lots=", lots,
               " sym=", sym, " at price=", DoubleToString(price, Digits));
     }
  }

//+------------------------------------------------------------------+
//| Helper: new filtered order opened after lastSignalTime?          |
//+------------------------------------------------------------------+
bool HasNewFilteredOrderAfter(datetime t)
  {
   for(int i = OrdersTotal() - 1; i >= 0; i--)
     {
      if(!OrderSelect(i, SELECT_BY_POS, MODE_TRADES))
         continue;

      if(!MatchOrderFilter())
         continue;

      if(OrderOpenTime() > t)
         return(true);
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit()
  {
   signalSent     = false;
   lastSignalTime = 0;

   Print("Guardian_DD_Run init. LossTrigger = ",
         DoubleToString(LossTrigger, 2),
         ", MagicFilter = ", MagicFilter,
         ", SignalFileName = ", SignalFileName);
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   Print("Guardian_DD_Run deinit.");
  }

//+------------------------------------------------------------------+
//| OnTick - har tick par loss check + action                        |
//+------------------------------------------------------------------+
void OnTick()
  {
   // Agar pehle ek cycle mein RUN bhej chuke ho,
   // dekh lo kya NEW filtered trade open hua hai lastSignalTime ke baad?
   if(signalSent)
     {
      if(HasNewFilteredOrderAfter(lastSignalTime))
        {
         // Naya cycle detect ho gaya -> re-arm
         signalSent = false;
         Print("Guardian: New filtered trade after last RUN. Re-armed trigger.");
      }
      else
         return;  // abhi bhi same cycle hai, kuch mat karo
     }

   double floatingPL = GetFilteredFloatingPL();

   // Debug dekhna ho to uncomment:
   // Print("Guardian floatingPL = ", DoubleToString(floatingPL,2));

   // Agar loss threshold se neeche chala gaya
   if(floatingPL <= LossTrigger)
     {
      Print("Guardian: LossTrigger hit. floatingPL = ",
            DoubleToString(floatingPL,2),
            " (LossTrigger = ", DoubleToString(LossTrigger,2), ")");

      // 1) pehle sab filtered trades close karo
      CloseFilteredTrades();

      // 2) Signal file me RUN likho
      int h = FileOpen(SignalFileName,
                       FILE_COMMON | FILE_WRITE | FILE_TXT);
      if(h != INVALID_HANDLE)
        {
         FileWrite(h, "RUN");
         FileClose(h);
         lastSignalTime = TimeCurrent();
         signalSent     = true;

         Print("Guardian: RUN written to Common\\Files\\", SignalFileName,
               ", lastSignalTime = ", TimeToString(lastSignalTime));
        }
      else
        {
         Print("Guardian ERROR: can't open signal file. err=",
               GetLastError());
        }
     }
  }

//+------------------------------------------------------------------+
