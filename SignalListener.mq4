#property strict
#property description "Listens for 'RUN' signal. Applies template to ANOTHER chart to keep itself running."

input string SignalFileName    = "signal.txt";       // File to watch in Common/Files
input string BaseTemplateName  = "Base.tpl";         // Source template in MQL4/Files
input string TargetTemplateName= "RecoveryStrategy.tpl"; // Target template to create and apply
input long   TargetChartID     = 0;                  // Specific Chart ID to target (0 = Auto)
input bool   SystemEnabled     = true;               // Set to false to PAUSE the listener

int OnInit()
  {
   MathSrand(GetTickCount()); 
   Print("SignalListener started. I will apply updates to the OTHER chart.");
   
   if(TargetChartID > 0)
     {
      Print("Targeting Specific Chart ID: ", TargetChartID);
     }
   
   // SELF-TEST: Check if we can see Base.tpl
   if(!FileIsExist(BaseTemplateName))
     {
      Print("CRITICAL ERROR: ", BaseTemplateName, " NOT FOUND in MQL4/Files. Please move it there!");
     }
   else
     {
      Print("OK: Found ", BaseTemplateName, " in MQL4/Files.");
     }

   // FIX: Clear any stale signal so we don't trade immediately on restart
   ResetSignalFile();
     
   return(INIT_SUCCEEDED);
  }

void OnTick()
  {
   if(!SystemEnabled)
     {
      Comment("System is PAUSED. Set 'SystemEnabled' to true to resume.");
      return;
     }
   Comment("System is RUNNING. Waiting for signal...");

   if(!CheckSignal()) return;

   Print("SignalListener: RUN signal detected!");

   // 1. Read File as BINARY
   string content = ReadFileBinary(BaseTemplateName);
   if(content == "") return;

   // 2. Patch Magic Number (Date Based)
   string newContent = PatchMagicNumber(content);
   
   // 3. Write File as BINARY
   if(!WriteFileBinary(TargetTemplateName, newContent)) return;

   ResetSignalFile();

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

bool CheckSignal()
  {
   int handle = FileOpen(SignalFileName, FILE_COMMON | FILE_READ | FILE_TXT | FILE_SHARE_READ | FILE_SHARE_WRITE);
   if(handle == INVALID_HANDLE) return false;

   string content = "";
   while(!FileIsEnding(handle)) content += FileReadString(handle);
   FileClose(handle);

   return (StringFind(content, "RUN") >= 0);
  }

void ResetSignalFile()
  {
   int handle = FileOpen(SignalFileName, FILE_COMMON | FILE_WRITE | FILE_TXT);
   if(handle != INVALID_HANDLE)
     {
      FileWrite(handle, "DONE"); 
      FileClose(handle);
     }
  }

string PatchMagicNumber(string content)
  {
   string search = "Magic=";
   int pos = StringFind(content, search);
   if(pos < 0) 
     {
      Print("Warning: 'Magic=' not found!");
      return content;
     }

   int endPos = StringFind(content, "\n", pos);
   if(endPos < 0) endPos = StringLen(content);

   bool hasCR = false;
   if(endPos > 0 && StringGetCharacter(content, endPos-1) == '\r')
     {
      hasCR = true;
     }

   // --- NEW LOGIC: Date Based Sequence (DDMMYYNN) ---
   // 1. Get Date String: DDMMYY
   string dateStr = TimeToString(TimeCurrent(), TIME_DATE); // YYYY.MM.DD
   string day   = StringSubstr(dateStr, 8, 2);
   string month = StringSubstr(dateStr, 5, 2);
   string year  = StringSubstr(dateStr, 2, 2); // 2025 -> 25
   
   string prefix = day + month + year; // e.g. 311225
   
   // 2. Get/Update Counter from Global Variable
   string gvName = "MagicCounter_" + prefix;
   double count = 1;
   
   if(GlobalVariableCheck(gvName))
     {
      count = GlobalVariableGet(gvName) + 1;
     }
   GlobalVariableSet(gvName, count); // Save for next time
   
   // 3. Format: DDMMYYNN (e.g. 31122501)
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
