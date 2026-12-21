"""The journal header shared by QJO's quest menu and Enderal's journal (General Stats, System).

Decided 2026-12-21: the two menus look like one. Both carry QJO's top band, and in it the three tabs
replace QJO's page title: "Quests  General Stats  System", the current one white, the others grey and
clickable. Then the level meter, then the date, right-aligned. The same AS2 methods go into both
classes (QuestJournal in questjournal.swf, Quest_Journal in quest_journal.swf), so the tabs cannot
drift apart. Each class supplies its own QJO_SelectTab(n).

Coordinates are STAGE coordinates (both movies are 1280x720), mapped into each menu's own clips with
globalToLocal, so the two menus' different clip origins do not matter. They are QJO's own header
positions, read off questjournal.swf (MenuHeader_mc at (12,79), its "$QUESTS" title at (56,11),
LevelMeterRect at (571,20), DateText at (917,28), 300 wide).
"""

TAB_KEYS = ("$QUESTS", "$GENERAL STATS", "$SYSTEM")  # the stock JournalTab labelIDs, so they translate

# The tab labels are attached from LABEL_SPRITE, a sprite the generators add to each SWF (swfpatch
# _add_label_sprite) whose text field is bound BY ID to the imported "$EverywhereBoldFont". A field
# made at runtime with createTextField finds its font by name, and in game every glyph drew as a box
# (2026-12-21), with or without TextFormat.bold.
LABEL_SPRITE = ("$EverywhereBoldFont", "QJO_TabLabel")

# The LB/RB hint (decided 2026-12-21): a gamepad player sees the two shoulder buttons, which switch tabs
# on every page, LB just left of "Quests" and RB just right of "System" (user's call, after a first try
# put both right of the tabs, too close to the level meter), scaled to 26 and centred on the labels.
# The tabs start at x 110 to make room for LB beside the quest page's emblem (x 40), and the level
# meter keeps 200 clear of the tabs' end. QJO_FitIcon measures and moves in the icon's PARENT: mixing
# getBounds(_root) with globalToLocal misplaced them. Only the journal uses QJO_PlaceHints: QJO's menu
# places its two copies from fixed geometry (02-patch-menu.py), because getBounds on a fresh duplicate
# sent to another frame returns a stale box on its first frame.
# Each menu supplies its own art: the journal attaches its exported 360_/PS3_/PS5_ LB and RB symbols,
# QJO's menu duplicates its own key-icon sprite (frames are key codes: 274 LB, 275 RB). Hidden for
# keyboard and mouse.
# The tab row sits at y 21.5 (was 17) so the labels' baseline (stage 45.2) lines up with the bottom of
# the level bar (45.3) and the labels centre on LB/RB (37), as the user asked (2026-12-21).

