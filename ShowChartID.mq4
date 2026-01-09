#property strict
#property description "Shows the Chart ID of the current chart."
#property show_inputs

int OnInit()
  {
   long id = ChartID();
   Alert("Chart ID: ", IntegerToString(id));
   Print("Chart ID: ", IntegerToString(id));
   Comment("Chart ID: ", IntegerToString(id));
   return(INIT_SUCCEEDED);
  }
