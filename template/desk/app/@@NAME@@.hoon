::  @@NAME@@: a Gall agent with a versioned state and a counter
::
::    poke with %@@NAME@@-action [%bump n] to add n to the counter;
::    read it with a scry of /x/count.
::
/-  sur=@@NAME@@
/+  lib=@@NAME@@, default-agent, dbug
|%
+$  versioned-state  $%(state-0)
+$  state-0  [%0 count=@ud]
+$  card  card:agent:gall
--
%-  agent:dbug
=|  state-0
=*  state  -
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %|) bowl)
++  on-init  `this
++  on-save  !>(state)
++  on-load
  |=  old=vase
  ^-  (quip card _this)
  =/  ver  !<(versioned-state old)
  ?-  -.ver
    %0  `this(state ver)
  ==
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?.  ?=(%@@NAME@@-action mark)  (on-poke:def mark vase)
  ?>  =(src our):bowl
  `this(count (bump:lib count !<(action:sur vase)))
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+  path  (on-peek:def path)
    [%x %count ~]  ``noun+!>(count)
  ==
++  on-watch  on-watch:def
++  on-leave  on-leave:def
++  on-agent  on-agent:def
++  on-arvo   on-arvo:def
++  on-fail   on-fail:def
--