AS2_METHODS = r'''   function QJO_ToLocal(aClip, aX, aY)
   {
      var _loc1_ = {x:aX,y:aY};
      aClip.globalToLocal(_loc1_);
      return _loc1_;
   }
   function QJO_BuildTabs(aContainer, aiActive)
   {
      var _loc8_ = ["$QUESTS","$GENERAL STATS","$SYSTEM"];
      var _loc7_ = aContainer.createEmptyMovieClip("QJO_Tabs_mc",aContainer.getNextHighestDepth());
      var _loc6_ = this.QJO_ToLocal(aContainer,110,21.5);
      _loc7_._x = _loc6_.x;
      _loc7_._y = _loc6_.y;
      var _loc5_ = 0;
      var _loc4_ = 0;
      var _loc3_;
      var _loc2_;
      var _loc9_;
      while(_loc4_ < 3)
      {
         _loc3_ = _loc7_.attachMovie("QJO_TabLabel","tab" + _loc4_,_loc4_ + 1);
         _loc2_ = _loc3_.label;
         _loc2_.autoSize = "left";
         _loc9_ = new TextFormat();
         _loc9_.size = 30;
         _loc9_.letterSpacing = 0.8;
         _loc9_.color = 10066329;
         _loc2_.setNewTextFormat(_loc9_);
         _loc2_.text = _loc8_[_loc4_];
         _loc3_._x = _loc5_;
         _loc5_ += _loc2_.textWidth + 34;
         _loc3_.tabIndex = _loc4_;
         _loc3_.owner = this;
         _loc3_.onRollOver = function()
         {
            if(this.owner.QJO_TabClickable(this.tabIndex))
            {
               this.label.textColor = 16777215;
               gfx.io.GameDelegate.call("PlaySound",["UIMenuFocus"]);
            }
         };
         _loc3_.onRollOut = function()
         {
            this.owner.QJO_PaintTabs(this.owner.QJO_iActiveTab);
         };
         _loc3_.onReleaseOutside = _loc3_.onRollOut;
         _loc3_.onRelease = function()
         {
            if(this.owner.QJO_TabClickable(this.tabIndex))
            {
               this.owner.QJO_SelectTab(this.tabIndex);
            }
         };
         _loc4_ += 1;
      }
      this.QJO_Tabs = _loc7_;
      this.QJO_PaintTabs(aiActive);
      return 110 + _loc5_ - 34;
   }
   function QJO_TabClickable(aiTab)
   {
      if(aiTab == this.QJO_iActiveTab)
      {
         return false;
      }
      return !(this.bTabsDisabled == true && aiTab != 2);
   }
   function QJO_PaintTabs(aiActive)
   {
      this.QJO_iActiveTab = aiActive;
      var _loc2_ = 0;
      var _loc3_;
      while(_loc2_ < 3)
      {
         _loc3_ = 10066329;
         if(_loc2_ == aiActive)
         {
            _loc3_ = 16777215;
         }
         else if(!this.QJO_TabClickable(_loc2_))
         {
            _loc3_ = 5592405;
         }
         this.QJO_Tabs["tab" + _loc2_].label.textColor = _loc3_;
         _loc2_ += 1;
      }
   }
   function QJO_FitIcon(aClip, aX, aCY, aH, abRight)
   {
      var parent = aClip._parent;
      var p0 = this.QJO_ToLocal(parent,0,0);
      var p1 = this.QJO_ToLocal(parent,100,100);
      var kx = (p1.x - p0.x) / 100;
      var ky = (p1.y - p0.y) / 100;
      var b = aClip.getBounds(parent);
      var h = b.yMax - b.yMin;
      if(!(h > 0) || h > 100000)
      {
         return aX;
      }
      aClip._xscale *= aH * ky / h;
      aClip._yscale *= aH * ky / h;
      b = aClip.getBounds(parent);
      var w = (b.xMax - b.xMin) / kx;
      var left = !abRight ? aX : aX - w;
      var at = this.QJO_ToLocal(parent,left,aCY - aH / 2);
      aClip._x += at.x - b.xMin;
      aClip._y += at.y - b.yMin;
      aClip.QJO_Placed = true;
      return left + w;
   }
   function QJO_PlaceHints(aLB, aRB, aTabsRight)
   {
      this.QJO_FitIcon(aLB,98,37,26,true);
      this.QJO_FitIcon(aRB,aTabsRight + 12,37,26,false);
   }
   function QJO_PlaceHeader(aMeter, aDate, aTabsRight)
   {
      var _loc2_ = this.QJO_ToLocal(aMeter._parent,Math.max(571,aTabsRight + 200),20);
      aMeter._x = _loc2_.x;
      aMeter._y = _loc2_.y;
      var _loc3_ = this.QJO_ToLocal(aDate._parent,1215 - aDate._width,28);
      aDate._x = _loc3_.x;
      aDate._y = _loc3_.y;
   }
'''

# Every method above must survive FFDec's import.
MUST_HAVE = ["function QJO_BuildTabs(aContainer, aiActive)", 'attachMovie("QJO_TabLabel",', "function QJO_PaintTabs(aiActive)",
             "function QJO_PlaceHeader(aMeter, aDate, aTabsRight)", "function QJO_TabClickable(aiTab)",
             "function QJO_FitIcon(aClip, aX, aCY, aH, abRight)", "function QJO_PlaceHints(aLB, aRB, aTabsRight)",
             '"$GENERAL STATS"']
