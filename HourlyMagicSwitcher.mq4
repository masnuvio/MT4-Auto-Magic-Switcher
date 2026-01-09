#property strict
#property description "Automatically changes Magic Number of another chart every HOUR."

input string BaseTemplateName   = "HourlyBase.tpl";     // Source template in MQL4/Files
input string TargetTemplateName = "HourlyRecovery.tpl"; // Target template to create and apply
input long   TargetChartID      = 0;                    // Specific Chart ID to target (0 = Auto)
input bool   SwitchOnStart      = false;                // If true, switches immediately when attached

int LastSwitchedHour = -1;

int OnInit()
  {
   MathSrand(GetTickCount()); 
   Print("HourlyMagicSwitcher started.");
   
   if(TargetChartID > 0)
     {
      Print("Targeting Specific Chart ID: ", TargetChartID);
     }
   else
     {
      Print("TargetChartID is 0. I will auto-detect the first OTHER chart.");
     }
   
   // Check if Base template exists
   if(!FileIsExist(BaseTemplateName))
     {
      Print("CRITICAL ERROR: ", BaseTemplateName, " NOT FOUND in MQL4/Files. Please save your strategy template with this name!");
     }
   else
     {
      Print("OK: Found ", BaseTemplateName, " in MQL4/Files.");
     }

   // Initialize LastSwitchedHour
   LastSwitchedHour = TimeHour(TimeCurrent());
   
   // If user wants to switch immediately on start
   if(SwitchOnStart)
     {
      Print("SwitchOnStart is true. Executing immediate switch...");
      ExecuteSwitch();
     }

   // Set a timer to check time every 1 second
   EventSetTimer(1);
     
   return(INIT_SUCCEEDED);
  }

void OnDeinit(const int reason)
  {
   EventKillTimer();
  }

void OnTimer()
  {
   int currentHour = TimeHour(TimeCurrent());
   
   // Detect if hour has changed (e.g., 1 -> 2, or 23 -> 0)
   if(currentHour != LastSwitchedHour)
     {
      Print("Hour changed from ", LastSwitchedHour, " to ", currentHour, ". Executing switch...");
      ExecuteSwitch();
      LastSwitchedHour = currentHour;
     }
  }

void ExecuteSwitch()
  {
   // 1. Read File as BINARY
   string content = ReadFileBinary(BaseTemplateName);
   if(content == "") return;

   // 2. Patch Magic Number (Date Based)
   string newContent = PatchMagicNumber(content);
   
   // 3. Write File as BINARY
   if(!WriteFileBinary(TargetTemplateName, newContent)) return;

   // 4. Find Target Chart
   long targetID = -1;

   if(TargetChartID > 0)
     {
      // Direct Targeting
      if(ChartSymbol(TargetChartID) != "") // Check if chart exists
        {
         targetID = TargetChartID;
        }
      else
        {
         Print("Error: TargetChartID ", TargetChartID, " not found!");
         return;
        }
     }
   else
     {
      // Auto-Detect (Legacy)
      long myID = ChartID();
      targetID = ChartFirst();
      
      while(targetID >= 0)
        {
         if(targetID != myID) break; 
         targetID = ChartNext(targetID);
        }

      if(targetID < 0 || targetID == myID)
        {
         Print("Error: No other chart found!");
         return;
        }
     }

   // 5. Apply
   string templatePath = "\\Files\\" + TargetTemplateName;
   
   Print("Applying ", templatePath, " to Chart ", targetID);
   if(!ChartApplyTemplate(targetID, templatePath))
     {
      int err = GetLastError();
      Print("Error: Failed to apply template. Err=", err);
      
      if(err == 5020 || err == 5002)
        {
         Print("Retrying without prefix...");
         if(ChartApplyTemplate(targetID, TargetTemplateName))
           {
            Print("Success on Retry!");
            return;
           }
         Print("Retry failed. Err=", GetLastError());
        }
     }
   else
     {
      Print("Success! ChartApplyTemplate returned true.");
     }
  }

// --- Helpers ---

string ReadFileBinary(string filename)
  {
   int handle = FileOpen(filename, FILE_READ | FILE_BIN);
   if(handle == INVALID_HANDLE) 
     {
      Print("Error reading ", filename, " Err=", GetLastError());
      return "";
     }
   
   int size = (int)FileSize(handle);
   uchar buffer[];
   ArrayResize(buffer, size);
   FileReadArray(handle, buffer, 0, size);
   FileClose(handle);
   
   return CharArrayToString(buffer, 0, WHOLE_ARRAY, CP_ACP);
  }

bool WriteFileBinary(string filename, string content)
  {
   if(FileIsExist(filename))
     {
      ResetLastError();
      FileDelete(filename);
     }

   int handle = FileOpen(filename, FILE_WRITE | FILE_BIN | FILE_SHARE_READ);
   if(handle == INVALID_HANDLE) 
     {
      Print("Error writing ", filename, " Err=", GetLastError());
      return false;
     }
     
   uchar buffer[];
   StringToCharArray(content, buffer, 0, WHOLE_ARRAY, CP_ACP);
   
   int size = ArraySize(buffer);
   if(size > 0 && buffer[size-1] == 0) size--;
   
   FileWriteArray(handle, buffer, 0, size);
   FileClose(handle);
   return true;
  }

string PatchMagicNumber(string content)
  {
   string search = "Magic=";
   int pos = StringFind(content, search);
   if(pos < 0) 
     {
      Print("Warning: 'Magic=' not found in template!");
      return content;
     }

   int endPos = StringFind(content, "\n", pos);
   if(endPos < 0) endPos = StringLen(content);

   bool hasCR = false;
   if(endPos > 0 && StringGetCharacter(content, endPos-1) == '\r')
     {
      hasCR = true;
     }

   // --- LOGIC: Date Based Sequence (DDMMYYNN) ---
   // This ensures uniqueness and traceability
   string dateStr = TimeToString(TimeCurrent(), TIME_DATE); // YYYY.MM.DD
   string day   = StringSubstr(dateStr, 8, 2);
   string month = StringSubstr(dateStr, 5, 2);
   string year  = StringSubstr(dateStr, 2, 2); // 2025 -> 25
   
   string prefix = day + month + year; // e.g. 311225
   
   // Get/Update Counter from Global Variable
   string gvName = "MagicCounter_" + prefix;
   double count = 1;
   
   if(GlobalVariableCheck(gvName))
     {
      count = GlobalVariableGet(gvName) + 1;
     }
   GlobalVariableSet(gvName, count); // Save for next time
   
   // Format: DDMMYYNN (e.g. 31122501)
   string countStr = IntegerToString((int)count);
   if(count < 10) countStr = "0" + countStr;
   
   string newMagicStr = prefix + countStr;
   Print("Patching: Generated Date-Based Magic: ", newMagicStr);
   
   // -------------------------------------------------
   
   int replaceLen = endPos - pos;
   if(hasCR) replaceLen--; 
   
   string part1 = StringSubstr(content, 0, pos);
   string part2 = StringSubstr(content, pos + replaceLen); 
   
   return part1 + "Magic=" + newMagicStr + part2;
  }
